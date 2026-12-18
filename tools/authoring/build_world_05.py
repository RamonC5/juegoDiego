"""Generate the three main Crystal Caves routes from an explicit room plan."""
from __future__ import annotations

import argparse
import json
from pathlib import Path

from build_forest_level import array, vec

ROOT = Path(__file__).resolve().parents[2]
DEST = ROOT / "game/data/worlds/world_05"
LEVELS = (
    ("La galería de los ecos", (
        ("Primer eco", 2450, "walk"), ("Prueba del brillo", 2840, "solo"),
        ("Peldaños de mica", 2780, "stairs"), ("Llave del cuarzo", 3130, "solo"),
        ("Orilla del primer farol", 2600, "walk"), ("La placa del puente", 3310, "bridge"),
        ("Terrazas del reflejo", 2760, "stairs"), ("Puesto elevado", 2960, "high"),
        ("El segundo farol", 2560, "walk"), ("Charcas lilas", 3010, "gap"),
        ("Llave de la veta", 3250, "high"), ("Un claro de amatista", 2720, "stairs"),
        ("El tercer farol", 2510, "walk"), ("Regreso del reflejo", 3180, "bridge"),
        ("Llave de la linterna", 3370, "double"), ("Umbral de las galerías", 2240, "walk"),
    ), (3, 10, 14), (2, 8, 12)),
    ("Los ascensores violetas", (
        ("La cámara inferior", 2760, "walk"), ("Elevador de ensayo", 3270, "lift"),
        ("Puente suspendido", 3260, "bridge"), ("Llave de la ménsula", 3630, "liftgate"),
        ("El balcón del primer farol", 2850, "stairs"), ("Cascada de fragmentos", 3100, "gap"),
        ("La ventana púrpura", 3400, "double"), ("Terrazas alternas", 3180, "high"),
        ("El segundo farol", 2790, "walk"), ("Pasarela de cuarzo", 3360, "bridge"),
        ("Llave de la grúa", 3730, "liftgate"), ("Alturas del mineral", 3210, "lift"),
        ("El tercer farol", 2790, "walk"), ("Dos vetas enfrentadas", 3470, "double"),
        ("Llave del observatorio", 3760, "liftgate"), ("Paso hacia la geoda", 2370, "stairs"),
    ), (3, 10, 14), (3, 8, 11)),
    ("El corazón de la geoda", (
        ("Vestíbulo de amatista", 2830, "stairs"), ("Las orillas de la geoda", 3430, "bridge"),
        ("Terraplén del primer eco", 3690, "double"), ("Llave del estrato bajo", 3740, "liftgate"),
        ("El primer farol de geoda", 2820, "walk"), ("Canal entre columnas", 3300, "gap"),
        ("Resonancia sobre la veta", 3700, "bridgehigh"), ("El anfiteatro violeta", 3650, "double"),
        ("El segundo farol de geoda", 2840, "lift"), ("Un arco en sombra", 3420, "high"),
        ("Llave del estrato medio", 3780, "bridgehigh"), ("El ascenso interior", 3630, "liftgate"),
        ("El tercer farol de geoda", 2980, "walk"), ("Puente del corazón", 3700, "bridgehigh"),
        ("Llave del estrato alto", 3900, "doublelift"), ("Salida de la geoda", 2430, "stairs"),
    ), (3, 10, 14), (3, 7, 13)),
)

HINTS = {
    "solo": "La piedra grabada muestra qué losas pisar y en qué orden. Si te equivocas puedes volver a probar.",
    "bridge": "Haz sonar las losas de esta orilla en el orden grabado. Los cristales formarán un puente de ida y vuelta.",
    "bridgehigh": "Haz sonar las losas del puente. Tras cruzar, sube por las terrazas y toca las notas de arriba.",
    "high": "Sube por los escalones anchos. En la terraza, pisa las losas en el orden grabado.",
    "double": "El portón necesita dos ecos. Hay losas abajo y otras en la terraza de esta misma orilla.",
    "lift": "Ensaya el elevador sobre suelo firme. Sube y deja de moverte; luego salta a la terraza.",
    "liftgate": "Sube a la terraza desde suelo seguro. Allí están las losas que hacen resonar el portón.",
    "doublelift": "Enciende las dos marcas, una junto al suelo y otra tras subir al elevador. Puedes bajar y volver a subir.",
    "gap": "Mira las dos repisas desde la orilla. Tienes sitio para pararte entre saltos y puedes volver por ellas.",
}


