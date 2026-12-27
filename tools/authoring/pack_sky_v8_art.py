from pathlib import Path
from PIL import Image
import json,sys
src=Path(sys.argv[1]); out=Path(sys.argv[2]);out.mkdir(exist_ok=True,parents=True) # src is repository root
# Technical atlas packing only: crop transparent margins, uniform scaling and padding.
# Full RGB values of generated illustrations are retained.
files={
 'terrain':'art/levels/islas_del_cielo/v8-final/terrain-original.png',
 'wing':'art/levels/islas_del_cielo/v8-final/paraglider-original.png',
 'nimbon':'art/characters/nimbon/concept_v001.png',
 'poses':'art/characters/nimbon/poses_v001.png',
 'clouds':'art/levels/islas_del_cielo/v8-final/clouds-original.png',
 'seat':'art/levels/islas_del_cielo/v8-final/harness-original.png',
}
meta={}
# y origins were inspected in the generated image (three strips, top grass starts at 20,503,985).
im=Image.open(src/files['terrain']).convert('RGB'); strips=[]
for i in range(3):
 y0=[26,509,991][i]; y1=[482,965,1448][i]; strip=im.crop((0,y0,1086,y1)); strip=strip.resize((768,323),Image.Resampling.LANCZOS); strip.save(out/f'celeste_chapter_{i+1}_v001.webp',quality=95,method=6); strips.append([0,y0,1086,y1])
meta['terrain']={'source_size':im.size,'strips':strips,'runtime':[768,323]}
im=Image.open(src/files['wing']).convert('RGBA'); a=im.getchannel('A'); bbox=a.point(lambda n:255 if n>64 else 0).getbbox(); crop=im.crop((bbox[0]-4,bbox[1]-4,bbox[2]+4,bbox[3]+4)); factor=768/crop.width; crop=crop.resize((768,round(crop.height*factor)),Image.Resampling.LANCZOS); crop.save(out/'paraglider_ram_air_v001.webp',lossless=True,method=6)
# The anchoring columns sample the visible opaque cloth at each of the 11 rib locations.
a=crop.getchannel('A'); ribs=[]
for i in range(11):
 x=round(4+(crop.width-9)*i/10); scan=[y for y in range(crop.height) if a.getpixel((x,y))>110]
 if not scan:
  x+=3 if i==0 else -3;scan=[y for y in range(crop.height) if a.getpixel((x,y))>110]
 ribs.append([x/crop.width,min(scan)/crop.width,max(scan)/crop.width])
meta['wing']={'source_bbox':bbox,'size':crop.size,'ribs':ribs};print('RIBS',ribs)
# One neutral pose and four independently generated poses have common 256 px canvas and planted foot root.
# Use a single scale for all four poses (same sheet); keep original differences in pose extent.
base=Image.open(src/files['nimbon']).convert('RGBA'); sheet=Image.open(src/files['poses']).convert('RGBA');w,h=sheet.size
images=[base]+[sheet.crop((j*w//2,i*h//2,(j+1)*w//2,(i+1)*h//2)) for i in range(2) for j in range(2)]
boxes=[frame.getchannel('A').point(lambda n:255 if n>90 else 0).getbbox() for frame in images]; print('POSES',boxes)
poses=[]
for idx,(frame,box) in enumerate(zip(images,boxes)):
 x0,y0,x1,y1=box; crop=frame.crop((max(0,x0-2),max(0,y0-2),min(frame.width,x1+2),min(frame.height,y1+2)))
 factor=246/max(crop.size) if idx==0 else 246/max(max(b[2]-b[0]+4,b[3]-b[1]+4) for b in boxes[1:]); crop=crop.resize((round(crop.width*factor),round(crop.height*factor)), Image.Resampling.LANCZOS)
 # horizontal foot pivot for the reference is approximately midline (both feet straddle it).
 cell=Image.new('RGBA',(256,256)); dest=((256-crop.width)//2,254-crop.height); cell.alpha_composite(crop,dest); poses.append(cell)
 cell.save(out/f'nimbon_pose_{idx}_v001.webp',lossless=True,method=6)
meta['nimbon']={'source_boxes':boxes,'cell':[256,256],'root':[128,256]};(out/'packing.json').write_text(json.dumps(meta,indent=2));print(meta)

# Additional independent decorative clouds and the harness sling.
im=Image.open(src/files['clouds']).convert('RGBA');w,h=im.size
for i,(y0,y1) in enumerate([(0,228),(228,478),(478,724)],1):
 c=im.crop((0,y0,w,y1));c.thumbnail((768,1000),Image.Resampling.LANCZOS);c.save(out/f'cloud_bank_{i}_v001.webp',lossless=True,method=6)
im=Image.open(src/files['seat']).convert('RGBA');b=im.getchannel('A').point(lambda n:255 if n>64 else 0).getbbox();im=im.crop((b[0]-3,b[1]-3,b[2]+3,b[3]+3));im.thumbnail((384,384),Image.Resampling.LANCZOS);im.save(out/'paraglider_seat_v001.webp',lossless=True,method=6)
