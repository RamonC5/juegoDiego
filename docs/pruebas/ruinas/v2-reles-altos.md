# Ruinas del Sol · lectura de los cinco relés de entrada

Validación independiente de `dcbc0cbeecde9e1d5500b1f89eaefa0d8945b67f`: elevar conjuntamente fuente, espejo y receptor 100 px permite leer el símbolo por encima de Diego en los dos relés de 3-2 y los tres de 3-3. Se mantiene la posición original de cada disco de suelo, su gesto deliberado, el ángulo relativo, las colisiones del recorrido y la recepción física. La altura del volumen óptico se amplía de modo que el rayo y su previsión puedan seguir cortándose contra obstáculos reales en la nueva posición. No se convierte una reacción en un contador ni se elimina la losa móvil de campaña.

## Legibilidad con Diego en el propio disco

La prueba `test_ruins_optical_retention.gd` amplía la medición de cámara a los cinco relés antes de activarlos, con Diego sobre suelo real. Verifica los rectángulos completos de fuente, receptor y placa original rotada, incluidos sus relieves principales, dentro del viewport y fuera del HUD/avisos presentes en ese frame. La cápsula actual de Diego de pie no invade la placa. Se comprueba también la circunferencia circunscrita de toda la placa cuadrada de 76 px (radio conservador 54, superior incluso al cuello radio46): permanece separada de la cápsula a lo largo de toda rotación posible, no sólo en un detente favorable.

| Resolución lógica | Separación mínima placa-cápsula en detente real | Margen conservador de toda la rotación |
|---|---:|---:|
| 1280×720 | 13,359 px de pantalla | 0,997 px |
| 1200×540 | 11,756 px de pantalla | 0,878 px |
| 640×360 en espejo | 6,947 px de pantalla | 0,519 px |

### Comparación directa con la altura anterior

Con el mismo protocolo de cámara, gestos y puntos iniciales sobre la base `49f3cdc0970e8f746b6a7ebbb72aa9c96dd13e68` (sólo los commits de prueba del ciclo/lectura), a 60 FPS tanto en 1200×540 normal como en 640×360 espejo resultaron **63/68** comprobaciones, exactamente cinco fallos esperados de separación visual (los cinco relés). Ningún fallo adicional de física, trayectoria óptica, funcionamiento, ciclo o cámara; ningún error de ejecución. La separación negativa confirma solapamiento de placa y cápsula, no falta de espacio en el viewport.

| Resolución | Peor separación del detente, antes → después | Margen de toda la rotación, antes → después |
|---|---:|---:|
| 1200×540 | −76,244 → +11,756 px | −87,122 → +0,878 px |
| 640×360 espejo | −45,053 → +6,947 px | −51,481 → +0,519 px |

La variante elevada supera los cinco criterios de separación además de los 63 criterios restantes que ya pasaban. No se presenta la línea base roja de legibilidad como un fallo previo de la física del juego.

El margen de toda la rotación usa incluso las esquinas transparentes del cuadrado original; la placa real en su detente conserva la separación mayor de la segunda columna. El resultado se refiere a los encuadres de preparación medidos, no a ausencia de cualquier superposición en todos los frames narrativos. El gesto abajo completa cada relé con la traza real, sin asignar `aligned` desde la prueba.

## Ciclo entero de la losa real de 3-2

La plataforma original `ruinas_02_00_1` conserva x2233, ancho225, extremos y249 e y586. El ensayo no elige una ventana de tres segundos que pueda caer por azar entre sus cruces. Mide los 10,8 s del ciclo (ida, parada y vuelta) más 0,12 s de margen con la plataforma y la puerta real enclavada. Se deben observar ambos extremos de altura y cortes en ambos sentidos, al subir y al bajar. Se consulta cada tramo contra el rectángulo de contacto de la losa en pantalla para detectar penetración visible ya al aproximarse; el raycast sigue siendo físico en producción.

| Altura de los relés | Tasa | Contactos de la losa observados | Reposo, evaluaciones/segundos | Movimiento activo, evaluaciones/segundos | Error máximo del extremo / penetraciones |
|---|---:|---:|---:|---:|---:|
| Anterior | 30 | 34 | 93/9,267 | 92/1,533 | 0,000 px / 0 |
| Anterior | 60 | 73 | 91/9,200 | 100/1,667 | 0,000 px / 0 |
| Elevada 100 px | 30 | 38 | 92/9,200 | 96/1,600 | 0,000 px / 0 |
| Elevada 100 px | 60 | 68 | 94/9,400 | 88/1,467 | 0,000 px / 0 |

Las cifras pueden variar por fase inicial y frecuencia de muestreo; en todos los ensayos llegan a ambas cotas físicas, cortan la ruta en ambas direcciones y no aparece ningún draw redundante en los intervalos quietos de movimiento reducido. La consulta en reposo permanece cerca de 10 Hz; la consulta dinámica es exactamente por tick físico durante los intervalos activos medidos. La puerta enclavada nunca vuelve a cerrarse al quedar un receptor temporalmente oculto; al retirar una piedra de una recepción todavía no enclavada, la estabilidad debe volver a completarse de forma real.

## Resultado reproducible

Godot 4.7.2 oficial con recursos importados; `test_ruins_optical_retention.gd` pasa **68/68** en 1280×720 normal, 1200×540 normal y 640×360 espejo, a 30/60 FPS (seis combinaciones). Se añaden los criterios de ciclo natural de la losa y separación/encuadre de los cinco relés a las pruebas anteriores de obstrucción animable, estabilidad, retención y retorno. No se altera producción desde este commit de validación. Los perfiles geométricos usan escenas de catálogo y aíslan sólo la fauna; no equivalen a una partida humana en teléfono físico.

```bash
godot --headless --audio-driver Dummy --path . --script res://tools/tests/test_ruins_optical_retention.gd --fixed-fps 30
RUINAS_OPTICS_WIDE=1 godot --headless --audio-driver Dummy --path . --script res://tools/tests/test_ruins_optical_retention.gd --fixed-fps 60
RUINAS_OPTICS_COMPACT=1 godot --headless --audio-driver Dummy --path . --script res://tools/tests/test_ruins_optical_retention.gd --fixed-fps 60
```
