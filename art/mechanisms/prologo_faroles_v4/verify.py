#!/usr/bin/env python3
"""Measure source alpha + silhouette; optionally quantify real Godot A/A/B captures."""
import json, sys, hashlib
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageOps
from scipy import ndimage as ndi

ROOT=Path(__file__).resolve().parents[3]
AUTHOR=Path(__file__).resolve().parent
TEX=ROOT/"game/assets/textures/story/faroles_v4"
OUT=ROOT/"docs/pruebas/prologo-faroles-v4/arte"
OUT.mkdir(exist_ok=True,parents=True)
manifest=json.loads((AUTHOR/"atlas.json").read_text())
results={}
check_count=0
def check(cond, key):
    global check_count
    if not cond: raise AssertionError(key)
    check_count+=1
I={k:Image.open(TEX/(k+'.webp')).convert('RGBA') for k in manifest["files"]}
masks={}
for key,f in manifest["files"].items():
    im=I[key]; alpha=np.asarray(im.getchannel('A')); m=alpha>=64; masks[key]=m
    check(tuple(f["canvas"])==im.size,key+": dimensiones")
    check(hashlib.sha256((TEX/(key+'.webp')).read_bytes()).hexdigest()==f["sha256"],key+": sha")
    check(alpha.min()==0 and alpha.max()>=250 and .35<(alpha==0).mean()<.9,key+": transparencia real")
    edge=int(max(alpha[0].max(),alpha[-1].max(),alpha[:,0].max(),alpha[:,-1].max()))
    check(edge<=5,key+": sin recorte perceptible")
    check(ndi.label(m)[1]==1,key+": una pieza continua, sin restos de vecinos")
    check((alpha>=245).sum()>400,key+": núcleo opaco")
    results[key]=dict(bytes=f["webp_bytes"],size=f["canvas"],bbox=f["bbox_alpha32"],
        transparent_pct=round(float((alpha==0).mean()*100),2),alpha_border_max=edge)
foot=masks["portilla_abierta"][170:] ; closed=masks["portilla_cerrada"][170:]
iou=float(np.logical_and(foot,closed).sum()/np.logical_or(foot,closed).sum())
check(iou>.985,"misma huella portilla"); check(masks["portilla_abierta"][:,165:].sum()>3*masks["portilla_cerrada"][:,165:].sum(),"hoja abre a derecha")
for key in ("portilla_abierta","portilla_cerrada","soporte_reflector","resguardo"):
    check(masks[key][243].sum()>=8, key+": apoyo un píxel antes de y244")
for key,p in (("cinta",(48,26)),("resguardo",(166,52)),("resguardo",(129,158)),("resguardo",(74,176)),("disco_reflector",(64,64)),("soporte_reflector",(128,111)),("pantalla",(48,112)),("pedal",(19,34))):
    check(I[key].getpixel(p)[3]>=230,key+": anclaje en materia a "+str(p))
a=np.asarray(I["cinta"].getchannel("A"))
L=np.asarray(I["cinta"].convert("L"))
tails=[[],[]]
for y in range(44,61):
    runs=ndi.find_objects(ndi.label(a[y]>128)[0])
    check(len(runs)==2,"dos colas separadas en y="+str(y))
    for j in (0,1): tails[j].extend(L[y,runs[j][0]].tolist())
luma=[round(float(np.median(v)),1) for v in tails]
check(luma[0]-luma[1]>=50,"marfil y siena conservan lectura en gris")
weight=sum(f["webp_bytes"] for f in manifest["files"].values())
check(weight<256*1024,"presupuesto total de producción")
report=dict(textures=results,total_bytes=weight,portilla_root_iou=round(iou,5),ribbon_lumas=luma,passed=check_count)
(OUT/"medidas.json").write_text(json.dumps(report,ensure_ascii=False,indent=2)+"\n")
print(check_count,"comprobaciones de arte; bytes:",weight,"IoU:",round(iou,4),"lum",luma)
if len(sys.argv)>1:
    d=Path(sys.argv[1]); view=[]
    for a in sorted(d.glob("*--A.png")):
        stem=a.name[:-7]
        A=np.asarray(Image.open(a).convert("RGB")).astype(np.int16)
        B=np.asarray(Image.open(d/(stem+"--B.png")).convert("RGB")).astype(np.int16)
        C=np.asarray(Image.open(d/(stem+"--control.png")).convert("RGB")).astype(np.int16)
        dif=np.abs(A-B).max(axis=2); drift=np.abs(A-C).max(axis=2)
        mask=dif>np.maximum(8,drift+4); ys,xs=np.where(mask); n=len(ys)
        bounds=[int(v) for v in (min(xs),min(ys),max(xs)+1,max(ys)+1)] if n else []
        view.append(dict(moment=stem,screen=[A.shape[1],A.shape[0]],pixels=n,rect=bounds,drift_gt8=int((drift>8).sum())))
    (OUT/"visibilidad-render.json").write_text(json.dumps(view,indent=2)+"\n")
    for row in view: print(row["moment"],row["pixels"],row["rect"])
    by_m={r["moment"]:r for r in view}
    gates={
      "accion-portilla-antes--portilla_cerrada":650,"accion-portilla-gesto--portilla_abierta":550,
      "farol-1-consecuencia--portilla_abierta":650,"farol-1-consecuencia--llama":18,
      "pedal-antes--disco_reflector":350,"pedal-antes--pedal":90,
      "pedal-antes--soporte_reflector":650,"pedal-asistido--disco_reflector":325,
      "pedal-asistido--pedal":90,"pedal-asistido--soporte_reflector":500,"farol-2-gesto--disco_reflector":325,
      "viento-antes--pantalla":200,"viento-antes--resguardo":750,
      "viento-cinta--resguardo":750,"viento-cinta--pantalla":200,
      "viento-cinta--cinta":45,"viento-cinta--llama":18,"farol-3-consecuencia--cinta":45,
      "04a-cinta-en-la-mano--cinta":45,"04b-cinta-en-el-aire--cinta":45,
      "04c-cinta-encuentra-rama--cinta":45,"04-la-pista-de-tuti--cinta":45,
      "05b-cinta-reducida--cinta":45,"02b-mojon-despues--cinta":150,
    }
    for k,n in gates.items():
        check(k in by_m, k+": toma real presente")
        check(by_m[k]["pixels"]>=n,k+": pieza visible, no solo Sprite.visible")
        check(by_m[k]["drift_gt8"]==0,k+": control A/A estable")
    print("Visibilidad:",len(gates),"estados × 3 verificaciones =",len(gates)*3)
