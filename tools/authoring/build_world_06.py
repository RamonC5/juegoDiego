"""Generate Pantano de Raíces' three authored main routes, with secrets left gated."""
import json
from pathlib import Path

from build_forest_level import array, vec

ROOT = Path(__file__).resolve().parents[2]
DEST = ROOT / "game/data/worlds/world_06"

# Each entry is (landmark, route shape, length). Maps vary by encounter order and by
# geometry; features are placed relative to natural landmarks rather than a global grid.
ROUTES = (
    ("El primer manglar", (
        ("La orilla seca", "shelf", 2540), ("Las raíces de ensayo", "practice", 3700),
        ("La llave de la ribera", "key", 2980), ("El arroyo de troncos", "ferry", 3500),
        ("El vivero de musgo", "shelf", 2700), ("El puente de corteza", "bridge", 3380),
        ("La llave del vivero", "key", 3040), ("Las lianas gemelas", "vine", 3610),
        ("Los bancos de limo", "islets", 3400), ("El patio de los Terrones", "shelf", 2790),
        ("La llave de los mangles", "key", 3220), ("El portal de la ribera", "shelf", 2680),
    )),
    ("El muelle sumergido", (
        ("El muelle viejo", "ferry", 3530), ("Dosel de los pescadores", "shelf", 2640),
        ("La llave de los pilotes", "key", 3100), ("El cauce entre las raíces", "vine", 3770),
        ("Los troncos viajeros", "islets", 3360), ("El puente hundido", "bridge", 3520),
        ("La llave del embarcadero", "key", 3080), ("El remanso de los Nóctilos", "shelf", 2810),
        ("Dos orillas de manglar", "vine", 3680), ("La charca del desvío", "ferry", 3580),
        ("La llave de la dársena", "key", 3260), ("El portón del muelle", "bridge", 3520),
    )),
    ("El corazón del pantano", (
        ("Las raíces dobles", "bridge", 3550), ("La curva del agua oscura", "islets", 3370),
        ("La llave de los juncos", "key", 3170), ("El barranco de los mangles", "vine", 3700),
        ("Las terrazas de hongos", "shelf", 2980), ("El canal doble", "ferry", 3650),
        ("La llave del islote", "key", 3120), ("La bóveda de lianas", "vine", 3760),
        ("La plataforma de los líquenes", "islets", 3480), ("El puente de las dos orillas", "bridge", 3540),
        ("La llave del corazón", "key", 3310), ("El último manglar", "vine", 3790),
    )),
)
HINTS = {
    "practice": "Ensaya sobre la orilla seca: salta al nudo, trepa a mano y vuelve a saltar. Si sueltas la liana aquí, caes sobre arena firme.",
    "vine": "Salta al primer nudo desde la orilla. Balancea con el arrastre; cuando la liana avance, salta hacia la siguiente. La cadena funciona en los dos sentidos.",
    "bridge": "Lanza la piña a la diana para desplegar el puente. Si fallas, la piña vuelve. Bajo el puente hay raíces bajas de recuperación.",
    "islets": "Alterna saltos sobre raíces con descansos en las islas. Mira dónde vas a aterrizar antes de volver a saltar.",
    "ferry": "Deja de moverte al aterrizar en el tronco. Sus dos paradas permiten viajar en ambos sentidos.",
    "key": "Sube por las raíces escalonadas para coger la llave. Las repisas permiten bajar y regresar por el otro lado.",
}
quote = lambda value: json.dumps(value, ensure_ascii=False)