def quote(value):
    return json.dumps(value, ensure_ascii=False)


def make_level(number, plan):
    title, rooms, key_rooms, crystal_rooms = plan
    ground, recovery, shelves, platforms, bridges, gates = [], [], [], [], [], []
    enemies, kinds, objects, keys, crystals, faroles, starts = [], [], [], [], [], [], []
    subresources, hints = [], {}
    prefix = f"cuevas_{number:02}"

    def resource(identifier, script, **fields):
        subresources.append(f'[sub_resource type="Resource" id="{identifier}"]\nscript = ExtResource("{script}")\n' +
                            "".join(f"{key} = {value}\n" for key, value in fields.items()) + "\n")
        return identifier

    def references(script, identifiers):
        return f'Array[ExtResource("{script}")]([' + ", ".join(f'SubResource("{item}")' for item in identifiers) + "])"

    def station(identifier, name, x, y, destination):
        return resource(identifier, "3", mechanism_id=f'&"{prefix}_{identifier.lower()}"',
                        display_name=quote(name), bridge_rect=vec("Rect2", destination),
                        pine_position=vec("Vector2", (x, y - 26)), target_position=vec("Vector2", (x + 240, y - 70)),
                        recovery_bounds=vec("Rect2", (x - 250, y - 800, 900, 1450)))

    def stairs(x, width=515):
        shelves.extend([(x, 515, 240, 56), (x + 260, 430, 240, 54), (x + 520, 345, width, 54)])
        return (x + 610, 345)

    def lift(identifier, label, x, height):
        crest = x + 340
        platforms.append(resource(identifier, "4", platform_id=f'&"{prefix}_{identifier.lower()}"',
                                  display_name=quote(label), start_position=vec("Vector2", (x, 540)),
                                  end_position=vec("Vector2", (x + 170, height + 35)),
                                  width="280.0", travel_seconds="2.85", stop_seconds="2.15"))
        shelves.append((crest, height, 625, 52))
        return (crest + 90, height)

    x = 0
    for i, (name, width, shape) in enumerate(rooms):
        starts.append((x, 600))
        if i in (4, 8, 12):
            faroles.append((x + 155, 600))
        if shape in HINTS:
            hints[x + 300] = HINTS[shape]
        if i == 0:
            hints[x + 275] = f"{title.upper()} · Reúne las tres llaves de cristal. Las hojas y los cristales de colección son opcionales."
        if i == 15:
            hints[x + 300] = "La salida se abre con las tres llaves. Los pasos resueltos permiten volver a las cámaras anteriores."
        if shape in ("bridge", "bridgehigh"):
            left, right = x + 1090, x + (1610 if shape == "bridge" else 1680)
            ground.extend([(x, 600, left - x, 520), (right, 600, x + width - right, 520)])
            # Wide, symmetric return shelves let a missed jump reach either shore.
            recovery.extend([(left, 875, right - left, 240), (left, 783, 170, 35),
                             (left, 695, 80, 35), (right - 170, 783, 170, 35), (right - 80, 695, 80, 35)])
            bridges.append(station(f"Bridge{i:02}", "Losas del puente de cristal", left - 300, 600,
                                   (left, 600, right - left, 62)))
        elif shape == "gap":
            left, right = x + 1180, x + 1860
            ground.extend([(x, 600, left - x, 520), (right, 600, x + width - right, 520)])
            shelves.extend([(left + 88, 625, 165, 49), (left + 326, 556, 178, 52)])
            recovery.extend([(left, 875, right - left, 240), (left, 784, 160, 36),
                             (left, 694, 80, 37), (right - 160, 784, 160, 36), (right - 80, 694, 80, 36)])
        else:
            ground.append((x, 600, width, 520))

        crest = None
        if shape in ("stairs", "high", "double", "bridgehigh"):
            crest = stairs(x + (1790 if shape == "bridgehigh" else 1060))
        elif shape in ("lift", "liftgate", "doublelift"):
            crest = lift(f"Lift{i:02}", name, x + 1180, 245 if number < 3 else 215)

        stations = []
        end = x + width - 190
        if shape in ("solo", "double", "doublelift"):
            stations.append(station(f"Target{i:02}A", "Losas del estrato bajo", x + (1400 if shape == "solo" else 735), 600,
                                    (end, 550, 55, 55)))
        if shape in ("high", "double", "liftgate", "doublelift", "bridgehigh"):
            stations.append(station(f"Target{i:02}B", "Losas de la terraza", *crest, (end, 550, 55, 55)))
        if stations:
            gates.append(resource(f"Gate{i:02}", "5", gate_id=f'&"{prefix}_porton_{i:02}"',
                                  display_name=quote(name), position=vec("Vector2", (end, 600)),
                                  stations=references("3", stations)))
        if i in key_rooms:
            keys.append((end + 108, 550))
        if i in crystal_rooms:
            if number == 1:
                shelves.append((x + 425, 515, 220, 54))
                crystals.append((x + 530, 468))
            else:
                start = x + width - 750
                shelves.extend([(start, 515, 155, 45), (start + 172, 424, 150, 45)])
                if number == 2:
                    crystals.append((start + 245, 380))
                else:
                    shelves.append((start + 341, 313, 146, 44))
                    crystals.append((start + 410, 266))

        if i not in (0, 1, 4, 8, 12, 15):
            # Stations have clear sightlines and recovery landing areas.
            p = x + 480
            enemies.append((p, 600, p - 90, p + 120))
            kinds.append("goteron")
        if number >= 2 and i in (5, 9, 13):
            p = x + 2100
            enemies.append((p, 392, p - 140, p + 155))
            kinds.append("noctilo")
        if i in (0, 4, 8, 12):
            objects.append((x + 390, 574, 1))
        x += width

    fields = {
        "script": 'ExtResource("1")', "level_id": quote(f"world_05_level_{number:02}"),
        "world_id": '"world_05"', "level_number": str(number), "display_name": quote("Cuevas de Cristal"),
        "subtitle": quote(title), "music_stream": 'ExtResource("6")', "width": str(float(x)),
        "spawn": "Vector2(180, 600)", "goal": vec("Vector2", (x - 220, 600)),
        "checkpoint": vec("Vector2", faroles[0]), "checkpoints": array("Vector2", faroles),
        "key_definition": 'ExtResource("2")', "key_positions": array("Vector2", keys),
        "ground_sections": array("Rect2", ground), "raised_platforms": array("Rect2", shelves),
        "recovery_platforms": array("Rect2", recovery), "enemy_spawns": array("Vector4", enemies),
        "enemy_kinds": f"Array[String]({quote(kinds)})", "object_spawns": array("Vector3", objects),
        "crystal_positions": array("Vector2", crystals), "region_starts": array("Vector2", starts),
        "region_names": f"Array[String]({quote([name for name, *_ in rooms])})",
        "bridges": references("3", bridges), "root_gates": references("5", gates),
        "moving_platforms": references("4", platforms),
        "secret_grove": "Vector2(-1, -1)", "canopy_secret": "Vector2(-1, -1)",
        "route_hints": "{" + ", ".join(f"{at}: {quote(hint)}" for at, hint in hints.items()) + "}",
    }
    external = (
        ("Script", "game/features/levels/level_definition.gd"),
        ("Resource", "game/features/levels/keys/definitions/cristal.tres"),
        ("Script", "game/features/levels/mechanisms/root_bridge_definition.gd"),
        ("Script", "game/features/levels/mechanisms/moving_platform_definition.gd"),
        ("Script", "game/features/levels/mechanisms/root_gate_definition.gd"),
        ("AudioStream", "game/assets/audio/music/world_05.ogg"),
    )
    header = f'[gd_resource type="Resource" script_class="ForestLevelDefinition" load_steps={7 + len(subresources)} format=3]\n\n'
    header += "".join(f'[ext_resource type="{kind}" path="res://{path}" id="{i}"]\n'
                      for i, (kind, path) in enumerate(external, 1))
    return header + "\n" + "".join(subresources) + "[resource]\n" + "".join(f"{key} = {value}\n" for key, value in fields.items())

