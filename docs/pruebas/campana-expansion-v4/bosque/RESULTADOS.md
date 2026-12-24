# Bosque Esmeralda V4 · física y recorrido de la ampliación

**Fecha:** 24/12/2026. **Referencia:** base de estudio `eab2f94`, especificación previa `58e3b5a` (el estudio se cerró a las 18:25 CET antes de editar el código productivo). Se ha usado la escena real que selecciona `ForestAdventureCatalog` y el mismo controlador táctil clásico. Linux, Godot 4.7.2, física fija 30/60, escritorio 1280×720 y compacto 640×360 en espejo. No se dispone de una primera partida humana ni de teléfono físico.

## Recorrido continuo: medidas, no estimación

Cada intento prepara una sola posición de diagnóstico antes de la meta antigua, cruza físicamente hasta la ampliación, atraviesa los siete capítulos sin recolocar a Diego, transporta al protagonista sobre **los dos troncos guiados reales** (embarque, avance y desembarque), y termina antes de insertar las llaves en el nuevo portón. Se aísla fauna **solo** para esta medida física reproducible. Se mantiene la gravedad, carrera, doble salto y contactos nativos; la espera si el tronco está lejos es la espera mecánica de embarque, no un tiempo añadido por la prueba. No se da por completada la misión ni se conceden llaves. Los trayectos rápidos pueden ser menores.

| Fase | Longitud añadida | Plazas nuevas | Familias conservadas | 60 Hz normal (s) | 30 Hz compacto (s) | Contactos con soportes (60/30) |
|---|---:|---:|---:|---:|---:|---:|
| 1-1 | 24600 px | 14 | 3 | 126,317 | 125,733 | 54/54 |
| 1-2 | 25200 px | 16 | 4 | 130,750 | 130,233 | 53/53 |
| 1-3 | 25000 px | 17 | 5 | 120,817 | 120,033 | 56/56 |

**48/48 comprobaciones** en cada configuración. Salud 3 al final de las seis travesías. Las seis alcanzan el intervalo objetivo 105–135 s; la diferencia no es una duración humana garantizada. En las mismas rutas la guía transportó 818,8+332,9 / 981,8+343,9 / 934,5+308,6 px (60), y 810,7+328,8 / 976,3+341,1 / 910,2+309,5 px (30). Una variante rápida de 1-1 que toma únicamente las raíces fijas en lugar de ambos troncos tardó 101,550 s; es una opción de velocidad, no el recorrido cronometrado ordinario.

**Tiempo por capítulo (60):**
- 1-1: 12,45 · 14,12 · 14,68 · 14,48 · 14,00 · 41,13 · 15,45 s.
- 1-2: 13,32 · 45,63 · 14,25 · 13,67 · 16,10 · 13,57 · 14,22 s.
- 1-3: 13,10 · 15,70 · 34,40 · 15,00 · 15,63 · 14,03 · 12,95 s.

Los capítulos de transporte son más largos que los de rebote porque incluyen un viaje sobre una rama animable real y la ventana de embarque. Alternativa por las raíces bajas sin espera obligatoria.

## Mecanismos y mandos

Las pruebas de diagnóstico colocan a Diego una sola vez sobre cada zona de soporte, dejan caer el cuerpo por gravedad y observan la colisión, desplazamiento y salida con Salto. **111/111** en 60 normal y 30 compacto, con fauna aislada para medir contacto. Se verifican los cinco apoyos dinámicos por fase, la pausa, lianas, rescate hacia ambas orillas, reaparición nativa y montura.

- Pulso: desplazamientos máximos observados 87–120 px sobre el recorrido; Diego acompaña al cuerpo en movimiento; 90 ticks de carga a 60 o 45 a 30 en 1,5 s.
- Balanza: hasta 0,109 rad al cargar excéntricamente a 60, 0,080 a 30; el dibujo y colisión giran juntos.
- Contrapeso: bajar el apoyo ocupado levanta su rama pareja entre 52,5 y 66,5 px; contacto sostenido (no se activa desde el aire).
- Flexión: cede 70 px con carga real; vuelve a reposo al descargar.
- Guía: sostiene a Diego y le transporta 121–146 px en el diagnóstico de 1,5 s, además de los cruces más largos medidos arriba.
- Liana: desde el fondo físico, Salto doble y arrastre Arriba agarran el nudo; durante 1 s el personaje se desplaza 74–135 px sujeto, luego suelta y aterriza voluntariamente.
- Ramón 1-2: preparación en claro usando reaparición nativa de la montura, **Acción mediante toque real**, cruza el primer vano montado y salta de vuelta al mismo banco sin desmontar ni recolocarse. La ruta a pie se acredita con los recorridos continuos.
- Los dos faroles, tres llaves, colección total 74/80/86, ocho jefes y entrenamiento no se sustituyen. Auditoría común de integración 573/573 frente a referencia histórica tras todos los `call_deferred`: no cambia ningún premio especial ni ID previo; solo piezas ordinarias en destinos V4. Se comprobó puerta vieja físicamente transitable con 0 llaves, sin victoria; el portón real está en la nueva meta.

