"""Generate the three authored Cumbres de Hielo routes. No external dependencies."""
from __future__ import annotations

import json
from pathlib import Path

from build_forest_level import array

ROOT = Path(__file__).resolve().parents[2]
FLOOR = 600
# Every section starts and ends on a safe landing. The four groups are separated
# by three non-healing lanterns; each section is independently accessible backwards.
ROUTES = (
    ("La senda del deshielo", (
        ("El refugio de salida", "refugio", 1820),
        ("El montacargas de ensayo", "ensayo", 1940),
        ("La llave de la ventisca", "llave_baja", 2180),
        ("Las placas del deshielo", "repisa", 2220),
        ("El primer barranco de hielo", "canal", 2370),
        ("La cueva de los ecos", "cresta", 2190),
        ("La llave del carámbano", "llave_baja", 2490),
        ("El banco de nieve", "refugio", 1990),
        ("La garganta helada", "isla", 2610),
        ("El mirador de azur", "repisa", 2080),
        ("La llave del refugio", "llave_alta", 2380),
        ("La puerta de escarcha", "salida", 1780),
    )),
    ("Sobre el glaciar", (
        ("Puesto de los alpinistas", "refugio", 1810),
        ("El paso de las dos lomas", "cresta", 2140),
        ("La llave del glaciar", "llave_baja", 2280),
        ("El lago de los peldaños", "isla", 2660),
        ("Las agujas de cristal", "repisa", 2280),
        ("El puente sin nieve", "canal", 2410),
        ("La llave de las cornisas", "llave_alta", 2480),
        ("Las dos mesetas", "relevo", 2680),
        ("El valle de sombra", "canal", 2450),
        ("El zigzag de las cornisas", "repisa", 2430),
        ("La llave de la grieta azul", "llave_alta", 2590),
        ("El refugio del glaciar", "salida", 1900),
    )),
    ("Hacia el observatorio", (
        ("La posta de los guías", "refugio", 1970),
        ("Los carámbanos inclinados", "isla", 2520),
        ("La llave del primer torreón", "llave_alta", 2420),
        ("Las escaleras del alud", "cresta", 2340),
        ("Las pasarelas del viento", "relevo", 2690),
        ("El corredor de la nieve", "repisa", 2460),
        ("La llave del reloj solar", "llave_alta", 2590),
        ("El balcón del arroyo", "canal", 2410),
        ("Los ascensores gemelos", "relevo", 2810),
        ("La arista del cielo", "isla", 2630),
        ("La llave del telescopio", "llave_cima", 2680),
        ("La puerta del observatorio", "salida", 2000),
    )),
)

STARTS = (3, 6, 9)
CRYSTAL_SECTIONS = (1, 5, 9)


