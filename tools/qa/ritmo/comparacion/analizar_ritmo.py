#!/usr/bin/env python3
"""Evidencia de ritmo: inventario != pasada; pixel geométrico != comprensión."""
from __future__ import annotations

import argparse
import collections
import json
from pathlib import Path
from statistics import median

WORLDS = (1, 4, 8)
FOCUS = tuple(f'world_{w:02}_level_{i:02}' for w in WORLDS for i in (1, 2, 3))
ACTIONS = {
    'diana_activada': 'Diana golpeada', 'porton_abierto': 'Portón abierto', 'puente_abierto': 'Puente abierto',
    'liana_agarrada': 'Liana agarrada', 'montado': 'Montura', 'fruta_recogida': 'Fruta', 'rama_pisada': 'Rama pisada',
    'rama_rebote_a_tiempo': 'Rebote de rama a tiempo', 'paso_natural_apoyo': 'Apoyo del paso natural',
    'descenso_pisado': 'Descenso pisado', 'peralte_impulsa': 'Peralte da impulso', 'cambio_a_nieve': 'Cambio a nieve',
    'elevador_abordado': 'Elevador abordado', 'repisas_de_cresta_pisadas': 'Piedra de cresta pisada',
    'carambano_avisa': 'Carámbano avisa', 'carambano_cae': 'Carámbano cae', 'nicho_pisado': 'Nicho pisado',
    'nicho_asentado': 'Pasarela del nicho se asienta', 'pasarela_del_nicho_pisada': 'Pasarela del nicho pisada',
    'cornisa_pisada': 'Cornisa pisada', 'cornisa_carril_bajo': 'Carril bajo de cornisa', 'cesta_abordada': 'Cesta abordada',
    'valvula_usada': 'Válvula usada', 'piston_abordado': 'Pistón original abordado', 'anclaje_roto': 'Anclaje roto',
    'tablero_basculante_pisado': 'Tablero basculante pisado', 'piston_de_contacto_abordado': 'Pistón nuevo abordado',
    'piston_de_contacto_alto': 'Pistón llega al tope con Diego a bordo', 'piston_de_contacto_en_ascenso': 'Pistón eleva a Diego ≥24 px', 'ramal_volcanico_bajo': 'Ramal bajo pisado',
    'ramal_volcanico_alto': 'Ramal alto pisado',
}


def lines(file: Path):
    return [json.loads(line) for line in file.read_text(encoding='utf-8').splitlines() if line.strip()]


def phase(level: str) -> str:
    parts = level.split('_')
    return f'{int(parts[1])}-{int(parts[3])}'


def md(value) -> str:
    return str(value).replace('|', '\\|').replace('\n', ' ')


def gates(row: dict) -> list[dict]:
    return sorted([g for g in row['gates'] if not g['open_at_start'] and g['collision_layer'] != 0], key=lambda g: g['pos'][0])


def longest_double_pass(row: dict) -> int:
    # Los IDs conservados y abiertos sí separan una racha de portones dobles.
    mx = run = 0
    for gate in sorted(row['gates'], key=lambda g: g['pos'][0]):
        double = (not gate['open_at_start'] and gate['collision_layer'] != 0 and len(gate['stations']) == 2)
        run = run + 1 if double else 0
        mx = max(mx, run)
    return mx


