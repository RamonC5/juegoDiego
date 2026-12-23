#!/usr/bin/env python3
"""Compile approved native-art profiles and CC0 hinge poses into Godot resources.
Only transparent padding is removed from the rigid-body render sequence.
No authoring GLB is copied to the production resource directory.
Usage: python build_profiles.py APPROVED_ALTERNATIVES FRAME_DIRECTORY REPO_ROOT
"""
import hashlib,json,math,sys
from pathlib import Path
from PIL import Image
source,frames,repo=map(Path,sys.argv[1:4])
asset=repo/'game/assets/textures/remaster/exit_gates'; shared=asset/'shared'; shared.mkdir(parents=True,exist_ok=True)
res_root='res://game/assets/textures/remaster/exit_gates/'
script='res://game/features/levels/keys/exit_gate_art_profile.gd'
def resource(path,data):
    path.parent.mkdir(parents=True,exist_ok=True)
    path.write_text(f'[gd_resource type="Resource" script_class="ExitGateArtProfile" load_steps=2 format=3]\n\n[ext_resource type="Script" path="{script}" id="1"]\n\n[resource]\nscript = ExtResource("1")\ndata = '+json.dumps(data,ensure_ascii=False,separators=(',',':'))+'\n')
def lossless(from_path,to_path):
    img=Image.open(from_path).convert('RGBA');img.save(to_path,lossless=True,method=4);return img
for material in ('wood','iron'):
    # The approved stills are unchanged in pixel content.
    approved=source/'renders'
    closed=lossless(approved/(material+'-closed.png'),shared/(material+'-closed.webp'))
    lossless(approved/(material+'-hardware.png'),shared/(material+'-hardware.webp'))
    imgs=[Image.open(frames/f'{material}-{i:02d}.png').convert('RGBA') for i in range(17)]
    # Use the same orthographic camera coordinate system in every cell.
    union_boxes=[im.getchannel('A').point(lambda c:255 if c>3 else 0).getbbox() for im in imgs]
    left=max(0,min(r[0] for r in union_boxes)-3);top=max(0,min(r[1] for r in union_boxes)-3)
    right=min(imgs[0].width,max(r[2] for r in union_boxes)+3);bottom=min(imgs[0].height,max(r[3] for r in union_boxes)+3)
    width,height=right-left,bottom-top;cell_w,cell_h=width+4,height+4;cols=4;rows=math.ceil(len(imgs)/cols)
    atlas=Image.new('RGBA',(cols*cell_w,rows*cell_h),(0,0,0,0));regions=[];bounds=[]
    for i,im in enumerate(imgs):
        x,y=i%cols*cell_w+2,i//cols*cell_h+2
        atlas.paste(im.crop((left,top,right,bottom)),(x,y));regions.append([x,y,width,height])
        b=im.getchannel('A').point(lambda c:255 if c>100 else 0).getbbox();bounds.append([b[0],b[1],b[2]-b[0],b[3]-b[1]])
    atlas.save(shared/(material+'-hinge.webp'),lossless=True,method=4)
    b=closed.getchannel('A').point(lambda c:255 if c>100 else 0).getbbox()
    resource(shared/(material+'-movement.tres'),dict(texture=res_root+'shared/'+material+'-hinge.webp',original_size=list(imgs[0].size), atlas_size=list(atlas.size),crop=[left,top,width,height],regions=regions,alpha_bounds=bounds,closed_size=list(closed.size),closed_bounds=[b[0],b[1],b[2]-b[0],b[3]-b[1]],angles_deg=[86*i/16 for i in range(17)]))
    print(material,'source',imgs[0].size,'crop',left,top,width,height,'atlas',atlas.size,'closed',b,'hinge bbox first/last',bounds[0],bounds[-1])
lossless(source/'cc0-extra/amethyst.png',shared/'amethyst.webp')
for path in sorted((source/'worlds').glob('world_*.json')):
    for row in json.loads(path.read_text()):
        level=row['level'];world=int(level[6:8]);step=int(level[-2:]);
        if level=='world_01_level_02': row['console_y']=-91.0
        else: row['console_y']=-58.0
        if level=='world_05_level_02': row['props'][4]['at']=[82,-248]
        if level=='world_05_level_03':
            row['title']='Santuario de Amatista'
            row['props'][1]['at']=[100,-34]
            row['note']='Santuario de Amatista: arco de basalto facetado, coronación mineral, geoda fósil y espira mineral CC0 asentada en el suelo. Doble hoja cristalina que se recoge tras jambas con engranajes; conserva el lenguaje de la resonancia sin representar tubos que no aparecen en la composición aprobada.'
        # Bounds from real alpha, also for camera.
        for p in row['props']:
            file=Path(p['texture'])
            if file.is_absolute():
                assert file.name=='amethyst.png',file
                target=shared/'amethyst.webp';p['texture']=res_root+'shared/amethyst.webp'
            else:
                target=repo/file;p['texture']='res://'+str(file)
            im=Image.open(target).convert('RGBA');p['source_size']=list(im.size)
            reg=p.get('region',[0,0,im.width,im.height]);x,y,w,h=reg
            assert x>=0 and y>=0 and x+w<=im.width and y+h<=im.height,(level,reg,im.size)
            crop=im.crop((x,y,x+w,y+h));b=crop.getchannel('A').point(lambda c:255 if c>100 else 0).getbbox()
            assert b,(level,p)
            p['alpha_bounds']=[b[0],b[1],b[2]-b[0],b[3]-b[1]]
        resource(asset/f'world_{world:02d}'/(level+'.tres'),row)
        print(level,len(row['props']))
# Inventory of produced binaries, detached from APK (docs/source provenance).
manifest=[]
for p in sorted(asset.rglob('*')):
    if p.suffix not in ('.tres','.webp'):continue
    manifest.append(f'{hashlib.sha256(p.read_bytes()).hexdigest()}  {p.relative_to(repo)}')
(repo/'art/mechanisms/exit_gates/PRODUCTION_SHA256.txt').write_text('\n'.join(manifest)+'\n')
