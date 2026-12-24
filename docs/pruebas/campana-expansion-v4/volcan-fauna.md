# QA focal · fauna añadida Volcán V4

Escenas reales 8-1/8-2/8-3, 21 nuevas plazas (7 por aventura); cinco familias del repertorio local presente en la campaña. Sonda `tools/tests/test_volcan_expansion_fauna.gd`, independiente del código de autoría. Ningún cambio de IA, daño, velocidad, posiciones de enemigos, máscaras, relojes de ataque ni colisiones. Una colocación inicial en suelo real antes de cada encuentro focal; después únicamente pulsaciones/arrastres del HUD clásico, ajustados al tamaño del área de juego. Fauna normal activa, no se aíslan las criaturas. No es una partida humana ni se usan colocaciones entre acciones de un encuentro.

## Los 21 encuentros y tres salidas por lava

| Configuración | Adquisiciones y compromisos | Contrajuego sin daño | Salida por cauce | Comprobaciones |
|---|---:|---:|---:|---:|
| 30 Hz, 640×360 espejo | 21/21 | 21/21 | 3/3 | **150/150** |
| 60 Hz, 1280×720 normal | 21/21 | 21/21 | 3/3 | **150/150** |

Cada guardián detecta, inicia preparación corporal, sigue físicamente a Diego durante ella a velocidad mayor que patrulla, compromete el ataque sin traza ni lesión anticipadas. Las seis criaturas aéreas no ganan altura durante persecución en TELL. El conductor alcanza 330 px/s reales, no cambia velocidad del juego. Resultados de recorrido observado en TELL (no longitud de patrulla; solo muestras con visión real):

| Especie | Plazas por configuración | Carga nominal (s) | Avance 30 Hz (px) | Avance 60 Hz (px) | Velocidad máx. observada (px/s) |
|---|---:|---:|---:|---:|---:|
| Carbonujo | 6 | 0,626 | 148,1–170,3 | 140,5–174,9 | 285 |
| Forjillo | 3 | 0,539 | 59,6–75,6 | 135,3–146,4 | 299,8–300,0 |
| Magmalandra | 4 | 0,504 | 78,4–164,5 | 130,0–163,2 | 350,2 |
| Obsidionte | 2 | 0,729 | 95,1–226,3 | 172,1–297,2 | 270,0–270,2 |
| Cenizal | 6 | 0,586 | 109,3–161,5 | 139,8–165,5 | 308,1–364,5 |

El contrajuego de los terrestres consiste en salir de alcance con el mando y saltar las ondas. Para Cenizal, cruzar físicamente el cauce corto siguiente tras el compromiso del disparo: la primera sonda, que se detenía en el borde, recibió un proyectil; el jugador puede evitarlo por esa salida real. Todas las pasadas finales de retirada concluyeron 3/3.

Tres guardianes terrestres (Carbonujo 8-1, Magmalandra 8-2 y 8-3) persiguen a Diego al borde; éste salta y aterriza en firme tras el cauce, sin que el enemigo penetre en la lava. Pies de llegada: (40421,95;609,90), (41040,41;609,90), (42771,30;609,90) a 30 Hz; (40423,32;609,92), (41041,04;609,92), (42768,86;609,92) a 60 Hz. Salud 3/3. No se fabrican posiciones sobre plataformas ni se invocan estados de ataque.

## Contactos ofensivos deliberados

En encuentros separados, `--impacts` usa un nuevo ejemplar en escena fresca y se mantiene al alcance del ataque en apoyo firme después del gesto. Cada familia causó exactamente **3→2** tras comprometer ataque y emitir su efecto físico, sin roce corporal previo. Distancia centro horizontal al impacto: Carbonujo 66,0/66,6; Forjillo 74,4/74,8; Cenizal 94/94; Magmalandra 63,8/64,6; Obsidionte 58,5/58,7 px (30/60). Onda, escoria, chispas, lengua y púas tienen daño, no mera animación. El contrajuego anterior prueba la otra decisión con los mismos perfiles.

## Acceso aéreo y revisión del diseño

En la primera revisión a y475, el conductor de 30 Hz alcanzaba la cota pero en 8-2/8-3 no coincidía al descender en el sensor; a 60 Hz los tres pisotones directos eran posibles. A petición del integrador se redujo sólo la altura inicial de los seis Cenizal añadidos, de y475 a y500 (sin cambiar la familia, ataques, límite de ascenso ni velocidades), y se repitieron los 21 encuentros/contrajuegos e impactos. El centro del nido permanece x=gap_right+530, separado 170 px del borde derecho de la cornisa opcional; y500 queda sobre esa cota y507 y el suelo y600. No se ocultó el fallo anterior: el conductor seguía pasando por encima sin caer sobre el sensor si insistía en un doble salto directo a 30 Hz desde el primer caso. La solución de juego es aprovechar el apoyo existente.

- 8-1/30: doble salto desde firme, altura ~217,5 px, derrota real, salud 3/3.
- 8-2/30: segunda plaza; desde suelo sube y pisa la cornisa y507, salta hacia el animal (164,56 px de altura sobre la cornisa) y lo pisa, salud 3/3.
- 8-3/30: primera plaza; misma maniobra de cornisa, altura 132,45 px, derrota real, salud 3/3.
- 8-1/2/3 a 60 Hz: marcha fina y doble salto desde suelo (~227,9 px), tres derrotas reales, salud 3/3.

El pisotón se verifica por desaparición/derrota real del enemigo, no por una AABB aproximada ni llamada a `defeat`. Los contrastes de 30 con la cornisa comienzan debajo de ella y la alcanzan por sus propios mandos. Son tres contactos demostrados por cadencia (uno por aventura), no promesa de que toda trayectoria de salto termine en un pisotón. Todos los seis voladores evaluados mantienen techo reactivo y contrajuego normal en las dos cadencias.

## Resultado completo final

Con la cota nueva y contrajuego descrito, **184/184 en 30 Hz** (incluye cuatro comprobaciones de aproximación desde las dos cornisas) y **182/182 en 60 Hz**; total **366/366**. De las anteriores, 150 por configuración son adquisición/ataques/evitación/cauces, otras 20 son contactos intencionales y el resto pisotones reales. No se ocultaron los ensayos previos fallidos; se verificaron alternativas físicas sin modificar IA ni mover a los actores.

## Reproducción

```sh
godot --headless --path . --script res://tools/tests/test_volcan_expansion_fauna.gd --fixed-fps 30 --audio-driver Dummy -- --ticks=30 --compact --mirror --impacts --stomps
godot --headless --path . --script res://tools/tests/test_volcan_expansion_fauna.gd --fixed-fps 60 --audio-driver Dummy -- --ticks=60 --impacts --stomps
```

Sin `--impacts`, se comprueban las 21 plazas y tres cauces. `VOLCAN_EXPANSION_PHASE=1|2|3` focaliza una aventura. La variante `--stomps` es un contraste adicional de alcance aéreo con marcha fina, doble salto o uso de cornisa real, separado del ataque/contrajuego normal. No se ejecutó Android físico; los resultados son de Godot 4.7.2, HUD con entradas táctiles simuladas y física de las escenas de catálogo. Este contraste no mide duración completa de fase ni sustituye las pruebas integrales de campaña.
