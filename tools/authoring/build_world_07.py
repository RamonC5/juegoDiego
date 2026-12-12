"""Generate the three authored Islas del Cielo routes, not their pending secrets."""
from dataclasses import dataclass
import json
from pathlib import Path

from build_forest_level import array

ROOT = Path(__file__).resolve().parents[2]
FLOOR = 600
DESTINATION = ROOT / "game/data/worlds/world_07"


@dataclass(frozen=True)
class Region:
    name: str
    kind: str
    span: int
    height: int = 0


# Lengths and height changes are authored independently. Entries 5, 9 and 13
# have a safe approach at their left edge; the farol itself is before the puzzle.
COURSES = (
    ("Las terrazas del amanecer", (
        Region("El prado suspendido", "practice", 2750, 130),
        Region("La primera azotea", "ledges", 2510, 140),
        Region("Llave del nido", "stairs_key", 2750, 208),
        Region("El salto de la cometa", "hops", 2760, 30),
        Region("Mirador de las plumas", "shelf", 2350, 168),
        Region("Ascensor del nido alto", "lift", 2910, 238),
        Region("Las rocas levitantes", "hops", 2760, 44),
        Region("Llave de la torre de cuerda", "lift_key", 3000, 310),
        Region("Paseo de los arcos", "ledge_patrol", 2450, 120),
        Region("El puente de dos aerolitas", "relay", 3130),
        Region("El alero del alba", "ledges", 2500, 176),
        Region("Dos terrazas cortas", "stairs", 2690, 185),
        Region("La garganta del cielo", "hops", 2860, 52),
        Region("Llave del templete", "stairs_key", 2790, 242),
        Region("Bajada hacia las velas", "lift", 2890, 260),
        Region("Puerta entre nubes", "ledge_patrol", 2550, 126),
    )),
    ("El puente de los alisios", (
        Region("La ensenada de aire", "shelf", 2430, 125),
        Region("La estación de ensayo", "practice", 2700, 142),
        Region("Las dos barcas del viento", "relay", 3050, 28),
        Region("Llave de la torre partida", "lift_key", 3010, 307),
        Region("La senda de estelas", "hops", 2700, 49),
        Region("El vuelo del Nóctilo", "ledge_patrol", 2730, 152),
        Region("Los fondeaderos", "relay", 3160, 55),
        Region("Llave del cabo alto", "stairs_key", 2800, 256),
        Region("El paso del alisio", "hops", 2860, 60),
        Region("El embarcadero doble", "relay", 3150, 58),
        Region("Dos balcones mirándose", "diagonal", 3260, 293),
        Region("Descanso del globo", "ledges", 2540, 135),
        Region("El islote de la campana", "relay", 3170, 46),
        Region("Llave de la proa celeste", "diagonal_key", 3270, 324),
        Region("Las últimas estelas", "hops", 2820, 70),
        Region("Puerta de las veletas", "shelf", 2530, 160),
    )),
    ("La cornisa del firmamento", (
        Region("Los jardines altos", "ledge_patrol", 2750, 160),
        Region("El balcón inclinado", "diagonal", 3250, 270),
        Region("Prueba del gran arco", "hops", 2830, 66),
        Region("Llave de la corona baja", "double_key", 3450, 342),
        Region("El refugio de remolinos", "ledges", 2600, 135),
        Region("Cruce sobre el océano de nubes", "relay", 3220, 80),
        Region("Los dos contrafuertes", "double", 3400, 320),
        Region("Llave del campanario de vuelo", "diagonal_key", 3280, 355),
        Region("Los jardines colgantes", "hops", 2910, 72),
        Region("La travesía de los faros", "relay", 3230, 76),
        Region("El ascenso del observatorio", "double", 3480, 359),
        Region("El patio de los picachos", "ledge_patrol", 2710, 180),
        Region("Las últimas dos naves", "relay", 3210, 73),
        Region("Llave del meridiano", "double_key", 3490, 396),
        Region("La cornisa del norte", "diagonal", 3300, 331),
        Region("Puerta del firmamento", "stairs", 2760, 205),
    )),
)


