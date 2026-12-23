extends SceneTree
# Isolated visual mockups; real scenes, but input, keys and snapshots are
# staged by the fixture. No claims of physical traversal or production logic.
var out:=OS.get_environment("GATE_PREVIEW")
var root_gate:Node2D
var sockets:Array[Sprite2D]=[]
var keys:Array[Sprite2D]=[]
var lower_sockets:Array[Sprite2D]=[]
var lower_keys:Array[Sprite2D]=[]
var label:Label
var cue:Label
var source_sizes:Dictionary={}
var moving_leaf:Array[Sprite2D]=[]
var frame:Sprite2D
var hero:DiegoPlayer
var stage:ForestStage
var scene:Node2D
var pf:Dictionary
var hand_key:Sprite2D
var free_mode:String
var mechanism:String
var candle:Array[Sprite2D]=[]
var texture_cache:Dictionary={}
var frame_shader:Shader
var alpha_shader:Shader=preload("res://game/features/player/sprite_alpha.gdshader")
var plate_shader:Shader
var external_shift:Shader
var failures:=0
var count:=0
var free_data:Dictionary={}
var w:=1
var n:=1
var scratch:=""
const MATERIALS={"glacier":0,"powder":1,"bronze":2,"amethyst":3,"mangrove":4,"sailcloth":5,"obsidian":6,"iron":7}
# Source portal frame holes measured in normalized atlas-cell coordinates:
# center X, half width, center of arch, arch radius, bottom.
const HOLES=[
 [0.500,0.250,0.379,0.142,0.975], # bosque
 [0.500,0.258,0.392,0.179,0.971], # coral
 [0.493,0.247,0.356,0.137,0.966], # sol
 [0.496,0.249,0.343,0.135,0.966], # hielo
 [0.504,0.242,0.379,0.161,0.969], # cristal
 [0.501,0.257,0.364,0.141,0.967], # pantano
 [0.496,0.260,0.381,0.148,0.966], # cielo
 [0.500,0.237,0.393,0.155,0.975]  # volcán
]
func _initialize()->void:_run.call_deferred()
func _tick(t:int)->void:
	for i in t:await process_frame
	await RenderingServer.frame_post_draw
func _tex(path:String)->Texture2D:
	if texture_cache.has(path):return texture_cache[path]
	var t:Texture2D
	if path.begins_with("res://"):
		t=load(path)
	else:
		var img:=Image.load_from_file(path)
		if img!=null:t=ImageTexture.create_from_image(img)
	if t==null:
		failures+=1
		push_error("Missing texture "+path)
		return null
	texture_cache[path]=t
	return t
func _atlas(t:Texture2D,col:int,row:int,cols:int,rows:int)->AtlasTexture:
	var a:=AtlasTexture.new();a.atlas=t
	var sz:=Vector2(t.get_size())/Vector2(cols,rows)
	a.region=Rect2(Vector2(col,row)*sz,sz)
	return a
func _region(t:Texture2D,r:Rect2)->AtlasTexture:
	var a:=AtlasTexture.new();a.atlas=t;a.region=r
	return a
func _sprite(parent:Node2D,t:Texture2D,at:Vector2,h:float,depth:int=0,painted:bool=true)->Sprite2D:
	var sp:=Sprite2D.new();sp.texture=t;sp.position=at;sp.z_index=depth;sp.scale=Vector2.ONE*(h/maxf(t.get_height(),1.0))
	if painted:
		var mat:=ShaderMaterial.new();mat.shader=alpha_shader;sp.material=mat
	parent.add_child(sp)
	return sp
