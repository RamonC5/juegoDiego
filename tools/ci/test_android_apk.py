"""Instala los APK reales, recorre el inicio por gestos y conserva evidencia Android.

Se ejecuta únicamente en el emulador desechable de CI: borra sus datos de prueba.
Las capturas requieren revisión visual; contar sprites cargados no prueba sus píxeles.
"""

import argparse
import hashlib
import json
from pathlib import Path
import re
import struct
import subprocess
import time
import xml.etree.ElementTree as ET


PACKAGE = "com.ramonc5.saltoheroes"
OUTPUT = Path("art/android")
FOREST_LEVEL = Path(__file__).resolve().parents[2] / "game/data/worlds/world_01/level_01.tres"
FILM_READY = re.compile(r"SUPER_DIEGO_FILM_READY skip=(\d+\.\d+),(\d+\.\d+) clock=(\d+\.\d+)")
READY_PATTERN = re.compile(
    r"SALTO_FOREST_READY level=world_01_level_01 enemies=(\d+) art=(\d+)(?=\s|$)"
)
POSTURE_PATTERN = re.compile(r"SALTO_POSTURE state=(crouch|stand) x=(-?\d+\.\d+) y=(-?\d+\.\d+)")
GESTURE_PATTERN = re.compile(r"SUPER_DIEGO_TOUCH mode=classic jump=(\d+\.\d+),(\d+\.\d+)")
PAD_PATTERN = re.compile(
    r"SUPER_DIEGO_PAD left=(\d+\.\d+),(\d+\.\d+) right=(\d+\.\d+),(\d+\.\d+) "
    r"down=(\d+\.\d+),(\d+\.\d+) jump=(\d+\.\d+),(\d+\.\d+) action=(\d+\.\d+),(\d+\.\d+)"
)


def visible_pad(log: str, width: int, height: int) -> dict[str, tuple[int, int]]:
    matches = PAD_PATTERN.findall(log)
    if not matches:
        raise RuntimeError("El APK no mostró la cruceta y los botones táctiles.")
    at = [float(value) for value in matches[-1]]
    if any(not 0.02 < x < 0.98 for x in at):
        raise RuntimeError(f"El mando quedó fuera de la zona segura: {at}.")
    if not (at[0] < at[2] < 0.5 < at[8] < at[6] and all(y > 0.60 for y in at[1::2])):
        raise RuntimeError(f"Distribución inesperada de los mandos en Android: {at}.")
    return {name: (round(width * at[2 * i]), round(height * at[2 * i + 1]))
            for i, name in enumerate(("left", "right", "down", "jump", "action"))}


def hold_button(pad: dict[str, tuple[int, int]], key: str, millis: int) -> None:
    x, y = map(str, pad[key])
    adb("shell", "input", "swipe", x, y, x, y, str(millis))


def tap_button(pad: dict[str, tuple[int, int]], key: str) -> None:
    adb("shell", "input", "tap", *map(str, pad[key]))



class ClassicGestures:
    """Gestos a la izquierda; toque de Acción y botón de Salto a la derecha."""

    def __init__(self, width: int, height: int, jump_at: tuple[float, float] = (.94, .90)):
        self.width = width
        self.height = height
        self.jump_at = jump_at

    def _point(self, x: float, y: float) -> tuple[str, str]:
        return str(round(self.width * x)), str(round(self.height * y))

    def swipe(self, key: str, millis: int) -> str:
        endpoints = {
            "right": ((.09, .69), (.45, .69)),
            "left": ((.45, .69), (.07, .69)),
            "down": ((.26, .48), (.26, .82)),
        }
        start, end = endpoints[key]
        return " ".join(["input", "swipe", *self._point(*start), *self._point(*end), str(millis)])

    def hold(self, key: str, millis: int) -> None:
        adb("shell", self.swipe(key, millis))

    def jump(self) -> None:
        adb("shell", "input", "tap", *self._point(*self.jump_at))

    def tap_at(self, x: float, y: float) -> None:
        adb("shell", "input", "tap", *self._point(x, y))

    def jump_move(self, delay_ms: int, move_ms: int) -> None:
        x, y = self._point(*self.jump_at)
        # Mantener brevemente el mismo toque no recorta la altura clásica.
        adb("shell", f"input swipe {x} {y} {x} {y} {delay_ms}; {self.swipe('right', move_ms)}")


