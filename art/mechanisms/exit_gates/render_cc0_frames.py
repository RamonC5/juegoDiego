# CC0 Fantasy Door Kit: same camera/light as approved renders; intermediate real rigid angles.
# blender -b --python render_cc0_frames.py -- SOURCE_DIRECTORY OUTPUT_DIRECTORY
import bpy, math, sys
from mathutils import Vector, Matrix
from pathlib import Path
base=Path(sys.argv[-2]); output=Path(sys.argv[-1]); output.mkdir(parents=True,exist_ok=True)
for stem,name in [("WD","wood"),("GD","iron")]:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s=bpy.context.scene
    bpy.ops.import_scene.gltf(filepath=str(base/"freegameui-fantasy-door-kit.glb"))
    for o in list(s.objects):
        if o.type=="MESH" and not o.name.startswith(stem+"_"):bpy.data.objects.remove(o,do_unlink=True)
    meshes=[o for o in s.objects if o.type=="MESH"]
    leaf=next(o for o in meshes if "_Leaf" in o.name)
    orig=leaf.matrix_world.copy()
    pts=[leaf.matrix_world@Vector(p) for p in leaf.bound_box]
    minp=Vector(tuple(min(v[i] for v in pts) for i in range(3)))
    maxp=Vector(tuple(max(v[i] for v in pts) for i in range(3)))
    center=(minp+maxp)/2
    print(name,minp,maxp,flush=True)
    hardware=[o for o in meshes if any(k in o.name for k in ["HingePlate","KnucklesFixed","PinHeads","Keeper"])]
    def point(obj,at):obj.rotation_euler=(Vector(at)-obj.location).to_track_quat("-Z","Y").to_euler()
    bpy.ops.object.camera_add(location=(center.x, minp.y-9,center.z+.10))
    cam=bpy.context.object;cam.data.type="ORTHO";cam.data.ortho_scale=max(maxp.x-minp.x,maxp.z-minp.z)*1.13
    point(cam,center);s.camera=cam
    def area(name,loc,energy,color,size):
        bpy.ops.object.light_add(type="AREA",location=loc);a=bpy.context.object;a.name=name;a.data.energy=energy;a.data.color=color;a.data.shape="DISK";a.data.size=size;point(a,center)
    scale=max(maxp.x-minp.x,maxp.z-minp.z)
    area("warm upper-left",center+Vector((-scale*.9,-scale*.9,scale*1.35)),850*(scale/3)**2,(1.0,.90,.73),scale*1.6)
    area("cool fill",center+Vector((scale*.95,-scale*.7,scale*.3)),300*(scale/3)**2,(.66,.84,1.0),scale*1.3)
    area("back edge",center+Vector((0,scale*.9,scale*.8)),220*(scale/3)**2,(.75,.91,1.0),scale*1.4)
    s.world=bpy.data.worlds.new("Ambient")
    s.world.use_nodes=True;s.world.node_tree.nodes["Background"].inputs[0].default_value=(.35,.39,.45,1);s.world.node_tree.nodes["Background"].inputs[1].default_value=.45
    s.render.engine="CYCLES";s.cycles.samples=24;s.cycles.use_denoising=False
    s.render.resolution_x=512;s.render.resolution_y=512;s.render.resolution_percentage=100
    s.render.film_transparent=True;s.render.image_settings.file_format="PNG";s.render.image_settings.color_mode="RGBA"
    s.view_settings.view_transform="AgX"
    pivot=orig.translation.copy()
    for index in range(17):
        label=f"{index:02d}"; angle=86*index/16
        for o in meshes:o.hide_render=o!=leaf
        leaf.matrix_world=Matrix.Translation(pivot)@Matrix.Rotation(math.radians(angle),4,"Z")@Matrix.Translation(-pivot)@orig
        s.render.filepath=str(output/(name+"-"+label+".png"))
        bpy.ops.render.render(write_still=True)