func _make_shaders()->void:
	frame_shader=Shader.new()
	frame_shader.code="""shader_type canvas_item;
	render_mode unshaded;
	uniform vec2 origin=vec2(0.0);
	uniform vec2 cell=vec2(0.25,0.5);
	uniform vec4 arch=vec4(0.5,0.25,0.38,0.15);
	uniform float bottom=0.976;
	uniform int mode=0;
	uniform int split_mode=0;
	uniform float progress=0.0;
	uniform bool use_surface=false;
	uniform sampler2D leaf_surface;
	uniform vec2 surf_origin=vec2(0.0);
	uniform vec2 surf_cell=vec2(1.0);
	float opening(vec2 p){
		float q=abs(p.x-arch.x);
		float ell=pow((p.x-arch.x)/arch.y,2.0)+pow((p.y-arch.z)/arch.w,2.0);
		float body=(1.0-smoothstep(arch.y-0.007,arch.y+0.006,q)) * smoothstep(arch.z-0.008,arch.z+0.002,p.y)*(1.0-smoothstep(bottom-0.005,bottom+0.005,p.y));
		float cap=(1.0-smoothstep(0.96,1.04,ell))*(1.0-step(arch.z+0.004,p.y));
		return max(body,cap);
	}
	void fragment(){
		vec2 p=(UV-origin)/cell;vec2 q=p;
		if(mode==1){
			if(split_mode==1){q.x += (p.x < arch.x ? progress*arch.y : -progress*arch.y);}
			else if(split_mode==2){q.x += progress*arch.y*2.0;}
			else {q.y += progress*0.86;}
		}
		vec4 c=texture(TEXTURE,origin+clamp(q,vec2(0.001),vec2(0.999))*cell);
		if(mode==1 && use_surface){
			vec2 surf=vec2(0.23+0.54*clamp((q.x-(arch.x-arch.y))/(2.0*arch.y),0.0,1.0),clamp((q.y-(arch.z-arch.w))/(bottom-(arch.z-arch.w)),0.0,1.0));
			vec3 m=texture(leaf_surface,surf_origin+surf_cell*surf).rgb;
			float shading=0.77+0.14*(1.0-abs(q.x-arch.x)/arch.y);
			if(split_mode==1) shading*=1.0-0.60*(1.0-smoothstep(0.001,0.008,abs(q.x-arch.x)));
			c.rgb=m*shading;
		}
		float mask=opening(p);
		float cut=mode==0?1.0-mask:opening(q)*mask;
		if(mode==1 && split_mode==1 && (p.x-arch.x)*(q.x-arch.x)<0.0)cut=0.0;
		c.a=smoothstep(0.13,0.40,c.a)*cut;
		COLOR=c;
	}"""
	external_shift=Shader.new()
	external_shift.code="""shader_type canvas_item;
	uniform float rise=0.0;
	void fragment(){
	vec2 p=UV+vec2(0.0,rise);
	vec4 c=texture(TEXTURE,clamp(p,vec2(0.0),vec2(1.0)));
	c.a*=1.0-step(0.999,p.y);
	COLOR=c;
	}"""
	plate_shader=Shader.new()
	plate_shader.code="""shader_type canvas_item;
	render_mode unshaded;
	uniform vec2 origin;
	uniform vec2 cell;
	uniform vec4 edge_color:source_color=vec4(0.70,0.50,0.24,1.0);
	void fragment(){
		vec2 p=(UV-origin)/cell;vec2 q=abs(p-vec2(0.5));
		float edge=max(q.x+q.y*0.49-0.65,max(q.x-0.48,q.y-0.47));
		float a=1.0-smoothstep(-0.02,0.009,edge);
		float rim=smoothstep(-0.05,-0.002,edge);
		vec4 c=texture(TEXTURE,UV);
		c.rgb=mix(c.rgb,edge_color.rgb,rim*0.76);
		c.a*=a;
		COLOR=c;
	}"""
func _plate(t:Texture2D, at:Vector2, width:int,height:int,kind:int,z:int)->Sprite2D:
	var cell_w:int=256;var ox:=float(kind%4*cell_w+(cell_w-width)/2);var oy:=float(kind/4*cell_w+(cell_w-height)/2)
	# integer division for row: no texture crosses material boundary.
	oy=float(int(kind/4)*cell_w+(cell_w-height)/2)
	var src:=Rect2(ox,oy,width,height)
	var sp:=_sprite(root_gate,_region(t,src),at,height,z,false)
	var mat:=ShaderMaterial.new();mat.shader=plate_shader;mat.set_shader_parameter("origin",src.position/Vector2(t.get_size()));mat.set_shader_parameter("cell",src.size/Vector2(t.get_size()))
	sp.material=mat
	return sp
