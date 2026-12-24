# Pantano de Raíces V4 — evidencia de implementación

Fecha 24/12/2026. Especificación previa: [06-pantano-expansion-v4](../../specs/gameplay/06-pantano-expansion-v4.md), publicada en el commit documental `58e3b5a` al cerrar ≥30 minutos de estudio. Referencia anterior `eab2f94`. Motor Godot 4.7.2 estable, Linux cloud. Se distinguen conducción simulada, pruebas de colisión, render real y límites; no se ha probado en manos de un niño ni en un móvil físico. Las comprobaciones son focales/manuales, no una afirmación de 60 FPS sostenidos.

## Construcción

| Aventura | Anchura adicional | Capítulos | Cauces adicionales | Enemigos añadidos (especies totales) | Piezas totales conservadas |
|---|---:|---:|---:|---:|---:|
| 6-1 | 24.800 px | 7 | 8 | 8 (3) | 74 |
| 6-2 | 25.600 px | 7 | 8 | 9 (4) | 80 |
| 6-3 | 26.200 px | 7 | 9 | 10 (5) | 86 |

Se conservaron los tres claros de autoría (sin inventar guardados), las tres llaves, el secreto, V1–V3 y Manglón. Los dos faroles jugables pasan a bancos firmes adecuados a la anchura V4; nuevo descanso en `S+6000/S+6800/S+6600`. El único portón se traslada a la nueva meta, pero recoger llaves no lo abre. Los premios opcionales se recolocan con los IDs existentes. Las municiones de defensa no son coleccionables adicionales. Se reutilizaron materiales y atlas originales 0.45: no se copió arte, música ni mapas de Nintendo. Las mecánicas de giro, carga, mareas y relevos son física del escenario, no una animación que suplante la colisión.

## Duración adicional medida y recorridos físicos

Focal: `tools/tests/test_swamp_expansion_v4.gd`, entrada por `ForestAdventureCatalog`, única colocación inicial en suelo `S−75`; después ningún cambio de posición, velocidad, llaves o mecanismo por el guion. Fauna aislada exclusivamente para medir navegación, pruebas activas aparte. `Engine.physics_ticks_per_second` fijado explícitamente además de `--fixed-fps`. Se cruzan todos los cauces hasta aproximación a la nueva puerta, con esta cerrada y las tres llaves pendientes (la victoria se verifica mediante recorrido completo separado). Duración incluye movimiento de los transportes; inactividad cuenta pasos con desplazamiento menor que 0,2px; no esperar para obtener una duración artificial.

| Perfil | 6-1 tiempo / inactivo | 6-2 | 6-3 | Comprobaciones |
|---|---|---|---|---:|
| 60Hz, 1280×720 | 122,37 / 1,43s | 128,43 / 1,27s | 124,88 / 3,17s | **89/89** |
| 30Hz, 640×360 | 120,63 / 1,67s | 126,07 / 1,17s | 123,17 / 2,97s | **89/89** |

La conducción nominal cumple 105–135s en las tres fases y perfiles, sin congelaciones ni esperar por completar reloj. No es una media de usuarios. En el primer ensayo 60 normal se perdió contacto puntual en un convoy de 6-1 y había espera excesiva: se corrigió el ciclo para conservar el tronco vacío en su amarre hasta que Diego se acerca, con traslado/retorno físicos y dos refugios independientes. También se permiten reacciones a contactos intermitentes en el conductor, sin alterar un cuerpo o invulnerabilidad de producción. Tras corregir, el tramo de 3 troncos aparte fue 9/9 en 17,45s, y las dos campañas focales completas pasaron. Las dos compuertas V4 de 6-3 se accionan desde el centro agachado y cruzan físicamente bajo rama sólida, con traslado separado posterior.

## Física y cámara focal — 17/17 por perfil

