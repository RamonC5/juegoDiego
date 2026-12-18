"""Generate the main route and cave entrance of Coral 2-3."""
import json

from build_coral_level_02 import ROOT, STEP, SURFACE
from build_forest_level import array

TITLE = "El faro de las mareas"
CAVE_REGION = 8
CAVE_LEFT = 960
CAVE_RIGHT = 2490
REGIONS = (
    ("La playa del faro", "terrace"), ("Ensayo de relevos", "practice"),
    ("El primer canal doble", "relay"), ("Las terrazas de la escollera", "key"),
    ("El paseo de las conchas", "terrace"), ("La garganta de espuma", "relay"),
    ("El muelle elevado", "ridge"), ("La llave de la linterna", "key"),
    ("El camino de las pozas", "terrace"), ("Las dos orillas", "relay"),
    ("La torre baja", "ridge"), ("La playa del resguardo", "terrace"),
    ("La llave del arrecife", "key"), ("La última marea", "relay"),
    ("El ascenso del faro", "ridge"), ("La puerta del faro", "terrace"),
)


def build():
    ground, ledges, ridges, keys, crystals, enemies, objects, platforms = ([] for _ in range(8))
    for index, (name, shape) in enumerate(REGIONS):
        x = index * STEP
        if shape == "relay":
            left, right = x + 880, x + 2600
            island_start, island_end = x + 1570, x + 1900
            ground.extend([(x, SURFACE, left - x, 520),
                           (island_start, SURFACE, island_end - island_start, 520),
                           (right, SURFACE, x + STEP - right, 520)])
            for shore_a, shore_b in ((left, island_start), (island_end, right)):
                platforms.append((name, (shore_a + 135, 615), (shore_b - 135, 615), 240, 2.7))
        elif index == CAVE_REGION:
            ground.extend([(x, SURFACE, CAVE_LEFT, 520),
                           (x + CAVE_RIGHT, SURFACE, STEP - CAVE_RIGHT, 520)])
        else:
            ground.append((x, SURFACE, STEP, 520))
        if shape in ("key", "ridge"):
            left, right, top = x + 1340, x + 2110, 230 if index < 8 else 185
            ridges.append((left, top, right - left, SURFACE - top))
            for shaft in (left - 164, right + 164):
                platforms.append((name, (shaft, 585), (shaft, top + 35), 240, 3.2))
            if shape == "key":
                keys.append((x + 1710, top - 48))
            if index in (6, 10, 14):
                ledges.extend([(x + 1660, top - 100, 158, 45), (x + 1880, top - 185, 172, 44)])
                crystals.append((x + 1960, top - 232))
        elif shape in ("terrace", "practice") and index != CAVE_REGION:
            ledges.extend([(x + 990, 510, 250, 57), (x + 1330, 424, 290, 63),
                           (x + 1740, 349, 280, 60), (x + 2220, 475, 280, 64)])
            if shape == "practice":
                platforms.extend([(name, (x + 880, 462), (x + 1420, 462), 240, 2.7),
                                  (name, (x + 1880, 462), (x + 2420, 462), 240, 2.7)])
        if index != 1:
            enemies.append((x + 670, SURFACE, x + 535, x + 790))
        if index % 2:
            enemies.append((x + 2930, SURFACE, x + 2800, x + 3090))
        objects.append((x + 448, 574, 4 if index % 2 else 1))
    checkpoints = [(index * STEP + 140, SURFACE) for index in (4, 8, 12)]
    goal = (len(REGIONS) * STEP - 210, SURFACE)
    # La llave de ranura 0 se recoge buceando, no en la terraza original.
    keys[0] = (9250, 920)

    header = f"""[gd_resource type="Resource" script_class="ForestLevelDefinition" load_steps={5 + len(platforms)} format=3]

[ext_resource type="Script" path="res://game/features/levels/level_definition.gd" id="1_level"]
[ext_resource type="Resource" path="res://game/features/levels/keys/definitions/coral.tres" id="2_keys"]
[ext_resource type="Script" path="res://game/features/levels/mechanisms/moving_platform_definition.gd" id="3_platform"]
[ext_resource type="AudioStream" path="res://game/assets/audio/music/bosque_esmeralda.ogg" id="4_music"]
"""
    refs = []
    for index, (name, start, end, width, travel) in enumerate(platforms, 1):
        resource_id = f"Platform{index:02}"
        refs.append(f'SubResource("{resource_id}")')
        header += f"""
[sub_resource type="Resource" id="{resource_id}"]
script = ExtResource("3_platform")
platform_id = &"coral_03_platform_{index:02}"
display_name = {json.dumps(name, ensure_ascii=False)}
start_position = Vector2{start}
end_position = Vector2{end}
width = {float(width)}
travel_seconds = {travel}
stop_seconds = 2.5
"""
    hints = {
        STEP + 420: "Ensaya sobre la arena: viaja en una balsa, baja y espera a la siguiente.",
        2 * STEP + 630: "Las dos corrientes son distintas. Usa el islote para descansar y bucea en el segundo canal: la llave está abajo.",
        3 * STEP + 940: "La escollera te deja cruzar sobre las olas. Si no llevas la primera llave, búscala bajo el segundo canal.",
        CAVE_REGION * STEP + 700: "El tótem marca una cueva lateral. El camino del faro sigue por encima.",
        15 * STEP + 900: "Las tres llaves abren la salida. Los cristales son opcionales.",
    }
    fields = {
        "script": 'ExtResource("1_level")', "level_id": '"world_02_level_03"',
        "world_id": '"world_02"', "display_name": '"Costa de Coral"',
        "subtitle": json.dumps(TITLE, ensure_ascii=False), "level_number": "3",
        "music_stream": 'ExtResource("4_music")', "width": str(float(len(REGIONS) * STEP)),
        "secret_grove": f"Vector2({CAVE_REGION * STEP + CAVE_LEFT}, {SURFACE})",
        "goal": f"Vector2{goal}", "checkpoints": array("Vector2", checkpoints),
        "ground_sections": array("Rect2", ground), "raised_platforms": array("Rect2", ledges),
        "recovery_platforms": array("Rect2", ridges), "enemy_spawns": array("Vector4", enemies),
        "enemy_kinds": "Array[String](" + json.dumps(["goteron"] * len(enemies)) + ")",
        "object_spawns": array("Vector3", objects), "crystal_positions": array("Vector2", crystals),
        "key_definition": 'ExtResource("2_keys")', "key_positions": array("Vector2", keys),
        "region_starts": array("Vector2", [(i * STEP, SURFACE) for i in range(len(REGIONS))]),
        "region_names": "Array[String](" + json.dumps([name for name, _ in REGIONS], ensure_ascii=False) + ")",
        "moving_platforms": 'Array[ExtResource("3_platform")]([' + ", ".join(refs) + "])",
        "route_hints": "{" + ", ".join(f"{x}: {json.dumps(hint, ensure_ascii=False)}"
                                      for x, hint in hints.items()) + "}",
    }
    target = ROOT / "game/data/worlds/world_02/level_03.tres"
    target.write_text(header + "\n[resource]\n" + "".join(f"{k} = {v}\n" for k, v in fields.items()),
                      encoding="utf-8")


if __name__ == "__main__":
    build()