def show_map(before: Path, after: Path | None) -> None:
    a = {r['level']: r for r in lines(before)}
    b = {r['level']: r for r in lines(after)} if after else {}
    print('## Inventario instanciado desde el catálogo real\n')
    if after:
        print(f'{len(a)} escenas de referencia, {len(b)} escenas de candidata. Identificadores presentes no prueban rutas recorridas.\n')
    print('| Fase | Portones iniciales cerrados (base→candidata) | Racha portones dobles (base→candidata) | Ascensores y transportes instalados | Cámaras con válvula | Grandes tácticos iniciales |')
    print('|---|---:|---:|---:|---:|---|')
    for key in FOCUS:
        if key not in a:
            print(f'| {phase(key)} | sin escena de referencia | | | | |')
            continue
        orig = a[key]
        final = b.get(key)
        groups = [len(gates(orig)), longest_double_pass(orig), len(orig['moving_platforms']),
                  len([v for v in orig['world_specific'].get('pressure_crossings', []) if v['options']])]
        if final:
            new = [len(gates(final)), longest_double_pass(final), len(final['moving_platforms']),
                   len([v for v in final['world_specific'].get('pressure_crossings', []) if v['options']])]
            groups = [f'{x} → {y}' for x, y in zip(groups, new)]
        def labelled(r):
            return '; '.join(f"{f['species']}@{round(f['pos'][0])}" for f in r['foes'] if f['tactical']) or 'ninguno'
        large = labelled(orig) + (f' → {labelled(final)}' if final else '')
        print('| ' + ' | '.join(map(md, [phase(key), *groups, large])) + ' |')
    print('\nLa racha describe solo la receta de portones físicos: no supone ausencia de llaves, descansos o encuentros intercalados.\n')
    if not b:
        return
    pairs = [k for k in a if k in b]
    checks = collections.Counter()
    differs = []
    for k in pairs:
        x,y = a[k],b[k]
        fields = {
            'origen/meta':(x['spawn'],x['goal']) == (y['spawn'],y['goal']),
            'dos faroles y tres claros':len(y['active_lamps']) == 2 and len(y['authored_clearings']) == 3 and
                x['active_lamps'] == y['active_lamps'] and x['authored_clearings'] == y['authored_clearings'],
            'llaves (ranuras y posiciones)':len(y['keys']) == 3 and x['keys'] == y['keys'],
            'censo de especies':sorted(x['species']) == sorted(y['species']) and len(y['species']) == int(k[-2:])+2,
            'IDs colección y tope':x['optional']['persistent_ids'] == y['optional']['persistent_ids'] and
                sum(y['optional'][m] for m in ['common','crystals','fragments']) <= 100,
            'secretos y tótems sin reubicar':all(x['optional'].get(m) == y['optional'].get(m)
                for m in ['grove','grove_data','totem','canopy','campaign_secret']),
            'máximo un grande táctico':sum(bool(f['tactical']) for f in y['foes']) <= 1,
        }
        for name, ok in fields.items():
            checks[name] += ok
            if not ok:
                differs.append((k,name))
    print('### Invariantes de datos y de la instancia (no equivalen a llegar a meta)\n')
    for k,v in checks.items():
        print(f'- {k}: {v}/{len(pairs)}.')
    for level,what in differs:
        print(f'- Diferencia detectada en {level}: {what}; requiere revisar el caso.')


def find_actions(played: list[dict], action: str, *, minx=None, maxx=None, needle=None):
    return [r for r in played if r['action'] == action and (minx is None or minx <= r['pos'][0])
            and (maxx is None or maxx >= r['pos'][0]) and (needle is None or needle in r['id'])]


def options(level: str, played: list[dict]) -> dict[str, bool]:
    seen = lambda action, **kwargs: bool(find_actions(played,action,**kwargs))
    z = next(iter(find_actions(played,'zona_salida')), {'data':{}})['data']
    check_crouch = z.get('crouch_floor_ticks',0) >= 30
    y_min = z.get('min_y',float('inf'))
    if level == FOCUS[0]:
        return {'raíz baja':seen('paso_natural_apoyo',needle=':obstacle'),
                'rebote y copa':seen('rama_rebote_a_tiempo') and seen('paso_natural_apoyo',needle=':top')}
    if level == FOCUS[1]:
        return {'refugio agachado (en el tramo)':check_crouch,
                'montura/fruta y altura':seen('montado') and seen('fruta_recogida') and y_min <= 485.0}
    if level == FOCUS[2]:
        return {'recuperación baja bajo red':seen('paso_natural_apoyo',needle=':recovery') or seen('paso_natural_apoyo',needle=':obstacle'),
                'liana del dosel':seen('liana_agarrada',minx=11800,maxx=12410)}
    if level == FOCUS[3]:
        return {'cresta con impulso':seen('peralte_impulsa',minx=13115,maxx=13590),
                'piedra firme':seen('repisas_de_cresta_pisadas')}
    if level == FOCUS[4]:
        return {'nicho y pasarela':seen('pasarela_del_nicho_pisada'),
                'salto sobre garganta sin abrir nicho':bool(z) and y_min < 550 and not seen('nicho_pisado')}
    if level == FOCUS[5]:
        return {'segunda arista arriba':seen('cornisa_pisada',minx=17800,maxx=18440),
                'carril bajo segunda arista':seen('cornisa_carril_bajo',minx=17800,maxx=18440)}
    if level == FOCUS[6]:
        return {'repisas altas':seen('ramal_volcanico_alto',minx=14934,maxx=15619),
                'descenso frío':seen('ramal_volcanico_bajo',minx=14934,maxx=15619)}
    if level == FOCUS[7]:
        return {'pistón abordado':seen('piston_de_contacto_abordado'),
                'pistón eleva a Diego ≥24 px':seen('piston_de_contacto_en_ascenso'),
                'tope del pistón alcanzado a bordo':seen('piston_de_contacto_alto'),
                'salida alta pisada':seen('ramal_volcanico_alto',minx=19772,maxx=20532),
                'salida baja pisada':seen('ramal_volcanico_bajo',minx=20140,maxx=20532)}
    if level == FOCUS[8]:
        return {'cornisa alta':seen('ramal_volcanico_alto',minx=23895,maxx=24650),
                'escoria baja agachado':check_crouch and seen('ramal_volcanico_bajo',minx=23895,maxx=24650)}
    return {}


