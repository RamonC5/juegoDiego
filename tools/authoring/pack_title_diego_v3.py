"""Pack original transparent key art into four equal title-only cells.

Technical crop, uniform resampling and padding only; no synthesized pixels,
retouching, stretching or new artwork. Original ImageGen rasters are archived.
"""
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / 'art/characters/diego/portada-v3'
TARGET = ROOT / 'game/assets/textures/entrance/diego_title_action_v003.png'
W, H = 640, 832
PIVOT = (320, 810)


def main():
    hero = Image.open(SOURCE / 'salto-original.png').convert('RGBA')
    poses = Image.open(SOURCE / 'poses-original.png').convert('RGBA')
    assert hero.size == (1199, 1312) and poses.size == (2172, 724)
    frames = [(hero, 562, 760 / 1193)] + [
        (poses.crop((i * 724, 0, (i + 1) * 724, 724)), center, 1.08)
        for i, center in enumerate((380, 397, 340))
    ]
    out = Image.new('RGBA', (2 * W, 2 * H))
    for i, (frame, anchor_x, scale) in enumerate(frames):
        x0, y0, x1, y1 = frame.getchannel('A').point(lambda a: 255 if a > 32 else 0).getbbox()
        crop_box = (max(0, x0 - 6), max(0, y0 - 6), min(frame.width, x1 + 6), min(frame.height, y1 + 6))
        crop = frame.crop(crop_box)
        crop = crop.resize((round(crop.width * scale), round(crop.height * scale)), Image.Resampling.LANCZOS)
        x = round(PIVOT[0] - (anchor_x - crop_box[0]) * scale)
        y = round(PIVOT[1] - (y1 - crop_box[1]) * scale)
        assert min(x, y) >= 4 and x + crop.width <= W - 4 and y + crop.height <= H - 4
        cell = Image.new('RGBA', (W, H))
        cell.paste(crop, (x, y))
        out.paste(cell, ((i % 2) * W, (i // 2) * H))
        print(i, cell.getchannel('A').point(lambda a: 255 if a > 32 else 0).getbbox())
    out.save(TARGET, optimize=True)

if __name__ == '__main__':
    main()