func _mask_material(mask:Array,mode:int,sl:int=0)->ShaderMaterial:
	var mat:=ShaderMaterial.new();mat.shader=frame_shader
	var wi:=w-1
	mat.set_shader_parameter("origin",Vector2(float(wi%4)*0.25,float(int(wi/4))*0.5))
	mat.set_shader_parameter("cell",Vector2(0.25,0.5))
	mat.set_shader_parameter("arch",Vector4(mask[0],mask[1],mask[2],mask[3]))
	mat.set_shader_parameter("bottom",mask[4]);mat.set_shader_parameter("mode",mode);mat.set_shader_parameter("split_mode",sl)
	return mat
func _prop(p:Dictionary)->void:
	var path:=str(p.texture)
	if not path.begins_with("/") and not path.begins_with("res://"):path="res://"+path
	var t:=_tex(path)
	if t==null:return
	if p.has("region"):
		var r:Array=p.region
		var rr:=Rect2(r[0],r[1],r[2],r[3])
		# Profiles use native source image coordinates. Godot can downsample
		# large imported textures; map the region proportionally, not just
		# if its bounds happen to fail in the imported texture.
		if path.begins_with("res://") and not bool(p.get("region_imported",false)):
			if not source_sizes.has(path):
				var source_image:=Image.load_from_file(ProjectSettings.globalize_path(path))
				source_sizes[path]=Vector2(source_image.get_size()) if source_image!=null else Vector2(t.get_size())
			var native:Vector2=source_sizes[path]
			if native.x>0 and native.y>0:
				var ratio:=Vector2(t.get_size())/native
				rr=Rect2(rr.position*ratio,rr.size*ratio)
		if not Rect2(Vector2.ZERO,Vector2(t.get_size())).grow(0.01).encloses(rr):
			push_error("Bad atlas region "+path);failures+=1;return
		t=_region(t,rr)
	var a:Array=p.at
	var s:=_sprite(root_gate,t,Vector2(a[0],a[1]),float(p.h),int(p.get("z",2)))
	s.flip_h=bool(p.get("flip",false));s.rotation_degrees=float(p.get("rot",0.0))
	if p.has("tint"):
		# match the existing sprite_alpha shader's raster lighting path.
		if s.material is ShaderMaterial:s.material.set_shader_parameter("use_raster_light",true)
		s.modulate=Color(str(p.tint))
func _external_texture(kind:String,pose:String)->Texture2D:
	return _tex(out.path_join("renders").path_join(kind+"-"+pose+".png"))
