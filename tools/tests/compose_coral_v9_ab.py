"""Make labelled contact sheets from actual Compatibility WebPs; no redrawing.

Inputs are 12 base + 12 candidate files emitted by capture_coral_v9_ab.gd.
The screenshots remain at native pixel dimensions. Only captions outside
the viewport and WebP recompression are added.
"""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
import sys

def compose(base_dir,candidate_dir,output_dir):
    base_dir,candidate_dir,output_dir=map(Path,(base_dir,candidate_dir,output_dir))
    output_dir.mkdir(parents=True,exist_ok=True)
    for w,h in [(1280,720),(640,360)]:
        caption=40 if w==1280 else 28
        font=ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",25 if w==1280 else 17)
        for phase in [1,2,3]:
            sheet=Image.new("RGB",(2*w,2*(h+caption)),(22,33,48))
            draw=ImageDraw.Draw(sheet)
            for row,medium in enumerate(["superficie","buceo"]):
                for col,(folder,label) in enumerate([(base_dir,"#439 · antes"),(candidate_dir,"V9 · después")]):
                    name=f"{w}-2-{phase}-{medium}.webp"
                    frame=Image.open(folder/name).convert("RGB")
                    # Different capture sizes must never be rescaled to fit:
                    # that would no longer be the exact same camera sample.
                    assert frame.size==(w,h), f"{name}: {frame.size} != {(w,h)}"
                    x=col*w; y=row*(h+caption)
                    draw.text((x+12,y+4),f"2-{phase} {medium.capitalize()} | {label}",font=font,fill="#f7fafb")
                    sheet.paste(frame,(x,y+caption))
            out=output_dir/f"2-{phase}-ab-{w}.webp"
            sheet.save(out,quality=88,method=6)
            print(out,out.stat().st_size,"bytes")

if __name__=="__main__":
    if len(sys.argv)!=4:
        raise SystemExit("Uso: compose_coral_v9_ab.py BASE CANDIDATA SALIDA")
    compose(*sys.argv[1:])
