"""Verifica alfa limpio y siluetas de las 32 municiones sin la información de color."""
import hashlib
from itertools import combinations
from pathlib import Path
from PIL import Image

folder = Path(__file__).parent
asset = folder.parents[2] / "game/assets/textures/objects/arsenal_guardianes/municion_v002.webp"
atlas = Image.open(asset).convert("RGBA")
assert atlas.size == (512, 1024)
silhouettes = []
for r in range(8):
    for c in range(4):
        box = (c * 128, r * 128, (c + 1) * 128, (r + 1) * 128)
        alpha = atlas.crop(box).getchannel("A")
        l, t, right, bottom = alpha.getbbox()
        assert min(l, t, 128 - right, 128 - bottom) >= 3, f"Alfa en el borde: {r+1}/{c}"
        mini = alpha.resize((32, 32), Image.Resampling.LANCZOS)
        silhouettes.append({i for i, v in enumerate(mini.tobytes()) if v > 128})
scores = [len(a & b) / len(a | b) for a, b in combinations(silhouettes, 2)]
assert max(scores) < .96, "Siluetas demasiado parecidas a escala efectiva"
print(f"32/32 celdas limpias, {len(scores)} pares sin siluetas duplicadas; IoU máxima: {max(scores):.3f}.")
print(asset.name, asset.stat().st_size, hashlib.sha256(asset.read_bytes()).hexdigest())