APPROVED_SECRETS = (
    ("Hueco de mica", "Junto al primer farol, en la repisa de mica.",
     "Salirse del sendero en el borde de la repisa por una abertura baja.",
     "Agacharse bajo un resalte de cristal y recoger hojas.",
     "Hojas de colección permanente.", "Volver al sendero por peldaños anchos.",
     "Farol mineral de mica al comienzo del entrante."),
    ("Geoda hendida", "Después del segundo farol, en una galería lateral alta.",
     "Subir por peldaños de piedra a la entrada de la galería.",
     "Pisar las dos placas de cristal en el orden grabado para desplegar el mismo puente de retorno y cruzar hasta el cristal intermedio.",
     "Un cristal intermedio opcional.", "Descender por un tramo bajo al sendero principal.",
     "Geoda partida sobre el inicio de la subida."),
    ("Refugio de amatista", "Después del tercer farol, bajo la última terraza de la geoda.",
     "Bajar por una abertura a un bolsillo lateral situado bajo la terraza.",
     "Subir en una plataforma, saltar entre dos repisas visibles y alcanzar un cristal máximo.",
     "Un cristal máximo opcional.", "Volver al camino por una rampa.",
     "Amatista facetada al lado de la abertura."),
)
DESIGN_ACTIONS = {
    "walk": (["exploracion"], "Moverse por terreno firme, observar el siguiente reto y recoger hojas si se desea."),
    "stairs": (["doble_salto"], "Ganar altura en tres peldaños visibles o conservar el camino a nivel del suelo."),
    "solo": (["losas_de_eco"], "Aprender la secuencia de pisadas desde suelo firme."),
    "bridge": (["pasarela_de_resonancia"], "Pisar las losas de la orilla en el orden grabado, cruzar y volver por el mismo puente."),
    "bridgehigh": (["pasarela_de_resonancia", "losas_de_eco"], "Cruzar el puente de resonancia, subir tres peldaños y activar las losas elevadas."),
    "high": (["doble_salto", "losas_de_eco"], "Subir los peldaños y tocar las notas de la terraza ancha."),
    "double": (["dos_ecos"], "Completar las notas del estrato bajo y las notas de la terraza antes de cruzar."),
    "lift": (["troncos_viajeros"], "Probar el ascenso en plataforma móvil desde terreno seguro."),
    "liftgate": (["troncos_viajeros", "losas_de_eco"], "Tomar la plataforma, saltar a la terraza y abrir el paso."),
    "doublelift": (["dos_ecos", "troncos_viajeros"], "Activar una marca baja, subir y acertar a la segunda desde la plataforma de tiro."),
    "gap": (["doble_salto"], "Cruzar el hueco con dos apoyos visibles y repisas de retorno a las orillas."),
}


