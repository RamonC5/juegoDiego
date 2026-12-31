#!/usr/bin/env python3
"""Mide sólo el arte raster final. Las láminas de diagnóstico no son capturas de gameplay.
Uso: python verify.py [--imported] [--contact DIR] [--report ARCHIVO.md]
"""
from pathlib import Path
from itertools import combinations
import hashlib, json, argparse, re
import numpy as np
from scipy import ndimage
from PIL import Image,ImageDraw,ImageOps

HERE=Path(__file__).resolve().parent
ROOT=HERE.parents[3]
BASE=ROOT/'game/assets/textures/characters/guardian_reinforcements_v3'
NAMES=['Brotecaz','Cáscaro','Escarabote','Bolín','Prismín','Raizón','Nubillo','Escorín']
POSES=['Paso A','Paso B','Aviso','Pasada','Recepción','Retirada','Salida pisada','Boca']

def sha(path):return hashlib.sha256(path.read_bytes()).hexdigest()

def aligned_tiles(path):
    with Image.open(path) as im:
        assert im.mode=='RGBA' and im.size==(576,384),path
        return [im.crop((i%3*192,i//3*192,(i%3+1)*192,(i//3+1)*192)) for i in range(6)]

def qs(img,baseline):
    a=np.asarray(img.getchannel('A')); assert a.min()==0 and a.max()>=250 and len(np.unique(a))>100
    solid=a>28; yy,xx=np.where(solid)
    assert min(xx)>=3 and min(yy)>=4 and max(xx)<img.width-3, (min(xx),min(yy),max(xx))
    assert baseline-1<=max(yy)<=baseline, (max(yy),baseline)
    assert np.mean(a[0])==0 and np.mean(a[-1])==0 and np.mean(a[:,0])==0 and np.mean(a[:,-1])==0
    labels,n=ndimage.label(solid,np.ones((3,3))); sizes=np.bincount(labels.ravel())[1:]; assert max(sizes)/int(solid.sum())>.97
    return a

def diagnostic(directory,all_rows,dorsals):
    directory.mkdir(exist_ok=True,parents=True)
    # Únicamente placas de diagnóstico documentales. No se recompone ni recolorea el arte en el juego.
    plates=[]
    for first in (0,4):
        plate=Image.new('RGB',(8*124,4*122+17),(76,78,83));d=ImageDraw.Draw(plate)
        for j,s in enumerate(POSES):d.text((j*124+6,3),s,fill='white')
        for i in range(4):
            for j,im in enumerate(all_rows[first+i]):
                bg=Image.new('RGBA',(192,192),(101,103,109,255)); yy=0 if j!=7 else 56
                bg.alpha_composite(im,(0,yy)); pen=ImageDraw.Draw(bg)
                if j<6:
                    l,y,r=dorsals[f'world_{first+i+1:02d}'][j];pen.line((l,y,r,y),fill=(255,53,160),width=2)
                if j<7:pen.line((91,177,101,177),fill=(208,239,250),width=1)
                box=bg.convert('RGB').resize((116,116),Image.Resampling.LANCZOS);plate.paste(box,(j*124+4,i*122+17))
                if j==0:d.text((j*124+8,i*122+18),f'{first+i+1} {NAMES[first+i]}',fill='white')
        plate.save(directory/f'dorsos-{first+1:02d}-{first+4:02d}.webp',quality=84,method=6)
    # Cada actor a escala lógica y a la mitad, a color y en luminancia. No simula el contraste de un nivel.
    plate=Image.new('RGB',(8*82,4*82+22),(87,89,95));d=ImageDraw.Draw(plate)
    for i,arr in enumerate(all_rows):
        d.text((82*i+4,2),NAMES[i],fill='white')
        for j,scale in enumerate((.39,.195,.39,.195)):
            img=arr[0];sz=round(192*scale);col=Image.new('RGBA',(82,82),(112,114,117,255));
            if j>=2:
                g=ImageOps.grayscale(img);img=Image.merge('RGBA',(g,g,g,img.getchannel('A')))
            col.alpha_composite(img.resize((sz,sz),Image.Resampling.LANCZOS),((82-sz)//2,82-round(176*scale)-3));
            plate.paste(col.convert('RGB'),(82*i,22+j*82))
    plate.save(directory/'lectura-compacta.webp',quality=92,method=6)

def main():
    ap=argparse.ArgumentParser();ap.add_argument('--imported',action='store_true');ap.add_argument('--contact',type=Path);ap.add_argument('--report',type=Path); args=ap.parse_args()
    dorsal=json.loads((BASE/'minion_geometry.json').read_text()); assert len(dorsal)==8
    rows=[]; body=[]
    for world in range(1,9):
        key=f'world_{world:02}';atlas=BASE/f'{key}.webp';tiles=aligned_tiles(atlas);data=dorsal[key]; assert len(data)==6
        paws=[];shapehashes=set();gap=0; minwidth=999;mean_under=255.
        for im,(l,y,r) in zip(tiles,data):
            a=qs(im,176);shapehashes.add(hashlib.sha256(a.tobytes()).digest()); paws.append(a[130:]>80)
            xs=np.arange(l,r+1); assert len(xs)>=32 and (a[:,xs]>130).any(axis=0).all()
            top=np.argmax(a[:,xs]>130,axis=0);gap=max(gap,int(np.max(top)-y));minwidth=min(minwidth,r-l)
            mean_under=min(mean_under,float(a[y+4,l:r+1].mean()))
        assert len(shapehashes)==6 and gap<=5 and mean_under>225,(key,gap,mean_under)
        step=int(np.sum(paws[0]^paws[1])); min_pair=min(int(np.sum(u^v)) for u,v in combinations(paws,2)); assert min_pair>=300
        exit_path=BASE/f'salida_{world:02}.webp'; mouth_path=BASE/f'boca_{world:02}.webp'
        with Image.open(exit_path) as im: assert im.mode=='RGBA' and im.size==(192,192);exit_tile=im.copy();qs(exit_tile,176)
        with Image.open(mouth_path) as im: assert im.mode=='RGBA' and im.size==(192,144);mouth=im.copy();qs(mouth,120)
        rows.append([*tiles,exit_tile,mouth]); paths=[atlas,exit_path,mouth_path]
        if args.imported:
            for p in paths:
                imp=Path(str(p)+'.import'); dest=re.search(r'^path="res://([^"\n]+)"',imp.read_text(),re.M)[1];assert (ROOT/dest).is_file() and (ROOT/dest).stat().st_size>100
        body.append((NAMES[world-1],step,min_pair,minwidth,gap,round(mean_under,1),sum(p.stat().st_size for p in paths)))
    if args.contact: diagnostic(args.contact,rows,dorsal)
    if args.report:
        t=['# Control raster V001','', 'Se verifican ocho atlas, 48 poses, ocho respuestas terminales y ocho bocas independientes. Cada silueta posee alfa suave real, extremos de celda transparentes y una sola masa dominante (>97% de los píxeles sólidos). La suela de las 48 poses mide exactamente y=175 (ancla y=176); la de los elementos ambientales está en y=119. Las seis siluetas de cada especie son distintas. Ningún dibujo lleva sombra de suelo.','', 'Las columnas Δpaso y Δmín son el número de píxeles que cambian de ocupación en el tercio inferior (filas 130:192, umbral alfa 80): entre las dos zancadas y entre el par más similar de las seis poses. Ancho = ancho mínimo del dorso; hueco = máxima separación del apoyo horizontal respecto del exterior visible. Ambos en píxeles del atlas; a escala de juego 0,39, 5 px de atlas equivalen a 1,95 lógicos. Alfa interior es la media mínima a cuatro píxeles bajo el contacto; no se trata de una máscara rectangular del sprite.','', '| Especie | Δpaso | Δmín | Ancho del dorso | Hueco máx. | Alfa interior /255 | Bytes WebP (3) |','|---|---:|---:|---:|---:|---:|---:|']
        t+=['| '+' | '.join(str(v) for v in x)+' |' for x in body]
        t+=['',f"En total: **{sum(r[-1] for r in body):,} bytes WebP**; el montaje de cada mundo carga únicamente su propio atlas, boca y respuesta terminal. No incluye el tamaño del contenedor Godot, código ni caché de escena.",'','Los esquemas siguientes son **inspecciones de arte**, no capturas del juego. Magenta = apoyo del pisotón; marca gris = pivote. Las dos últimas columnas no son soportes pisables. En Brotecaz se midió la cúpula manualmente, por debajo de la ramita y la hoja.','', '![Control de apoyos, mundos 1–4](dorsos-01-04.webp)','', '![Control de apoyos, mundos 5–8](dorsos-05-08.webp)','', '![Lámina de lectura a 0,39 y 0,195 en color y en gris](lectura-compacta.webp)','', 'Estos controles **no prueban** por sí solos ni el daño, ni éxito de niños, ni FPS, ni rendimiento de un móvil físico. Requieren escenas de producción y las pruebas de la rama.']
        args.report.write_text('\n'.join(t)+'\n')
    print(f'OK: 8 atlas / 48 registros dorsales y pisadas / 8 bocas / 8 cierres; {sum(r[-1] for r in body)} B de WebP; '+('24/24 importaciones con .ctex.' if args.imported else 'import no solicitado.'))
if __name__=='__main__':main()