func _mount_components()->void:
	var door:KeyExitDoor=stage.exit_door
	door.hide()
	root_gate=Node2D.new();root_gate.position=door.position
	root_gate.z_index=3
	stage.add_child(root_gate)
	var portal:=_tex("res://game/assets/textures/remaster/portals.webp")
	var material:=_tex("res://game/assets/textures/environments/campaign/mechanism_material_v001.webp")
	var parts:=_tex("res://game/assets/textures/remaster/parts.webp")
	var cogs:=_tex("res://game/assets/textures/remaster/cogs.webp")
	var ornaments:=_tex("res://game/assets/textures/remaster/ornaments.webp")
	var arch_height:=float(pf.height)
	var tex_portal:=_atlas(portal,(w-1)%4,int((w-1)/4),4,2)
	var mask:Array=pf.get("mask",HOLES[w-1])
	# Use visually inspected apertures, if profile has no explicit override.
	var actual_width:=arch_height*float(tex_portal.get_width())/float(tex_portal.get_height())
	var ap_height:=arch_height*(float(mask[4])-(float(mask[2])-float(mask[3])))
	var ap_width:=actual_width*float(mask[1])*2
	var ap_y:=-arch_height*(1.0-(float(mask[4])+float(mask[2])-float(mask[3]))*0.5)
	var ap_x:=actual_width*(float(mask[0])-0.5)
	mechanism=str(pf.mechanism)
	free_mode=str(pf.leaf)
	if not free_mode in ["wood","iron"]:free_mode="original"
	frame=_sprite(root_gate,tex_portal,Vector2(0,-arch_height*0.5),arch_height,1,false);frame.material=_mask_material(mask,0)
	if free_mode=="original":
		var old_leaf:=_sprite(root_gate,tex_portal,Vector2(0,-arch_height*0.5),arch_height,0,false)
		var mode:=1 if mechanism in ["split","iris"] else (2 if mechanism=="hinge" else 0)
		old_leaf.material=_mask_material(mask,1,mode)
		# In this approval-only concept, reuse real painted materials in the
		# leaf aperture. No image editing or generative substitute.
		if str(pf.leaf) in ["crystal","stone"]:
			var paint:=old_leaf.material as ShaderMaterial
			paint.set_shader_parameter("use_surface",true)
			if str(pf.leaf)=="stone" and w==3:
				paint.set_shader_parameter("leaf_surface",_tex("res://game/assets/textures/mechanisms/sun_relief.webp"))
			else:
				var slot:=0 if w==4 else 3
				paint.set_shader_parameter("leaf_surface",material)
				paint.set_shader_parameter("surf_origin",Vector2(float(slot%4)*0.25,float(int(slot/4))*0.5))
				paint.set_shader_parameter("surf_cell",Vector2(0.25,0.5))
		moving_leaf.append(old_leaf)
	else:
		var t:=_external_texture(free_mode,"closed")
		# Render camera size includes transparent margin. Scale uniformly
		# so actual leaf occupies the full height and does not stretch.
		var sp:=_sprite(root_gate,t,Vector2(ap_x,ap_y),ap_height*1.12,0,false)
		sp.modulate=Color("f1c8b0") if w==8 else (Color("aae0f2") if w==2 or w==4 else (Color("cfb2ee") if w==5 else Color("eecc99")))
		if mechanism=="split":
			# two real leaf parts; use two separate hinged sprites and the
			# same family opening. Render the closed pair without overlap.
			sp.scale*=0.86;sp.position.x-=ap_width*0.19
			var second:=_sprite(root_gate,t,Vector2(ap_x+ap_width*0.19,ap_y),ap_height*.96,0,false)
			second.flip_h=true;second.modulate=sp.modulate
			moving_leaf.append(second)
		moving_leaf.append(sp)
	# Actual free CC0 hinge plates, positioned using same leaf camera;
	# native painted arch remains visible in all states.
	var hardware_kind:=str(pf.get("free_hardware","iron"))
	_sprite(root_gate,_external_texture(hardware_kind,"hardware"),Vector2(ap_x,ap_y),ap_height*1.15,2,false)
	if mechanism=="split":
		var right_hw:=_sprite(root_gate,_external_texture(hardware_kind,"hardware"),Vector2(ap_x,ap_y),ap_height*1.15,2,false)
		right_hw.flip_h=true
	for p in pf.get("props",[]):_prop(p)
	var kind:=int(MATERIALS.get(str(pf.plate),6))
	# Lintel plate uses original biome texture, beveled and supported at crown.
	var crown_y:=-arch_height+7.0
	_plate(material,Vector2(0,crown_y),144,66,kind,3)
	var lock_tex:=_atlas(parts,3,2,4,4)
	var ring:=_atlas(ornaments,2,0,3,3)
	for i in 3:
		var p:=Vector2((i-1)*39,crown_y+12.0)
		var s:=_sprite(root_gate,lock_tex,p,35,4);sockets.append(s)
		var k:=_sprite(root_gate,stage.DEFINITION.key_definition.icon_for(i),p,29,5,false)
		k.material=stage.DEFINITION.key_definition.sprite_material();k.hide();keys.append(k)
	label=Label.new();label.text="0/3";label.position=Vector2(-20,crown_y-30);label.size=Vector2(40,25)
	label.z_index=5;label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;label.add_theme_font_size_override("font_size",23);label.add_theme_color_override("font_color",Color("fff0ca"));label.add_theme_color_override("font_outline_color",Color("211922"));label.add_theme_constant_override("outline_size",5);root_gate.add_child(label)
	# Pedestal accessible at standing hand height; design by world. Base
	# uses existing painted props, then three real small key sockets.
	var consoles=[_atlas(cogs,1,2,3,3),_atlas(cogs,2,1,3,3),_atlas(parts,1,0,4,4),_atlas(cogs,0,1,3,3),_atlas(parts,3,3,4,4),_atlas(cogs,1,2,3,3),_atlas(cogs,1,1,3,3),_atlas(parts,2,2,4,4)]
	var cx:=-actual_width*.5-29
	var cy:=-43.0
	if w==8:
		_sprite(root_gate,consoles[w-1],Vector2(cx,cy),86,2)
	else:
		_plate(material,Vector2(cx,-15),53,30,kind,2)
		_plate(material,Vector2(cx,-39),41,56,kind,2)
		_sprite(root_gate,consoles[w-1],Vector2(cx,-37),36,3)
	_plate(material,Vector2(cx,-58),48,24,kind,3)
	for i in 3:
		var p:=Vector2(cx+(i-1)*14,-58)
		var s:=_sprite(root_gate,lock_tex,p,14,4);lower_sockets.append(s)
		var k:=_sprite(root_gate,stage.DEFINITION.key_definition.icon_for(i),p,12,5,false)
		k.material=stage.DEFINITION.key_definition.sprite_material();k.hide();lower_keys.append(k)
	cue=Label.new();cue.text="ACCIÓN";cue.position=Vector2(cx-32,-95);cue.size=Vector2(64,20)
	cue.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;cue.z_index=5
	cue.add_theme_font_size_override("font_size",13);cue.add_theme_color_override("font_color",Color("fff0ca"));cue.add_theme_color_override("font_outline_color",Color("291b1c"));cue.add_theme_constant_override("outline_size",5)
	root_gate.add_child(cue)