def platform_stand_ready(log: str) -> bool:
    """La postura debe recuperarse dentro de la primera repisa, con los pies en el suelo."""
    crouched = None
    for state, x, y in POSTURE_PATTERN.findall(log):
        x, y = float(x), float(y)
        if state == "crouch":
            crouched = (x, y) if 670 <= x <= 876 and abs(y - 600) < 2 else None
        elif crouched and abs(x - crouched[0]) < 3 and abs(y - crouched[1]) < 2:
            return True
    return False


def jump_then_move(pad: dict[str, tuple[int, int]], hold_ms: int, move_ms: int) -> None:
    # Comandos sucesivos en una sola sesión adb: no hay pausa de host entre
    # levantar el pulgar de Salto y apoyar el de dirección.
    jx, jy = pad["jump"]
    dx, dy = pad["right"]
    adb("shell", f"input swipe {jx} {jy} {jx} {jy} {hold_ms}; "
        f"input swipe {dx} {dy} {dx} {dy} {move_ms}")


def exercise_platform_posture(pad: dict[str, tuple[int, int]] | ClassicGestures, prefix: str) -> dict:
    classic = isinstance(pad, ClassicGestures)
    if classic:
        hold, hop = pad.hold, pad.jump_move
    else:
        def hold(key: str, millis: int) -> None:
            hold_button(pad, key, millis)

        def hop(delay_ms: int, millis: int) -> None:
            jump_then_move(pad, delay_ms, millis)

    # Antes de saltar, llegar por el suelo hasta quedar bajo la repisa.
    hold("right", 1800)
    time.sleep(.65)
    positions = []
    retried_at_rest = False
    hurdle_attempts = 0
    for attempt in range(16 if classic else 10):
        hold("down", 900)
        time.sleep(.7)
        record = logs()
        if platform_stand_ready(record):
            screenshot(f"{prefix}_de_pie_bajo_plataforma.png")
            return {"stood_under_platform": True, "teleported": False}
        poses = POSTURE_PATTERN.findall(record)
        crouches = [pose for pose in poses if pose[0] == "crouch"]
        if not crouches:
            if attempt < 2:
                continue
            screenshot(f"{prefix}_boton_agacharse_no_recibido.png")
            raise RuntimeError("El APK no registró la orden de agacharse.")
        x, y = map(float, crouches[-1][1:])
        positions.append((x, y))
        # La primera raíz de 1-1 queda antes de la repisa, a x=562.
        # Desde su borde se supera con un salto real, no con un vicio de test.
        if 510 <= x <= 552 and hurdle_attempts < 3:
            # El salto clásico completo necesita atrasar el arrastre para
            # pasar bajo la plataforma en vez de aterrizar encima.
            delay = 290 if classic else 120
            hop(delay + hurdle_attempts * 65, 760)
            hurdle_attempts += 1
            time.sleep(.65)
            continue
        if classic and 620 <= x <= 890 and y < 570:
            # El dispositivo puede aterrizar sobre la repisa elevada (y=515)
            # tras saltar, o en el escalón de la raíz (y=552). Desde la
            # repisa hay que salir por la izquierda; desde el escalón hay
            # que continuar a la derecha para caer bajo ella.
            if y < 535:
                hold("left", min(1200, max(340, int((x - 625) / 310 * 1000) + 145)))
            else:
                hold("right", min(1050, max(670, int((755 - x) / 310 * 1000) + 175)))
            time.sleep(.7)
            continue
        if 670 <= x <= 876:
            if not retried_at_rest:
                retried_at_rest = True
                time.sleep(.7)
                continue
            raise RuntimeError("El protagonista se quedó agachado bajo la plataforma real.")
        duration = min(2200, max(240, int(abs(750 - x) / 310 * 1000) + 145))
        hold("right" if x < 750 else "left", duration)
        time.sleep(.7)
    screenshot(f"{prefix}_recorrido_plataforma_incompleto.png")
    raise RuntimeError("El control táctil no alcanzó el interior de la primera plataforma. "
                       f"Posiciones observadas: {positions}")



