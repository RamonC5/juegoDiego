#!/usr/bin/env python3
"""Empaqueta dibujos con alfa. No proyecta, sintetiza ni estira miembros.

Ejecutar desde cualquier directorio: python pack.py RUTA_MAESTROS [01..08, bocas o salidas] [--out DIRECTORIO]
Los maestros PNG originales se llaman master-01.png ... master-08.png , mouths.png y rest.png.
Requiere Pillow, numpy, scipy e ImageMagick 7. No interviene en la compilación.
"""
from pathlib import Path
import argparse, itertools, json, os, subprocess, tempfile
from PIL import Image
import numpy as np
from scipy import ndimage

HERE=Path(__file__).resolve().parent
ROOT=HERE.parents[3]
OUT=ROOT/'game/assets/textures/characters/guardian_reinforcements_v3'
CELL=192

def run(*args):
    subprocess.run([str(x) for x in args],check=True)

def find_islands(im,rows,cols):
    assert im.mode=='RGBA', 'El maestro no tiene un canal alfa real'
    a=np.asarray(im.getchannel('A'))
    assert (a==0).mean()>.2 and (a>220).mean()>.1, 'No hay transparencia o masa suficiente'
    labels,n=ndimage.label(a>28,np.ones((3,3),bool))
    counts=np.bincount(labels.ravel()); counts[0]=0
    ids=np.argsort(counts)[-rows*cols:]
    assert min(counts[i] for i in ids)>im.width*im.height*.008, 'No se separaron las poses/objetos'
    assert sum(counts[i] for i in ids)/float(np.sum(a>28))>.97, 'Hay masa importante fuera de los objetos'
    slices=ndimage.find_objects(labels)
    cells=[]
    for i in ids:
        ys,xs=slices[i-1]; mask=labels[ys,xs]==i
        # Las zonas suaves quedan dentro de tres píxeles transparentes más allá del recorte medido.
        pts_y,pts_x=np.where(mask); cx=xs.start+float(np.mean(pts_x)); cy=ys.start+float(np.mean(pts_y))
        box=(max(0,xs.start-3),max(0,ys.start-3),min(im.width,xs.stop+3),min(im.height,ys.stop+3))
        cells.append((cy,cx,box,(xs.start,xs.stop,ys.start,ys.stop)))
    cells.sort(key=lambda c:c[0]); ordered=[]
    for r in range(rows): ordered.extend(sorted(cells[r*cols:(r+1)*cols],key=lambda c:c[1]))
    return ordered

def encode_sheet(p,src,t,outdir):
    mode_mouth=(p=='bocas'); mode_rest=(p=='salidas'); prop=mode_mouth or mode_rest
    columns=4 if prop else 3
    with Image.open(src) as im: cells=find_islands(im,2,columns)
    def per_scale(c):
        cy,cx,box,core=c
        # Registro en la proyección del tronco, y=suela de la pata portante. No centrar cada pose por su caja:
        # una hoja, un pico o una pata extendida no deben hacer saltar a todo el cuerpo.
        if mode_mouth: return min(178/(box[2]-box[0]),109/(core[3]-box[1]))
        return min(87/(cx-box[0]),87/(box[2]-cx),154/(core[3]-box[1]))
    common=min(map(per_scale,cells))
    layers=[]
    manifest={}
    for index,c in enumerate(cells):
        cy,cx,box,core=c; x0,y0,x1,y1=box; w=x1-x0;h=y1-y0
        s=per_scale(c) if mode_mouth else common
        if mode_rest:
            # Comparados en la misma celda con el paso A: se conserva la escala de la concha,
            # pluma, disco o placa. Una cápsula plegada no adquiere el tamaño de toda la zancada.
            tw=[102,120,164,130,131,112,110,122][index]; th=[99,108,76,108,113,90,94,83][index]
            s=min(tw/(core[1]-core[0]), th/(core[3]-core[2]))
        wi,he=max(1,round(w*s)),max(1,round(h*s)); scx=wi/w; scy=he/h
        pivot=(96,120) if mode_mouth else (96,176)
        reg=(.5*(box[0]+box[2]) if prop else cx,core[3]); px=pivot[0]-round((reg[0]-x0)*scx); py=pivot[1]-round((reg[1]-y0)*scy)
        pw=str(t/f'{p}-{index}-crop.png'); tile=t/f'{p}-{index}.png'
        run('magick',src,'-crop',f'{w}x{h}+{x0}+{y0}','+repage','-strip','-filter','Lanczos','-resize',f'{wi}x{he}!',pw)
        sh=144 if mode_mouth else 192
        run('magick','-size',f'192x{sh}','xc:none',pw,'-geometry',f'+{px}+{py}','-compose','Over','-composite','-strip','PNG32:'+str(tile))
        layers.append(tile)
        manifest[str(index)]={'crop':list(box),'output_xy':[px,py],'scaled':[wi,he],'pivot':list(pivot)}
        if prop:
            prefix="boca" if mode_mouth else "salida"
            run('magick',tile,'-define','webp:method=6','-define','webp:alpha-quality=100','-quality','92','-strip',outdir/f'{prefix}_{index+1:02d}.webp')
    if not prop:
        run('magick','montage',*layers,'-background','none','-tile','3x2','-geometry','192x192+0+0','-strip','PNG32:'+str(t/f'{p}-sheet.png'))
        run('magick',t/f'{p}-sheet.png','-define','webp:method=6','-define','webp:alpha-quality=100','-quality','92','-strip',outdir/f'world_{p}.webp')
    return manifest

def main():
    ap=argparse.ArgumentParser(); ap.add_argument('source',type=Path); ap.add_argument('sheets',nargs='*')
    ap.add_argument('--out',type=Path,default=OUT); args=ap.parse_args(); args.out.mkdir(parents=True,exist_ok=True)
    with tempfile.TemporaryDirectory() as t:
        for p in (args.sheets or [*(f'{i:02}' for i in range(1,9)),'bocas','salidas']):
            root='mouths' if p=='bocas' else ('rest' if p=='salidas' else f'master-{p}')
            src=next((args.source/(root+ext) for ext in ('.png','.webp') if (args.source/(root+ext)).is_file()),None)
            if src is None: raise FileNotFoundError(root)
            m=encode_sheet(p,src,Path(t),args.out); print(p,json.dumps(m,ensure_ascii=False))
if __name__=='__main__': main()