def make_design(number, plan):
    title, rooms, key_rooms, crystal_rooms = plan
    name, location, entrance, action, prize, exit_route, totem = APPROVED_SECRETS[number - 1]
    segments = []
    # El objetivo se registra como presupuesto previsto de autoría, no como una medición.
    weights = {"walk": 0.6, "stairs": 0.9, "gap": 1.1, "solo": 1.1, "high": 1.3, "bridge": 1.25,
               "double": 1.55, "lift": 1.1, "liftgate": 1.55, "bridgehigh": 1.6, "doublelift": 1.75}
    total = sum(weights[shape] for _, _, shape in rooms)
    for i, (room_name, _, shape) in enumerate(rooms):
        budget = weights[shape] / total
        actions, purpose = DESIGN_ACTIONS[shape]
        segments.append({"id": f"tramo_{i+1:02}", "nombre": room_name, "principal": True,
                         "minutos_estimados": [round(18.10 * budget, 3), round(21.90 * budget, 3)],
                         "dinamicas": actions, "proposito": purpose})
    segments.append({"id": "secreto_cristal", "nombre": name, "principal": False,
                     "minutos_estimados": [1.0, 2.0], "dinamicas": ["exploracion"], "proposito": action})
    difficulty = ["inicial", "intermedia", "maxima"][number - 1]
    prefix = f"cuevas_{number:02}"
    id_base = f"world_05_level_{number:02}"
    return {
        "schema_version": 2, "tipo": "nivel", "id": id_base, "nombre": title, "estado": "ampliacion",
        "fuentes": [{"ruta": "docs/worlds/world_05.md", "revision": "world_05_main_routes",
                     "observacion": "Ruta principal recorrida en Godot; ubicación y actividad del secreto aprobadas."}],
        "mundo_id": "world_05", "categoria": "aventura", "orden": number,
        "desbloqueo_requiere": [] if number == 1 else [f"world_05_level_{number-1:02}"],
        "dinamicas_nuevas_obligatorias": [],
        "segmentos": segments,
        "llaves": [{"ranura": i + 1, "segmento_id": f"tramo_{room+1:02}",
                    "obtencion": "Cruzar el portón al completar sus ecos y recoger la llave por contacto."}
                   for i, room in enumerate(key_rooms)],
        "salida": {"condicion": "tres_llaves", "descripcion": "Puerta de cristal al final del último tramo.",
                   "retorno_objetivos_pendientes": True},
        "puntos_control": [{"id": f"{prefix}_farol_{i}", "despues_de_segmento_id": f"tramo_{i*4:02}",
                            "restaura_vidas": False} for i in range(1, 4)],
        "intervalo_maximo_faroles_minutos": 7.0,
        "duracion": {"minimo_primera_partida_minutos": 15, "objetivo_minutos": [18, 22], "estado": "estimada", "muestras": []},
        "persistencia": {
            "al_morir": "Volver al farol sin borrar las llaves; restaura lo resuelto antes y rearma lo posterior.",
            "al_cerrar": "Guardar la colección y la victoria; el intento activo no guarda posición.",
            "al_rejugar": "Volver a disponer de las llaves del intento sin duplicar la colección.",
            "al_activar_punto_control": "Guardar reaparición y progreso sin cambiar las vidas ni su máximo.",
        },
        "accesibilidad": {
            "senales_no_solo_color": "Rotura facetada, puente que cambia su forma y orillas con apoyo.",
            "equivalencia_visual_sonora": "Abrir el mecanismo y dejar visible la ruta aunque no se oiga el impacto.",
            "legibilidad_movil": "Asomos visibles desde zonas firmes; comprobar arte en móvil físico.",
            "ajustes_control": "Conservar controles táctiles configurables, teclado y mando.",
        },
        "validacion": {
            "funcional": ["Cargar y recorrer en Godot la ruta principal mediante saltos y pisadas reales."],
            "jugando": ["Pendiente duración de primera partida y revisión física de Android y Windows."],
            "evidencias": ["tools/tests/test_world_05_routes.gd"],
        },
        "zonas_secretas": [{
            "id": "secreto_cristal", "segmento_id": "secreto_cristal", "opcional": True, "ubicacion": location,
            "entrada": entrance, "actividad": action, "recompensa": prize, "salida": exit_route,
            "totem": {"ubicacion": "Al comienzo de la entrada, visible desde el camino.", "aspecto": totem,
                      "pista": "Forma distinta y posición junto al acceso, sin rótulo flotante."},
            "validacion_usuario": {
                "estado": "validada", "fecha": "2026-12-18" if number == 2 else "2026-12-12",
                "decision": "Sí, pon las placas de cristal" if number == 2 else "Apruebo los secretos de los seis mundos",
                **({"mensaje": "Sentinel_c8ff134fd580819181b9b467b6d117da"} if number == 2 else {}),
                "ubicacion_validada": location, "actividad_validada": action,
            },
        }],
        "coleccionables": [{"id": f"{prefix}_cristal_{i}", "dificultad": difficulty, "opcional": True,
                            "segmento_id": f"tramo_{room+1:02}", "obtencion": "Subir a las repisas opcionales del tramo.",
                            "recompensa": "Cristal de colección sin efecto en el acceso a la salida.",
                            "persistencia": "Guardar una sola vez por ID de nivel y coordenadas."}
                           for i, room in enumerate(crystal_rooms, 1)],
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="fail if checked-in resources differ")
    args = parser.parse_args()
    for number, plan in enumerate(LEVELS, 1):
        output = DEST / f"level_{number:02}.tres"
        source = make_level(number, plan)
        if args.check:
            if output.read_text(encoding="utf-8") != source:
                raise SystemExit(f"Out of date: {output}")
        else:
            output.write_text(source, encoding="utf-8")
        design = ROOT / f"docs/niveles/world_05_level_{number:02}.json"
        design_source = json.dumps(make_design(number, plan), ensure_ascii=False, indent=2) + "\n"
        if args.check:
            if design.read_text(encoding="utf-8") != design_source:
                raise SystemExit(f"Out of date: {design}")
        else:
            design.write_text(design_source, encoding="utf-8")
        print(f"5-{number}: {plan[0]}, {len(plan[1])} rooms, 3 keys and 3 checkpoints")


if __name__ == "__main__":
    main()