def show_trace(folder: Path, label: str, candidate: bool) -> None:
    samples = [e for p in sorted(folder.glob('*.jsonl')) for e in lines(p)]
    grouped = collections.defaultdict(list)
    for e in samples:
        grouped[(e['level'],e['fps_sim'],e['instance'])].append(e)
    print(f'## Actividad de recorrido · {label}\n')
    print('Mando automático con fauna ordinaria aislada en el driver base. Se informa solo la instancia que llegó a meta; no suma la recarga de verificación del farol ni toma un objeto instalado como usado.\n')
    for (level,rate,instance), route in grouped.items():
        end = next(iter(find_actions(route,'meta')),None)
        if end is None:
            continue
        counts = collections.Counter(e['action'] for e in route)
        print(f"### {phase(level)}, {rate} FPS simulados: {end['t']:.2f} s, {end['data']['llaves']} llaves\n")
        print(', '.join(f'{counts[k]} {name.lower()}' for k,name in ACTIONS.items() if counts[k]) + '.')
        cs = find_actions(route,'zona_salida')
        if cs:
            z = cs[0]['data']
            print(f"- Tramo nuevo correspondiente: {z['s_sim']:.2f} s, y {z['min_y']:.1f}–{z['max_y']:.1f}, {z['crouch_floor_ticks']} ticks agachado en apoyo, salud {z['health_entrada']}→{z['health_salida']}.")
        elif find_actions(route,'zona_entrada'):
            print('- Entró al tramo observado sin acreditar que recorriera sus dos límites.')
        else:
            print('- El driver no registró entrada al tramo observado.')
        if candidate:
            for choice,taken in options(level,route).items():
                print(f'- {choice}: ' + ('observado por este driver.' if taken else 'no observado por este driver; no equivale a inaccesible.'))
        print()


def show_screen(folder: Path, label: str) -> None:
    f = folder/'encuadres.jsonl'
    data = lines(f)
    print(f'## Lectura geométrica · {label}\n')
    print('Hitos de referencia en las salas propuestas: el recorte base puede no contener un objeto en esa coordenada. '
          'Comprobamos pantalla y controles con un perímetro de 12 px y colchón de 8 px en el HUD/mando. '
          'No inferimos contraste/legibilidad infantil solo por proyectar un punto.\n')
    print('| Fase | Vista | Resolución | Hitos encuadrados | Menor margen | Separación alternativas | Fuera/mando |')
    print('|---|---|---|---:|---:|---:|---|')
    for r in data:
        if 'lectura' not in r:
            continue
        k = r['punto'].split('-',1)
        level,view = k[0], k[1]
        if view not in ['decision','refugio','lectura-del-cruce','antes-del-refugio','cambio-de-cota'] and not (level=='world_04_level_02' and view=='llegada'):
            continue
        marks=r['lectura']['marcadores']; resolved=[h for h in marks if h['visible']]; un=[h for h in marks if not h['visible']]
        margin=min((h['margen_px'] for h in marks),default=0)
        separation=min(r['lectura']['separacion_alternativas_px'].values(),default=0)
        lost='; '.join(h['id']+(' ('+', '.join(h['solape'])+')' if h['solape'] else ' (borde)') for h in un)
        print(f"| {phase(level)} | {view} | {'×'.join(map(str,r['resolucion']))} | {len(resolved)}/{len(marks)} | {margin:.1f} px | {separation:.1f} px | {md(lost) if lost else '—'} |")