def route(level: int, title: str, regions: tuple) -> dict:
    offset = 0
    data = {k: [] for k in ("ground", "ridges", "ledges", "moves", "keys", "checkpoints",
                            "crystals", "starts", "names", "enemies", "enemy_kinds", "objects")}
    data["hints"] = {}
    ground, ridges, ledges = (data[k] for k in ("ground", "ridges", "ledges"))
    moves = data["moves"]
    for index, (name, pattern, width) in enumerate(regions):
        x = offset
        offset += width
        data["starts"].append((x, FLOOR))
        data["names"].append(name)
        if index in STARTS:
            data["checkpoints"].append((x + 180, FLOOR))
        if pattern in {"canal", "isla", "relevo"}:
            left = x + 730
            length = {"canal": 840, "isla": 1010, "relevo": 1230}[pattern]
            right = left + length
            ground += [(x, FLOOR, left - x, 500), (right, FLOOR, offset - right, 500)]
            if pattern == "canal":
                moves.append((name, (left + 148, 607), (right - 148, 607), 224, 3.0))
                data["hints"][x + 435] = "Cuando el transporte se detenga en la orilla, salta a su cubierta."
            elif pattern == "isla":
                for dx, y, w in [(90, 637, 190), (323, 577, 288), (688, 630, 200)]:
                    ledges.append((left + dx, y, w, 51))
                data["hints"][x + 400] = "Baja a la primera repisa y usa el segundo salto si lo necesitas."
            else:
                middle = left + 508
                stand = 214
                ledges.append((middle, 502, stand, 92))
                # Both lifts reverse, so the center shelf never becomes a trap.
                moves += [(name + " · oeste", (left + 144, 606), (middle - 116, 521), 200, 3.1),
                          (name + " · este", (right - 144, 606), (middle + stand + 116, 521), 200, 3.1)]
                data["hints"][x + 400] = "Sube a la repisa central antes de cambiar de transporte. Ambos regresan."
        else:
            ground.append((x, FLOOR, width, 500))

        if pattern.startswith("llave"):
            top = {"llave_baja": 364, "llave_alta": 270, "llave_cima": 177}[pattern]
            west, east = x + 870, x + width - 710
            ridges.append((west, top, east - west, FLOOR - top))
            moves.extend((f"{name} · {side}", (edge, 580), (edge, top + 39), 220, 3.4)
                         for side, edge in (("izquierda", west - 155), ("derecha", east + 155)))
            # The final ascent presents an optional intermediate step before boarding.
            if pattern == "llave_cima":
                ledges.extend([(west - 410, 487, 146, 34), (east + 280, 488, 150, 40)])
            data["keys"].append(((west + east) // 2, top - 50))
            data["hints"][x + 385] = "El ascensor permite subir y bajar por cualquiera de los lados. La llave está arriba."
        elif pattern == "ensayo":
            moves.append((name, (x + 780, 575), (x + 780, 350), 238, 2.45))
            ledges += [(x + 890, 320, 320, 55), (x + 1250, 435, 230, 50)]
            data["hints"][x + 412] = "Prueba el ascensor sobre suelo firme. Salta al bajar y suelta el movimiento para subir."
        elif pattern == "cresta":
            # Broad steps with clean landings and optional higher traverse.
            ledges += [(x + 590, 502, 230, 50), (x + 850, 414, 282, 64),
                       (x + 1164, 350, 261, 70), (x + 1485, 472, 231, 66)]
        elif pattern == "repisa":
            ledges += [(x + 640, 516, 212, 43), (x + 938, 450, 242, 56),
                       (x + 1248, 389, 288, 66), (x + 1655, 476, 252, 50)]
        elif pattern == "refugio":
            ledges += [(x + 744, 502, 277, 59), (x + 1071, 446, 256, 58)]

        if index in CRYSTAL_SECTIONS:
            # One optional crystal per third of the route, stable by coordinates.
            if pattern == "ensayo":
                at = (x + 1070, 268)
            elif pattern in {"repisa", "cresta"}:
                at = (x + 1340, 335 if pattern == "repisa" else 298)
            elif pattern in {"isla", "canal", "relevo"}:
                # A higher shelf at the exit bank: not mistaken for a required landing.
                end = x + width - 410
                height = (491, 451, 401)[level - 1]
                ledges.append((end - 86, height, 198, 45))
                at = (end, height - 49)
                if level > 1:
                    ledges.append((end - 258, height + 91, 150, 48))
            else:
                at = (x + 900, FLOOR - 51)
            data["crystals"].append(at)
        if pattern not in {"ensayo", "salida"}:
            # Terrón has existing patrol, recovery, thrown-hit and stomp contracts.
            patrol_x = x + (515 if index in STARTS else 444)
            data["enemies"].append((patrol_x, FLOOR, patrol_x - 60, patrol_x + 82))
            data["enemy_kinds"].append("terron")
            if pattern not in {"canal", "relevo", "isla"} and level > 1 and index in (3, 5, 9):
                patrol_x = offset - 455
                data["enemies"].append((patrol_x, FLOOR, patrol_x - 70, patrol_x + 72))
                data["enemy_kinds"].append("moflete")
        if index not in STARTS and pattern != "salida":
            data["objects"].append((x + 330, 575, 4 if index % 3 == 0 else 1))
    data["offset"] = offset
    data["hints"][offset - 900] = "Solo necesitas las tres llaves de hielo. Puedes volver por las repisas y los transportes."
    return data


def write_level(level: int, title: str, regions: tuple) -> None:
    data = route(level, title, regions)
    music = "bosque_esmeralda.ogg"
    s = f"""[gd_resource type="Resource" script_class="ForestLevelDefinition" load_steps={5 + len(data["moves"])} format=3]

[ext_resource type="Script" path="res://game/features/levels/level_definition.gd" id="1_level"]
[ext_resource type="Resource" path="res://game/features/levels/keys/definitions/hielo.tres" id="2_keys"]
[ext_resource type="Script" path="res://game/features/levels/mechanisms/moving_platform_definition.gd" id="3_move"]
[ext_resource type="AudioStream" path="res://game/assets/audio/music/{music}" id="4_music"]
"""
    refs = []
    for i, (name, origin, end, size, travel) in enumerate(data["moves"], 1):
        resource_id = f"Platform{i:02}"
        refs.append(f'SubResource("{resource_id}")')
        s += f"""
[sub_resource type="Resource" id="{resource_id}"]
script = ExtResource("3_move")
platform_id = &"hielo_{level:02}_platform_{i:02}"
display_name = {json.dumps(name, ensure_ascii=False)}
start_position = Vector2{origin}
end_position = Vector2{end}
width = {float(size)}
travel_seconds = {travel}
stop_seconds = 2.5
"""
    entries = {
        "script": 'ExtResource("1_level")',
        "level_id": f'"world_04_level_{level:02}"',
        "world_id": '"world_04"',
        "display_name": '"Cumbres de Hielo"',
        "subtitle": json.dumps(title, ensure_ascii=False),
        "level_number": str(level),
        "music_stream": 'ExtResource("4_music")',
        "width": str(float(data["offset"])),
        "goal": f'Vector2({data["offset"] - 212}, 600)',
        "checkpoint": f'Vector2{data["checkpoints"][0]}',
        "checkpoints": array("Vector2", data["checkpoints"]),
        "ground_sections": array("Rect2", data["ground"]),
        "raised_platforms": array("Rect2", data["ledges"]),
        "recovery_platforms": array("Rect2", data["ridges"]),
        "enemy_spawns": array("Vector4", data["enemies"]),
        "enemy_kinds": "Array[String](" + json.dumps(data["enemy_kinds"]) + ")",
        "object_spawns": array("Vector3", data["objects"]),
        "crystal_positions": array("Vector2", data["crystals"]),
        "key_definition": 'ExtResource("2_keys")',
        "key_positions": array("Vector2", data["keys"]),
        "region_starts": array("Vector2", data["starts"]),
        "region_names": "Array[String](" + json.dumps(data["names"], ensure_ascii=False) + ")",
        "moving_platforms": 'Array[ExtResource("3_move")]([' + ", ".join(refs) + "])",
        "route_hints": "{" + ", ".join(f"{x}: {json.dumps(hint, ensure_ascii=False)}"
                                      for x, hint in data["hints"].items()) + "}",
    }
    file = ROOT / f"game/data/worlds/world_04/level_{level:02}.tres"
    file.write_text(s + "\n[resource]\n" + "".join(f"{k} = {v}\n" for k, v in entries.items()),
                    encoding="utf-8")


def write_ficha(level: int, title: str, regions: tuple) -> None:
    """Save the v2 route record and record the explicit location/activity approval."""
    path = ROOT / ".agents/skills/crear-dinamicas-salto-heroes/assets/nivel.template.json"
    rec = json.loads(path.read_text(encoding="utf-8"))
    rec.update(id=f"world_04_level_{level:02}", nombre=f"Cumbres de Hielo 4-{level} · {title}",
               estado="ampliacion", mundo_id="world_04", orden=level,
               desbloqueo_requiere=["world_03_boss" if level == 1 else f"world_04_level_{level-1:02}"],
               fuentes=[
                   {"ruta": "AGENTS.md", "revision": "5b5b4b4",
                    "observacion": "Tres llaves, tres faroles sin curación y secretos opcionales sujetos a aprobación."},
                   {"ruta": "docs/worlds/world_04.md", "revision": "2026-12-12",
                    "observacion": "El usuario aprobó ubicación y actividad: «Apruebo los secretos de los seis mundos»."},
               ])
    hints = {
        "refugio": ("saltos_plataformas", "Cruzar un puesto de montaña por suelo o repisas anchas."),
        "ensayo": ("elevadores_de_muelle", "Ensayar sobre tierra antes de usar los elevadores del recorrido."),
        "canal": ("balsas_de_marea", "Cruzar de orilla a orilla, con paradas en ambos extremos."),
        "repisa": ("doble_salto", "Alternar altura y suelo protegido sin saltos a ciegas."),
        "cresta": ("saltos_plataformas", "Subir peldaños visibles y bajar por el otro lado."),
        "isla": ("doble_salto", "Encadenar tres aterrizajes amplios en un barranco."),
        "relevo": ("relevo_de_balsas", "Cambiar de transporte sobre la meseta; ambos regresan."),
        "salida": ("tres_llaves_puerta", "Abrir la puerta y conservar el regreso para llaves omitidas."),
    }
    rec["segmentos"] = []
    for i, (name, pattern, _width) in enumerate(regions):
        dynamics, purpose = hints.get(pattern, ("elevadores_de_muelle", "Alcanzar una llave desde dos ascensores reversibles."))
        rec["segmentos"].append({"id": f"hielo_{i:02}", "nombre": name, "principal": True,
                                "minutos_estimados": [1.50, 1.80], "dinamicas": [dynamics], "proposito": purpose})
    spot, entrance, activity, bonus, exit_description = {
        1: ("Cueva lateral tras el primer farol, al salir de la zona de ascensores.",
            "Hueco resguardado del viento bajo un dintel bajo.",
            "Agacharse para recorrer un túnel bajo y recoger hojas.",
            "Hojas permanentes.", "Volver al camino por peldaños anchos."),
        2: ("Galería bajo la pasarela helada, después del segundo farol.",
            "Bajada junto al tótem por una repisa del extremo de la pasarela.",
            "Montar en un ascensor lento y alcanzar la repisa lateral con un cristal.",
            "Cristal intermedio.", "Regresar por un paso inferior."),
        3: ("Bajo la terraza del observatorio, junto al tercer farol.",
            "Hueco lateral junto al tótem en la terraza baja.",
            "Usar dos plataformas con paradas para alcanzar el cristal máximo.",
            "Cristal máximo.", "Volver por una rampa larga al camino."),
    }[level]
    rec["segmentos"].append({"id": "secreto_hielo", "nombre": "Desvío de hielo",
                             "principal": False, "minutos_estimados": [1, 2],
                             "dinamicas": ["elevadores_de_muelle" if level > 1 else "tunel_agachado"],
                             "proposito": activity})
    rec["dinamicas_nuevas_obligatorias"] = []
    rec["llaves"] = [{"ranura": i, "segmento_id": f"hielo_{n:02}",
                     "obtencion": "Viajar en un ascensor, saltar a la cresta y tocar la llave."}
                    for i, n in enumerate((2, 6, 10), 1)]
    rec["salida"]["descripcion"] = "Salida al final del refugio. Ascensores y transportes regresan para permitir recuperar llaves."
    rec["puntos_control"] = [{"id": f"farol_hielo_{n}", "despues_de_segmento_id": f"hielo_{index - 1:02}", "restaura_vidas": False}
                              for n, index in enumerate(STARTS, 1)]
    rec["intervalo_maximo_faroles_minutos"] = 5.4
    rec["persistencia"].update(
        al_morir="Conservar llaves y colección; reponer ciclos posteriores al farol.",
        al_cerrar="Conservar equipo, cristales, hojas y mejores marcas; abandonar la posición del intento.",
        al_rejugar="Reaparecen las llaves, pero la colección no se duplica.")
    rec["accesibilidad"] = {
        "senales_no_solo_color": "Silueta amplia de repisas, dirección y paradas visibles de las plataformas.",
        "equivalencia_visual_sonora": "Indicaciones en pausa y geometría visible sin sonido.",
        "legibilidad_movil": "HUD y controles táctiles existentes; tamaño y contraste físicos pendientes.",
        "ajustes_control": "Movimiento, sensibilidad, teclado y mando conservan los ajustes de Super Diego.",
    }
    rec["validacion"] = {
        "funcional": ["Tres llaves, tres faroles y navegación automatizada con colisión y controles reales."],
        "jugando": ["Pendiente medir una primera partida en público objetivo; los tiempos son estimaciones, no medidas."],
        "evidencias": ["tools/tests/test_world_04.gd"],
    }
    rec["zonas_secretas"][0].update(id="secreto_hielo", segmento_id="secreto_hielo", ubicacion=spot,
                                  entrada=entrance, actividad=activity, recompensa=bonus, salida=exit_description,
                                  totem={"ubicacion": "A un lado del acceso, visible desde el camino.",
                                         "aspecto": "Carámbano tallado con base de piedra nevada.",
                                         "pista": "Silueta alargada, sin texto ni indicador flotante."})
    rec["zonas_secretas"][0]["validacion_usuario"] = {
        "estado": "validada", "fecha": "2026-12-12",
        "decision": "Apruebo los secretos de los seis mundos",
        "ubicacion_validada": spot, "actividad_validada": activity,
    }
    rec["coleccionables"] = [
        {"id": f"cristal_hielo_{level:02}_{j}", "dificultad": ("inicial", "intermedia", "maxima")[level - 1],
         "segmento_id": f"hielo_{i:02}", "opcional": True, "obtencion": "Llegar voluntariamente a la repisa alta del tramo.",
         "recompensa": "Cristal de colección; no exige gastarlo ni condiciona la puerta.",
         "persistencia": "Registro permanente por posición e ID del nivel."}
        for j, i in enumerate(CRYSTAL_SECTIONS, 1)
    ]
    target = ROOT / f"docs/niveles/world_04_level_{level:02}.json"
    target.write_text(json.dumps(rec, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


if __name__ == "__main__":
    for i, (name, layout) in enumerate(ROUTES, 1):
        write_level(i, name, layout)
        write_ficha(i, name, layout)
