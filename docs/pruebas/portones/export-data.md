# Portones · paquete Android de datos compilados

Ensayo independiente sobre el árbol de producción congelado de `codex/gameplay-portones-final-fase` en la integración desde `74d5c7bd60ec57345044012be9d9acd6fbb8deb7`, Godot 4.7.2 estable/Linux. El `--export-pack Android` exportó **datos de juego reales** (`.zip`), no un APK firmado, y finalizó con código 0 sin error. Esta prueba comprueba la capacidad de cargar los recursos realmente exportados; **no significa instalación Android, emulador, ni partida completa en teléfono**. CI sigue verificando el APK construido mediante `tools/ci/check_apk_exit_gates.py`.

## Resultados

- 104.418.089 bytes, 1329 entradas, SHA256 de esta exportación `f4b96693c3f92a027e5e2783c9a96c0524242dcbc23e7a07491af2c978738e3d`.
- 24 perfiles individuales + 2 atlas/perfiles compartidos en `.tres.remap`, 3 scripts específicos de portones remapeados (`.gd.remap`), 4 shaders `.gdshader` empaquetados en bruto; 29 destinos `.res`/`.gdc` presentes y con tamaño mayor de 32 bytes. El script de puerta `key_exit_door.gd` es comprobado adicionalmente por el checker de APK.
- 38 componentes raster, incluidas las referencias de los perfiles a los recursos originales, con sus descriptores de importación y texturas de destino existentes. `art/`, `docs/`, `tools/` y GLB de autoría no aparecen en los datos.
- Desde **una carpeta vacía**, con el ZIP como `--main-pack` y sin archivos originales en `--path`, el conductor externo cargó los scripts compilados, las ocho definiciones de llaves y los 24 perfiles; construyó los seis receptáculos, comprobó texturas importadas, geometría de hoja cerrada, contador `3/3` y hueco abierto. Instanció además las escenas de fase reales **1-2, 2-2, 7-3** compiladas (adaptación Ramón/elevación, bisagras de madera y hierro). **183/183 comprobaciones**, salida 0, sin error del motor ni GDScript. Prueba de recursos y presentación; no sustituye los recorridos con input real.

Salida del checker aplicado al directorio de datos exportados:

```text
PORTONES EN APK: 24 fases, 24 recursos de perfil, 38 componentes raster; autoría y GLB excluidos.
ANDROID DATA ZIP 104418089 bytes 1329 entries 26 profiles .tres.remap 3 gate scripts remapped 4 raw .gdshader 29 targets nonempty; authoring/docs/tools absent
```

La primera línea conserva el texto del checker de APK reutilizado para el paquete de datos; **en este ensayo no hubo APK**. Solo se adapta en memoria el prefijo `assets/` que añade el contenedor APK; bytes, remaps, tamaños y destinos se leen del ZIP exportado, no de un paquete sintético. Carga real:

```text
Godot Engine v4.7.2.stable.official.ed1daf0bf
PACK PORTONES 183 comprobaciones, 0 fallos
```

Huellas SHA256 de producción en la congelación (para distinguir estas evidencias de un árbol modificado después):

```text
f45d7db67a683193fccfa598f4c77a30a7d603f860de5195f0cb18a53be0d396  game/features/levels/keys/exit_gate_art.gd
a03f5f72c3f829512fc1ef6692b0c712e966e7f30481e15506ca115c592cb8ea  game/features/levels/keys/exit_gate_art_profile.gd
c2d03658b7badc342a9b3f9959c326af32b2d88ee5ddb0b550f77a8dde2ac1c2  game/features/levels/keys/exit_gate_camera.gd
35401759e85fef6446b12def388ef570040f2a4f4ecbf67a3710a4e60606e174  game/features/levels/keys/key_exit_door.gd
```

## Reproducción Linux

Con Godot/importaciones preparados y desde el checkout de esta revisión, exportar a una carpeta temporal con perfil separado, sin alterar un guardado. `--export-pack Android` no necesita instalar APK ni emulador. Usar `godot` en PATH (o la ruta absoluta de la versión indicada).