def build(number):
    title, regions = ROUTES[number - 1]
    sub, ground, raised, recovery = [], [], [], []
    enemy_spawns, kinds, objects, crystals, keys = [], [], [], [], []
    vines, moving, bridges, starts, names, checkpoints = [], [], [], [], [], []
    hints = {330: "PANTANO DE RAÍCES · Recoge las tres llaves. Los cristales y desvíos no abren la puerta."}
    x = 0

    def resource(identifier, script, **fields):
        sub.append(f'[sub_resource type="Resource" id="{identifier}"]\nscript = ExtResource("{script}")\n' +
                   ''.join(f"{key} = {value}\n" for key, value in fields.items()) + "\n")

    def refs(script, names):
        return f'Array[ExtResource("{script}")]([' + ', '.join(f'SubResource("{name}")' for name in names) + '])'

    def strip(start, end):
        ground.append((x + start, 600, end - start, 520))

    def guard(at, floor=600, interval=100, kind=None):
        enemy_spawns.append((x + at, floor, x + at - interval, x + at + interval))
        kinds.append(kind or ("terron" if (index + number) % 2 else "moflete"))

    for index, (name, shape, length) in enumerate(regions):
        starts.append((x, 600))
        names.append(name)
        if shape in HINTS:
            hints[x + 340] = HINTS[shape]
        if index in (3, 6, 9):
            checkpoints.append((x + 145, 600))
        if shape in ("practice", "vine"):
            if shape == "vine":
                strip(0, 1900)
                strip(3260, length)
            else:
                strip(0, length)
                raised.extend([(x + 1380, 520, 200, 58), (x + 1650, 455, 205, 58),
                               (x + 1990, 392, 245, 60), (x + 2390, 448, 250, 58)])
            vines.append((x, 0))
            guard(720)
        elif shape in ("ferry", "bridge"):
            left = (1290 if shape == "ferry" else 1640) + (index % 2) * 55
            right = left + (760 + 38 * number if shape == "ferry" else 430)
            strip(0, left)
            strip(right, length)
            if shape == "ferry":
                ident = f"Drift{index:02}"
                resource(ident, "4", platform_id=f'&"pantano_{number}_drift_{index}"',
                         display_name=quote(name), start_position=vec("Vector2", (x + left + 156, 615)),
                         end_position=vec("Vector2", (x + right - 156, 615)), width="240.0",
                         travel_seconds="3.15", stop_seconds="2.75")
                moving.append(ident)
            else:
                ident = f"Bridge{index:02}"
                resource(ident, "3", mechanism_id=f'&"pantano_{number}_bridge_{index}"', display_name=quote(name),
                         bridge_rect=vec("Rect2", (x + left, 600, 430, 72)),
                         pine_position=vec("Vector2", (x + left - 310, 574)),
                         target_position=vec("Vector2", (x + left - 70, 530)),
                         recovery_bounds=vec("Rect2", (x + left - 580, 80, 1100, 1000)))
                bridges.append(ident)
                recovery.extend([(x + left, 820, 430, 300),
                                 (x + left, 744, 142, 76), (x + right - 142, 744, 142, 76),
                                 (x + left, 672, 68, 72), (x + right - 68, 672, 68, 72)])
            guard(750)
            if length - right >= 625 and index != 11:
                guard(length - 380)
        elif shape == "islets":
            left = 1200 + 65 * (index % 2)
            right = left + 740
            strip(0, left)
            strip(right, length)
            raised.extend([(x + left + 64, 623, 156, 64), (x + left + 274, 560, 168, 70),
                           (x + left + 504, 612, 165, 66)])
            guard(725)
            guard(length - 480)
        elif shape == "key":
            strip(0, length)
            first = 970 + 100 * ((index + number) % 3)
            middle = first + 314
            top = middle + 325
            top_y = 375 - 20 * number
            raised.extend([(x + first, 508, 277, 56), (x + middle, 426 - 8 * number, 295, 59),
                           (x + top, top_y, 538, 72), (x + top + 566, 462, 240, 56)])
            keys.append((x + top + 115, top_y - 49))
            if number == 1:
                crystals.append((x + top + 635, 414))
            if number == 2:
                raised.append((x + top + 296, top_y - 118, 236, 54))
                crystals.append((x + top + 404, top_y - 168))
            if number == 3:
                raised.extend([(x + top + 255, top_y - 106, 185, 55),
                               (x + top + 467, top_y - 217, 180, 51)])
                crystals.append((x + top + 558, top_y - 265))
            guard(610)
            guard(length - 455)
        else:
            strip(0, length)
            high = 370 - 17 * (index % 2)
            raised.extend([(x + 915, 510, 225, 58), (x + 1220, 430, 293, 62),
                           (x + 1590, high, 305, 66), (x + 2055, 463, 267, 65)])
            guard(735)
            if index != 11:
                guard(length - 385)
            if number > 1 and index in (1, 4, 7):
                guard(1740, high - 95, 220, "noctilo")
        if shape != "practice" and index != 11:
            objects.append((x + 512, 574, (index + number) % 6))
        x += length

    fields = {
        'script': 'ExtResource("1")', 'level_id': quote(f"world_06_level_{number:02}"),
        'world_id': quote("world_06"), 'display_name': quote("Pantano de Raíces"), 'subtitle': quote(title),
        'level_number': str(number), 'music_stream': 'ExtResource("5")', 'width': f"{x}.0",
        'spawn': 'Vector2(180, 600)', 'goal': vec("Vector2", (x - 190, 600)),
        'checkpoint': vec("Vector2", checkpoints[0]), 'checkpoints': array("Vector2", checkpoints),
        'ground_sections': array("Rect2", ground), 'raised_platforms': array("Rect2", raised),
        'recovery_platforms': array("Rect2", recovery), 'enemy_spawns': array("Vector4", enemy_spawns),
        'enemy_kinds': 'Array[String](' + quote(kinds) + ')', 'object_spawns': array("Vector3", objects),
        'key_definition': 'ExtResource("2")', 'key_positions': array("Vector2", keys),
        'crystal_positions': array("Vector2", crystals), 'vine_crossings': array("Vector2", vines),
        'region_starts': array("Vector2", starts), 'region_names': 'Array[String](' + quote(names) + ')',
        'bridges': refs("3", bridges), 'moving_platforms': refs("4", moving),
        'route_hints': "{" + ", ".join(f"{at}: {quote(text)}" for at, text in hints.items()) + "}",
    }
    assert len(keys) == len(crystals) == len(checkpoints) == 3
    ext = (
        ('Script', 'game/features/levels/level_definition.gd'),
        ('Resource', 'game/features/levels/keys/definitions/raices.tres'),
        ('Script', 'game/features/levels/mechanisms/root_bridge_definition.gd'),
        ('Script', 'game/features/levels/mechanisms/moving_platform_definition.gd'),
        ('AudioStream', 'game/assets/audio/music/bosque_esmeralda.ogg'),
    )
    header = f'[gd_resource type="Resource" script_class="ForestLevelDefinition" load_steps={len(ext) + len(sub) + 1} format=3]\n\n'
    header += ''.join(f'[ext_resource type="{kind}" path="res://{path}" id="{i}"]\n'
                      for i, (kind, path) in enumerate(ext, 1))
    (DEST / f"level_{number:02}.tres").write_text(
        header + "\n" + ''.join(sub) + "[resource]\n" +
        ''.join(f"{key} = {value}\n" for key, value in fields.items()), encoding="utf-8")


if __name__ == "__main__":
    for n in range(1, len(ROUTES) + 1):
        build(n)