def show_perf(root: Path) -> None:
    print('## Rendimiento de reloj real, A1 → B → A2\n')
    print('La FPS media y el p95 se calculan sobre cuadros reales y no equivalen a 30/60 de física. '
          'Una sonda de marcha compara suelos comunes, no los finales de ruta con distinta solución.\n')
    variants=('A1','B','A2')
    if all((root/q/'estatico'/'medidas.jsonl').is_file() for q in variants):
        snap={q:{r['nivel']:r for r in lines(root/q/'estatico'/'medidas.jsonl')} for q in variants}
        common=set.intersection(*(set(snap[q]) for q in variants))
        if len(common)!=9:
            raise ValueError(f'La serie estática requiere los 9 puntos compartidos, tiene {len(common)}.')
        print('| Fase | p95 A1 / B / A2 ms | FPS media A1 / B / A2 | Drawcalls A1 / B / A2 | Texturas pico MiB |')
        print('|---|---:|---:|---:|---:|')
        for k in sorted(common):
            data=[snap[q][k] for q in variants]
            if any(row['punto']!=data[0]['punto'] or row['resolucion']!=data[0]['resolucion'] for row in data):
                raise ValueError(f'Puntos o resolución no equivalentes en {k}.')
            p95=' / '.join(f"{r['frame_ms_p95']:.2f}" for r in data)
            fps=' / '.join(f"{r['fps_promedio']:.2f}" for r in data)
            draws=' / '.join(f"{r['draw_calls_promedio']:.1f}" for r in data)
            mem=' / '.join(f"{r['texturas_mem_pico_B']/2**20:.1f}" for r in data)
            print(f'| {phase(k)} | {p95} | {fps} | {draws} | {mem} |')
        for q in variants:
            snapq=list(snap[q].values())
            print(f"\n- {q} estático: mediana de p95 por sitio {median(x['frame_ms_p95'] for x in snapq):.2f} ms; "
                  f"FPS media mediana {median(x['fps_promedio'] for x in snapq):.2f}; "
                  f"pico RSS de la sesión {max(x['rss_sesion_linux_pico_B'] for x in snapq)/2**20:.1f} MiB.")
    if all((root/q/'marcha'/'marcha.jsonl').is_file() for q in variants):
        runs={q:collections.defaultdict(list) for q in variants}
        for q in variants:
            for row in lines(root/q/'marcha'/'marcha.jsonl'):
                if not row['bien']:
                    raise ValueError('Hay un recorrido de marcha inválido.')
                runs[q][row['escenario']].append(row)
        common=set.intersection(*(set(runs[q]) for q in variants))
        if len(common)!=4 or any(len(runs[q][k])!=3 for k in common for q in variants):
            raise ValueError('La marcha exige 3 repeticiones de cada uno de los 4 tramos por pase.')
        print('\n| Fase | p95 marcha A1 / B / A2 (mediana de intentos) | FPS media mediana | s simulados medianos | drawcalls medianas |')
        print('|---|---:|---:|---:|---:|')
        for k in sorted(common):
            data=[runs[q][k] for q in variants]
            def metric(name):
                return ' / '.join(f"{median(r[name] for r in d):.2f}" for d in data)
            print(f"| {phase(k)} | {metric('p95_ms')} | {metric('fps_medio')} | {metric('sim_s')} | {metric('draws_promedio')} |")


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--mapa-base', type=Path)
    p.add_argument('--mapa-candidato', type=Path)
    p.add_argument('--trazas-base', type=Path)
    p.add_argument('--trazas-candidato', type=Path)
    p.add_argument('--lectura', nargs=2, action='append', metavar=('CARPETA','NOMBRE'))
    p.add_argument('--serie', type=Path)
    args=p.parse_args()
    if args.mapa_base:
        show_map(args.mapa_base,args.mapa_candidato)
    if args.trazas_base:
        show_trace(args.trazas_base,'referencia',False)
    if args.trazas_candidato:
        show_trace(args.trazas_candidato,'candidata',True)
    for path,label in args.lectura or []:
        show_screen(Path(path),label)
    if args.serie:
        show_perf(args.serie)


if __name__ == '__main__':
    main()