`tools/tests/test_swamp_v4_mechanics.gd` carga el catálogo real, parte de orillas firmes antes de cada ensayo, y usa los mandos de Diego: círculo físico bajo suela, salto, deriva y compensación de posición, contacto y marea, descenso de manto por peso, flotación recuperada al saltar a otra raíz y agarre/soltado de liana voluntario. 60Hz normal: **17/17**, velocidad de soporte circular 51,2px/s, desplazamiento de carga 8,5px, manto 53,6px en 67 ticks de apoyo. 30Hz compacto: **17/17**, velocidad circular 36,2px/s, desplazamiento 8,7px, manto 54px con 34 ticks. Cota de agua y collider cambian juntos de forma legible (ej. 30Hz agua 645,9→617,6, apoyo 595,8→539,9px). La capa de preview reconoce la cuenca real; a 640×360 los pies (306,75;261,25) y el siguiente apoyo (480,87;222,93) están dentro del área jugable por debajo del HUD. El nuevo agarre de liana se corrige para que la altura de su nudo coincida con la mano real (118,56px sobre el pie), no con la cabeza dibujada.

## Fauna activa separada

`tools/tests/test_swamp_v4_live.gd`: escena de catálogo, máscaras, IA e impactos activos, únicamente una colocación inicial en tierra antes de cada ensayo focal. 60Hz normal **16/16**: 6-1 Nenúflig añadido detecta y alcanza a Diego (3→2), atraviesa los brotes y sale; 6-2 Nenúflig y Raizanco detectan y atacan desde la copa/plaza, se esquivan (3→3); 6-3 Turbiona de superficie salta desde el `RootSwamp` real (no se genera pez en cuenca ficticia), el guion observa su gesto y frena la balsa con su peso, pasa al relevo (3→3). No se regalan llaves ni victoria. Se trata de tres tramos representativos con fauna, no se afirma una partida humana continua con todos los enemigos.

## Reproducción

```sh
# Con Godot 4.7.2 en la raíz del repo. Cada comando usa perfil temporal aislado.
PANTANO_V4_HZ=60 godot --headless --path . --fixed-fps 60 --script tools/tests/test_swamp_expansion_v4.gd
PANTANO_V4_HZ=30 PANTANO_V4_COMPACT=1 godot --headless --path . --fixed-fps 30 --script tools/tests/test_swamp_expansion_v4.gd
PANTANO_V4_HZ=60 godot --headless --path . --fixed-fps 60 --script tools/tests/test_swamp_v4_mechanics.gd
PANTANO_V4_HZ=30 PANTANO_V4_COMPACT=1 godot --headless --path . --fixed-fps 30 --script tools/tests/test_swamp_v4_mechanics.gd
PANTANO_V4_HZ=60 godot --headless --path . --fixed-fps 60 --script tools/tests/test_swamp_v4_live.gd
# Recorrido completo desde selector, incluye llaves/portón/victoria persistida:
godot --headless --path . --fixed-fps 60 --script tools/tests/test_swamp_journey_routes.gd
# Para capturas reales: entorno gráfico OpenGL (no headless), PANTANO_V4_CAPTURE_DIR=/tmp/capturas.
```

## Recorrido íntegro histórico + V4, con las misiones reales

`tools/tests/test_swamp_journey_routes.gd`, 60Hz normal: **151/151 en una ejecución**. Desde el selector y spawn original hasta el portón real desplazado, obtiene las tres llaves, visita ambos sensores de farol, abre el menú de reintento físico y recupera las llaves sin conceder una curación nueva; el portón se conserva cerrado antes de inserción, y la victoria persiste tras volver a leer el guardado. Tres victorias y arena real de Manglón con salud máxima, sin simular su derrota.

| Aventura | Referencia antes (sim.) | Ahora (sim.) | Diferencia | Cruces físicos |
|---|---:|---:|---:|---:|
| 6-1 | 127,72s | 250,58s | +122,86s | 12 |
| 6-2 | 142,82s | 274,55s | +131,73s | 14 |
| 6-3 | 148,83s | 274,27s | +125,44s | 16 |

Fauna aislada en el conductor geométrico completo; las pruebas vivas se reportan por separado. El primer intento continuo sin corregir falló en el barranco histórico de cinco lianas de 6-2 debido a que el farol ahora está después, no antes, del barranco: el guion había calculado un salto mientras seguía activo el bloqueo natural de 0,19s del agarre, que retrasa la suelta y cambia la fase prevista. Se corrigió **únicamente el conductor W6**, esperando que termine el bloqueo y el desplazamiento de agarre; no se reinicia la fase de una liana ni se mueve a Diego. Reprueba separada 6-2 **49/49**, y última conjunta **151/151**. Ningún nuevo apoyo sustituye la liana que ya existía.

## Capturas reales, contraste y acabado

