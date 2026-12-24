# Ruinas del Sol V4 · ampliación de las tres aventuras

Estudio de 16:55 a 17:25 UTC (24/12/2026), previo al código. Fuentes Nintendo, inventario, física analítica y medida de mandos en [spec](../../specs/gameplay/03-ruinas-expansion-v4.md). Base main `afe39f6`; conservar salas históricas, bifurcaciones independientes V3, tres llaves, dos faroles, secretos y 74/80/86 piezas. La ficha de dinámica se valida con `--actual`.

## Seis rutas de prueba con fauna y daño activos

Godot 4.7.2, escena seleccionada por `ForestAdventureCatalog`, manos simuladas por contactos reales del HUD, no eje virtual. Una colocación focal inicial sobre suelo antiguo, después caminar, saltar, agacharse y transportar desde la entrada de la extensión hasta el banco del portón. No se suprime daño ni fauna en estas seis pasadas, ni se cambian posiciones de Diego para salir de un reto.

| Aventura | Longitud anexo | Meta x | Compacto espejo 30 Hz | Salud | Normal 60 Hz | Salud | Apoyos móviles por ruta | Fuera encuadre |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| 3-1 | 26000 | 73385 | 113,60 s | 1/3 | 113,30 s | 1/3 | 13 | 0 |
| 3-2 | 24500 | 71625 | 110,77 s | 2/3 | 112,38 s | 1/3 | 12 | 0 |
| 3-3 | 24500 | 71550 | 114,63 s | 3/3 | 115,72 s | 3/3 | 13 | 0 |

Inventario de carga final: 7 capítulos por fase, 37/31/27 enemigos (10/10/5 nuevos), plataformas móviles totales 15/21/23, 74/80/86 piezas, faroles x25360 y x48005/47745/47670. El número de combates del tramo final de 3-3 se redujo deliberadamente para no superponerlos a recepciones obligatorias.

**36/36 comprobaciones por configuración, 72/72.** Cabeza y pies se mantuvieron en cuadro por encima del HUD, daño y máscaras intactos. Tiempos simulados dentro de 105–135 s; cada reto usa apoyo real o paso directo con su peligro, no temporizador de salida. 30 Hz/640×360 en espejo; 60 Hz/1280×720 normal. No equivalen a tiempo humano ni prueba física de móvil.

La primera pasada geométrica aislada (30/30, 104/106/102 s respectivamente) sirvió para detectar diferencia de ritmo. En una pasada viva inicial el Tablizo perseguía hasta los estribos de salto y derribaba al héroe; se separaron nacimientos de recepciones, se añadieron bóvedas físicas que cortan la visión y permiten agacharse o doble salto, y se trasladó el duelo del cabrestante a otra estancia. Se conservó la agresividad/daño. 3-3 incorpora 800 px y un reto final de dintel adicional. No se cuentan las pasadas fallidas como pruebas verdes.

## Comportamientos independientes

**17/17 a 30 Hz y 17/17 a 60 Hz (34/34).** Aislada sólo la participación de fauna para distinguir la física de mecanismos: la losa real desciende bajo su pasajero y vuelve al estribo tras soltar el peso; pausa conserva carrera y posición; prensa accionada por disco físico, no aplasta la cápsula al cerrar, queda sólida al despejarla; roca avisa y causa exactamente un corazón por contacto barrido; la pieza histórica trasladada no aparece al caminar por debajo y se recoge/persiste tras doble salto. Las pruebas de tiempos con fauna activa anteriores no tienen este aislamiento.

## Capturas reales de referencia y añadido

Compatibility/OpenGL 4.5 en Mesa llvmpipe, 1280×720. [Patio antes](patio-antes.webp), [mismo lugar conectado](patio-conectado.webp), [pozo en funcionamiento](pozo.webp), [torno físico](torno.webp). Una posición inicial focal anterior al mecanismo y el cruce posterior por gestos. Dos comprobaciones de captura en los apoyos reales, 2/2. Pozo: pie (51813,09;491,23), losa (51865;491,23), progreso 0,744. Torno: pie (59245,52;448,51), losa (59297,43;448,52), progreso 0,970. El límite anterior cambiaba posición horizontal de cámara; se compara la misma localización física, no se deforma la imagen. Se conserva la cenefa/relieve 0.45 y no se copia arte de Nintendo. Las tolvas tienen chorro irregular y base de sedimento, los tornos carriles con pilares, las galerías muro de fondo bajo los fosos. Los antiguos rótulos del arranque vistos en una sonda focal no son instrucciones nuevas del anexo.

## Reproducción

Desde raíz Godot 4.7.2:

```sh
RUINAS_EXPANSION_LIVE=1 RUINAS_ROOF_COMPACT=1 RUINAS_TOUCH_MIRROR=1 SUPER_DIEGO_TEST_HZ=30 godot --headless --path . --script res://tools/tests/test_ruins_expansion_v4.gd --fixed-fps 30 --audio-driver Dummy
RUINAS_EXPANSION_LIVE=1 SUPER_DIEGO_TEST_HZ=60 godot --headless --path . --script res://tools/tests/test_ruins_expansion_v4.gd --fixed-fps 60 --audio-driver Dummy
RUINAS_ROOF_COMPACT=1 SUPER_DIEGO_TEST_HZ=30 godot --headless --path . --script res://tools/tests/test_ruins_expansion_mechanisms_v4.gd --fixed-fps 30 --audio-driver Dummy
SUPER_DIEGO_TEST_HZ=60 godot --headless --path . --script res://tools/tests/test_ruins_expansion_mechanisms_v4.gd --fixed-fps 60 --audio-driver Dummy
RUINAS_EXPANSION_CAPTURE=/tmp/ruinas-v4 godot --path . --script res://tools/tests/capture_ruins_expansion_v4.gd --fixed-fps 60 --audio-driver Dummy --rendering-method gl_compatibility --resolution 1280x720
python3 .agents/skills/crear-dinamicas-salto-heroes/scripts/validar_dinamicas.py --actual docs/dinamicas/ruinas_expansion_v4.json
```

La ruta focal no inventa las llaves para abrir el portón: el ensayo común de campaña audita conservación del objetivo, puerta y guardados. Las suites históricas que esperan faroles en los índices antiguos necesitan un conductor del mapa nuevo; no se proclaman ejecuciones verdes de esas suites. Ninguna prueba humana de 10 años ni Android físico se realizó en este trabajo local. La generación de APK y pruebas completas corresponden al integrador común; no se modificaron sonido, jefes o campañas ajenas.
