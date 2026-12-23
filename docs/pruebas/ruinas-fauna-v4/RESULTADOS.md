# Ruinas del Sol · persecución reactiva v4
Base exacta: main `af227f1eeae420dcd53276200c42d4e3c2598a65`. Encargo del 23/12/2026, 18:37 CET. Alcance exclusivo de las cinco especies normales y variante escarabajo de 3-1, 3-2 y 3-3. Conserva las 64 plazas (25/19/20), tamaños, perfiles físicos, rutas, secretos, dos faroles jugables, tres llaves, puzles y portones.

## Reproducción del defecto
En el código base, `can_see_player()` equivalía a estar dentro del alcance del ataque y `_follow_between_attacks()` excluía varias familias. El vuelo solo sesgaba una función de patrulla y la recuperación volvía siempre a casa. Medición base en escenas del selector, 120 pasos de física con Diego en terreno próximo, pausa inicial/entradas originales: Dunizco #6, Tablizo #9 de 3-1, Pilastrón #11 de 3-2 y Solrueda #11 de 3-3 registraban cero ticks visibles para un objetivo a `reach+100`. En Tablizo x16597,93→16480,56 con Diego x16890, y Pilastrón x37201,10→37127,51 con Diego x37453: se alejaban de él. La vasija #2 a x1051 tenía piedra interpuesta; en ese caso el rechazo de visión es correcto y se conserva como prueba de oclusión.

## Intervención
- Percepción separada del alcance de ataque, raycast físico a 10 Hz como máximo durante la actividad (más consulta de compromiso), memoria 0,95 s y reacquisición. Suelo y cuerpo reales, límites de autoría/portón, ventana de entrada, santuario, refugio del escarabajo y protección de desembarques.
- Acercamiento físico dirigido a distancia táctica distinta por familia; frenada, inversión, investigación y retorno sin salto de posición. Retorno bloqueado abandona su orden tras 0,85 s sin progreso. La vasija fija orienta el pico sin mover su pedestal.
- Se elimina la alerta/predictor de fauna previo al golpe y el texto automático del escarabajo; conservar la aparición ambiental, gestos y señales del escenario. Recalcular destino hasta el evento de emisión/despegue, comprobar apoyos, barrer las colisiones reales y no perseguir con un ataque ya lanzado. El disco no vuelve ofensivamente si Diego no está en la dirección de la vuelta; cuando procede, pausa nueva y 1,28 s de gesto con la misma calle física. El rayo se expande durante 0,20 s dentro de los 0,32 s de emisión; su daño coincide con el tramo pintado.
- Reutilización de los atlas existentes, articulaciones y pose natural. Sockets medidos sobre el raster original: Arcilón (242,5; 50,5)/256×230 y (170,5; 54,5)/178×163, boca/pico; Tablizo (221,5; 90,5)/256×225 y (156,5; 66,5)/178×144, ranura. La interpolación del socket sobre la malla articulada es la misma que usa la textura. Se retiró el estiramiento genérico extra en la fase de preparación. Sin nuevo arte, figuras sustitutas ni cambios de collider.

## Prueba de desplazamiento real
Godot 4.7.2 exacto, escenas 3-1/2/3 del selector y controles normales de Diego. El héroe se retira lentamente durante la medida. Casos de ambos lados, 1280×720 y 640×360; cadencias fijas 30/60 FPS (no medición de rendimiento, física del proyecto sin cambiar). Los valores son equivalentes en ambas cadencias para el ensayo normal:

| Clan / plaza | Avance real hacia izquierda | Avance real hacia derecha | Diego retrocede (izq./der.) |
|---|---:|---:|---:|
| Arcilón 3-1 #18 | 81,66 px | 78,55 px | 23,49 / 23,49 px |
| Dunizco 3-1 #6 | 60,11 px | 71,22 px | 23,60 / 23,60 px |
| Tablizo 3-1 #9 | 113,69 px | 33,74 px | 23,34 / 15,48 px |
| Pilastrón 3-2 #11 | 44,21 px | 43,31 px | 23,49 / 23,49 px |
| Escarabajo 3-2 #5 | 96,93 px | 16,89 px | 23,42 / 12,83 px |
| Solrueda 3-3 #11 | 59,84 px | 70,98 px | 23,49 / 23,49 px |

