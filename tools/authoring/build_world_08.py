"""Generate Volcán de Obsidiana's authored main paths and versioned level sheets."""

import json

from build_coral_level_02 import ROOT
from build_forest_level import array

SURFACE = 600
# Each item: name, remaining width, treatment. K marks the three mandatory keys.
ROUTES = (
    ("La calzada de ceniza", [
        ("El mirador de lava", 2300, "walk"), ("La losa de ensayo", 2500, "practice"),
        ("La primera lengua de lava", 2800, "ferry"), ("La llave de la cantera", 2500, "walkK"),
        ("La curva de basalto", 2400, "walk"), ("Los escalones negros", 2600, "shelf"),
        ("Las dos orillas", 3000, "island"), ("La llave de la cornisa", 2600, "shelfK"),
        ("El paso resguardado", 2500, "walk"), ("La vaguada roja", 2900, "ferry"),
        ("Los bloques quebrados", 2600, "stones"), ("La llave de la calzada", 2500, "walkK"),
        ("La salida del refugio", 2500, "walk"), ("La puerta de ceniza", 2100, "exit"),
    ]),
    ("La forja dormida", [
        ("El patio de la forja", 2150, "shelf"), ("Los hornos apagados", 2650, "stones"),
        ("El canal de la fragua", 3200, "island"), ("La llave de las tenazas", 2400, "shelfK"),
        ("La galería de mosaicos", 2350, "walk"), ("Las dos vigas", 3250, "island"),
        ("El resalto del yunque", 2500, "shelf"), ("La llave del hogar", 2700, "shelfK"),
        ("El muelle negro", 2850, "ferry"), ("Las terrazas frescas", 2500, "shelf"),
        ("El puente de tres bloques", 2900, "stones"), ("La llave de la fragua", 2450, "walkK"),
        ("El corredor de la forja", 2900, "ferry"), ("La puerta de la fragua", 2100, "exit"),
    ]),
    ("El borde del cráter", [
        ("El pie del cráter", 2200, "walk"), ("La lengua del este", 3200, "island"),
        ("El espolón de obsidiana", 2800, "shelf"), ("La llave del espolón", 2450, "shelfK"),
        ("La pared del resguardo", 2600, "stones"), ("Entre fumarolas", 3100, "island"),
        ("La repisa de la caldera", 2850, "shelf"), ("La llave del arco", 2500, "shelfK"),
        ("El balcón templado", 2500, "shelf"), ("La gran curva del cráter", 3450, "island"),
        ("Los pilares del humo", 2850, "stones"), ("La llave de la cumbre", 2900, "shelfK"),
        ("La última lengua de lava", 2900, "ferry"), ("La puerta de la cumbre", 2350, "exit"),
    ]),
)


