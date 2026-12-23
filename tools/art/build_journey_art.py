#!/usr/bin/env python3
"""Build a compact UI atlas from approved 0.45 raster components.
No recolored generic plaque: each uses its own portal silhouette/leaf,
terrain trim and biome miniature. All art is from this repository.
"""
from pathlib import Path
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
ART = ROOT / "game/assets/textures/remaster"
DST = ART / "journey"
DST.mkdir(parents=True, exist_ok=True)
PORTALS = Image.open(ART / "portals.webp").convert("RGBA")
TERRAIN = Image.open(ART / "terrain.webp").convert("RGBA")
MENU = Image.open(ART / "menu.webp").convert("RGBA")
DIEGO = Image.open(ROOT / "game/assets/textures/characters/diego/idle_v001.png").convert("RGBA")
# Source coordinates checked against actual portal atlas; inner opening
# geometry is reused from the approved gate reference, not a generic arch.
HOLES = [(0.500,0.250,0.379,0.142,0.975),(0.500,0.258,0.392,0.179,0.971),
         (0.493,0.247,0.356,0.137,0.966),(0.496,0.249,0.343,0.135,0.966),
         (0.504,0.242,0.379,0.161,0.969),(0.501,0.257,0.364,0.141,0.967),
         (0.496,0.260,0.381,0.148,0.966),(0.500,0.237,0.393,0.155,0.975)]
def fit(img, w, h):
    img = img.copy()
    img.thumbnail((w,h), Image.Resampling.LANCZOS)
    return img
def trimmed(img):
    return img.crop(img.getbbox())
def place(dst, src, x, y):
    dst.alpha_composite(src,(int(x),int(y)))
def center(dst, src,x,y): place(dst,src,x-src.width/2,y-src.height/2)

def build(world):
    i=world-1
    portal=PORTALS.crop(((i%4)*248,(i//4)*356,(i%4+1)*248,(i//4+1)*356))
    strip=TERRAIN.crop(((i%2)*512,(i//2)*128,(i%2+1)*512,(i//2+1)*128))
    # Material panel derived from the genuine door leaf: preserve local
    # grain, use a dark inlay to contrast real rendered phase numerals.
    leaf=portal.crop((75,160,173,290))
    field=Image.new("RGBA",(240,148))
    panel=Image.new("RGBA",(190,86))
    tile=leaf.resize((68,90),Image.Resampling.LANCZOS)
    tile=ImageEnhance.Brightness(tile).enhance(.50)
    for x in range(0,190,68): panel.alpha_composite(tile,(x,0))
    mask=Image.new("L", panel.size); ImageDraw.Draw(mask).rounded_rectangle((0,0,189,85),radius=15,fill=255)
    panel.putalpha(mask)
    center(field,panel,120,83)
    # A full raster crown, with original distinct silhouette and textures.
    crown=portal.crop((0,0,248,118)); crown=fit(crown,220,106)
    center(field,crown,120,42)
    # True terrain rim: preserve aspect and volume, trim rather than stretch.
    ledge=fit(trimmed(strip),238,57)
    center(field,ledge,120,121)
    # Two cropped frame jambs flank the numeral; no distortion.
    for side in [0,1]:
        crop=portal.crop((5 if side==0 else 183,110,65 if side==0 else 243,283))
        crop=fit(trimmed(crop),48,96)
        center(field,crop,29 if side==0 else 211,81)
    # Soft shadow from existing dark leaf, no flat geometric artwork.
    field.save(DST / f"plate_{world:02d}.webp",quality=92,method=6)
    # Thin terrain track: native strip scaled uniformly; tile on HUD.
    raw=trimmed(strip); small=fit(raw,85,14)
    track=Image.new("RGBA",(85,14));center(track,small,42.5,7)
    track.save(DST / f"track_{world:02d}.webp",quality=92,method=6)
    # Gate variants use the original aperture from approved portal
    # material. Alpha cut shows an unblocked opening, not a filled icon.
    gate_closed=Image.new("RGBA",(64,80));center(gate_closed,fit(trimmed(portal),59,78),32,40)
    cx,rx,cy,ry,bottom=HOLES[i]
    cut=Image.new("L",portal.size);d=ImageDraw.Draw(cut)
    x0=int((cx-rx)*248);x1=int((cx+rx)*248);y0=int((cy-ry)*356);y1=int((cy+ry)*356)
    d.ellipse((x0,y0,x1,y1),fill=255);d.rectangle((x0,int(cy*356),x1,int(bottom*356)),fill=255)
    gate_open=portal.copy(); a=gate_open.getchannel("A"); a.paste(0,mask=cut);gate_open.putalpha(a)
    out=Image.new("RGBA",(64,80));center(out,fit(trimmed(gate_open),59,78),32,40)
    ribbon=Image.new("RGBA",(128,80));place(ribbon,gate_closed,0,0);place(ribbon,out,64,0)
    ribbon.save(DST / f"gate_{world:02d}.webp",quality=93,method=6)
    # Three authentic environmental silhouettes, distinct per adventure.
    env=Image.open(ART / f"world{world}.webp").convert("RGBA")
    entries=Image.new("RGBA",(3*80,64))
    for phase in range(3):
        original=env.crop((phase*384,0,(phase+1)*384,384))
        center(entries,fit(trimmed(original),78,60),phase*80+40,32)
    entries.save(DST / f"entry_{world:02d}.webp",quality=92,method=6)

for world in range(1,9): build(world)
# The player marker uses an actual portrait of Diego (first pose).
head=DIEGO.crop((185,12,465,255));head=trimmed(head)
portrait=Image.new("RGBA",(76,76))
# Enamel medallion directly from approved ornament sheet, behind portrait.
orn=Image.open(ART / "ornaments.webp").convert("RGBA").crop((320,0,480,160))
center(portrait,fit(trimmed(orn),74,74),38,38)
center(portrait,fit(head,59,59),38,36)
portrait.save(DST / "diego_route.webp",quality=94,method=6)
check=MENU.crop((320,0,480,160))
fit(trimmed(check),56,56).save(DST / "completed_route.webp",quality=94,method=6)