OpenGL Compatibility / Mesa llvmpipe con X11 virtual temporal. Capturas del viewport en los mismos ensayos reales, **17/17** a 30Hz 640×360 y **17/17** a 60Hz 1280×720. El primer render reveló raíces de marea demasiado suspendidas y madera opaca debajo de la lámina de agua. Se mantuvo la física y se refinó el dibujo con trama de raíces ancladas que aflora al subir, corteza bajo película de agua translúcida y nudos de fibra de distintas formas en los mantos. Ambos renders finales vuelven a pasar. La pareja de marea 640 usa la misma maniobra y cámara antes y después; se inspeccionó visualmente también la escala de grises. El borde del rodillo, la superficie del brote, el personaje y los apoyos siguientes se distinguen sin depender únicamente del color. Las leyendas de historia/colección que puedan verse son las existentes, no tutorial nuevo del apéndice.

- [Marea antes](marea-640-antes.webp) y [después](marea-640-final.webp), [gris](marea-640-gris.webp).
- Rodillo [640](rodillo-640-final.webp), [1280](rodillo-1280-final.webp), [gris](rodillo-640-gris.webp).
- Manto bajo carga [640](manto-640-final.webp) y [1280](manto-1280-final.webp).
- Brote y raíces [1280](marea-1280-final.webp).
- Liana física [640](liana-640-final.webp) y [1280](liana-1280-final.webp).

El software gráfico virtual prueba legibilidad y composición, no el rendimiento en Android. Sin acceso a juego humano o GPU de teléfono, no se afirma FPS sostenido, confort infantil ni una evaluación exhaustiva de todas las combinaciones de combate.

Segunda combinación de fauna viva, 30Hz 640×360: **16/16**. 6-1 brotes 3→1 (dos impactos de Nenúflig: la conducción directa sigue siendo exigente y no acredita juego sin daño), 6-2 3→3, 6-3 3→3 tras ver la estela de Turbiona y frenar con peso. Todos llegan al apoyo de salida con amenaza activa. Se dejó la dificultad real, no se introdujo inmunidad, ni se afirma que la primera ruta sea óptima para un niño; para eso se requiere prueba humana en el dispositivo.

## Combinaciones restantes y mandos táctiles reales

Se repitieron las tres extensiones con las combinaciones restantes después de añadir una comprobación de apoyo físico de cada premio trasladado (6/6 por aventura, rayos de colisión, IDs conservados). 60Hz compacto **92/92** (122,37/128,43/124,88s); 30Hz normal **92/92** (120,63/126,07/123,17s). Los cuatro perfiles por frecuencia y tamaño completan la ampliación; 89+89+92+92 = 362 comprobaciones, sin errores en las ejecuciones finales. Los rayos acreditan soporte físico debajo de las seis piezas, no que un humano las haya obtenido todas.

`tools/tests/test_swamp_v4_touch.gd`: 30Hz 640×360 con las regiones del mando táctil clásico real. Solo eventos `InputEventScreenTouch` y `InputEventScreenDrag`, sin eje virtual/teclas/pulsaciones directas, con fauna y daño activos. Desde la orilla anterior del capítulo R1, siete rodillos y llegada a la orilla real **5/5 normal + 5/5 espejo**, 739 eventos automatizados por ensayo, vida 3→3. Los eventos son correcciones de un conductor automatizado, no 739 gestos humanos. Prueba focal del nuevo mecanismo, no toda la fase táctil ni prueba física de Android.

```sh
PANTANO_V4_HZ=60 PANTANO_V4_COMPACT=1 godot --headless --path . --fixed-fps 60 --script tools/tests/test_swamp_expansion_v4.gd
PANTANO_V4_HZ=30 godot --headless --path . --fixed-fps 30 --script tools/tests/test_swamp_expansion_v4.gd
PANTANO_V4_HZ=30 PANTANO_V4_COMPACT=1 godot --headless --path . --fixed-fps 30 --script tools/tests/test_swamp_v4_live.gd
PANTANO_V4_TOUCH_MIRROR=0 godot --headless --path . --fixed-fps 30 --script tools/tests/test_swamp_v4_touch.gd
PANTANO_V4_TOUCH_MIRROR=1 godot --headless --path . --fixed-fps 30 --script tools/tests/test_swamp_v4_touch.gd
```