```bash
BASE="$PWD"
WORK="$(mktemp -d)"
mkdir -p "$WORK/empty"
XDG_DATA_HOME="$(mktemp -d)" godot --headless --path "$BASE" --export-pack Android "$WORK/portones-data.zip" > "$WORK/export.log" 2>&1
sha256sum "$WORK/portones-data.zip"
```

Adaptador de solo lectura para aplicar **el checker existente** al ZIP sin prefijo `assets/` (no reconstruir ningún fichero ni hacer que un ZIP parezca un APK instalable):

```bash
python3 -B - "$BASE" "$WORK/portones-data.zip" <<'PY'
from pathlib import Path
from zipfile import ZipFile
import importlib.util, re, sys
root = Path(sys.argv[1]).resolve(); data = Path(sys.argv[2]).resolve()
checker = root / 'tools/ci/check_apk_exit_gates.py'
class DataAsAssets:
    def __init__(self, path): self._zip = ZipFile(path)
    def __enter__(self): return self
    def __exit__(self, *args): self._zip.close()
    def namelist(self): return ['assets/' + n for n in self._zip.namelist()]
    def getinfo(self, name): return self._zip.getinfo(name.removeprefix('assets/'))
    def read(self, name): return self._zip.read(name.removeprefix('assets/'))
spec = importlib.util.spec_from_file_location('gate_checker', checker)
module = importlib.util.module_from_spec(spec); spec.loader.exec_module(module)
module.ZipFile = DataAsAssets; sys.argv = [str(checker), str(data)]; module.main()
with ZipFile(data) as z:
    names = set(z.namelist())
    assert not any(n.startswith(('art/', 'docs/', 'tools/')) for n in names)
    gates = [n for n in names if n.startswith('game/assets/textures/remaster/exit_gates/') and n.endswith('.tres.remap')]
    scripts = [n for n in names if n.startswith('game/features/levels/keys/') and 'gate' in n and n.endswith('.gd.remap')]
    shaders = [n for n in names if n.startswith('game/features/levels/keys/exit_gate_') and n.endswith('.gdshader')]
    count = 0
    for n in gates + scripts:
        targets = re.findall(r'(?m)^path(?:\.[\w.]+)?="res://([^"]+)"', z.read(n).decode())
        assert targets
        for t in targets:
            assert t in names and z.getinfo(t).file_size > 32
            count += 1
    assert len(gates) == 26 and len(shaders) >= 4
    print('ANDROID DATA ZIP', data.stat().st_size, 'bytes', len(names), 'entries', len(gates), 'profiles .tres.remap', len(scripts), 'gate scripts remapped', len(shaders), 'raw .gdshader', count, 'targets nonempty; authoring/docs/tools absent')
PY
```

Abrir exclusivamente el ZIP desde la carpeta vacía. El conductor exige `EXIT_GATE_COMPILED_PROFILE_ROOT` absoluto igual al padre de `user://`, sin guardado previo, y `EXIT_GATE_COMPILED_PACK` absoluto apuntando al ZIP existente. No reutilizar el perfil real. En Windows, usar un `%APPDATA%` temporal vacío como raíz; el guard normaliza separadores y mayúsculas.

```bash
PROFILE="$(mktemp -d)"
cd "$WORK/empty"
XDG_DATA_HOME="$PROFILE" EXIT_GATE_COMPILED_PROFILE_ROOT="$PROFILE" \
  EXIT_GATE_COMPILED_PACK="$WORK/portones-data.zip" \
  godot --headless --audio-driver Dummy --fixed-fps 60 --path . \
  --main-pack "$WORK/portones-data.zip" \
  --script "$BASE/tools/tests/test_exit_gate_compiled_data.gd" > "$WORK/probe.log" 2>&1
cat "$WORK/probe.log"
```

Resultado esperado `PACK PORTONES 183 comprobaciones, 0 fallos` y salida 0. `--fixed-fps` controla la prueba, no es una medida de rendimiento.

Se repitió el conductor guardado con el perfil temporal correcto: **183/183**, código 0. Contraprueba: se conservó `EXIT_GATE_COMPILED_PROFILE_ROOT` y se cambió `XDG_DATA_HOME` a otro perfil temporal; el guard rechazó antes de cargar escenas (`EXIT_GATE_COMPILED_PROFILE_ROOT debe ser el padre absoluto de user://`), código 2 esperado. Nunca se usó un guardado real.
