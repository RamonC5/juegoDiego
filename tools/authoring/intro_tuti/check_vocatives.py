#!/usr/bin/env python3
"""Verifica los OGG decodificados y, opcionalmente, las dos voces dentro de un vídeo ya exportado."""
import argparse
from pathlib import Path
import subprocess as sp

import numpy as np

ROOT = Path(__file__).resolve().parents[3]
OLD = "7254dd3855f9c8976db9c4207cb3747741b0ae5e"
SRC = "game/assets/audio/story"
S = 22050
CHANGED = {"diego_inicio": .500, "diego_puente": .540, "diego_rescate": .421}
UNCHANGED = {"calderon_orden", "diego_ayuda", "tuti_inicio", "tuti_puente", "tuti_senales"}
FILM_CUES = {"diego_inicio": .40, "diego_rescate": 29.89}


def decode(blob):
    raw = sp.run(["ffmpeg", "-v", "error", "-i", "pipe:0", "-map", "0:a:0", "-vn",
                  "-ar", str(S), "-ac", "1", "-f", "f32le", "pipe:1"],
                 input=blob, stdout=sp.PIPE, check=True).stdout
    return np.frombuffer(raw, "<f4").astype(float)


def corr(x, y):
    x, y = x - x.mean(), y - y.mean()
    return float((x @ y)/(np.linalg.norm(x)*np.linalg.norm(y)))


def film_match(movie, dry, sec):
    """Correlación normalizada del nuevo nombre (no de la frase conservada) dentro de la mezcla."""
    a, b = round(.020*S), round(.325*S)
    wiggle = round(.055*S)
    lane = movie[round(sec*S)+a-wiggle:round(sec*S)+b+wiggle]
    if len(lane) < b - a:
        raise ValueError(f"Vídeo incompleto: no hay voz en {sec:.2f} s")
    ref = dry[a:b] - np.mean(dry[a:b])
    dots = np.correlate(lane, ref, mode="valid")
    # La media de audio es ≈0; usar EL MISMO trozo para normalizar cada desplazamiento.
    sums = np.r_[0., np.cumsum(lane**2)]
    norm = np.sqrt(np.maximum(1e-12, sums[len(ref):] - sums[:-len(ref)])) * np.linalg.norm(ref)
    return float(np.max(dots / norm))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--movie", action="append", type=Path, default=[], help="OGV de la app o MP4 final; se puede repetir")
    args = parser.parse_args()
    clips = sorted((ROOT/SRC).glob("*.ogg"))
    assert {s.stem for s in clips} == set(CHANGED) | UNCHANGED, "Cambió el inventario de ocho voces"
    film = {p: decode(p.read_bytes()) for p in args.movie}
    for path in clips:
        name = path.stem
        ref = sp.check_output(["git", "show", f"{OLD}:{SRC}/{path.name}"], cwd=ROOT)
        blob = path.read_bytes()
        if name in UNCHANGED:
            assert ref == blob, f"Cambió la voz no solicitada {name}"
            print(name, "OGG histórico intacto")
            continue
        old, new = decode(ref), decode(blob)
        assert len(new) == len(old), f"Cambió la duración: {name}"
        n = round(CHANGED[name]*S)
        voc = corr(old[:n], new[:n])
        suffix = corr(old[n+700:], new[n+700:])
        # .985 admite dos generaciones Vorbis conservando la misma actuación y fase de onda.
        assert abs(voc) < .38 and suffix > .985, f"{name}: nombre o interpretación incoherente"
        print(f"{name}: {len(new)} muestras · corr. vocativo {voc:.3f}; resto {suffix:.4f}")
        if name not in FILM_CUES:
            continue
        for p, mix in film.items():
            current = film_match(mix, new, FILM_CUES[name])
            previous = film_match(mix, old, FILM_CUES[name])
            print(f"{p.name}: {name} en su marca · actual {current:.3f}, anterior {previous:.3f}")
            assert current >= .55 and current - previous > .35, "La película no contiene la voz corregida en su marca"


if __name__ == "__main__":
    main()