def build(level, title, route):
    ground, ledges, keys, crystals, enemies, objects = ([] for _ in range(6))
    platforms, regions, checkpoints, hints = [], [], [], {}
    x = 0

    def floor(left, right):
        ground.append((left, SURFACE, right - left, 520))

    def platform(label, begin, end, width=240, travel=3.0):
        platforms.append((label, begin, end, width, travel))

    for i, (name, width, spec) in enumerate(route):
        kind = spec.rstrip("K")
        regions.append((x, SURFACE))
        if i in (4, 8, 12):
            checkpoints.append((x + 155, SURFACE))
        if kind in {"ferry", "island", "stones"}:
            left = x + 820
            floor(x, left)
            if kind == "stones":
                # Earliest banks are wide; gaps remain visible and safe to double-jump in both directions.
                for offset, length in ((170, 260), (565, 240), (955, 230)):
                    floor(left + offset, left + offset + length)
                floor(left + 1340, x + width)
                hints[x + 560] = "Salta entre bloques de basalto. Ves el siguiente apoyo antes de despegar."
            else:
                first_span = 760 if kind == "ferry" else 600 + level * 34
                midpoint = left + first_span
                platform(name, (left + 156, SURFACE + 13), (midpoint - 156, SURFACE + 13),
                         travel=2.8 + level * .08)
                if kind == "island":
                    safe_end = midpoint + 320
                    floor(midpoint, safe_end)
                    end = safe_end + 650 + level * 35
                    platform(name + " · tramo final", (safe_end + 156, SURFACE + 13),
                             (end - 156, SURFACE + 13), travel=3.1)
                else:
                    end = midpoint
                floor(end, x + width)
                hints[x + 490] = "Deja de empujar al subir a la losa. Espera su parada para saltar a tierra."
                if kind == "island":
                    hints[midpoint + 130] = "El basalto firme es un descanso. Puedes esperar aquí la siguiente losa."
        else:
            floor(x, x + width)
        if kind == "practice":
            platform("Losa de ensayo, sobre suelo firme", (x + 850, 455), (x + 1450, 455),
                     width=236, travel=3.2)
            ledges.append((x + 1280, 517, 270, 44))
            hints[x + 540] = "Ensaya sobre la ceniza antes de cruzar lava. Salta a la losa y viaja hasta la otra parada."
        if kind == "shelf":
            # Broad one-way steps; the lower lane remains available when this is not a key shelf.
            stride = 190 if level == 3 else 165
            top = 342 if level == 3 else (387 if level == 2 else 420)
            ledges.extend(((x + 810, 490, 250, 45),
                           (x + 810 + stride, 435, 260, 45),
                           (x + 810 + 2 * stride + 55, top, 300, 50)))
            if spec.endswith("K"):
                keys.append((x + 810 + 2 * stride + 210, top - 48))
                hints[x + 570] = "Sube por las repisas para alcanzar la llave. Puedes bajar por el otro lado."
            elif len(crystals) < 3:
                crystals.append((x + 810 + 2 * stride + 220, top - 48))
        elif spec.endswith("K"):
            keys.append((x + 1460, SURFACE - 48))
        if i not in (0, 4, 8, 12, 13):
            enemies.append((x + 385, SURFACE, x + 305, x + 485))
            objects.append((x + 245, SURFACE - 25, 1 if i % 2 else 3))
        if kind == "walk" and i not in (0, 4, 8, 12):
            # A local, optional patrol leaves the whole adjacent bank safe.
            enemies.append((x + width - 465, SURFACE, x + width - 585, x + width - 365))
        if kind == "exit":
            hints[x + 505] = "Solo necesitas las tres llaves. Los cristales y cualquier desvío son opcionales."
        x += width

    header = f"""[gd_resource type="Resource" script_class="ForestLevelDefinition" load_steps={5 + len(platforms)} format=3]

[ext_resource type="Script" path="res://game/features/levels/level_definition.gd" id="1_level"]
[ext_resource type="Resource" path="res://game/features/levels/keys/definitions/obsidiana.tres" id="2_keys"]
[ext_resource type="Script" path="res://game/features/levels/mechanisms/moving_platform_definition.gd" id="3_platform"]
[ext_resource type="AudioStream" path="res://game/assets/audio/music/bosque_esmeralda.ogg" id="4_music"]
"""
    refs = []
    for pos, (name, start, end, width, travel) in enumerate(platforms, 1):
        resource_id = f"Platform{pos:02}"
        refs.append(f'SubResource("{resource_id}")')
        header += f"""
[sub_resource type="Resource" id="{resource_id}"]
script = ExtResource("3_platform")
platform_id = &"obsidiana_{level:02}_losa_{pos:02}"
display_name = {json.dumps(name, ensure_ascii=False)}
start_position = Vector2{start}
end_position = Vector2{end}
width = {float(width)}
travel_seconds = {travel}
stop_seconds = 2.6
"""
    # On a simple level, optional crystals can be on the safely taught platforms or on a terrace.
    filler = [(r[0] + 1500, 552) for r in regions if route[regions.index(r)][2] == "walk"]
    while len(crystals) < 3:
        crystals.append(filler.pop(0))
    fields = {
        "script": 'ExtResource("1_level")', "level_id": f'"world_08_level_{level:02}"',
        "world_id": '"world_08"', "display_name": '"Volcán de Obsidiana"',
        "subtitle": json.dumps(title, ensure_ascii=False), "level_number": str(level),
        "music_stream": 'ExtResource("4_music")', "width": str(float(x)),
        "goal": f"Vector2({x - 225}, {SURFACE})",
        "checkpoint": f"Vector2{checkpoints[0]}",
        "checkpoints": array("Vector2", checkpoints), "ground_sections": array("Rect2", ground),
        "raised_platforms": array("Rect2", ledges), "enemy_spawns": array("Vector4", enemies),
        "enemy_kinds": "Array[String](" + json.dumps(["terron" if n % 3 == 2 else "moflete" for n in range(len(enemies))]) + ")",
        "object_spawns": array("Vector3", objects), "crystal_positions": array("Vector2", crystals),
        "key_definition": 'ExtResource("2_keys")', "key_positions": array("Vector2", keys),
        "region_starts": array("Vector2", regions),
        "region_names": "Array[String](" + json.dumps([name for name, *_ in route], ensure_ascii=False) + ")",
        "moving_platforms": 'Array[ExtResource("3_platform")]([' + ", ".join(refs) + "])",
        "route_hints": "{" + ", ".join(f"{at}: {json.dumps(hint, ensure_ascii=False)}"
                                       for at, hint in hints.items()) + "}",
    }
    target = ROOT / f"game/data/worlds/world_08/level_{level:02}.tres"
    target.write_text(header + "\n[resource]\n" + "".join(f"{key} = {value}\n" for key, value in fields.items()),
                      encoding="utf-8")