def build(level_number, title, course):
    ground, ledges, ridges = [], [], []
    moves, keys, crystals, enemies, objects = [], [], [], [], []
    hints, starts, names = {}, [], []
    cursor = 0
    crystal_regions = {1: {1, 5, 10}, 2: {5, 10, 14}, 3: {6, 10, 14}}[level_number]
    checkpoints = []

    for idx, seg in enumerate(course):
        x, stop = cursor, cursor + seg.span
        names.append(seg.name)
        starts.append((x, FLOOR))
        if idx in (4, 8, 12):
            checkpoints.append((x + 170, FLOOR))
        shape = seg.kind.removesuffix("_key")
        key_here = seg.kind.endswith("_key")
        top = FLOOR

        def deck(start, end, width, travel, label, wait=2.65):
            moves.append((label, (x + start[0], start[1]), (x + end[0], end[1]), width, travel, wait))

        if shape == "hops":
            left, right = x + 880, x + 2250
            ground += [(x, FLOOR, left - x, 370), (right, FLOOR, stop - right, 370)]
            # Every landing and opposite bank are visible, with broad tops.
            for off, y, w in [(1040, 620 - seg.height, 235),
                              (1440, 600 - seg.height, 240),
                              (1840, 622 - seg.height // 2, 255)]:
                ledges.append((x + off, y, w, 46))
            top = 600 - seg.height
        elif shape == "relay":
            left, mid_l, mid_r, right = 820, 1480, 1800, 2460
            ground += [(x, FLOOR, left, 370), (x + mid_l, FLOOR, mid_r - mid_l, 270),
                       (x + right, FLOOR, stop - x - right, 370)]
            deck((left + 156, 615), (mid_l - 156, 615), 236, 2.45 + seg.height / 100, "Aerolita de poniente")
            deck((mid_r + 156, 615), (right - 156, 615), 236, 2.70 + seg.height / 100, "Aerolita de levante")
        else:
            ground.append((x, FLOOR, seg.span, 370))

        if shape in ("lift", "diagonal", "double"):
            left, right = 1270, 2180
            top = FLOOR - seg.height
            ridges.append((x + left, top, right - left, FLOOR - top))
            diagonal = 150 if shape == "diagonal" else 0
            deck((left - 168 - diagonal, 585), (left - 164, top + 35), 237, 2.9 + level_number * .18, "Subida de barlovento")
            deck((right + 168 + diagonal, 585), (right + 164, top + 35), 237, 3.1 + level_number * .18, "Bajada de sotavento")
            if shape == "double":
                # Accessible high landing after the lift, not a bypass of the climb.
                ledges += [(x + 1520, top - 75, 235, 34), (x + 1814, top - 132, 220, 34)]
            if key_here:
                keys.append((x + 1700, top - 50))
        elif shape == "stairs":
            top = FLOOR - seg.height
            step = seg.height // 3
            ledges += [(x + 900, FLOOR - step, 246, 40), (x + 1220, FLOOR - step * 2, 256, 37),
                       (x + 1550, top, 319, 40), (x + 1950, FLOOR - step * 2, 273, 35),
                       (x + 2300, FLOOR - step, 245, 40)]
            if key_here:
                keys.append((x + 1690, top - 47))
        elif shape in ("ledges", "ledge_patrol", "shelf", "practice"):
            top = FLOOR - seg.height
            ledges += [(x + 960, 525, 240, 40), (x + 1290, top, 318, 44),
                       (x + 1755, top + 55, 272, 42)]
            if shape == "practice":
                deck((820, 462), (1300, 462), 220, 2.9, "Ensayo sobre suelo firme")
        if idx in crystal_regions:
            if shape in ("lift", "diagonal", "double"):
                extra = 42 + level_number * 21
                # A higher shelf increases the challenge by adventure number. Do
                # not place it inside the stair column of the double altitude route.
                shelf_x = 1970 if shape != "double" else 1610
                shelf_y = top - extra if shape != "double" else top - 149
                ledges.append((x + shelf_x, shelf_y, 167, 30))
                crystals.append((x + shelf_x + 82, shelf_y - 42))
            elif shape == "hops":
                crystals.append((x + 1560, top - 51))
            else:
                crystals.append((x + 1440, top - 42))

        if shape not in ("practice", "relay"):
            enemies.append((x + 660, FLOOR, x + 570, x + 760, "moflete"))
            if shape in ("hops", "ledge_patrol") and (level_number >= 2 or idx > 7):
                enemies.append((x + 1525, 420, x + 1020, x + 2080, "noctilo"))
            objects.append((x + 480, FLOOR - 26, 2))
        if shape == "relay" and level_number == 3:
            enemies.append((x + 2110, 449, x + 1750, x + 2390, "noctilo"))
        if idx == 0:
            hints[x + 450] = "Prueba el salto y el segundo impulso sobre la isla ancha antes de cruzar."
        elif shape == "hops":
            hints[x + 710] = "Mira la siguiente roca antes de saltar. Tienes suelo firme para descansar entre saltos."
        elif shape == "relay":
            hints[x + 620] = "Viaja en la aerolita, baja en el islote y espera la siguiente cubierta."
        elif shape in ("lift", "diagonal", "double"):
            hints[x + 725] = "Sube cuando la cubierta esté abajo. Salta al balcón cuando la plataforma pare arriba."
        cursor = stop

    goal = (cursor - 190, FLOOR)
    hints[cursor - 620] = "Las tres llaves de plumas abren la puerta. Las hojas y los cristales son opcionales."
    assert len(keys) == len(checkpoints) == len(crystals) == 3
    assert len(course) == 16

    header = f"""[gd_resource type="Resource" script_class="ForestLevelDefinition" load_steps={5 + len(moves)} format=3]

[ext_resource type="Script" path="res://game/features/levels/level_definition.gd" id="1_level"]
[ext_resource type="Resource" path="res://game/features/levels/keys/definitions/plumas.tres" id="2_keys"]
[ext_resource type="Script" path="res://game/features/levels/mechanisms/moving_platform_definition.gd" id="3_move"]
[ext_resource type="AudioStream" path="res://game/assets/audio/music/bosque_esmeralda.ogg" id="4_music"]
"""
    refs = []
    for no, (label, start, end, width, travel, wait) in enumerate(moves, 1):
        ref = f"Platform{no:02}"
        refs.append(f'SubResource("{ref}")')
        header += f"""
[sub_resource type="Resource" id="{ref}"]
script = ExtResource("3_move")
platform_id = &"cielo_{level_number:02}_plataforma_{no:02}"
display_name = {json.dumps(label, ensure_ascii=False)}
start_position = Vector2{start}
end_position = Vector2{end}
width = {float(width)}
travel_seconds = {float(travel):.2f}
stop_seconds = {float(wait):.2f}
"""
    attrs = {
        "script": 'ExtResource("1_level")', "level_id": f'"world_07_level_{level_number:02}"',
        "world_id": '"world_07"', "display_name": '"Islas del Cielo"',
        "subtitle": json.dumps(title, ensure_ascii=False), "level_number": str(level_number),
        "music_stream": 'ExtResource("4_music")', "width": str(float(cursor)),
        "goal": f"Vector2{goal}", "checkpoints": array("Vector2", checkpoints),
        "ground_sections": array("Rect2", ground), "raised_platforms": array("Rect2", ledges),
        "recovery_platforms": array("Rect2", ridges),
        "enemy_spawns": array("Vector4", [enemy[:4] for enemy in enemies]),
        "enemy_kinds": "Array[String](" + json.dumps([enemy[4] for enemy in enemies]) + ")",
        "object_spawns": array("Vector3", objects), "crystal_positions": array("Vector2", crystals),
        "key_definition": 'ExtResource("2_keys")', "key_positions": array("Vector2", keys),
        "region_starts": array("Vector2", starts),
        "region_names": "Array[String](" + json.dumps(names, ensure_ascii=False) + ")",
        "moving_platforms": 'Array[ExtResource("3_move")]([' + ", ".join(refs) + "])",
        "route_hints": "{" + ", ".join(f"{at}: {json.dumps(msg, ensure_ascii=False)}"
                                      for at, msg in hints.items()) + "}",
    }
    target = DESTINATION / f"level_{level_number:02}.tres"
    target.write_text(header + "\n[resource]\n" + "".join(f"{k} = {v}\n" for k, v in attrs.items()),
                      encoding="utf-8")


if __name__ == "__main__":
    for number, (title, course) in enumerate(COURSES, 1):
        build(number, title, course)
