#!/usr/bin/env python3
"""Comparativa de muestras de Godot Compatibility, no benchmark de teléfono.

Recibe dos directorios de captura_crystal_visual.gd --fixed y genera métricas,
paneles de igual resolución y vista gris. No modifica ninguna captura fuente.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import math
from pathlib import Path
import re
import statistics
from PIL import Image, ImageChops, ImageDraw, ImageFont, ImageOps

PATTERN = re.compile(
    r'^CRISTAL (\S+) solicitado=\(([^)]*)\) pie=\(([^)]*)\) '
    r'salud=(\d+) centro=\(([^)]*)\) zoom=\(([^)]*)\) '
    r'llamadas_mediana=([\d.]+) textureMiB=([\d.]+)', re.M
)


def vector(s: str) -> list[float]:
    return [float(v) for v in s.split(',')]


def metrics(directory: Path) -> dict:
    rows = {}
    for m in PATTERN.finditer((directory / 'log.txt').read_text()):
        name, requested, feet, health, center, zoom, calls, mib = m.groups()
        rows[name] = dict(requested=vector(requested), feet=vector(feet), health=int(health),
                          center=vector(center), zoom=vector(zoom), calls=float(calls), textureMiB=float(mib))
    return rows


def near(a: list[float], b: list[float], tolerance: float = .05) -> bool:
    return math.dist(a, b) <= tolerance


def filehash(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def changed(a: Image.Image, b: Image.Image) -> int:
    diff = ImageChops.difference(a.convert('RGB'), b.convert('RGB'))
    merged = ImageChops.lighter(ImageChops.lighter(diff.getchannel('R'), diff.getchannel('G')), diff.getchannel('B'))
    return sum(merged.histogram()[1:])


def font(size: int):
    try:
        return ImageFont.truetype('DejaVuSans.ttf', size)
    except OSError:
        return ImageFont.load_default()


def labeled_pair(a: Path, b: Path, target: Path, label_a: str, label_b: str) -> None:
    left, right = Image.open(a).convert('RGB'), Image.open(b).convert('RGB')
    if left.size != right.size:
        raise ValueError(f'No se compara tamaño desigual: {a.name}')
    w, h = left.size
    band = 36 if w >= 1000 else 28
    result = Image.new('RGB', (w, 2 * h + 2 * band), '#1b1628')
    draw = ImageDraw.Draw(result)
    for i, (img, label) in enumerate(((left, label_a), (right, label_b))):
        y = i * (h + band)
        draw.text((10, y + 6), label, font=font(19 if w >= 1000 else 14), fill='#f4edff')
        result.paste(img, (0, y + band))
    result.save(target, 'WEBP', quality=89, method=5)


def grayscale_panel(paths: list[Path], target: Path) -> None:
    images = [Image.open(p).convert('RGB') for p in paths]
    w, h = images[0].size
    if any(im.size != (w, h) for im in images):
        raise ValueError('Composición gris requiere misma ventana real')
    band = 28
    out = Image.new('RGB', (w * 2, (h + band) * len(images)), '#171222')
    draw = ImageDraw.Draw(out)
    for index, (im, path) in enumerate(zip(images, paths)):
        y = index * (h + band)
        draw.text((10, y + 6), path.stem + ' · color', font=font(13), fill='#fff4e5')
        draw.text((w + 10, y + 6), path.stem + ' · gris', font=font(13), fill='#fff4e5')
        out.paste(im, (0, y + band))
        out.paste(ImageOps.grayscale(im).convert('RGB'), (w, y + band))
    out.save(target, 'WEBP', quality=91, method=5)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('base', type=Path)
    ap.add_argument('candidate', type=Path)
    ap.add_argument('output', type=Path)
    ap.add_argument('--base-sha', required=True)
    ap.add_argument('--candidate-sha', required=True)
    args = ap.parse_args()
    args.output.mkdir(parents=True, exist_ok=True)
    base, cand = metrics(args.base), metrics(args.candidate)
    rows = []
    for name in sorted(set(base) & set(cand)):
        a, b = base[name], cand[name]
        same_view = near(a['center'], b['center']) and near(a['zoom'], b['zoom'], .001)
        same_actor = near(a['feet'], b['feet'], .15) and a['health'] == b['health']
        rows.append(dict(name=name, same_view=same_view, same_actor=same_actor, base=a, candidate=b,
                         delta_calls=b['calls'] - a['calls']))
    measures = {}
    for size in ['1280x720', '640x360']:
        paired = [r for r in rows if r['name'].startswith(size) and r['same_view'] and r['same_actor']]
        deltas = [r['delta_calls'] for r in paired]
        measures[size] = dict(paired=len(paired), median_delta=statistics.median(deltas) if deltas else None,
                              min_delta=min(deltas) if deltas else None, max_delta=max(deltas) if deltas else None,
                              median_base=statistics.median([r['base']['calls'] for r in paired]) if paired else None,
                              median_candidate=statistics.median([r['candidate']['calls'] for r in paired]) if paired else None)
    scope = []
    for p in sorted((args.base / 'scope').glob('alcance-mundo-*.png')):
        q = args.candidate / 'scope' / p.name
        if not q.exists():
            continue
        a, b = Image.open(p), Image.open(q)
        if a.size != b.size:
            raise ValueError('Dimensiones distintas en alcance')
        # La cámara fija centra la plataforma 100 px por debajo del medio;
        # se incluyen la cubierta y el dibujo inferior, sin inventar una pose.
        w, h = a.size
        crop = (w//2-180, h//2+60, w//2+180, h//2+200)
        scope.append(dict(world=p.stem, size=a.size, changed_pixels=changed(a,b),
                          moving_crop=crop, changed_pixels_mover_crop=changed(a.crop(crop),b.crop(crop)),
                          sha_base=filehash(p), sha_candidate=filehash(q)))
    result = dict(base_sha=args.base_sha, candidate_sha=args.candidate_sha,
                  base_captures=len(base), candidate_captures=len(cand), measures=measures, rows=rows,
                  scope=scope, scope_base=metrics(args.base/'scope'), scope_candidate=metrics(args.candidate/'scope'))
    (args.output/'metricas.json').write_text(json.dumps(result, indent=2, ensure_ascii=False)+'\n')
    selected = {
        '1280x720-5-1-geoda-placa':'5-1-geoda', '1280x720-5-2-geoda-placa':'5-2-geoda',
        '1280x720-5-3-geoda-placa':'5-3-geoda', '640x360-5-1-foso':'5-1-foso',
        '1280x720-5-2-porton':'5-2-porton', '1280x720-5-1-ruta-1':'5-1-mica',
        '1280x720-5-1-ruta-3':'5-1-arco', '1280x720-5-2-ruta-1':'5-2-estratos',
        '1280x720-5-2-ruta-3':'5-2-ascenso', '1280x720-5-3-ruta-1':'5-3-tridente',
        '1280x720-5-3-ruta-3':'5-3-coda',
    }
    by_name = {r['name']: r for r in rows}
    for name, slug in selected.items():
        if name not in by_name:
            continue
        r = by_name[name]
        subtitle = 'mismo encuadre' if r['same_view'] else 'encuadre distinto'
        pose = 'mismos pies' if r['same_actor'] else 'apoyo de cota distinta'
        labeled_pair(args.base/(name+'.png'),args.candidate/(name+'.png'),args.output/(slug+'.webp'),
                     f'BASE {args.base_sha[:7]} · {name}',f'CANDIDATA {args.candidate_sha[:7]} · {subtitle}, {pose}')
    grey = [args.candidate/'real640'/f'640x360-5-{phase}-geoda-placa.png' for phase in [1,2,3]]
    if all(p.exists() for p in grey):
        grayscale_panel(grey,args.output/'geodas-color-gris-640.webp')
    print(json.dumps(dict(measures=measures,scope=scope,base=len(base),candidate=len(cand)),ensure_ascii=False))

if __name__ == '__main__':
    main()
