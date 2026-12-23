#!/usr/bin/env python3
"""Compara los seis puntos fijos de Cristal (study_crystal_route_profiles.gd).

Se exige coincidencia por fase/sitio/frame y x/y; sólo se comparan muestras
con salud y suelo iguales. El zoom se presenta explícito. No interpreta
el reloj de simulación como FPS de hardware.
"""
from __future__ import annotations

import argparse
import csv
import statistics
from collections import defaultdict
from pathlib import Path


SITES = {
    "mica_hendida",
    "arco_de_amatista",
    "estratos_gemelos",
    "ascenso_diagonal",
    "tridente_de_cuarzo",
    "coda_de_cornisas",
}


def read(path: Path) -> dict[tuple[int, str, int], dict[str, float]]:
    rows = {}
    with path.open(newline="") as stream:
        for row in csv.DictReader(stream):
            key = int(row.pop("phase")), row.pop("site"), int(row.pop("frame"))
            if key in rows:
                raise ValueError(f"Fila duplicada: {key}")
            rows[key] = {field: float(value) for field, value in row.items()}
    if len(rows) != 288 or {key[1] for key in rows} != SITES:
        raise ValueError("El perfil debe contener los seis sitios y 48 cuadros por sitio")
    return rows


def median(rows, metric):
    return statistics.median(row[metric] for row in rows)


def p95(rows, metric):
    values = sorted(row[metric] for row in rows)
    return values[int((len(values) - 1) * 0.95)]


def compare(base: Path, candidate: Path):
    left, right = read(base), read(candidate)
    if left.keys() != right.keys():
        raise ValueError("Conjuntos de cuadros distintos")
    groups = defaultdict(list)
    omitted = []
    for key in sorted(left):
        old, new = left[key], right[key]
        if (
            max(abs(old[axis] - new[axis]) for axis in ("x", "y")) > 0.01
            or old["floor"] != new["floor"]
            or old["health"] != new["health"]
            or not old["floor"]
        ):
            omitted.append(key)
            continue
        groups[key[:2]].append((old, new))
    print("Base:", base)
    print("Candidata:", candidate)
    print(f"Muestras comparables: {len(left) - len(omitted)}/{len(left)}; omitidas: {len(omitted)}")
    print("Sitio | n | zoom | llamadas mediana | p95 | objetos mediana | textura MiB | video MiB | frame ms mediana software")
    for (phase, site), pairs in groups.items():
        old, new = zip(*pairs)
        z = f"{median(old, 'zoom'):.2f}→{median(new, 'zoom'):.2f}"
        columns = [
            f"{phase}-{site}", str(len(old)), z,
            f"{median(old,'draw_calls'):.0f}→{median(new,'draw_calls'):.0f}",
            f"{p95(old,'draw_calls'):.0f}→{p95(new,'draw_calls'):.0f}",
            f"{median(old,'render_objects'):.0f}→{median(new,'render_objects'):.0f}",
            f"{median(old,'texture_mib'):.2f}→{median(new,'texture_mib'):.2f}",
            f"{median(old,'video_mib'):.2f}→{median(new,'video_mib'):.2f}",
            f"{median(old,'frame_ms'):.2f}→{median(new,'frame_ms'):.2f}",
        ]
        print(" | ".join(columns))
    if omitted:
        print("Cuadros omitidos:", omitted)
    if any(old['zoom'] != new['zoom'] for pairs in groups.values() for old, new in pairs):
        print("El encuadre cambia: a misma resolución no se representa el mismo campo de visión.")
    print("Los tiempos en software contienen espera/render y carga local; no significan FPS medido en móvil.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("base", type=Path)
    parser.add_argument("candidate", type=Path)
    args = parser.parse_args()
    compare(args.base, args.candidate)


if __name__ == "__main__":
    main()