def enemy_count_from_level(source: str) -> int:
    """Contar solo las apariciones de enemigos del recurso que se exporta."""
    match = re.search(r"^enemy_spawns\s*=\s*Array\[Vector4\]\(\[(.*?)\]\)",
                      source, re.MULTILINE | re.DOTALL)
    if match is None:
        raise ValueError("El nivel del bosque no declara enemy_spawns.")
    count = len(re.findall(r"\bVector4\s*\(", match.group(1)))
    if count == 0:
        raise ValueError("La prueba Android necesita al menos un enemigo en el bosque.")
    return count


def forest_art_ready(log: str, expected_enemies: int) -> bool:
    """El APK debe confirmar tanto las instancias como el arte del nivel actual."""
    return any(int(match[1]) == expected_enemies and int(match[2]) == expected_enemies
               for match in READY_PATTERN.finditer(log))


EXPECTED_ENEMIES = enemy_count_from_level(FOREST_LEVEL.read_text(encoding="utf-8"))
PACE_PATH = FOREST_LEVEL.parent.parent / "route_pacing.json"
FOREST_BANDS = json.loads(PACE_PATH.read_text(encoding="utf-8"))["world_01_level_01"]
ENEMY_LINE = re.search(r"^enemy_spawns = (.+)$", FOREST_LEVEL.read_text(encoding="utf-8"), re.MULTILINE)[1]
EXPECTED_COMPACT_ENEMIES = sum(
    not any(a < float(x) < b and removed == b - a for a, b, removed in FOREST_BANDS)
    for x in re.findall(r"Vector4\((-?[0-9.]+),", ENEMY_LINE)
) + 4  # Los dos encuentros del bosque y los dos monos de copa de 1-1.


def adb(*args: str, check: bool = True) -> subprocess.CompletedProcess:
    result = subprocess.run(
        ["adb", *args], check=False, capture_output=True, timeout=120
    )
    if check and result.returncode:
        raise RuntimeError(f"adb {' '.join(args)}: " +
                           (result.stdout + result.stderr).decode("utf-8", "replace"))
    return result


def screenshot(name: str) -> tuple[int, int]:
    data = adb("exec-out", "screencap", "-p").stdout
    if not data.startswith(b"\x89PNG\r\n\x1a\n"):
        raise RuntimeError("Android no devolvió una captura PNG válida.")
    (OUTPUT / name).write_bytes(data)
    return struct.unpack(">II", data[16:24])


def logs() -> str:
    # El arranque del sistema genera mucho ruido; logcat puede terminar con EOF
    # temporal (255) aunque haya devuelto registros válidos. Conservarlos y reintentar.
    result = adb("logcat", "-d", "-v", "threadtime", "godot:V", "Godot:V",
                 "AndroidRuntime:E", "*:S", check=False)
    if result.returncode not in (0, 255):
        raise RuntimeError(result.stderr.decode("utf-8", "replace"))
    return result.stdout.decode("utf-8", "replace")


def window_xml(path: str = "/sdcard/salto-window.xml") -> ET.Element | None:
    """Una pantalla que aún carga puede no producir XML; nunca usar un dump anterior."""
    adb("shell", "rm", "-f", path)
    result = adb("shell", "uiautomator", "dump", path, check=False)
    if result.returncode:
        return None
    result = adb("exec-out", "cat", path, check=False)
    if result.returncode:
        return None
    document = result.stdout
    start = document.find(b"<?xml")
    if start < 0:
        start = document.find(b"<hierarchy")
    if start < 0:
        return None
    try:
        return ET.fromstring(document[start:])
    except ET.ParseError:
        return None


