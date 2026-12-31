#!/usr/bin/env python3
"""Cinematic entry montage, composited from the published game sprites and atlas.
Usage: python3 render_intro.py /path/to/juegoDiego OUTPUT; needs Pillow, NumPy, FFmpeg.
"""
import math
import json
import io
import re
import sys
import random
import subprocess as sp
from pathlib import Path
from functools import lru_cache
import wave
import numpy as np
from PIL import Image, ImageOps, ImageDraw, ImageFont, ImageFilter

ROOT = Path(sys.argv[1])
OUT = Path(sys.argv[2])
OUT.mkdir(parents=True,exist_ok=True)
A=ROOT/'game/assets'
COPY=json.loads((ROOT/'game/features/story/tuti_copy.json').read_text(encoding='utf-8'))
W,H,FPS=640,360,24
TOTAL=34.0
RS=Image.Resampling.LANCZOS
BIC=Image.Resampling.BICUBIC
TAU=math.tau

def clamp(a):return min(1.,max(0.,a))
def interp(x,a,b):return a+(b-a)*clamp(x)
def ease(x):return (lambda y:y*y*(3-2*y))(clamp(x))
def rgb(hexv):return tuple(bytes.fromhex(hexv))
def im(p):return Image.open(A/'textures'/p).convert('RGBA')
def crop(img,xywh):
 x,y,w,h=xywh;return img.crop((x,y,x+w,y+h))
def alpha(src):
 src=src.convert('RGBA')
 return src.crop(src.getbbox())
