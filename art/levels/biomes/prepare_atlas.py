"""Pack inspected source art without drawing or synthesizing any pixels."""
from pathlib import Path
from PIL import Image

HERE = Path(__file__).resolve().parent
PROJECT = HERE.parents[2]
SOURCE = HERE / "terrain_generation_v001.webp"
OUTPUT = PROJECT / "game/assets/textures/environments/campaign/biome_terrain_v001.webp"
CELL = (512, 96)
CROPS = (
    (48, 61, 1044, 214),    # Ruinas del Sol
    (1146, 45, 2096, 214),  # Cumbres de Hielo
    (58, 286, 1020, 451),   # Cuevas de Cristal
    (1132, 274, 2068, 451), # Pantano de Raíces
    (39, 512, 1043, 685),   # Islas del Cielo
    (1128, 511, 2132, 685), # Volcán de Obsidiana
)


def main() -> None:
    with Image.open(SOURCE) as opened:
        source = opened.convert("RGB")
    if source.size != (2172, 724):
        raise ValueError(f"Tamaño inesperado del original: {source.size}")
    atlas = Image.new("RGB", (CELL[0] * 2, CELL[1] * 3))
    for index, box in enumerate(CROPS):
        tile = source.crop(box).resize(CELL, Image.Resampling.LANCZOS)
        rgb = tile.tobytes()
        if any(r > 216 and g < 27 and b > 218 for r, g, b in zip(rgb[::3], rgb[1::3], rgb[2::3])):
            raise ValueError(f"Se coló el margen fucsia en la celda {index}")
        atlas.paste(tile, ((index % 2) * CELL[0], (index // 2) * CELL[1]))
    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    atlas.save(OUTPUT, lossless=True, method=6)
    with Image.open(OUTPUT) as decoded:
        assert decoded.size == (1024, 288) and decoded.mode == "RGB"
        assert decoded.tobytes() == atlas.tobytes()
    print(f"{OUTPUT.name}: 1024 × 288, 6 celdas opacas de 512 × 96 sin margen fucsia")


if __name__ == "__main__":
    main()
