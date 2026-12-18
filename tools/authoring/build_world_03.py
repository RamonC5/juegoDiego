"""Generate three deliberately sequenced main routes for Ruinas del Sol."""
import json
from pathlib import Path
from build_forest_level import array

ROOT = Path(__file__).resolve().parents[2]
STEP = 3150
TITLES = ["El patio de los relojes", "Las galerías del mediodía", "El templo del último rayo"]
ROUTES = [
    [
        ("El umbral de las columnas", "terrace"), ("La arcada baja", "crawl"),
        ("La primera cara del reloj", "single"), ("La llave de la escalinata", "key_steps"),
        ("El patio del primer farol", "patrol"), ("La hornacina inclinada", "stones"),
        ("La puerta de las dos sombras", "double"), ("El canal seco", "steps_gap"),
        ("La llave del pórtico", "key_lift"), ("La cornisa de las vasijas", "terrace"),
        ("La escalera del arquero", "single_high"), ("El paseo de los pilares", "stones"),
        ("La plaza del último farol", "patrol"), ("Los dos arcos", "crawl_pair"),
        ("La llave de la torre", "key_steps"), ("La puerta orientada al sol", "terrace"),
    ],
    [
        ("El patio de las losas", "practice_lift"), ("El arco de las estelas", "crawl_pair"),
        ("La llave del mirador", "key_lift"), ("La puerta de cantera", "double_high"),
        ("El primer refugio", "patrol"), ("El hueco de la cantera", "slab_gap"),
        ("Las cubiertas desiguales", "steps_gap"), ("La galería de los heliostatos", "double"),
        ("La llave de la bóveda", "key_steps"), ("La cornisa del mediodía", "single_high"),
        ("El giro del canal", "split_gap"), ("El patio de las estatuas", "stones"),
        ("El refugio de la linterna", "patrol"), ("La arcada quebrada", "crawl_pair"),
        ("La llave del balcón", "key_lift"), ("La salida del mediodía", "terrace"),
    ],
    [
        ("La antesala de las marcas", "single_high"), ("El arco de entrada", "crawl_pair"),
        ("El pozo del contrapeso", "split_gap"), ("La llave del portal", "key_steps"),
        ("La explanada interior", "patrol"), ("La bóveda de los reflejos", "double_high"),
        ("La plataforma del reloj", "slab_gap"), ("El arco invertido", "crawl_pair"),
        ("La llave de la nave", "key_lift"), ("La galería de las dos orillas", "split_gap"),
        ("El paseo de las estelas", "stones"), ("La puerta del ocaso", "double_high"),
        ("El farol de la rampa", "patrol"), ("El patio del último rayo", "slab_gap"),
        ("La llave del templo", "key_lift"), ("El gran círculo solar", "terrace"),
    ],
]


def quote(text):
    return json.dumps(text, ensure_ascii=False)


def vec(kind, values):
    return f"{kind}({', '.join(map(str, values))})"