func _state(inserted:int,opened:bool,available:int=3)->void:
	var ornaments:=_tex("res://game/assets/textures/remaster/ornaments.webp")
	var parts:=_tex("res://game/assets/textures/remaster/parts.webp")
	var ring:=_atlas(ornaments,2,0,3,3)
	var lock_tex:=_atlas(parts,3,2,4,4)
	for i in 3:
		sockets[i].texture=ring if i<inserted else lock_tex
		lower_sockets[i].texture=ring if i<inserted else lock_tex
		keys[i].visible=i<available;lower_keys[i].visible=i<inserted
		if i<inserted:keys[i].modulate=Color(1.25,1.25,1.25,1.0)
		else:keys[i].modulate=Color(1.0,1.0,1.0,0.44)
	cue.visible=available>inserted and not opened
	label.text="%d/3"%inserted
	for i in moving_leaf.size():
		var s:=moving_leaf[i]
		if free_mode=="original":
			s.material.set_shader_parameter("progress",1.20 if opened else 0.0)
		elif mechanism=="hinge":
			s.texture=_external_texture(free_mode,"open" if opened else "closed")
		elif opened and mechanism=="split":
			s.texture=_external_texture(free_mode,"open")
		elif opened:
			var m:=ShaderMaterial.new();m.shader=external_shift;m.set_shader_parameter("rise",0.96);s.material=m
			# The source is retracted above the frame; no fade. Pixel
			# clipping models the top guide in this visual mockup.
func _opening()->void:
	_state(3,false)
	for s in moving_leaf:
		if free_mode=="original":
			s.material.set_shader_parameter("progress",.46)
		elif mechanism in ["hinge","split"]:
			s.texture=_external_texture(free_mode,"mid")
		else:
			var m:=ShaderMaterial.new();m.shader=external_shift;m.set_shader_parameter("rise",0.43);s.material=m
func _save(id:String,label_:String)->void:
	await _tick(2)
	var img:=root.get_texture().get_image()
	var fname:=out.path_join("previews").path_join(id+"-"+label_+".webp")
	if img==null or img.save_webp(fname,true,.88)!=OK:failures+=1;push_error("Capture failed "+fname)
	else:count+=1