## Fauna viva y equidad

Prueba `--fauna`: los tres primeros capítulos (uno de cada aventura) se atraviesan con toda la fauna viva, salud 3; se observan adquisiciones del objetivo de las nuevas criaturas. Después, una posición diagnóstica en otra plaza de Lengüín permite comprobar persecución 95,8–95,9 px y **golpe real, salud 3→2**. En una segunda plaza libre de refugios y con visión física, Diego salta al ver el gesto de ataque, éste se cancela antes de ejecutar por perder la oportunidad y no resta salud. No hay máscaras, invulnerabilidad ampliada ni ataques falsos. 30 compacto **27/27**; 60 normal se verificó la misma batería por fase, corrigiendo la colocación diagnóstica de 1-1 para respetar la orientación frontal.

Una prueba exploratoria de ruta completa con fauna viva recibió un golpe durante el primer tronco de 1-1 y recuperó el recorrido mediante las raíces estáticas, sin respawn. Llegó al último capítulo con una vida, 14 criaturas en persecución, 4 que iniciaron un golpe y 6 derrotadas; el conductor no completó la última llegada. Demuestra daño y recuperación reales, no acredita una partida humana o seguridad invulnerable.

## Capturas y coste

Capturas reales de OpenGL Compatibility (Mesa llvmpipe), con Diego apoyado por contacto en las seis imágenes; se ocultan únicamente los dos recordatorios de inicio del juego que no corresponden al punto de diagnóstico. Se utiliza el atlas original de 0.45 y los elementos raster propios, escalados uniformemente; suelo real y ramas en sus horquillas. Las fibras móviles se unen a los árboles y llevan argolla en el punto de contacto. No son un diseño simulado fuera del juego.

- 1-1 [pulso 1280×720](bosque-v4-1-1-pulso-1280x720.webp) y [640×360](bosque-v4-1-1-pulso-640x360.webp).
- 1-2 [guía 1280×720](bosque-v4-1-2-guia-1280x720.webp) y [640×360](bosque-v4-1-2-guia-640x360.webp).
- 1-3 [presión 1280×720](bosque-v4-1-3-presion-1280x720.webp) y [640×360](bosque-v4-1-3-presion-640x360.webp).

Perfil diagnóstico 1-3, 400 ticks de física por punto con fauna viva, en headless Linux con otros procesos del proyecto en paralelo: 713 hijos directos antes de quitar dos nodos de dibujo de guía (base 534, +179), 2498 nodos totales (base 1919) y 61/58 objetos activos de física 2D (base 59). La duración de pared de 400 ticks simulados fue 1,457 s en el punto V3 y 1,053 s en V4, con salud 3 (base 0,939 s). Los monitores del motor devolvieron muestras constantes 17,508/23,511 ms bajo concurrencia y no permiten una comparación fiable de p95 independiente de la carga: no declarar una garantía de rendimiento. Las ramas, lianas y enemigos suspenden su trabajo lejos de Diego, los resortes retornan temprano cuando descargados y las texturas se comparten. Revisar rendimiento real en móvil.

## Reproducción

```bash
godot --headless --path . --fixed-fps 60 --script res://tools/tests/test_forest_expansion_v4.gd -- --ticks=60
godot --headless --path . --fixed-fps 30 --script res://tools/tests/test_forest_expansion_v4.gd -- --ticks=30 --compact
godot --headless --path . --fixed-fps 60 --script res://tools/tests/test_forest_expansion_v4.gd -- --ticks=60 --mechanics
godot --headless --path . --fixed-fps 30 --script res://tools/tests/test_forest_expansion_v4.gd -- --ticks=30 --compact --mechanics
godot --headless --path . --fixed-fps 60 --script res://tools/tests/test_forest_expansion_v4.gd -- --ticks=60 --fauna
godot --headless --path . --fixed-fps 30 --script res://tools/tests/test_forest_expansion_v4.gd -- --ticks=30 --compact --fauna
godot --headless --path . --fixed-fps 60 --script res://tools/tests/profile_forest_expansion_v4.gd
godot --path . --rendering-method gl_compatibility --script res://tools/tests/capture_forest_expansion_v4.gd -- /tmp/bosque-v4
```

`--phase=1|2|3` limita una aventura; `--fast` permite la ruta a pie por debajo del tronco; `--live` mantiene fauna viva en el recorrido largo (más exigente). Las capturas son de puntos diagnósticos, no vídeo de una partida real. Se usan ilustraciones originales aprobadas del Bosque; no se toma arte ni música de Nintendo.