La derecha del escarabajo dispone de menos espacio por el refugio, no debe invadirlo para aparentar mayor rango. La prueba comprueba percepción, avance real, distancia y territorio. En una ejecución con Diego pasando físicamente de derecha a izquierda con doble salto, Dunizco vuelve a perseguir y avanza 35,10 px a izquierda; Solrueda avanza 36,09 px. Ambos conservan tres corazones. Con las 25 criaturas de 3-1 activas, Arcilón avanza 38,65 px mientras Diego se retira 22,18 px. La prueba de vasija anclada confirma giro a ambos lados sin desplazamiento; se mide la pérdida de objetivo sin lectura de coordenadas a través de piedra, memoria inmutable y caducidad; el dato visible de Arcilón cambia 19,38 px antes de suelta y el impulso horizontal permanece fijo durante 50 muestras del proyectil posterior.

## Verificaciones focales locales
Comandos: `GODOT_BIN --headless --audio-driver Dummy --path . --fixed-fps 30/60 --script tools/tests/<suite>.gd`, datos de usuario aislados. Para el ensayo nuevo, `SUPER_DIEGO_RUINS_REACTIVE_COMPACT=1` usa 640×360. Para los históricos, `SUPER_DIEGO_RUINS_FAUNA_COMPACT=1` usa su lienzo compacto histórico; lectura a velocidad real usa también 640×360 y gesto táctil por interfaz normal/espejo.

| Suite | Normal 30/60 | Compacto 30/60 |
|---|---|---|
| `test_ruins_reactive_pursuit` | 54/54, 54/54 | 54/54, 54/54 |
| `test_ruins_tactical_routes` | 39/39, 39/39 | 39/39, 39/39 |
| `test_ruins_remaining_fauna` | 34/34, 34/34 | 34/34, 34/34 |
| `test_ruins_fauna` | 60: 38/38 | 38/38, 38/38 |
| `test_ruins_landing_guards` | 60: 18/18 | 18/18, 18/18 |
| `test_ruins_dust_touch` | 60: 8/8 | 8/8, 8/8 |
| `test_ruins_scarab_touch` | 60: 12/12 | 12/12, 12/12 |
| `test_ruins_fast_warning_readability` | mide 640×360 por defecto | 70/70, 70/70 |
| `test_ruins_tactical_pause_v2` | 60: 97/97 | 97/97, 97/97 |

Aserciones antiguas de destino congelado antes de suelta se actualizan para medir el trayecto físico tras el compromiso, el gesto natural/no predictor y el daño único real; retirada/jump se ejecutan con mandos del héroe. Se mantiene la comprobación de visibilidad de la criatura y controles en carrera, pausa sin avance, recuperación, rayo recortado desde su socket, recepción de repisa, frontera física de onda de piedra, retorno del disco y derrota/daño/esquiva. El retorno especial requiere que Diego esté realmente detrás, no que la rueda vuelva siempre sin verlo.

**Fallo preexistente, no ocultado:** `test_ruins_notice_touch_v2` a 60 FPS tiene 225/247 comprobaciones, 22 fallos de ubicación de tarjeta HUD a 640×360 tanto en el árbol base exacto como en el candidato (mismos mensajes de fallo). Esta prueba desactiva fauna explícitamente; fuera de alcance de la petición, no se cambió HUD ni la expectativa de esta prueba.

No se ejecutó la batería global de CI ni se afirma rendimiento móvil, grabación GL de esta iteración, instalación del APK ni partida humana en teléfono. La orden del usuario reserva la validación completa de Actions a ejecución manual.