def tap_node(node: ET.Element) -> bool:
    bounds = [int(value) for value in re.findall(r"\d+", node.get("bounds", ""))]
    if len(bounds) != 4:
        return False
    adb("shell", "input", "tap", str((bounds[0] + bounds[2]) // 2),
        str((bounds[1] + bounds[3]) // 2))
    return True


def dismiss_fullscreen_hint() -> None:
    # Aviso del sistema observado en el primer arranque: tapa Pausa y sus capturas.
    document = window_xml()
    if document is None:
        return
    for node in document.iter("node"):
        if node.get("package") in ("android", "com.android.systemui") and node.get("text") == "Got it":
            if tap_node(node):
                time.sleep(1)
            break


def verify_installed_identity(prefix: str) -> None:
    # El emulador recién iniciado puede mostrar aún el splash de Ajustes o un ANR
    # de Pixel Launcher o Google SDK Setup. Cerrar solo esos diálogos conocidos,
    # nunca uno del juego ni de otra aplicación.
    def open_details() -> None:
        adb("shell", "am", "start", "-W", "-a", "android.settings.APPLICATION_DETAILS_SETTINGS",
            "-d", f"package:{PACKAGE}")

    open_details()
    deadline = time.monotonic() + 90
    next_details_retry = time.monotonic()
    last_document = None
    while time.monotonic() < deadline:
        document = window_xml("/sdcard/super-diego-identidad.xml")
        if document is not None:
            last_document = document
            nodes = list(document.iter("node"))
            if any(node.get("package") == "com.android.settings" and node.get("text", "").strip() == "Super Diego" for node in nodes):
                (OUTPUT / f"{prefix}_identidad.xml").write_bytes(ET.tostring(document, encoding="utf-8"))
                screenshot(f"{prefix}_identidad.png")
                return
            startup_anr = any(node.get("text", "").strip() in (
                "Pixel Launcher isn't responding",
                "com.google.android.googlesdksetup isn't responding",
            ) for node in nodes)
            if startup_anr:
                for node in nodes:
                    if node.get("text") == "Close app" and tap_node(node):
                        time.sleep(1)
                        open_details()
                        break
            elif any(node.get("package") == "com.google.android.apps.nexuslauncher" for node in nodes):
                # Evidencia de Actions 151: Ajustes volvió al escritorio después
                # del arranque, sin un diálogo ANR visible en el XML. Reabrir la
                # ficha; nunca aceptar el escritorio como prueba de identidad.
                if time.monotonic() >= next_details_retry:
                    open_details()
                    next_details_retry = time.monotonic() + 10
        time.sleep(2)
    screenshot(f"{prefix}_identidad.png")
    if last_document is not None:
        (OUTPUT / f"{prefix}_identidad.xml").write_bytes(ET.tostring(last_document, encoding="utf-8"))
    raise RuntimeError("Android no mostró la ficha Super Diego tras esperar a que terminase de cargar.")


PROLOGUE_TILE = re.compile(r"SUPER_DIEGO_PROLOGUE_TILE center=([0-9.]+),([0-9.]+)")
PROLOGUE_READY = re.compile(r"SUPER_DIEGO_PROLOGUE_READY back=([0-9.]+),([0-9.]+)")
PROLOGUE_VOICE = re.compile(r"SUPER_DIEGO_PROLOGUE_VOICE seconds=([0-9.]+)")
PROLOGUE_LAMP = re.compile(r"SUPER_DIEGO_PROLOGUE_LAMP n=1(?=\s|$)")
MAP_READY = re.compile(r"SUPER_DIEGO_MAP_READY worlds=8 unlocked=world_01,world_02,world_03,world_04,world_05,world_06,world_07,world_08 "
                       r"forest=([0-9.]+),([0-9.]+) ruins=([0-9.]+),([0-9.]+)")


def await_screen(marker: re.Pattern, label: str, previous: int = 0, timeout: float = 30,
                 *, after_latest: re.Pattern | None = None) -> tuple[re.Match, str]:
    deadline = time.monotonic() + timeout
    while time.monotonic() < deadline:
        record = logs()
        events = list(marker.finditer(record))
        if len(events) > previous:
            if after_latest is None:
                return events[-1], record
            anchors = list(after_latest.finditer(record))
            if anchors and events[-1].start() >= anchors[-1].end():
                return events[-1], record
        time.sleep(.65)
    raise RuntimeError(f"No se confirmó {label} en el APK instalado.")


def tap_coordinates(match: re.Match, width: int, height: int) -> None:
    x, y = float(match[1]), float(match[2])
    if not (0.01 < x < 0.99 and 0.01 < y < 0.99):
        raise RuntimeError("El control quedó fuera del área pulsable.")
    adb("shell", "input", "tap", str(round(width * x)), str(round(height * y)))


def play_prologue_from_map(prefix: str, width: int, height: int) -> str:
    tile, record = await_screen(PROLOGUE_TILE, "el Mundo 0 en el mapa")
    old_ready = len(PROLOGUE_READY.findall(record))
    old_lamps = len(PROLOGUE_LAMP.findall(record))
    old_voices = len(PROLOGUE_VOICE.findall(record))
    old_maps = len(MAP_READY.findall(record))
    tap_coordinates(tile, width, height)
    back, _ = await_screen(PROLOGUE_READY, "el prólogo jugable", old_ready)
    voice, _ = await_screen(PROLOGUE_VOICE, "la voz de Diego", old_voices)
    if not 1.0 <= float(voice.group(1)) <= 10.0:
        raise RuntimeError("La voz introductoria no tiene una duración válida en Android.")
    screenshot(f"{prefix}_mundo_00.png")
    classic = ClassicGestures(width, height)
    for _ in range(12):
        classic.hold("right", 1550)
        time.sleep(.45)
        if len(PROLOGUE_LAMP.findall(logs())) > old_lamps:
            break
    else:
        raise RuntimeError("Diego no encendió el primer farol del prólogo con los gestos reales.")
    screenshot(f"{prefix}_primer_farol_tuti.png")
    # Volver no requiere terminar ni marca la campaña como completada.
    tap_coordinates(back, width, height)
    _, record = await_screen(MAP_READY, "el regreso desde el Mundo 0 al mapa", old_maps)
    return record


def exercise_updated_biome_from_map(level: str, prefix: str, width: int, height: int) -> tuple[dict, str]:
    """Abre una fase real en el APK, salta con el pulgar y vuelve por Pausa."""
    world = level.split("_level_", 1)[0]
    coordinates = r"([0-9.]+),([0-9.]+)"
    island = re.compile(rf"SUPER_DIEGO_RHYTHM_ISLAND world={re.escape(world)} center={coordinates}")
    card = re.compile(rf"SUPER_DIEGO_RHYTHM_CARD level={re.escape(level)} center={coordinates}")
    ready = re.compile(rf"SALTO_FOREST_READY level={re.escape(level)} enemies=(\d+) art=(\d+)")
    forest_sizes = re.compile(rf"SUPER_DIEGO_FOREST_BODIES level={re.escape(level)} distinct=(\d+) min=(\d+) max=(\d+)")
    crystal_ready = re.compile(rf"SUPER_DIEGO_CRYSTAL_READY level={re.escape(level)} bridges=(\d+) plates=(\d+) fork=(\d+) variants=(\d+)")
    jump = re.compile(r"SUPER_DIEGO_JUMP in_air=")
    pause = re.compile(rf"SUPER_DIEGO_RHYTHM_PAUSE level={re.escape(level)} map={coordinates}")

    tile, record = await_screen(island, f"el acceso a {world}", after_latest=MAP_READY)
    previous_cards = len(card.findall(record))
    previous_scenes = len(ready.findall(record))
    previous_sizes = len(forest_sizes.findall(record))
    previous_layouts = len(GESTURE_PATTERN.findall(record))
    previous_crystal = len(crystal_ready.findall(record))
    tap_coordinates(tile, width, height)
    button, opened = await_screen(card, f"la tarjeta de {level}", previous_cards)
    tap_coordinates(button, width, height)
    scene, playing = await_screen(ready, f"la escena jugable de {level}", previous_scenes, timeout=90)
    if int(scene[1]) <= 0 or int(scene[2]) <= 0:
        raise RuntimeError(f"No se cargó fauna ilustrada al abrir {level}.")
    sizes = None
    crystal = None
    if world == "world_05":
        marker, playing = await_screen(crystal_ready, f"mecanismos físicos de {level}", previous_crystal)
        n = int(level.rsplit("_", 1)[1])
        crystal = dict(zip(("bridges", "plates", "fork", "variants"), map(int, marker.groups())))
        if crystal != {"bridges": (1, 2, 4)[n - 1], "plates": 2 if n == 1 else 3, "fork": 1, "variants": 2}:
            raise RuntimeError(f"El APK no cargó la revisión física de {level}: {crystal}.")
    if world == "world_01":
        body_record, playing = await_screen(forest_sizes, f"variedad de cuerpos de {level}", previous_sizes)
        sizes = dict(zip(("distinct", "min_px", "max_px"), map(int, body_record.groups())))
        if sizes["distinct"] < 5 or sizes["max_px"] - sizes["min_px"] < 30:
            raise RuntimeError(f"No se confirmó la variedad de tamaño al cargar {level}: {sizes}.")
    layout, playing = await_screen(GESTURE_PATTERN, f"la zona Salto de {level}", previous_layouts)
    jump_x, jump_y = float(layout[1]), float(layout[2])
    if not (.60 < jump_x < .98 and .72 < jump_y < .98):
        raise RuntimeError(f"Salto queda fuera de su lado en {level}.")
    previous_jumps = len(jump.findall(playing))
    ClassicGestures(width, height, (jump_x, jump_y)).jump()
    _, jumped = await_screen(jump, f"un salto táctil en {level}", previous_jumps)
    image = f"{prefix}_{level}_salto.png"
    screenshot(image)

    previous_pauses = len(pause.findall(jumped))
    old_maps = len(MAP_READY.findall(jumped))
    adb("shell", "input", "keyevent", "4")
    back, paused = await_screen(pause, f"Pausa y Mapa de mundos en {level}", previous_pauses)
    tap_coordinates(back, width, height)
    _, back_at_map = await_screen(MAP_READY, f"volver de {level} al mapa", old_maps)
    audit = {
        "level": level, "art_enemies": int(scene[2]), "jump_verified": True,
        "pause_map_return_verified": True, "screenshot": image,
    }
    if sizes is not None:
        audit["forest_body_heights"] = sizes
    if crystal is not None:
        audit["crystal_resonance"] = crystal
    return audit, opened + playing + jumped + paused + back_at_map


def enter_forest_from_map(prefix: str, rhythm_out: list[dict] | None = None) -> str:
    """Recorrer entrada, mapa abierto y selector mediante toques reales en el APK."""
    dismiss_fullscreen_hint()
    film, collected = await_screen(FILM_READY, "la película decodificada durante el arranque")
    entrance_pattern = re.compile(r"SUPER_DIEGO_ENTRANCE_READY play=(\d+\.\d+),(\d+\.\d+)")
    if entrance_pattern.search(collected) or not 0.80 <= float(film[3]) < 8.0:
        raise RuntimeError("La película debe reproducirse durante la carga, antes de la portada.")
    dismiss_fullscreen_hint()
    width, height = screenshot(f"{prefix}_historia_tuti.png")
    tap_coordinates(film, width, height)
    entrance, record = await_screen(entrance_pattern, "la portada después de saltar la película de carga")
    collected += record
    screenshot(f"{prefix}_entrada.png")
    tap_coordinates(entrance, width, height)
    match, record = await_screen(MAP_READY, "el mapa de ocho mundos al pulsar Jugar ahora")
    collected += record
    screenshot(f"{prefix}_mapa.png")
    returned_map = play_prologue_from_map(prefix, width, height)
    collected += returned_map
    map_positions = list(MAP_READY.finditer(returned_map))
    if not map_positions:
        raise RuntimeError("No reapareció el selector de los ocho mundos.")
    match = map_positions[-1]
    # Desde una instalación limpia, toca Ruinas y comprueba su selector.
    previous = len(MAP_READY.findall(returned_map))
    adb("shell", "input", "tap", str(int(width * float(match[3]))), str(int(height * float(match[4]))))
    _, opened = await_screen(re.compile(r"SUPER_DIEGO_LEVELS_READY first=[0-9.]+,[0-9.]+ world=world_03"), "el selector de Ruinas sin jugar mundos anteriores")
    screenshot(f"{prefix}_ruinas_acceso_libre.png")
    adb("shell", "input", "keyevent", "4")
    match, returned = await_screen(MAP_READY, "volver de Ruinas al mapa", previous)
    collected += opened + returned
    if rhythm_out is not None:
        for level in ("world_01_level_02", "world_01_level_03", "world_03_level_01", "world_03_level_02", "world_03_level_03", "world_04_level_02", "world_05_level_01", "world_05_level_02", "world_05_level_03", "world_06_level_01", "world_06_level_02", "world_06_level_03", "world_07_level_01", "world_07_level_02", "world_07_level_03", "world_08_level_03"):
            result, record = exercise_updated_biome_from_map(level, prefix, width, height)
            rhythm_out.append(result)
            collected += record
        match, returned = await_screen(MAP_READY, "el mapa antes de volver al Bosque")
        collected += returned
    selectors_before = len(re.findall(r"SUPER_DIEGO_LEVELS_READY first=", logs()))
    adb("shell", "input", "tap", str(int(width * float(match[1]))), str(int(height * float(match[2]))))
    deadline = time.monotonic() + 30
    match = None
    while time.monotonic() < deadline:
        collected += logs()
        selectors = list(re.finditer(r"SUPER_DIEGO_LEVELS_READY first=([0-9.]+),([0-9.]+)", logs()))
        match = selectors[-1] if len(selectors) > selectors_before else None
        if match:
            break
        time.sleep(1)
    if not match:
        raise RuntimeError("El bosque no abrió la selección de aventuras.")
    screenshot(f"{prefix}_aventuras.png")
    adb("shell", "input", "tap", str(int(width * float(match[1]))), str(int(height * float(match[2]))))
    return collected


def exercise(apk: Path, prefix: str, require_marker: bool) -> dict:
    print(f"Instalando {prefix}: {apk}", flush=True)
    result = adb("install", "-r", str(apk))
    if b"Success" not in result.stdout:
        raise RuntimeError(result.stdout.decode("utf-8", "replace"))
    if require_marker:
        verify_installed_identity(prefix)
    adb("shell", "pm", "clear", PACKAGE)
    adb("logcat", "-c")
    adb("shell", "monkey", "-p", PACKAGE, "-c", "android.intent.category.LAUNCHER", "1")
    collected = ""
    rhythm_worlds = []
    try:
        if require_marker:
            collected += enter_forest_from_map(prefix, rhythm_worlds)
        deadline = time.monotonic() + 180
        ready = False
        while time.monotonic() < deadline:
            time.sleep(2)
            collected += logs()
            if require_marker and not forest_art_ready(collected, EXPECTED_COMPACT_ENEMIES):
                continue
            screenshot(f"{prefix}_inicio.png")
            # El bosque raster ocupa bastante más que el splash o una pantalla negra.
            # Esta comprobación evita repetir la falsa captura de arranque; después
            # se revisan las imágenes manualmente para comprobar los enemigos.
            if (OUTPUT / f"{prefix}_inicio.png").stat().st_size > 250_000:
                ready = True
                break
        if adb("shell", "pidof", PACKAGE, check=False).returncode != 0:
            raise RuntimeError(f"{prefix}: la aplicación no sigue ejecutándose.")
        if require_marker and not forest_art_ready(collected, EXPECTED_COMPACT_ENEMIES):
            raise RuntimeError(f"El APK no confirmó los {EXPECTED_COMPACT_ENEMIES} enemigos del nivel actual con sus texturas.")
        pace = re.search(r"SUPER_DIEGO_PACE_READY level=world_01_level_01 goal=(\d+)", collected)
        if require_marker and not (pace and 0 < int(pace[1]) < 44400):
            raise RuntimeError("El APK no abrió el Bosque 1-1 con la ruta corta.")
        if not ready:
            raise RuntimeError(f"{prefix}: no se obtuvo un fotograma del bosque tras la carga.")
        dismiss_fullscreen_hint()
        time.sleep(2)
        width, height = screenshot(f"{prefix}_inicio.png")
        if width <= height:
            raise RuntimeError("El juego no está en orientación horizontal.")
        posture = None
        if require_marker:
            layout_log = collected + logs()
            matches = GESTURE_PATTERN.findall(layout_log)
            if not matches or PAD_PATTERN.search(layout_log):
                raise RuntimeError("Una instalación limpia debe abrir con gestos y Acción separada.")
            jump_x, jump_y = map(float, matches[-1])
            if not (.60 < jump_x < .98 and .72 < jump_y < .98):
                raise RuntimeError(f"El botón Salto no está en la zona derecha segura: {jump_x}, {jump_y}.")
            gestures = ClassicGestures(width, height, (jump_x, jump_y))
            before = logs()
            gestures.tap_at(.25, .48)
            gestures.tap_at(.78, .52)
            time.sleep(.15)
            after = logs()
            if (after.count("SUPER_DIEGO_ACTION_TOUCH") != before.count("SUPER_DIEGO_ACTION_TOUCH") + 1
                    or after.count("SUPER_DIEGO_JUMP ") != before.count("SUPER_DIEGO_JUMP ")):
                raise RuntimeError("El toque de Acción se confundió con la dirección o el salto.")
            posture = exercise_platform_posture(gestures, prefix)
            if logs().count("SUPER_DIEGO_ACTION_TOUCH") != after.count("SUPER_DIEGO_ACTION_TOUCH"):
                raise RuntimeError("Un arrastre de dirección disparó Acción.")
            jump_events = logs().count("SUPER_DIEGO_JUMP ")
            gestures.jump()
            time.sleep(.14)
            gestures.jump()
            time.sleep(.08)
            screenshot(f"{prefix}_doble_salto.png")
            if logs().count("SUPER_DIEGO_JUMP ") <= jump_events:
                raise RuntimeError("El toque clásico no produjo un salto real de Diego.")
            gestures.hold("right", 2200)
        else:
            adb("shell", "input", "tap", str(int(width * .20)), str(int(height * .50)))
            time.sleep(.15)
            adb("shell", "input", "tap", str(int(width * .20)), str(int(height * .50)))
            screenshot(f"{prefix}_doble_salto.png")
            adb("shell", "input", "swipe", str(int(width * .65)), str(int(height * .72)),
                str(int(width * .80)), str(int(height * .72)), "2200")
        time.sleep(1)
        screenshot(f"{prefix}_enemigo.png")
        adb("shell", "input", "tap", str(int(width * .94)), str(int(height * .067)))
        time.sleep(1)
        screenshot(f"{prefix}_pausa.png")
        installed = adb("shell", "dumpsys", "package", PACKAGE).stdout.decode("utf-8", "replace")
        version = re.search(r"versionName=(\S+)", installed)
        return {
            "apk_sha256": hashlib.sha256(apk.read_bytes()).hexdigest(),
            "installed_version": version.group(1) if version else "unknown",
            "display_name_verified": "Super Diego" if require_marker else None,
            "identity_screenshot": f"{prefix}_identidad.png" if require_marker else None,
            "screen": [width, height],
            "enemy_art_marker": forest_art_ready(collected, EXPECTED_COMPACT_ENEMIES if require_marker else EXPECTED_ENEMIES),
            "entrance_map_verified": require_marker,
            "tuti_intro_video_decoded_and_skipped": require_marker,
            "tuti_intro_before_entrance_verified": require_marker,
            "world_00_first_lamp_verified": require_marker,
            "rhythm_worlds_verified": rhythm_worlds,
            "compact_route_goal_px": int(pace[1]) if pace else None,
            "platform_posture": posture,
            "visible_touch_pad": False if require_marker else None,
            "classic_touch_verified": require_marker,
            "separate_action_touch_verified": require_marker,
            "screenshots": [f"{prefix}_{suffix}.png" for suffix in ("inicio", "enemigo", "pausa")],
        }
    finally:
        content = collected + logs()
        (OUTPUT / f"{prefix}_logcat.txt").write_text(content, encoding="utf-8")
        adb("shell", "am", "force-stop", PACKAGE, check=False)
        errors = [line for line in content.splitlines()
                  if "SCRIPT ERROR:" in line or "FATAL EXCEPTION:" in line or "Parse Error:" in line]
        if errors:
            raise RuntimeError("\n".join(errors))


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--apk", required=True, type=Path)
    parser.add_argument("--baseline", required=True, type=Path)
    args = parser.parse_args()
    OUTPUT.mkdir(parents=True, exist_ok=True)
    adb("shell", "wm", "size", "720x1280")
    adb("shell", "wm", "density", "160")
    adb("shell", "settings", "put", "secure", "immersive_mode_confirmations", "confirmed")
    baseline = None
    if args.baseline.is_file():
        # Una referencia antigua defectuosa no debe impedir probar el APK actual.
        try:
            baseline = exercise(args.baseline, "anterior", False)
        except (RuntimeError, subprocess.SubprocessError) as error:
            baseline = {"error": str(error)}
            print(f"Comparación anterior incompleta: {error}", flush=True)
    audit = {
        "device": adb("shell", "getprop", "ro.product.model").stdout.decode().strip(),
        "android_api": adb("shell", "getprop", "ro.build.version.sdk").stdout.decode().strip(),
        "device_abis": adb("shell", "getprop", "ro.product.cpu.abilist").stdout.decode().strip(),
        "baseline": baseline,
        "candidate": exercise(args.apk, "actual", True),
        "physical_device_test": False,
        "visual_review": "pending",
    }
    metadata = json.loads(args.apk.with_name("build-info.json").read_text(encoding="utf-8"))
    if audit["candidate"]["installed_version"] != metadata["version_name"]:
        raise RuntimeError("La versión instalada no coincide con el APK generado.")
    (OUTPUT / "audit.json").write_text(json.dumps(audit, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(json.dumps(audit, ensure_ascii=False, indent=2), flush=True)


if __name__ == "__main__":
    main()