SECRETS = (
    ("Respiradero de ceniza", "Tras el primer farol, respiradero de la primera terraza protegida.",
     "Agacharse bajo el basalto y recoger hojas entre las cenizas.",
     "Hojas para la colección.", "Volver al camino principal por tres peldaños anchos."),
    ("Nicho de la forja", "Tras el segundo farol, nicho lateral bajo la terraza alta de la forja.",
     "Viajar en un bloque de basalto lento para llegar al cristal intermedio.",
     "Cristal de dificultad intermedia.", "Subir por los escalones de piedra fría hasta la ruta principal."),
    ("La oquedad del cráter", "Tras el tercer farol, nicho bajo el borde del cráter.",
     "Subir con una losa ascendente a la repisa del cristal máximo.",
     "Cristal de dificultad máxima.", "Bajar por una escalera protegida hasta la cresta principal."),
)

PURPOSE = {
    "ferry": ("losa_de_basalto", "Cruzar una lengua de lava en una losa con paradas en ambas orillas."),
    "island": ("relevo_de_losas", "Descansar en un islote firme entre dos losas independientes."),
    "stones": ("doble_salto", "Alternar saltos cortos y dobles saltos entre bloques de piedra más anchos que Diego."),
    "shelf": ("salto_en_repisas", "Usar repisas anchas a distintas alturas, con suelo firme debajo."),
    "practice": ("losa_de_basalto", "Practicar el embarque y la espera en una losa sobre suelo firme."),
    "walk": ("patrulla_de_terron", "Atravesar suelo estable, evitando o pisando los enemigos cuando aparezcan."),
    "exit": ("tres_llaves_puerta", "Abrir la puerta con las tres llaves; queda un camino de regreso."),
}


