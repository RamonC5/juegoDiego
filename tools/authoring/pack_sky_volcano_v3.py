#!/usr/bin/env python3
"""Recreate the four W7/W8 runtime textures from the reviewed ImageGen WebP masters.
No painting or recoloring; alpha trim, uniform Lanczos downscale, WebP packing.
Usage: python tools/authoring/pack_sky_volcano_v3.py [project-root]
"""
from pathlib import Path
import sys
from PIL import Image

ASSETS = (
    ('islas_del_cielo', 'manga', 'manga_textil_v003', 272),
    ('islas_del_cielo', 'pasarela', 'pasarela_observatorio_v003', 620),
    ('volcan_de_obsidiana', 'cauce', 'colada_v003', 768),
    ('volcan_de_obsidiana', 'escoria', 'escoria_v003', 144),
)


def pack(root: Path) -> None:
    for world, src, filename, width in ASSETS:
        master = root / 'art/levels' / world / 'remaster-v3' / f'{src}-fuente.webp'
        with Image.open(master) as image:
            if 'A' in image.getbands():
                b = image.getchannel('A').point(lambda a: 255 if a > 112 else 0).getbbox()
                if b is None:
                    raise ValueError(f'empty silhouette: {master}')
                p = 1 if src == 'pasarela' else 3
                crop = (max(0, b[0]-p), max(0, b[1]-p), min(image.width, b[2]+p), min(image.height, b[3]+p))
                image = image.crop(crop)
            result = image.resize((width, round(width * image.height / image.width)), Image.Resampling.LANCZOS)
            dest = root / 'game/assets/textures/environments' / world / (filename+'.webp')
            result.save(dest,method=6,quality=93,exact=True)
            print(f'{src}: {result.width}x{result.height}, {dest.stat().st_size} B')


if __name__ == '__main__':
    pack(Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parents[2])
