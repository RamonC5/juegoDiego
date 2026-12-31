#!/usr/bin/env python3
"""Contact proofs: compose the real exported pieces or crop real GL captures. No game art is drawn here."""
from pathlib import Path
import sys,json
from PIL import Image,ImageDraw,ImageFont,ImageOps

HERE=Path(__file__).resolve().parent
PROJECT=HERE.parents[2]
T=PROJECT/'game/assets/textures/story/faroles_v4'
OUT=PROJECT/'docs/pruebas/prologo-faroles-v4/arte'
AT=json.loads((HERE/'atlas.json').read_text())['files']
font=lambda sz:ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',sz)
bold=lambda sz:ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',sz)
paper='#eee9dd'; dark='#172a2c'; panel='#203638'; ivory='#f6ead2'; secondary='#97b9ad'; muted='#4b645e'
def title(target,heading,sub):
 d=ImageDraw.Draw(target)
 d.text((25,14),heading,font=bold(25),fill=dark)
 d.text((26,48),sub,font=font(13),fill=muted)
def sprite(canvas,key,at,k,pin=None,grey=False):
 tex=Image.open(T/(key+'.webp')).convert('RGBA')
 pin=pin or AT[key]['anchor']
 if grey:
  a=tex.getchannel('A'); tex=ImageOps.grayscale(tex).convert('RGBA');tex.putalpha(a)
 tex=tex.convert('RGBa').resize((max(1,round(tex.width*k)),max(1,round(tex.height*k))),Image.Resampling.LANCZOS).convert('RGBA')
 xy=(round(at[0]-pin[0]*k),round(at[1]-pin[1]*k));canvas.alpha_composite(tex,xy)
def card(sheet,index,head,sub):
 x=19+index%3*305; y=83+index//3*237
 c=Image.new('RGBA',(291,224),panel); d=ImageDraw.Draw(c)
 d.text((13,11),head,font=bold(15),fill=ivory)
 d.text((13,33),sub,font=font(10),fill=secondary)
 return x,y,c
s=Image.new('RGBA',(940,575),paper)
title(s,'Taller de luces de Tuti','Recursos definitivos de Bosque: madera, latón, cerámica y tejido. Montaje de autoría (no es una captura del juego).')
x,y,c=card(s,0,'01  /  Portilla','MISMA RAÍZ · DOS ESTADOS'); sprite(c,'portilla_cerrada',(68,210),.77); sprite(c,'portilla_abierta',(202,210),.77); sprite(c,'llama',(205,119),.45);s.alpha_composite(c,(x,y))
x,y,c=card(s,1,'02  /  Reflector','SOPORTE · PLATO ARTICULADO · PEDAL'); sprite(c,'soporte_reflector',(110,210),.78,(128,244)); sprite(c,'disco_reflector',(110,210-133*.78),.78);sprite(c,'pedal',(183,195),.92);s.alpha_composite(c,(x,y))
x,y,c=card(s,2,'03  /  Resguardo','ASA, TORNILLO Y MECHA VISIBLES'); sprite(c,'resguardo',(118,214),.67);sprite(c,'pantalla',(118-54*.67,214-68*.67),.63);sprite(c,'llama',(119,214-86*.67),.43);sprite(c,'cinta',(118+38*.67,214-192*.67),.50);s.alpha_composite(c,(x,y))
x,y,c=card(s,3,'04  /  La señal de Tuti','EL MISMO NUDO EN COLOR Y EN GRIS');sprite(c,'cinta',(80,80),1.25);sprite(c,'cinta',(210,80),1.25,grey=True);s.alpha_composite(c,(x,y))
x,y,c=card(s,4,'05  /  Piezas de giro','ILUSTRACIONES INDEPENDIENTES');sprite(c,'disco_reflector',(74,132),.87);sprite(c,'pantalla',(195,157),.9);sprite(c,'pedal',(136,190),.85);s.alpha_composite(c,(x,y))
x,y,c=card(s,5,'06  /  Lectura sin color','PUERTA Y VIENTO SE LEEN POR LA FORMA');sprite(c,'portilla_cerrada',(51,199),.51,grey=True);sprite(c,'portilla_abierta',(134,199),.51,grey=True);sprite(c,'resguardo',(235,198),.52,grey=True);sprite(c,'cinta',(235+38*.52,198-192*.52),.38,grey=True);s.alpha_composite(c,(x,y))
s.convert('RGB').save(OUT/'piezas-y-gris.webp',quality=87,method=6)
if len(sys.argv)>1:
 d=Path(sys.argv[1]); data={x['moment']:x for x in json.loads((OUT/'visibilidad-render.json').read_text())}
 def sheet(file,heading,sub,rows):
  out=Image.new('RGB',(960,85+len(rows)*177),paper); title(out,heading,sub)
  draw=ImageDraw.Draw(out)
  for r,row in enumerate(rows):
   for j,(key,label) in enumerate(row):
    x=20+j*313; y=79+r*177
    info=data[key]; box=info['rect']; im=Image.open(d/(key+'--A.png')).convert('RGB')
    if not box:continue
    center=((box[0]+box[2])//2,(box[1]+box[3])//2)
    # A true 145x61-px viewport crop at 2x if compact, 290x122 at 1x if native HD.
    halfx=73 if im.width<900 else 146; halfy=31 if im.width<900 else 62
    # Stage objects have more vertical range than ribbon; retain all their bounds.
    halfy=max(halfy,(box[3]-box[1])//2+7)
    halfx=max(halfx,round(halfy*146/62))
    cx=max(halfx,min(im.width-halfx,center[0]));cy=max(halfy,min(im.height-halfy,center[1]))
    proof=im.crop((cx-halfx,cy-halfy,cx+halfx,cy+halfy)).resize((292,124),Image.Resampling.NEAREST)
    out.paste(proof,(x,y));draw.text((x,y+129),label,font=bold(13),fill=dark)
    draw.text((x,y+147),'%d píxeles · %d × %d'%(info['pixels'],im.width,im.height),font=font(11),fill=muted)
  out.save(OUT/file,quality=88,method=6)
 sheet('escena-estaciones.webp','Tres estaciones en marcha','Recortes del render GL: imagen normal del juego; la cifra cuenta solo píxeles de la pieza que cambian en el control A/B.',[
  [('accion-portilla-antes--portilla_cerrada','La portilla sigue cerrada'),('pedal-antes--disco_reflector','Reflector antes de pisar'),('viento-antes--resguardo','Antes de cubrir la mecha')],
  [('farol-1-consecuencia--portilla_abierta','Puerta abatida en la raíz'),('pedal-asistido--disco_reflector','Disco orientado al otro apoyo'),('viento-cinta--cinta','Tuti anuda la tela al asa')]])
 sheet('escena-senal.webp','La pista se queda en el Bosque','Recortes del juego, sin pintar ni superponer la pista. Los acercamientos enseñan la escala real indicada debajo.',[
  [('04a-cinta-en-la-mano--cinta','En la mano de Tuti'),('04b-cinta-en-el-aire--cinta','Al caer hacia la rama'),('04-la-pista-de-tuti--cinta','El nudo permanece sujeto')],
  [('viento-cinta--cinta','La señal en el último farol'),('05b-cinta-reducida--cinta','Movimiento reducido'),('02b-mojon-despues--cinta','Primer mojón de Bosque 1-1')]])
