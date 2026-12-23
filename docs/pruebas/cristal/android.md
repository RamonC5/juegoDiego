# Verificación de distribución Android · Cristal

El árbol de física/arte/controles `2c602a19ef9a27b8e4b52137771d6c5ed3eec015`
se mantiene íntegro. El árbol de distribución `227b8dd668d6e5089a2c82006c08c063423ca544`
añade únicamente 15 líneas de marcadores y dos inclusiones de W5 en listas de
log **condicionadas a Android debug**, en `entrance.gd`, el selector y
`crystal_level.gd`. No hay cambios en colisiones, posición, velocidades, daño,
arte, interfaz visible, niveles ajenos o datos. El marcador cuenta los nodos
instanciados de los puentes/placas, presencia de la bifurcación y variantes,
no abre puertas, concede llaves ni crea una escena de prueba en el APK.

## Comprobaciones locales antes de Actions

- `test_android_readiness.py`: **22/22** pruebas Python, incluyendo los tres
  escenarios W5 con marcador fresco, rechazo de conteos incorrectos y el
  flujo de pulsar tarjeta, saltar y volver por pausa. Son pruebas simuladas
  del arnés de emulador, no una instalación real.
- `test_crystal_apk_markers.gd`: **18/18** en las tres escenas cargadas con
  el motor real, puentes 1/2/4, placas 2/3/3, bifurcación, dos variantes por
  nivel, fauna ilustrada y ausencia de calzada de menú.
- Independientemente, sobre el árbol con marcadores, alcance 413/413,
  transiciones campaña169/169, cambios activos134/134, en ambas tasas;
  recorrido táctil vivo normal60 142/142 y alternativa espejo30 161/161,
  teclado físico normal60 143/143 y alta30 162/162. Se verifica la misma
  física al ejecutar los marcadores desactivados fuera de Android debug.

## Paquete de datos del preset Android (no es APK)

Godot 4.7.2 oficial exporta los datos compilados con el perfil Android a
un ZIP local, sin plantilla de binario, firma ni dispositivo. Base y
candidato en mismo host con el mismo preset:

| Árbol | ZIP datos bytes |
|---|---:|
| `3a6d527` | 100.758.266 |
| `227b8dd` | 100.838.418 |

Diferencia +80.152 bytes (+0,080%). El candidato contiene 1.250 entradas,
0 entradas de `docs/`, `tools/` o `art/`. El extractor de Android verifica
las 32 configuraciones reales, manifestaciones de importación de arte,
el atlas `world5.webp` y todos los nuevos scripts dinámicos de Cristal
con remaps compilados presentes. Sobre esos datos binarios extraídos
`test_exported_level.gd` dio **123/123**, no leyendo los .tres de autoría.
No se presenta el ZIP como un archivo instalable ni como el tamaño final
del APK firmado; este último lo generará GitHub Actions.

```
godot --headless --path . --export-pack Android /tmp/super-diego-data.zip
python3 tools/ci/extract_android_levels.py /tmp/super-diego-data.zip .godot-logs
godot --headless --path . --script tools/tests/test_exported_level.gd
python3 -m unittest discover -s tools/ci -p 'test_android_readiness.py'
```

El workflow real exportará y firmará el APK, comprobará datos y abrirá
**las tres Cuevas** en el emulador ARM64 mediante mapa y selector, verificará
la fauna y el marcador nuevo, saltará con toque real y regresará por pausa.
Es una prueba de arranque y controles en cada escena, no completar todos
los puzles en el emulador: los recorridos completos se verificaron con
el motor y eventos reales de entrada sintéticos, incluyendo gris/silencio.
El hardware físico y la primera partida humana siguen pendientes.

## Ejecutar los tres escenarios desde el paquete compilado

En un directorio vacío (sin scripts/assets del checkout como fuente), se
arrancó el motor con `--main-pack cristal-data.zip`, y un script externo
sólo de prueba cargó y liberó las tres escenas reales compiladas:
**21/21**, sin errores, incluidas placas de arte, cuerpos, ramas, carga
por ruta de `CrystalRouteDecoration`, fondo y fauna. Esto prueba la carga
del paquete compilado, no instalación Android. Reproducción:

```
# Fuera del checkout, sin project.godot ni assets descomprimidos.
D=$(mktemp -d)
cp tools/tests/probe_crystal_pack.gd "$D/probe.gd"
cd "$D"
XDG_DATA_HOME="$D/data" godot --headless --audio-driver Dummy \
  --main-pack /tmp/super-diego-data.zip --fixed-fps 60 --script "$D/probe.gd"
```

La variante que fuerza el cierre del proceso a 80 frames (`--quit-after`)
abre las tres escenas con exit0 pero registra de forma intermitente un
aviso de cuatro instancias y dos recursos al cerrar, reproducido también
en la base empaquetada. No equivale al flujo de juego de salida por mapa.
La sonda anterior libera escena/voces y pasa 21/21 sin dicho diagnóstico;
las ocho transiciones reales por mapa también liberan sus referencias.