def document(level, title, route):
    secret_name, location, activity, reward, exit_path = SECRETS[level - 1]
    segment_id = lambda i: f"obsidiana_{i + 1:02d}"
    secret_id = ("respiradero_de_ceniza", "nicho_de_la_forja", "oquedad_del_crater")[level - 1]
    description = json.loads((ROOT / f"game/data/worlds/world_08/secret_{level:02d}.json").read_text(
        encoding="utf-8"))["description"]
    segments = []
    for i, (name, _, spec) in enumerate(route):
        mechanic, intent = PURPOSE[spec.rstrip("K")]
        # Budget for first play, not a result; the route smoke test does not measure this.
        estimates = [1.32, 1.57] if spec.rstrip("K") != "exit" else [0.85, 1.15]
        segments.append({"id": segment_id(i), "nombre": name, "principal": True,
                         "minutos_estimados": estimates, "dinamicas": [mechanic],
                         "proposito": intent + (" Recoger la llave del tramo." if spec.endswith("K") else "")})
    segments.append({"id": secret_id, "nombre": secret_name, "principal": False,
                     "minutos_estimados": [1.0, 2.0], "dinamicas": ["secreto_opcional"],
                     "proposito": activity})
    docs = {
        "schema_version": 2, "tipo": "nivel", "id": f"world_08_level_{level:02d}",
        "nombre": f"Volcán de Obsidiana 8-{level} · {title}", "estado": "ampliacion",
        "fuentes": [{"ruta": "AGENTS.md", "revision": "5b5b4b4",
                     "observacion": "Tres llaves, tres faroles sin curación y secreto validado antes de su integración."},
                    {"ruta": "docs/worlds/world_08.md", "revision": "2026-12-12",
                     "observacion": "La ruta principal y las actividades secretas validadas se mantienen separadas."}],
        "mundo_id": "world_08", "categoria": "aventura", "orden": level,
        "desbloqueo_requiere": [f"world_08_level_{level-1:02d}"] if level > 1 else ["world_07_boss"],
        "dinamicas_nuevas_obligatorias": ["losa_de_basalto", "relevo_de_losas"] if level == 1 else [],
        "segmentos": segments,
        "llaves": [{"ranura": seq + 1, "segmento_id": segment_id(i),
                    "obtencion": "Alcanzar la repisa más alta y tocar la llave." if route[i][2] == "shelfK"
                    else "Recoger al atravesar la calzada firme."}
                   for seq, i in enumerate(i for i, item in enumerate(route) if item[2].endswith("K"))],
        "salida": {"condicion": "tres_llaves", "descripcion": "Puerta visible sobre suelo firme.",
                   "retorno_objetivos_pendientes": True},
        "puntos_control": [{"id": f"farol_8_{level}_{i+1}", "despues_de_segmento_id": segment_id(after),
                            "restaura_vidas": False} for i, after in enumerate((3, 7, 11))],
        "intervalo_maximo_faroles_minutos": 6.30,
        "duracion": {"minimo_primera_partida_minutos": 15, "objetivo_minutos": [18, 22],
                     "estado": "estimada", "muestras": []},
        "persistencia": {
            "al_morir": "Mantiene llaves y colección; recupera el farol y rearma los ciclos posteriores.",
            "al_cerrar": "Conserva colección, equipo y resultados; el intento vuelve al inicio.",
            "al_rejugar": "Reaparecen las llaves; se mantienen las recogidas de la colección.",
            "al_activar_punto_control": "Mantiene las vidas actuales y el máximo.",
        },
        "accesibilidad": {
            "senales_no_solo_color": "Bordes físicos, losas de silueta clara, islotes anchos y contadores de llaves.",
            "equivalencia_visual_sonora": "Las paradas y los obstáculos son visibles; pistas escritas en pausa.",
            "legibilidad_movil": "Destinos visibles antes de saltar. Queda por probar en un móvil físico.",
            "ajustes_control": "Táctil, teclado y mando con ajustes existentes y salto asistido por configuración.",
        },
        "validacion": {
            "funcional": ["Controles físicos, tres llaves y tres faroles sin curación; victoria por ID."],
            "jugando": ["Las comprobaciones de Godot aíslan el combate. Objetivo de primera partida sin observación física."],
            "evidencias": ["tools/tests/test_world_08.gd"],
        },
        "zonas_secretas": [{
            "id": secret_id, "segmento_id": secret_id, "opcional": True,
            "ubicacion": location, "entrada": "Acceso visible desde un borde firme junto al tótem.",
            "actividad": activity, "recompensa": reward, "salida": exit_path,
            "totem": {"ubicacion": "Sobre suelo firme, al pie del acceso lateral.",
                      "aspecto": "Obsidiana facetada con tallado y pedestal de basalto.",
                      "pista": description},
            "validacion_usuario": {"estado": "validada", "fecha": "2026-12-12",
                                   "decision": "Apruebo los secretos de los seis mundos",
                                   "ubicacion_validada": location, "actividad_validada": activity},
        }],
        "coleccionables": [
            {"id": f"cristal_obsidiana_{level}_{i+1}", "dificultad": ["inicial", "intermedia", "maxima"][level-1],
             "segmento_id": segment_id(index), "opcional": True,
             "obtencion": "Tomar la repisa opcional o recoger en la terraza de suelo firme.",
             "recompensa": "Registra el cristal en la colección permanente.",
             "persistencia": "Se conserva por ID de nivel, tipo y posición."}
            for i, index in enumerate(
                ([5, 0, 4], [0, 6, 9], [2, 8, 0])[level-1])],
    }
    out = ROOT / f"docs/niveles/world_08_level_{level:02d}.json"
    out.write_text(json.dumps(docs, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


if __name__ == "__main__":
    for number, (title, route) in enumerate(ROUTES, 1):
        build(number, title, route)
        document(number, title, route)
