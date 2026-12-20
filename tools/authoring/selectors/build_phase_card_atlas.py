#!/usr/bin/env python3
"""Build a row per world, three routes and one guardian, from game captures."""
import argparse
from pathlib import Path
from PIL import Image, ImageOps

TILE = (384, 172)
# Small per-shot pans keep Diego's feet and the actual encounter in the crop.
# Fractions use Pillow's ImageOps.fit convention: 0=top, 1=bottom.
VERTICAL_CENTER = {
    "01": (0.82, 0.79, 0.80, 0.81),
    "02": (0.63, 0.67, 0.66, 0.68),
    "03": (0.80, 0.80, 0.80, 0.80),
    "04": (0.80, 0.80, 0.80, 0.82),
    "05": (0.81, 0.81, 0.81, 0.70),
    "06": (0.82, 0.82, 0.82, 0.80),
    "07": (0.73, 0.74, 0.78, 0.74),
    "08": (0.83, 0.84, 0.83, 0.82),
}
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("frames", type=Path)
parser.add_argument("output", type=Path)
args = parser.parse_args()
atlas = Image.new("RGB", (4 * TILE[0], 8 * TILE[1]))
for row, (world, centers) in enumerate(VERTICAL_CENTER.items()):
    for column, vertical in enumerate(centers):
        level = f"level_{column + 1:02d}" if column < 3 else "boss"
        with Image.open(args.frames / f"world_{world}_{level}.png") as source:
            tile = ImageOps.fit(source.convert("RGB"), TILE, centering=(0.5, vertical))
        atlas.paste(tile, (column * TILE[0], row * TILE[1]))
args.output.parent.mkdir(exist_ok=True, parents=True)
atlas.save(args.output, format="WEBP", quality=88, method=6)
