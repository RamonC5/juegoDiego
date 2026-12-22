#!/usr/bin/env python3
"""Índice HTML accesible de capturas esquema A/B, dos tamaños independientes."""
from argparse import ArgumentParser
from html import escape
import json
from os.path import relpath
from pathlib import Path

WORLDS = {'01':'Bosque Esmeralda','04':'Cumbres de Hielo','08':'Volcán de Obsidiana'}
VIEWS = {'llegada':'Llegada', 'decision':'Lugar de inspección de la decisión', 'reincorporacion':'Reincorporación',
         'porton-retirado':'Antiguo portón', 'refugio':'Vista desde el nicho', 'antes-del-refugio':'Antes del refugio',
         'lectura-del-cruce':'Desde la aproximación inferior', 'cambio-de-cota':'Cambio de cota',
         'trompiz-claro':'Claro de Trompiz', 'trompiz-copa':'Copa junto a Trompiz'}


def records(folder):
    p=Path(folder)/'encuadres.jsonl'
    return {r['punto']:r for r in map(json.loads,p.read_text(encoding='utf-8').splitlines())}


def regular(out, folder, keys, moment, side, gray=False):
    suffix='-gris' if gray else ''
    image=(Path(folder)/(keys+suffix+'.webp')).resolve()
    if not image.is_file():
        raise ValueError(f'No está la captura {image.name}.')
    href=escape(relpath(image, out.resolve().parent),quote=True)
    width,height=moment['resolucion']
    id,view=keys.split('-',1); w,i=id.split('_')[1::2]
    title=escape(f'{int(w)}-{int(i)} {VIEWS.get(view,view)}: {side}' + (' en gris' if gray else ' en color'))
    return f'<figure><a href="{href}"><img loading="lazy" src="{href}" alt="{title}" width="{width}" height="{height}"></a><figcaption>{title}</figcaption></figure>'


def check_matches(a,b):
    return a['personaje']==b['personaje'] and a['resolucion']==b['resolucion']


def summary_markers(r):
    data=r.get('lectura')
    if not data:
        return 'Sin prueba de encuadre de hitos.'
    hits=data['marcadores']
    return ', '.join(f"{h['id']}: margen {h['margen_px']:+.1f} px"+(f" (solape {', '.join(h['solape'])})" if h['solape'] else '') for h in hits)


def write(out, pairs):
    rows=['''<!doctype html><html lang="es"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>Super Diego: comparación de ritmo</title><style>
:root{color-scheme:light dark;font:100% system-ui,sans-serif}body{max-width:84rem;padding:1rem;margin:auto;line-height:1.55}
summary{cursor:pointer;padding:.5em 0;font-weight:600}a:focus-visible{outline:2px solid currentColor}.pairs{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(100%,22rem),1fr));gap:.75rem}
figure{margin:0}img{width:100%;height:auto}.region{border-top:1px solid;margin-block:1.5rem}small{font-size:.875rem}
</style></head><body><a href="#main">Saltar a la galería</a><header><h1>Super Diego: alternativas de ruta</h1>
<p>Capturas reproducibles de nueve salas. La posición del jugador está fija para no confundir un cambio de cámara con un cambio de arte. Estas imágenes no prueban apoyo ni recorrido. El jugador llega y explora las alternativas en pruebas físicas aparte.</p>
<p>Las capturas 1280×720 y 960×540 son dos viewports lógicos medidos por separado. Sin convertir distancias o contraste en garantía de lectura humana, registra qué queda dentro del encuadre o tapado por una interfaz proyectada. Los puntos de referencia de la candidata no implican que haya ahí una plataforma en la base.</p></header><main id="main">''']
    for tag,a_dir,b_dir in pairs:
        a,b=records(a_dir),records(b_dir)
        if a.keys()!=b.keys():
            raise ValueError(f'{tag}: listas de puntos distintas ({len(a)} y {len(b)}).')
        rows.append(f'<section class="region"><h2>{escape(tag)}</h2>')
        for w,title in WORLDS.items():
            rows.append(f'<h3>{title}</h3>')
            for i in ('01','02','03'):
                stem=f'world_{w}_level_{i}'
                rows.append(f'<details><summary>Fase {int(w)}-{int(i)}</summary>')
                for key in a:
                    if not key.startswith(stem):
                        continue
                    av,bv=a[key],b[key]
                    name=key.split('-',1)[1]
                    if not check_matches(av,bv):
                        status='Distinta posición del personaje o distinta resolución: no comparar como un par exacto.'
                    elif av['camera']==bv['camera']:
                        status='Mismo punto y posición de cámara.'
                    else:
                        status=f'Mismo punto del jugador. La cámara revisada cambia: {av["camera"]} → {bv["camera"]}.'
                    rows.append(f'<h4>{escape(VIEWS.get(name,name))}</h4><p>{escape(status)}</p>')
                    rows.append('<div class="pairs">'+regular(out,a_dir,key,av,'antes')+regular(out,b_dir,key,bv,'candidata')+'</div>')
                    rows.append('<details><summary>Mismo plano, sin color</summary><div class="pairs">'+regular(out,a_dir,key,av,'antes',True)+regular(out,b_dir,key,bv,'candidata',True)+'</div></details>')
                    rows.append(f'<p><small>Lectura geométrica en candidata: {escape(summary_markers(bv))}</small></p>')
                rows.append('</details>')
        rows.append('</section>')
    rows.append('</main></body></html>')
    out.write_text('\n'.join(rows),encoding='utf-8')


if __name__=='__main__':
    p=ArgumentParser(description=__doc__)
    p.add_argument('--par',nargs=3,action='append',required=True,metavar=('TAMAÑO','BASE','CANDIDATA'))
    p.add_argument('--salida',type=Path,required=True)
    o=p.parse_args(); write(o.salida,o.par)
