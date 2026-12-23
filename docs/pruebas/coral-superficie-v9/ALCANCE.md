# Costa de Coral V9 · aislamiento, conservación y comparativa

## Referencia y método

Base exacta `72fd00616ccdef8354930c0565f606fa6b9ed0f3` (APK #439). Se extrajo su árbol publicado (`project.godot`, `game`, `tools`), con caché de importación de recursos idénticos y Godot 4.7.2 estable. La ejecución del contrato de alcance V8 en esa base pasó **71/71** sin errores. La captura de diagnóstico de tres aventuras y Corazán coincidió en todos los campos de los cuatro escenarios con la cadena histórica de portones y V8, incluidos los hashes de dominio de toda la fauna y los textos de advertencia.

No se reemplaza una referencia histórica para hacer pasar un resultado. V9 crea los deltas independientes `coral_v9_scope_delta.json` y `coral_v9_global_delta.json`. La prueba global enlaza su campo `before` con las referencias previas exactas (V2, portones, texto V5 y relieve V8), acepta únicamente campos de escenario/posición explícitos en las tres aventuras y plataforma/posición de la arena Corazán. En las otras 21 aventuras y siete arenas, siguen las comparaciones de geometría, progreso, mandos, diseño, anatomía, suministro y escena preexistentes sin excepción.

- Se comparan los mismos IDs y tipos de colección: 74/80/86. Se comprueba una partida previa con esos premios ya obtenidos; no deben reaparecer por cambiar de cota. Se conserva el vestuario, el perfil, las victorias/secretos y el reinicio de llaves del intento.
- Se preservan inicio/meta/ancho, tres llaves distintas, dos faroles, tres claros físicos, ubicación/actividad del secreto aprobado y su tótem, portón e IDs de los arrojadizos.
- Se comprueban multiplicidades exactas de las especies normales (49/42/39), tamaños y anatomía por especie incluyendo geometría del pisotón; los depredadores especiales de #439 (13/17/11) se redistribuyen con cuota V9 expresa de **8/12/9** (8 espadas / 5 morenas, 5 medusas y 2 espadas / 4 tiburones, 2 morenas, 2 medusas y 1 espada). La primera ruta activa mostró concentración de espadas y golpes repetidos donde las ensenadas son más cortas. Reducir esa densidad da salidas justas sin perder una especie. Refugios (5/4/4) y pecios (1/3/2, carga reversible en 2-2) conservan la cantidad previa; no se permiten pérdidas silenciosas.
- Como V9 redistribuyó los índices de aparición, el cap final por índice de Costa de portones se verifica por **todos** los cuerpos y alcance efectivo de la fauna, incluyendo que no adquieran a Diego desde dentro de la reserva final ni que los dominios de depredadores la invadan. Los caps históricos de los otros siete mundos conservan exactamente su prueba original.
- La arena de Corazán pasa de agua sellada y aparición sumergida a agua abierta con salidas sobre apoyos físicos. Los arrojadizos, vida, tuning del protagonista, ID, script de escena y prohibición de daño por pisotón/brazada ofensiva permanecen. La nueva geometría y los puntos de aparición/suministro están enumerados.

El productor `tools/tests/build_coral_v9_deltas.py` compara ambos diagnósticos, rechaza cambios protegidos y sólo genera JSON en `/tmp`. Es un instrumento de revisión, no una actualización automática de fixtures:
```bash
CORAL_COMBAT_SCOPE_CAPTURE=/tmp/v9-scope/coral.json godot --headless --audio-driver Dummy --fixed-fps 60 --path . --script tools/tests/test_coral_combat_scope.gd
godot --headless --audio-driver Dummy --fixed-fps 60 --path . --script tools/tests/probe_coral_v9_scope.gd -- /tmp/v9-scope/global-normalized.json
python tools/tests/build_coral_v9_deltas.py /tmp/base-439-scope /tmp/v9-scope /tmp/deltas-v9-revision
```
Ejecutar los mismos diagnósticos en la base publicada, sin superar 1 proceso Godot por tarea. La proporción 60/40 se mide aparte durante las rutas vivas; no se deriva de la extensión horizontal ni de estos hashes.

## Comparativa visual #439/V9

`tools/tests/capture_coral_v9_ab.gd` genera doce muestras de escena real por revisión (dos medios × tres aventuras × dos resoluciones). Se conserva el mismo punto de cámara, misma semilla, escena real, 30 ticks desde aparición, movimiento reducido, resolución y zoom. La cámara editorial se coloca en el punto sin teletransportar a Diego ni manipular colisiones o IA. La muestra sirve para examinar materiales, pendiente, cobertura, soporte y lectura de la ruta, no para demostrar una partida terminada o FPS móviles.

| Fase | Punto superficie (X,Y) | Punto buceo (X,Y) |
|---|---:|---:|
| 2-1 | (4450,430) | (7650,890) |
| 2-2 | (6900,430) | (9400,920) |
| 2-3 | (31500,330) | (5700,890) |

- 1280 × 720, zoom 1; 640 × 360, zoom 0,74 y controles espejo.
- WebP generado por la textura real del viewport de Compatibility. Sin edición posterior de materiales ni sustitución por ilustración estática.
- El ejecutor local denegó inicialmente los sockets Unix de Xvfb (EPERM). Se resolvió con conexión local TCP por loopback y Xauthority en un display temporal autorizado, sin iniciar servicios externos; la captura real utilizó OpenGL 4.5 Compatibility, Mesa llvmpipe y Godot 4.7.2. No es un render dummy ni una imagen generada. VSync no estaba soportado y no se atribuyen cifras de FPS.

## Regresiones y sustituciones explícitas

Los arneses históricos `test_coral_level_01.gd`, `02` y `03` mantienen los antiguos canales con balsa, cobertura de los tres secretos y su retorno. Se distinguen las nuevas pozas saltables de escollera (sin exigir ficticiamente una balsa donde nunca la hubo); se comprueba íntegramente el número histórico de canales 5/3/8. Segunda llave sumergida y tercera emergida, ambas por contacto con objeto físico. En 2-2 el antiguo test suponía los tres cristales submarinos; los conserva ahora por ID, uno por brazada y dos desde la base de sus ascensores y saltos reales a terrazas altas. Se mantiene la comprobación de tres cristales persistentes tras la salida. Los tests opcionales de V8 que exigían una mayoría de longitud submarina (por ejemplo `test_coral_ocean_route.gd` y antiguas parcelas exactas de `test_coral_relief_routes.gd`) son referencias históricas, no la prueba activa de campaña: el recorrido vivo temporal V9 los sustituye como criterio funcional, no se intenta maquillar una mayoría acuática que ya no se desea. Pruebas de colisión, apoyo, relieve existente, pecios, fauna y colección siguen en sus suites focales.

La primera pasada legacy 2-2 reveló que una poza nueva empezaba a sólo 60 px del canal original, causando sobrepasar un banco al saltar de la balsa. Se desplazó el comienzo de la poza para dejar **240 px** de banco sólido y se reensayó la balsa, sin rebajar la exigencia de aterrizaje.

## Resultados

- Alcance V8 en base exacta: 71/71.
- Alcance de Costa V9: **167/167**, cero fallos, Godot 4.7.2, 60 Hz. Incluye nueva identidad mixta de Corazán y retorno a saves de #439.
- Alcance global: **2047/2047**, cero fallos, 24 aventuras y 8 arenas reales, Godot 4.7.2 a 60 Hz. Otras 21 aventuras y 7 guardianes exactamente fuera del alcance. Tras redondear las esquinas inferiores de las dos cubiertas planas de los pecios V9 de 2-3, se regeneró y revisó el delta una última vez: únicamente cambió `world_02_level_03/static_geometry_digest`. El delta local, censo, identidad y demás secretos/mecanismos permanecieron byte-equivalentes. Se repitieron 167/167 y 2047/2047 sin errores. Las muestras visuales elegidas de 2-3 están a x31500 y x5700, lejos de ese ajuste localizado a x46555.
- Regresiones legacy a 60 Hz: **112/112** (2-1 40/40, 2-2 37/37, 2-3 35/35). Se preservan la gruta (entrada baja, cubierta seca opcional, vida única y retorno), el muelle (tótem, tres repisas, hojas, corazón único, reintento conservado), la Cueva de Marea (cubierta seca, elevador, dos balsas, cristal persistente y rampa), las balsas históricas (5/3/8), ambos faroles por fase, las tres llaves, el portón, selector y persistencia. Los arneses son sondas locales con reposiciones iniciales y fauna aislada en geometría, no sustituyen los recorridos V9 de campaña con enemigos activos.
- Comparativa visual definitiva #439/V9: **12/12 + 12/12**, capturas reales a puntos y tamaños iguales. También 12 recapturas de revisión intermedia. En la inspección inicial se detectó una junta recta roca/arena en el malecón de 2-2; la respuesta se limitó al shader de materiales, con transición irregular de 100 px hacia el sedimento real y atenuación de la tabla. Recapturada e inspeccionada en 1280 y 640: desaparece el corte vertical abrupto sin mover el collider.

### Láminas comparables

| Aventura | 1280×720 | 640×360 |
|---|---|---|
| 2-1 · Playa y arrecife | [Superficie y buceo](2-1-ab-1280.webp) | [Compacto](2-1-ab-640.webp) |
| 2-2 · El naufragio | [Superficie y buceo](2-2-ab-1280.webp) | [Compacto](2-2-ab-640.webp) |
| 2-3 · Los acantilados del faro | [Superficie y buceo](2-3-ab-1280.webp) | [Compacto](2-3-ab-640.webp) |

Cada lámina conserva píxeles de captura a tamaño nativo de viewport; sólo añade rótulos fuera de la escena y recompresión WebP (`tools/tests/compose_coral_v9_ab.py`). El contraste muestra la antigua superficie dominada por el mar frente a las nuevas dunas, malecones, acantilados y el regreso al relieve submarino. Las capturas son de escenario real con cámara editorial fija, no una partida ni un vídeo, y no sustituyen pruebas en teléfono físico.

### Llamadas de dibujo a cámara fija (informativo)

| Fase / medio | 1280 #439 → V9 | 640 #439 → V9 |
|---|---:|---:|
| 2-1 superficie | 290 → 48 | 77 → 48 |
| 2-1 buceo | 101 → 227 | 84 → 218 |
| 2-2 superficie | 110 → 68 | 94 → 63 |
| 2-2 buceo | 437 → 444 | 420 → 429 |
| 2-3 superficie | 218 → 51 | 45 → 48 |
| 2-3 buceo | 281 → 298 | 91 → 88 |

Las llamadas bajan en varias superficies pero suben en ciertas vistas submarinas donde hay más geometría y materiales. Por eso no se proclama una reducción universal del coste ni se convierten estadísticas de escena fija en FPS. Los efectos localizados y la lectura de la ruta se inspeccionan aparte.