func _run()->void:
	if out.is_empty() or not out.is_absolute_path() or OS.get_environment("XDG_DATA_HOME").is_empty():
		quit(2);return
	_make_shaders()
	root.size=Vector2i(1280,720);root.content_scale_size=root.size
	scratch="user://gate24-previews-%d"%OS.get_process_id()
	var only_world:=int(OS.get_environment("GATE_WORLD"))
	var only_level:=int(OS.get_environment("GATE_LEVEL"))
	for wi in range(1,9):
		if only_world and wi!=only_world:continue
		w=wi
		var path:=out.path_join("worlds/world_%02d.json"%wi)
		if not FileAccess.file_exists(path):
			print("Not ready profile ",wi);continue
		var a:Variant=JSON.parse_string(FileAccess.get_file_as_string(path))
		if not a is Array or a.size()!=3:push_error("Bad profile "+path);failures+=1;continue
		for i in 3:
			n=i+1
			if only_level and n!=only_level:continue
			pf=a[i]
			var id:=str(pf.level)
			var sc:=ForestAdventureCatalog.scene_for(id,LevelProgress.new(scratch+".p"))
			if sc.is_empty():push_error("Invalid scene "+id);failures+=1;continue
			scene=(load(sc) as PackedScene).instantiate()
			scene.collection_progress=CollectionProgress.new(scratch+".c")
			root.add_child(scene);current_scene=scene
			stage=scene.stage;hero=scene.player
			hero.set_physics_process(false);hero.invulnerability=0.0
			hero.position=stage.DEFINITION.goal-Vector2(185,0)
			hero.z_index=5
			var trail:=stage.get_node_or_null("TutiStoryTrail")
			if trail:
				trail.set_physics_process(false)
				trail.get("_banner").hide()
			# Visual-only injected key availability; no stage completion.
			stage.collected_keys.assign([0,1,2])
			for key in stage.level_keys:key.hide()
			scene._update_keys(3,3)
			scene._objective.text="Introduce las tres llaves en el cierre"
			if is_instance_valid(scene._reward_toast):scene._reward_toast.hide()
			scene._reward_queue.clear()
			sockets.clear();keys.clear();lower_sockets.clear();lower_keys.clear();moving_leaf.clear()
			_mount_components()
			_state(0,false)
			await _tick(25)
			# Keep the same camera at all three states; no production change.
			scene.set_process(false)
			# Mockup only: reserve the visible aperture by offsetting the
			# decorative near-scenery band. Gameplay must adapt the scenery.
			if w==3 and n in [2,3]:
				scene.backdrop.set_process(false)
				var shore:Node2D=scene.backdrop.scenery.get_node_or_null("Orilla")
				if shore:shore.position.x-=250.0
			print("CONCEPTO ",id," goal=",stage.DEFINITION.goal," camera=",scene._camera.get_screen_center_position()," ",pf.title)
			stage.collected_keys.clear()
			scene._update_keys(0,3);scene._objective.text="Recoge las llaves para abrir el portón"
			_state(0,false,0)
			await _save(id,"sin-recoger")
			stage.collected_keys.assign([0,1,2])
			scene._update_keys(3,3);scene._objective.text="Introduce las tres llaves en el cierre"
			_state(0,false,3)
			await _save(id,"cerrado")
			# Middle state: visual intent only, original grab pose with
			# key held near the console. Does not claim real socket animation.
			var cx:=-float(pf.height)*248.0/356.0*.5-29.0
			hero.global_position=stage.DEFINITION.goal+Vector2(cx-32.0,0)
			hero._play(&"grab");hero.sprite.set_frame_and_progress(2,0.0);hero.sprite.pause()
			hand_key=_sprite(root_gate,stage.DEFINITION.key_definition.icon_for(2),hero.hand.global_position-root_gate.global_position,24,6,false)
			hand_key.material=stage.DEFINITION.key_definition.sprite_material()
			_state(2,false)
			await _save(id,"dos-insertadas")
			hand_key.hide();hero._play(&"idle");hero.sprite.pause()
			_opening();await _save(id,"abriendo")
			hero._play(&"walk");hero.sprite.set_frame_and_progress(2,0.0);hero.sprite.pause()
			hero.global_position=stage.DEFINITION.goal+Vector2(15,0)
			_state(3,true);scene._objective.text="Portón abierto. Atraviésalo"
			await _save(id,"abierto")
			if n==1:
				root.size=Vector2i(640,360)
				await _tick(6)
				await _save(id,"compacto")
				root.size=Vector2i(1280,720)
				await _tick(5)
			await preload("res://tools/tests/audio_cleanup.gd").retire_scene(self,scene)
			root_gate=null;scene=null;hero=null;stage=null
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("VISUAL MOCKUPS ",count," failures=",failures)
	quit(int(failures>0))
