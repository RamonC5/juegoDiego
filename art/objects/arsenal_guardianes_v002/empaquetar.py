"""Empaquetado mecánico de dos láminas originales de ImageGen. Mantiene proporción y alfa."""
from pathlib import Path
from PIL import Image
SOURCE = Path(__file__).parent
DEST = SOURCE.parents[2] / "game/assets/textures/objects/arsenal_guardianes/municion_v002.webp"
CELL = 128
atlas = Image.new("RGBA", (CELL * 4, CELL * 8))
for sheet, name in enumerate(("biomas_01_04.png", "biomas_05_08.png")):
    with Image.open(SOURCE / name) as im:
        im = im.convert("RGBA")
        for r in range(4):
            for c in range(4):
                rect = (round(c * im.width / 4), round(r * im.height / 4),
                        round((c + 1) * im.width / 4), round((r + 1) * im.height / 4))
                piece = im.crop(rect)
                alpha = piece.getchannel("A")
                bounds = alpha.point(lambda a: 255 if a > 9 else 0).getbbox()
                if not bounds:
                    raise ValueError(f"Celda vacía: {name} {r} {c}")
                piece = piece.crop(bounds)
                piece.thumbnail((CELL - 8, CELL - 8), Image.Resampling.LANCZOS)
                atlas.paste(piece, (c * CELL + (CELL - piece.width) // 2,
                                    (sheet * 4 + r) * CELL + (CELL - piece.height) // 2))
atlas.save(DEST, quality=93, alpha_quality=100, method=6)