ATLAS=im('entrance/adventure_scenes_v001.png')
PANELS=[crop(ATLAS,((i%2)*512,(i//2)*384,512,384)).convert('RGB') for i in range(8)]
ABYSS=im('environments/costa_de_coral/abismo_v002.webp').convert('RGB')
WATER_ANCHOR=alpha(im('environments/costa_de_coral/ancla_v002.webp'))
FAROL_SHEET=im('environments/campaign/markers/faroles_v002.webp')
FAROL=alpha(crop(FAROL_SHEET,(0,0,192,220)))
VOL_LAMP=alpha(crop(FAROL_SHEET,(576,220,192,220)))
GRIPS={int(z[0]):list(map(float,z[1:])) for z in re.findall(r'GRIP (\d+) ([0-9.]+) ([0-9.]+) ([0-9.]+) ([0-9.]+)',(OUT/'poses.log').read_text())}
TUTI_SHEET=im('characters/tuti/poses_v002.png')
TUTI=[alpha(crop(TUTI_SHEET,(i%2*256,i//2*256,256,256))) for i in range(4)]
HANDS={(id,int(i)):(float(x),float(y)) for id,i,x,y in re.findall(
 r'GUARD_GRIP (nudor|calderon) (\d+) ([0-9.]+) ([0-9.]+)',(OUT/'poses.log').read_text())}
FISH_RAW=im('characters/brincamar/idle_v002.webp')
FISH=alpha(crop(FISH_RAW,(0,0,FISH_RAW.width//2,FISH_RAW.height//2))) if FISH_RAW.width>256 else alpha(FISH_RAW)
FONT='/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
SMFONT='/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'
TITLE='/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf'

S={}; TXT=(ROOT/'game/features/player/diego_frames.tres').read_text()
SPR={}
for s in ('idle','walk','run','jump','crouch','grab'):
 atlas=im(f'characters/diego/{s}_v001.png')
 frames=re.findall(r'Atlas_'+s+r'_(\d+)"\]\natlas = .*\nregion = Rect2\((\d+), (\d+), (\d+), (\d+)\)',TXT)
 SPR[s]=[alpha(crop(atlas,tuple(map(int,m[1:])))) for m in frames]
SPR['vine']=[alpha(im('characters/diego/vine_hang_v001.png'))]

@lru_cache(maxsize=256)
def flip_or_fit(source_key,height,flip):
 k,i=source_key
 src=(SPR[k][i] if k in SPR else (TUTI[i] if k=='tuti' else {'farol':FAROL,'vol_lamp':VOL_LAMP,'ancla':WATER_ANCHOR,'fish':FISH}[k]))
 pic=src.resize((max(1,round(src.width*height/src.height)),height),RS)
 return ImageOps.mirror(pic) if flip else pic

def sprite(c,k,i,x,y,height,flip=False,tilt=0,shade=None,anchor='foot'):
 pic=flip_or_fit((k,i),round(height),flip)
 if shade:
  tint,pct=shade
  pic0=Image.blend(pic,Image.new('RGBA',pic.size,tint),pct);pic0.putalpha(pic.getchannel('A'));pic=pic0
 if tilt:pic=pic.rotate(tilt,resample=BIC,expand=True)
 px=round(x-pic.width/2);py=round(y-(pic.height if anchor=='foot' else pic.height/2))
 c.alpha_composite(pic,(px,py))
 return pic.size

@lru_cache(maxsize=64)
def guard_frame(id,i,size,mirror):
 pic=Image.open(OUT/'poses'/f'{id}-{i:02d}.png').convert('RGBA').resize((size,size),RS)
 return ImageOps.mirror(pic) if mirror else pic

def guard(c,id,i,x,foot,size,mirror=False):
 pic=guard_frame(id,i,size,mirror)
 u,v=HANDS[id,i]
 x0=round(x-size/2); y0=round(foot-244*size/256)
 c.alpha_composite(pic,(x0,y0))
 return (x0+(256-u if mirror else u)*size/256,y0+v*size/256)

def towline(d,p,q,sag):
 x,y=p; a,b=q
 points=[(x+(a-x)*i/8,y+(b-y)*i/8+sag*math.sin(math.pi*i/8)) for i in range(9)]
 d.line(points,fill='#49372b',width=4)
 d.line(points,fill='#cfaa74',width=2)

def drew(c):return ImageDraw.Draw(c,'RGBA')
def overlay(c):return Image.new('RGBA',c.size)
def shadow(c,x,y,width=55):
 p=overlay(c);d=drew(p)
 d.ellipse((x-width/2,y-3,x+width/2,y+5), fill=(12,15,28,155))
 c.alpha_composite(p.filter(ImageFilter.GaussianBlur(2.5)))

def lamp(c,x,y,h,volcano=False):
 shadow(c,x,y,h*.59); sprite(c,'vol_lamp' if volcano else 'farol',0,x,y,h)

@lru_cache(maxsize=128)
def bg_scaled(idx,z):
 src=ABYSS if idx==8 else PANELS[idx]
 w=round(src.width*z)
 return src.resize((w,round(src.height*z)),BIC)
def bg(idx,pan=0.5,ground=278,zoom=1.48,color=None):
 if idx==8:
  b=bg_scaled(8,.58)
  x=round((b.width-W)*clamp(pan));y=(b.height-H)//2
 else:
  b=bg_scaled(idx,round(zoom,2));x=round((b.width-W)*clamp(pan))
  srcfloor=[311,314,311,296,300,306,279,299][idx]
  y=max(0,min(b.height-H,round(srcfloor*zoom-ground)))
 c=b.crop((x,y,x+W,y+H)).convert('RGBA')
 if color:c.alpha_composite(Image.new('RGBA',(W,H),color))
 return c

Y,X=np.mgrid[0:H,0:W]
vign=np.clip((((X-W/2)/(W/2))**2+((Y-H/2)/(H/2))**2-.38)*94,0,99).astype('uint8')
VG=Image.new('RGBA',(W,H),(9,17,28));VG.putalpha(Image.fromarray(vign))
def air(c,t,kind,rate,seed=8):
 color=[[255,210,111],[171,224,255],[255,245,219],[255,127,45],[216,253,255]][kind]
 rng=random.Random(seed)
 p=overlay(c);d=drew(p)
 for i in range(rate):
  x=(rng.random()*W+t*[17,55,89,-25,48][kind])%W
  y=(rng.random()*H+t*[-25,-11,-6,-54,-35][kind])%H
  strength=rng.randint(35,137)
  r=rng.uniform(0.7,2.1)
  if kind in (1,4):d.ellipse((x-r*1.2,y-r*1.2,x+r*1.2,y+r*1.2),outline=(*color,strength))
  elif kind==2: d.line((x,y,x+3*r,y+1),fill=(*color,strength),width=1)
  else:d.ellipse((x-r,y-r,x+r,y+r),fill=(*color,strength))
 c.alpha_composite(p)

@lru_cache(maxsize=32)
def f(size,which=0):return ImageFont.truetype([FONT,SMFONT,TITLE][which],size)
def sticker(c,small,label):
 d=ImageDraw.Draw(c)
 d.rounded_rectangle((24,23,36+d.textlength(label,font=f(15)),67),radius=6,fill='#142b36',outline='#687977')
 d.rectangle((24,29,26,61),fill='#e8b86b')
 d.text((34,30),small, font=f(10),fill='#edb975')
 d.text((34,43),label, font=f(15),fill='#fff5d8')
def subtitle(c,s):
 d=ImageDraw.Draw(c)
 ww=d.textlength(s,font=f(16))
 d.rounded_rectangle((W/2-ww/2-12,311,W/2+ww/2+12,340),radius=8,fill='#0e1b25')
 d.text((W/2,325),s,font=f(16),anchor='mm',fill='#fff8e4')

def cage(c,x,y,w,h,tuti=0):
 p=overlay(c);d=drew(p)
 r=w*.10
 box=(x-w/2,y-h,x+w/2,y)
 d.rounded_rectangle(box,radius=r,fill=(10,15,20,165),outline=(84,61,44,255),width=max(4,round(w*.024)))
 d.polygon([(x-w*.48,y-h*.18),(x+w*.48,y-h*.18),(x+w*.51,y-1),(x-w*.51,y-1)],fill=(64,43,35,255))
 c.alpha_composite(p)
 sprite(c,'tuti',tuti,x,y-5,h*.82,True,shade=((255,191,110),.09))
 d=drew(c)
 for i in range(6):
  bx=x+(i-2.5)*w*.172
  by=y-h+(0 if i in (0,5) else -h*.055)
  d.line((bx,by,bx,y),fill='#2d2521',width=round(w*.035)+2)
  d.line((bx-1,by,bx-1,y),fill='#7c634b',width=max(1,round(w*.011)))
 for yy in (y-h*.977,y-3):
  d.rounded_rectangle((x-w/2,yy-3,x+w/2,yy+3),radius=2,fill='#553b32',outline='#a27853')
 lockx=x-w*.268
 d.rounded_rectangle((lockx-7,y-h*.49,lockx+7,y-h*.37),radius=2,fill='#b4884c',outline='#d7a671')
 d.ellipse((lockx-1,y-h*.445,lockx+1,y-h*.426),fill='#40271b')

def vines(c,x,y,root_x,root_y):
 d=drew(c)
 pts=[(interp(i/32,root_x,x)+math.sin(i/32*math.pi)*15,interp(i/32,root_y,y)) for i in range(33)]
 d.line(pts,fill='#273222',width=8)
 d.line([(a-2,b) for a,b in pts],fill='#818653',width=2)
 for j in (3,7,10,14,21,24,28):
  a,b=pts[j];q=1 if j%2==0 else -1
  d.polygon(((a,b),(a+q*12,b-9),(a+q*16,b-3),(a+q*6,b+1)),fill='#58733c')

@lru_cache(maxsize=80)
def rig_png(kind,i,scale):
 pic=Image.open(OUT/'poses'/f'{kind}-{i:02d}.png').convert('RGBA')
 return pic.resize((round(pic.width*scale),round(pic.height*scale)),RS)
def rig(c,kind,i,x,y,scale):
 pic=rig_png(kind,i,scale)
 c.alpha_composite(pic,(round(x-160*scale),round(y-92*scale)))

def glider(c,x,y,t):
 d=drew(c); k=math.sin(t*2.7)*6
 roof=[(x+u,y-82+31*(u/95)**2+u*.026+k*math.sin(u/90)) for u in range(-95,100,5)]
 tail=[(xx,yy+13*(1-((xx-x)/101)**2)+2) for xx,yy in reversed(roof)]
 d.polygon(roof+tail, fill='#d89338',outline='#7b482b',width=2)
 d.line([(a,b+3) for a,b in roof],fill='#fff0ad',width=3)
 i=int(t*18)%36; scale=.88
 palms=[(x+(u-160)*scale,y+(v-92)*scale) for u,v in zip(GRIPS[i][::2],GRIPS[i][1::2])]
 for j,n in enumerate([8,15,24,31]):
  a,b=roof[n];d.line((a,b+12,*palms[j//2]),fill='#634937',width=1)
 rig(c,'glide',i,x,y,scale)

def ember(c,t):
 d=drew(c)
 for i in range(3):
  q=(t+i*.38)%1.75
  if q>.95:continue
  x=(160,319,438)[i];y=325-math.sin(math.pi*q/.95)*(111+i*13)
  for n,b in ((17,'#7f3123'),(13,'#d94c27'),(9,'#ff912f'),(5,'#ffdc77')):
   d.ellipse((x-n,y-n,x+n,y+n),fill=b)
  d.arc((x-8,y-9,x+9,y+8),195,299,fill='#ffe1a1',width=1)

def make(t):
 if t<6.0:
  q=t
  c=bg(0,.27+q*.05,272,1.58)
  x=257+8*ease(q-.4); xp=376+4*math.sin(q*2)
  lamp(c,316,279,140)
  p=overlay(c);d=drew(p)
  for r in range(41,1,-1):d.ellipse((345-r,187-r,345+r,187+r),fill=(255,199,99,min(70,80-r)))
  c.alpha_composite(p.filter(ImageFilter.GaussianBlur(11)))
  shadow(c,x,273);shadow(c,xp,273);sprite(c,'idle',int(q*4)%4,x,275,111)
  sprite(c,'tuti',3 if 2.8<q<5.55 else 0,xp,275,117,True)
  air(c,t,0,18)
  sticker(c,'EL COMIENZO','El farol de Tuti')
  if .38<q<2.66:subtitle(c,'Tuti, ¿por qué encendemos los faroles?')
  if 2.75<q<5.82:subtitle(c,'Para que nadie se pierda de vuelta a casa. ¿Me ayudas?')
 elif t<11.1:
  q=t-6.0
  c=bg(0,.53+q*.06,269,1.53,(14,23,43,127))
  air(c,t,3,16)
  travel=115*ease((q-2.0)/3.08)
  nx=263+travel;gx=491+travel*.76;cx=412+travel
  dy=-12*ease(q-1.6)+math.sin(q*10)*1.5*(1 if 2.0<q<5.04 else 0)
  # El paso sigue la distancia de cada escolta: se detiene cuando la carga
  # se detiene. La articulación, escala y anclaje son los del juego actual.
  run=2.0<q<5.04
  ni=1+int(travel/65*12)%12 if run else 0
  ci=1+int(travel*.76/76*12)%12 if run else (13+min(11,int((q-.20)/.12)) if .20<=q<1.64 else 0)
  shadow(c,nx,274,102);shadow(c,gx,275,126);shadow(c,cx,278,114)
  hand0=guard(c,'nudor',ni,nx,275,162,True)
  hand1=guard(c,'calderon',ci,gx,277,176)
  d=drew(c)
  sag=10-7*ease(q-1.6)
  towline(d,hand0,(cx-51,260+dy),sag)
  towline(d,hand1,(cx+51,260+dy),sag)
  cage(c,cx,268+dy,109,144,3 if q>3.2 else 0)
  x=98+65*ease(q-2.9)
  shadow(c,x,274,53);sprite(c,'run' if 3.08<q<4.2 else 'idle',int(q*12)%6 if 3.08<q<4.2 else 0,x,274,95)
  sticker(c,'AL CAER LA NOCHE','Algo apaga los faroles')
  if .32<q<3.43:subtitle(c,'¡Llevad a Tuti al volcán! Voy a apagar los faroles.')
 elif t<14.9:
  q=t-11.1
  c=bg(0,.28+.16*q,286,1.67,(23,48,35,26))
  phase=ease(q/3.80);th=interp(phase,-.9,.94)
  x=320+204*math.sin(th);y=10+214*math.cos(th)
  if q<3.28:
   vines(c,x+18,y-107,307,-26)
   sprite(c,'vine',0,x,y,108,tilt=math.degrees(th)*.32)
  else:
   k=(q-3.28)/.52
   sprite(c,'jump',2,x+95*k,y+40*k,93,tilt=-8)
  air(c,t,0,24)
  sticker(c,'MUNDO 01','Bosque Esmeralda')
 elif t<18.7:
  q=t-14.9
  c=bg(8,.13+.20*q)
  x=interp(ease(q/3.8),49,575);y=160+34*math.sin((q+.14)*1.2)
  sprite(c,'ancla',0,513-19*q,283,150,tilt=3,shade=((30,107,117),.30))
  for j in range(3):
   sprite(c,'fish',0,(518-j*47-89*q)%740,y+45+j*15,23+j*3,True,tilt=5*math.sin(q*9+j),shade=((43,151,154),.31),anchor='center')
  rig(c,'swim',int(q*41.4)%36,x,y,.91)
  air(c,t,1,35)
  sticker(c,'MUNDO 02','Costa de Coral')
 elif t<22.15:
  q=t-18.7
  c=bg(3,.17+.18*q,281,1.47,(85,137,156,20))
  x=interp(q/3.45,62,588)
  a=clamp((q-.88)/1.62);j=math.sin(math.pi*a)
  y=280-j*93
  shadow(c,x,286,66)
  sprite(c,'jump' if .88<q<2.5 else 'crouch',2 if a>.64 and a<1 else (1 if .88<q<2.5 else 0),x,y,93,tilt=-7)
  p=overlay(c);d=drew(p)
  for i in range(5):
   xx=300+24*i; drop=ease((q-.29-i*.066)/1.57); yy=12+(232+i*4)*drop
   if q<2.8:d.polygon(((xx-9,yy-29),(xx+8,yy-30),(xx+3,yy+18),(xx-2,yy+13)),fill=(137,199,231,236),outline=(213,235,246,255))
  c.alpha_composite(p)
  air(c,t,2,64)
  sticker(c,'MUNDO 04','Cumbres de Hielo')
 elif t<25.65:
  q=t-22.15
  c=bg(6,.17+.19*q,290,1.53,(220,244,251,13))
  x=interp(q/3.5,92,544);y=180-22*math.sin(q*1.3)+5*math.sin(q*5)
  glider(c,x,y,q)
  air(c,t,4,34)
  sticker(c,'MUNDO 07','Islas del Cielo')
 elif t<29.55:
  q=t-25.65
  c=bg(7,.26+.10*q,275,1.56)
  ember(c,q)
  x=79+323*ease(q/3.4); acc=max(0,math.sin(clamp(q/2.75)*math.pi)); y=280-126*acc
  shadow(c,x,282,58)
  sprite(c,'jump' if q<2.75 else 'walk',1 if q<1.6 else (2 if q<2.75 else int(q*9)%6),x,y,106,tilt=-4*acc)
  air(c,t,3,66)
  sticker(c,'MUNDO 08','Volcán de Obsidiana')
 else:
  q=t-29.55
  c=bg(7,.63+q*.035,284,1.56,(34,24,34,58))
  lamp(c,116,280,98,True)
  shadow(c,246,279,72);sprite(c,'idle',int(q*4)%4,245,282,118,shade=((255,156,85),.12))
  shadow(c,423,280,140);cage(c,423,279,145,163,3 if q<2.75 else 0)
  air(c,t,3,33)
  if .32<q<2.16:subtitle(c,'¡Tuti! ¡Voy a sacarte de ahí!')
  if q>2.23:
   p=overlay(c);d=drew(p)
   aa=round(248*ease((q-2.23)/.33))
   d.rounded_rectangle((117,31,523,118),radius=11,fill=(17,25,33,aa),outline=(190,145,85,aa),width=1)
   d.text((W/2,59),COPY['title'],font=f(34,2),fill=(255,227,170,aa),anchor='mm',stroke_width=1,stroke_fill=(25,14,16,aa))
   d.text((W/2,92),COPY['subtitle'],font=f(20),fill=(255,242,219,aa),anchor='mm')
   c.alpha_composite(p)
 c.alpha_composite(VG)
 level=min(ease(t/.45),ease((TOTAL-t)/.55))
 if level<1:c=Image.blend(Image.new('RGBA',c.size,(8,13,20,255)),c,level)
 return c.convert('RGB')

SAMPLE=48000
def decode(file):
 args=['ffmpeg','-hide_banner','-loglevel','error','-i',str(A/'audio'/file),'-f','f32le','-ac','2','-ar',str(SAMPLE),'-']
 return np.frombuffer(sp.check_output(args),dtype='<f4').reshape(-1,2).copy()
def audio():
 total=round(TOTAL*SAMPLE); music=np.zeros((total,2),np.float32); voices=music.copy()
 def cue(mix,start,data,vol,seconds=None,fi=0.0,fo=0.0,offset=0):
  a=int(SAMPLE*start);b=int(SAMPLE*offset);n=min(len(mix)-a,len(data)-b,len(data) if seconds is None else int(SAMPLE*seconds))
  if n<1:return
  dat=data[b:b+n].copy()
  for sec,tail in [(fi,False),(fo,True)]:
   if sec>0:
    le=min(n,int(sec*SAMPLE)); ramp=np.linspace(0,1,le,dtype=np.float32)[:,None]
    if tail: dat[-le:] *= ramp[::-1]
    else:dat[:le]*=ramp
  mix[a:a+n]+=dat*vol
 cue(music,0,decode('music/bosque_esmeralda.ogg'),.25,7.2,.35,1.4,1.8)
 cue(music,5.9,decode('music/world_08.ogg'),.20,7.0,.38,1.0,1.2)
 cue(music,10.8,decode('music/world_01.ogg'),.35,8.0,1.2,.55,.6)
 cue(music,18.3,decode('music/world_07.ogg'),.36,8.3,.52,1.05,1.8)
 cue(music,25.61,decode('music/world_08.ogg'),.34,8.4,.60,1.58,2.1)
 clips=[(.40,'diego_inicio'),(2.73,'tuti_inicio'),(6.34,'calderon_orden'),(29.89,'diego_rescate')]
 for start,name in clips:
  dat=decode('story/'+name+'.ogg')
  scale=min(3.0,.28/max(.001,float(np.quantile(np.abs(dat),.96))))
  cue(voices,start,dat,scale,fi=.015,fo=.035)
  a=max(0,int((start-.15)*SAMPLE));b=min(total,int((start+len(dat)/SAMPLE+.19)*SAMPLE));n=round(.145*SAMPLE)
  duck=np.ones(b-a,np.float32)*.46
  duck[:n]=np.linspace(1,.46,n);duck[-n:]=np.linspace(.46,1,n)
  music[a:b]*=duck[:,None]
 # Short original transitions: low sham, bell, and pressure-drop sweep.
 rnd=np.random.default_rng(20261220)
 def synth(start,d,kind):
  tt=np.arange(round(SAMPLE*d),dtype=np.float32)/SAMPLE
  env=np.sin(np.pi*np.clip(tt/d,0,1))**2
  if kind=='steam':
   rr=rnd.normal(0,1,len(tt));data=(rr*.45+np.sin(2*np.pi*(93*tt-30*tt**2)))*env*.029
  elif kind=='hit':
   data=(np.sin(2*np.pi*(64*tt-23*tt**2))+.28*np.sin(TAU*131*tt))*np.exp(-tt*7)*env*.23
  else:
   data=(np.sin(TAU*650*tt)+.38*np.sin(TAU*982*tt)+.18*np.sin(TAU*1432*tt))*np.exp(-tt*6)*env*.105
  cue(music,start,np.column_stack((data,data*.94)),1)
 synth(.01,1.18,'bell');synth(5.78,.65,'hit');synth(9.54,.34,'hit')
 synth(14.78,.55,'steam');synth(20.1,.38,'hit');synth(22.09,.57,'steam')
 synth(25.58,.65,'hit');synth(29.48,.5,'bell')
 data=music+voices
 with wave.open(str(OUT/'intro_audio.wav'),'wb') as wav:
  wav.setnchannels(2);wav.setsampwidth(2);wav.setframerate(SAMPLE)
  wav.writeframes(np.int16(np.clip(data,-.98,.98)*32767).tobytes())

def samples():
 ts=[1.54,4.0,7.6,10.5,12.95,16.9,20.05,23.72,27.15,30.50,32.45,33.15]
 sheet=Image.new('RGB',(960,720),'#19202d')
 for i,t in enumerate(ts):
  c=make(t);c.thumbnail((320,180),RS)
  sheet.paste(c,((i%3)*320,(i//3)*180))
 sheet.save(OUT/'intro-contact.jpg',quality=93)
if __name__=='__main__':
 samples()
 if '--samples' in sys.argv: sys.exit(0)
 audio()
 src=OUT/'intro-master.mp4'
 proc=sp.Popen(['ffmpeg','-hide_banner','-loglevel','warning','-y','-f','rawvideo','-pix_fmt','rgb24','-s',f'{W}x{H}','-r',str(FPS),'-i','-','-an','-c:v','libx264','-preset','fast','-crf','14','-pix_fmt','yuv420p',str(src)],stdin=sp.PIPE)
 for i in range(round(TOTAL*FPS)):
  proc.stdin.write(make(i/FPS).tobytes())
 proc.stdin.close()
 if proc.wait():sys.exit(1)
 for path,args in (('intro-diego-tuti.mp4',['-c:v','libx264','-preset','slow','-crf','21','-c:a','aac','-b:a','112k','-movflags','+faststart']),('intro-diego-tuti.ogv',['-c:v','libtheora','-q:v','6.2','-c:a','libvorbis','-b:a','72k'])):
  sp.run(['ffmpeg','-hide_banner','-loglevel','warning','-y','-i',str(src),'-i',str(OUT/'intro_audio.wav'),'-map','0:v:0','-map','1:a:0','-pix_fmt','yuv420p','-t',str(TOTAL)]+args+[str(OUT/path)],check=True)