def build(number):
    route = ROUTES[number - 1]
    sub, gates, platforms = [], [], []
    ground, elevated, solid = [], [], []
    keys, crystals, enemies, kinds, weapons = [], [], [], [], []
    hints = {}

    def block(ref, script, **fields):
        sub.append(f'[sub_resource type="Resource" id="{ref}"]\nscript = ExtResource("{script}")\n' +
                   ''.join(f"{key} = {value}\n" for key, value in fields.items()))
        return ref

    def lift(index, n, title, start, end, width=225, secs=2.8):
        ref = f"Losa{index:02}{n}"
        return block(ref, "4_move", platform_id=f'&"ruinas_{number:02}_{index:02}_{n}"',
                     display_name=quote(title), start_position=vec("Vector2", start),
                     end_position=vec("Vector2", end), width=f"{width}.0",
                     travel_seconds=secs, stop_seconds=2.6)

    def staircase(x, y0=515, size=275, n=3):
        for j in range(n):
            elevated.append((x + j * 200, y0 - j * 78, size + (115 if j == n - 1 else 0), 52))
        return x + (n - 1) * 200, y0 - (n - 1) * 78

    def add_enemy(x, y, left, right, species):
        enemies.append((x, y, left, right))
        kinds.append(species)

    for i, (name, shape) in enumerate(route):
        x = i * STEP
        if shape == "steps_gap":
            ground.extend([(x, 600, 1290, 520), (x + 2110, 600, STEP - 2110, 520)])
            for pos, top, width in [(1350, 644, 170), (1560, 568, 185), (1770, 506, 192), (1940, 606, 170)]:
                elevated.append((x + pos, top, width, 64))
        elif shape in ("slab_gap", "split_gap"):
            if shape == "slab_gap":
                shores = [(1120, 2200)]
                ground.extend([(x, 600, 1120, 520), (x + 2200, 600, STEP - 2200, 520)])
            else:
                shores = [(1060, 1640), (1850, 2480)]
                ground.extend([(x, 600, 1060, 520), (x + 1640, 600, 210, 520),
                               (x + 2480, 600, STEP - 2480, 520)])
            for n, (left, right) in enumerate(shores):
                platforms.append(lift(i, n, name, (x + left + 140, 605),
                                      (x + right - 140, 605), width=240))
        else:
            ground.append((x, 600, STEP, 520))

        if shape in ("terrace", "stones"):
            staircase(x + 1040, n=(3 if shape == "terrace" else 2))
            elevated.append((x + 1980, 465, 390, 52))
            add_enemy(x + 2110, 465, x + 2040, x + 2300, "terron")
        elif shape in ("crawl", "crawl_pair"):
            # 66 px: the crouching 58 px body fits; its 96 px standing body cannot pass.
            arches = [(1260, 390)] if shape == "crawl" else [(1010, 310), (1810, 460)]
            for left, length in arches:
                solid.append((x + left, 120, length, 414))
            if shape == "crawl":
                hints[x + 1010] = "Agáchate y mantén el movimiento para cruzar por debajo de la piedra."
            else:
                elevated.append((x + 1420, 490, 260, 48))
        elif shape in ("single", "double", "single_high", "double_high"):
            stations = [(x + 1390, 600)]
            if shape in ("single_high", "double_high"):
                high_x, high_y = staircase(x + 960, n=2, size=430)
                stations = [(high_x + 60, high_y)]
            if shape in ("double", "double_high"):
                second_x, second_y = staircase(x + 1860, n=2, size=405)
                stations.append((second_x + 55, second_y))
            gate_x = x + 2835
            ids = []
            for n, (px, py) in enumerate(stations):
                ref = f"Diana{i:02}{n}"
                ids.append(block(ref, "3_target", mechanism_id=f'&"ruinas_{number:02}_diana_{i:02}_{n}"',
                                 display_name=quote("Pedal del heliostato"), bridge_rect=vec("Rect2", (gate_x, 550, 76, 80)),
                                 target_position=vec("Vector2", (px + 230, py - 68)),
                                 pine_position=vec("Vector2", (px, py - 26)),
                                 recovery_bounds=vec("Rect2", (px - 180, 90, 660, 920))))
            gate = f"Porton{i:02}"
            gates.append(block(gate, "5_gate", gate_id=f'&"ruinas_{number:02}_porton_{i:02}"',
                               display_name=quote("Portón de la cantera"), position=vec("Vector2", (gate_x, 600)),
                               stations='Array[ExtResource("3_target")]([' +
                               ", ".join(f'SubResource("{r}")' for r in ids) + "])"))
            hints[x + 760] = ("Aterriza sobre los dos pedales de bronce para alzar la compuerta."
                              if len(ids) == 2 else "Salta y aterriza sobre el pedal de bronce. El espejo abrirá el paso.")
        elif shape == "key_steps":
            top_x, top_y = staircase(x + 1190, n=3, size=326)
            keys.append((top_x + 110, top_y - 43))
            if number == 1:
                crystals.append((top_x + 256, top_y - 46))
            else:
                upper = top_y - (107 if number == 2 else 134)
                elevated.extend([(top_x + 194, upper, 202, 44),
                                 (top_x + 380, upper - 100, 198, 43)])
                crystals.append((top_x + (286 if number == 2 else 467), upper - (43 if number == 2 else 142)))
        elif shape in ("key_lift", "practice_lift"):
            top, left, right = 252 - (number - 1) * 35, x + 1440, x + 2080
            solid.append((left, top, right - left, 600 - top))
            for n, shaft in enumerate((left - 152, right + 153)):
                platforms.append(lift(i, n, name, (shaft, 586), (shaft, top + 32)))
            if shape == "key_lift":
                keys.append((x + 1720, top - 46))
                if number == 1:
                    crystals.append((x + 1925, top - 47))
                else:
                    elevated.extend([(x + 1730, top - 105, 200, 50),
                                     (x + 1950, top - 199, 193, 47)])
                    crystals.append((x + (1815 if number == 2 else 2025), top - (152 if number == 2 else 242)))
            hints[x + 1040] = "La losa sube al mirador. Puedes regresar por la losa del otro extremo."

        # Scuffle before each teaching area, not on checkpoints or precision landings.
        if shape not in ("patrol", "practice_lift") and (i < 3 or i % 2 == 0):
            add_enemy(x + 640, 600, x + 510, x + 785, "goteron")
        if shape in ("patrol", "terrace", "stones"):
            add_enemy(x + 795, 600, x + 640, x + 920, "terron")
            add_enemy(x + 2480, 600, x + 2350, x + 2650, "moflete")
        if number >= 2 and shape in ("steps_gap", "split_gap", "slab_gap"):
            add_enemy(x + 1550, 355, x + 1320, x + 1840, "noctilo")
        if i not in (0, 4, 8, 12) and "high" not in shape:
            weapons.append((x + 408, 574, 3 if i % 2 else 1))

    headings = f"""[gd_resource type="Resource" script_class="ForestLevelDefinition" load_steps={7 + len(sub)} format=3]

[ext_resource type="Script" path="res://game/features/levels/level_definition.gd" id="1_level"]
[ext_resource type="Resource" path="res://game/features/levels/keys/definitions/arenisca.tres" id="2_keys"]
[ext_resource type="Script" path="res://game/features/levels/mechanisms/root_bridge_definition.gd" id="3_target"]
[ext_resource type="Script" path="res://game/features/levels/mechanisms/moving_platform_definition.gd" id="4_move"]
[ext_resource type="Script" path="res://game/features/levels/mechanisms/root_gate_definition.gd" id="5_gate"]
[ext_resource type="AudioStream" path="res://game/assets/audio/music/world_03.ogg" id="6_music"]
"""
    def refs(script, names):
        return f'Array[ExtResource("{script}")]([' + ", ".join(f'SubResource("{name}")' for name in names) + "])"

    fields = {
        "script": 'ExtResource("1_level")', "level_id": quote(f"world_03_level_{number:02}"),
        "world_id": quote("world_03"), "display_name": quote("Ruinas del Sol"),
        "subtitle": quote(TITLES[number - 1]), "level_number": number,
        "music_stream": 'ExtResource("6_music")', "width": f"{len(route) * STEP}.0",
        "goal": vec("Vector2", (len(route) * STEP - 180, 600)),
        "ground_sections": array("Rect2", ground), "raised_platforms": array("Rect2", elevated),
        "recovery_platforms": array("Rect2", solid),
        "checkpoints": array("Vector2", [(i * STEP + 160, 600) for i in [4, 8, 12]]),
        "key_definition": 'ExtResource("2_keys")', "key_positions": array("Vector2", keys),
        "crystal_positions": array("Vector2", crystals), "object_spawns": array("Vector3", weapons),
        "enemy_spawns": array("Vector4", enemies), "enemy_kinds": "Array[String](" + quote(kinds) + ")",
        "region_starts": array("Vector2", [(i * STEP, 600) for i in range(len(route))]),
        "region_names": "Array[String](" + quote([name for name, _ in route]) + ")",
        "root_gates": refs("5_gate", gates), "moving_platforms": refs("4_move", platforms),
        "route_hints": "{" + ", ".join(f"{x}: {quote(hint)}" for x, hint in hints.items()) + "}",
    }
    assert len(keys) == len(crystals) == 3 and len(route) == 16
    path = ROOT / f"game/data/worlds/world_03/level_{number:02}.tres"
    path.write_text(headings + "\n" + "\n".join(sub) + "\n[resource]\n" +
                    "".join(f"{key} = {value}\n" for key, value in fields.items()), encoding="utf-8")


if __name__ == "__main__":
    for number in range(1, 4):
        build(number)
