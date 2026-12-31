#!/usr/bin/env python3
"""Repack the original transparent sheets, with deterministic pivots and uniform scale."""
import json, math, hashlib
from pathlib import Path
from PIL import Image, features, __version__
HERE = Path(__file__).resolve().parent
PROJECT = HERE.parents[2]
OUT = PROJECT / "game/assets/textures/story/faroles_v4"
# Each piece: artboard rectangle in original sheet, anchor there, target canvas + anchor,
# uniform scale, and rotation (counterclockwise; only the hanging strip is restaged).
PIECES = {
 "cinta": ("cinta", (0,0,1000,887),(646,163),(96,128),(48,26),.116,17.0),
 "llama": ("cinta",(1100,0,1774,887),(1426,680),(44,64),(22,61),.106,0),
 "portilla_cerrada": ("portilla",(0,0,887,887),(452,854),(256,256),(128,244),.234,0),
 "portilla_abierta": ("portilla",(887,0,1774,887),(1339,854),(256,256),(128,244),.234,0),
 "soporte_reflector": ("reflector",(0,0,650,724),(379,158),(256,256),(128,111),.246,0),
 "disco_reflector": ("reflector",(660,0,1350,724),(1066,394),(128,128),(64,64),.168,0),
 "pedal": ("reflector",(1350,0,2172,724),(1452,508),(128,48),(19,34),.123,0),
 "resguardo": ("resguardo",(0,0,900,1024),(420,1006),(256,256),(128,244),.231,0),
 "pantalla": ("resguardo",(930,0,1536,1024),(1213,812),(96,128),(48,112),.175,0),
}
LANDMARKS = {
 "cinta": {"nudo":(646,163),"punta_marfil":(73,798),"punta_siena":(878,624)},
 "llama":{"base":(1426,680)},
 "portilla_cerrada": {"suelo":(452,854),"bisagra_alta":(561,275),"mecha_tras_portilla":(460,349)},
 "portilla_abierta": {"suelo":(1339,854),"bisagra_alta":(1448,275),"mecha":(1350,349)},
 "soporte_reflector":{"eje":(379,158),"suelo":(379,695)},
 "disco_reflector":{"eje":(1066,394)},
 "pedal":{"bisagra":(1452,508),"pisada":(2065,478)},
 "resguardo":{"suelo":(420,1006),"mecha":(424,634),"nudo_en_asa":(585,175)},
 "pantalla":{"remache":(1213,812)}
}
def digest(path): return hashlib.sha256(path.read_bytes()).hexdigest()
def render(name, args):
    sheet, rect, a, sz, p, k, angle = args
    src = Image.open(HERE/"masters"/(sheet+".png")).convert("RGBA").crop(rect)
    ax,ay = a[0]-rect[0], a[1]-rect[1]; px,py=p
    t = math.radians(angle); c,s=math.cos(t),math.sin(t)
    ss=4
    M=(c/(ss*k),-s/(ss*k),ax-(c*px-s*py)/k,
       s/(ss*k),c/(ss*k),ay-(s*px+c*py)/k)
    premul = src.convert("RGBa").transform((sz[0]*ss,sz[1]*ss),Image.Transform.AFFINE,
            M,Image.Resampling.BICUBIC).resize(sz,Image.Resampling.LANCZOS)
    tex=premul.convert("RGBA")
    OUT.mkdir(exist_ok=True,parents=True); out=OUT/(name+".webp")
    tex.save(out,format="WEBP",lossless=True,method=6,exact=True)
    mask=tex.getchannel("A"); bbox=mask.point(lambda x:255 if x>=32 else 0).getbbox()
    def point(q):
        dx,dy=q[0]-a[0],q[1]-a[1]
        return [round(px+k*(dx*c+dy*s),1),round(py+k*(-dx*s+dy*c),1)]
    return dict(master=sheet+".png",source_rect=rect,source_anchor=a,canvas=sz,anchor=p,scale=k,
        rotation_ccw=angle,bbox_alpha32=bbox,alpha_at_anchor=mask.getpixel(p),
        transparent_pixels=mask.histogram()[0],landmarks={key:point(q) for key,q in LANDMARKS[name].items()},
        webp_bytes=out.stat().st_size,sha256=digest(out))
if __name__=="__main__":
    files={name:render(name,args) for name,args in PIECES.items()}
    manifest={"pillow":__version__,"libwebp":features.version("webp"),"master_sha256":{s.stem:digest(s) for s in sorted((HERE/"masters").glob("*.png"))},"files":files}
    (HERE/"atlas.json").write_text(json.dumps(manifest,ensure_ascii=False,indent=2)+"\n")
    for n,f in files.items(): print(n,f["bbox_alpha32"],f["landmarks"],f["alpha_at_anchor"],f["webp_bytes"])
