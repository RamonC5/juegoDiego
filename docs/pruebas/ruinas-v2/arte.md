# Ruinas del Sol · segunda revisión de arte y lectura

Base visual: `f2a25b494c92c7a5039e77f40be47e929ac3af1d` (primera revisión). Acabado del arte integrado en `a909469`; repetición de salas principales y memoria en `49f3cdc0970e8f746b6a7ebbb72aa9c96dd13e68`, con los cinco premios históricos separados de los haces centrales. Producción final `97837222ab7f168dac61c61bd4646aff1ea9d7d4` refina el premio del nicho y eleva los 5 relés de entrada. La referencia son los propios materiales de la remasterización 0.45 y los requisitos de diseño/arquitectura; no se ha importado arte de otros juegos.

## Dirección de cada aventura

| Aventura | Identidad visual y lectura de la acción |
| --- | --- |
| 3-1 | Patios abiertos al parallax real, arcadas retomadas, dovelas rotas con canto de piedra, parapetos de perfiles distintos. El pórtico alto y el patio hundido integran los apoyos físicos del nuevo recorrido. La óptica se entiende mediante emisor, espejo y receptor con símbolos gemelos y reflejos que terminan donde de verdad chocan. |
| 3-2 | Muros erosionados y entradas a la intemperie en transición; en la sala de lluvia el propio conducto llega a cada tolva. El nicho excavado se distingue del suelo; sombra/arena anuncian un reflector tapado. El grano cambia de altura junto a la bandeja física; en las dunas históricas la única cresta continua coincide con la cara transitable. No hay ríos ni cuerdas horneados detrás de las caídas reales. |
| 3-3 | Arquitectura más fría y profunda, ejes verticales, corredores con vistas inferiores y maquinaria de bronce: capitel, poleas, cuerda trenzada, cesta de arena que permanece llena tras el enclavamiento, peldaño del peso y lente de altura variable. El camino de subida permanece legible al lado de los haces. |

- Reuso de las ilustraciones originales de mecanismos, mural, terreno, relieves y ornamentos: los recortes siempre conservan proporción, se reparten las piezas largas por hiladas. Los nuevos paños de sala son sillares enteros, con luz continua y una sola pilastra compartida por mitades si ligan dos tramos. El fondo no crea colisiones.
- El material granular es un recorte de **arte propio ya existente**: `costa_de_coral/arena_mojada_v001.webp`, rectángulo de la zona de sedimento seco `(145,0,865,256)` (extremos). Se guarda como `ruinas_del_sol/arena_grano_v001.webp`, 720×256, 282.838 bytes (277 KiB), sin agua ni la concha principal, matizado hacia arena mate. No se amplía una mancha de 33×23 para llenar la duna. El recorte no altera su contorno óptico ni apoyo. La generación de imagen nueva se intentó, pero el servicio no estaba disponible por cuota; no se finge un asset generado.
- Los símbolos y apoyos no dependen sólo del tono: rueda de giro, placa con huella/agachado/peso, techo del nicho, anillo de carga, anclaje, check grabado y huella de trayectoria de la pesa. Las motas decorativas son reducidas/pausables, no la física. Los haces se prueban con colisión real, no una animación de éxito prefijada.
- Diecinueve guías de transportes históricos W3 (2/8/9 en 3-1/2/3) sustituyen sólo sus líneas amarillas de trayecto tras identificar el eje del engranaje a y+24 y el apoyo real. Se conservan las dos guías nuevas de la losa/galería. No se crean plataformas por dibujar un soporte. En el retorno del secreto, textura recortada al polígono real, no rellenar el aire bajo un paso unidireccional.

## Alcance y comprobaciones

Las capturas se producen en Godot 4.7.2, GL Compatibility (Mesa llvmpipe), con las escenas `game/boot/campaign/world_03/level_0*.tscn` auténticas. No son maquetas. Las capturas/documentación bajo `docs/` quedan fuera de exportación Android y Windows por sus perfiles; sólo el material de juego forma parte de los recursos exportados. El arnés de **composición** toma el punto común de cada etapa, busca un apoyo físico existente y reposiciona sólo al comenzar cada vista; registra pies, salud, memoria y llamadas. **No equivale a una partida completa**. Los ensayos de **maniobra** sitúan a Diego únicamente a la entrada de una prueba o ante la misma palanca y usan saltos/contactos originales. Fauna, daño, máscaras y progreso aislado se conservan; no se inyecta posición durante la acción. Los guiones de recorrido continuo y Android se validan aparte.

```bash
# En ventana GL Compatibility (no --headless), después de importar el proyecto:
godot --path . --rendering-method gl_compatibility --fixed-fps 60 \
  --script tools/tests/capture_ruins_v2_art.gd -- /tmp/ruinas-arte
godot --path . --rendering-method gl_compatibility --fixed-fps 60 \
  --script tools/tests/capture_ruins_v2_art.gd -- /tmp/ruinas-quiet quiet
godot --path . --rendering-method gl_compatibility --fixed-fps 60 \
  --script tools/tests/capture_ruins_v2_stations.gd -- /tmp/ruinas-estaciones
godot --path . --rendering-method gl_compatibility --fixed-fps 60 \
  --script tools/tests/profile_ruins_art_assets.gd -- require_lazy_relief require_dry_sand
for probe in capture_ruins_v2_relays capture_ruins_v2_pendulum capture_ruins_v2_secret_return capture_ruins_v2_transport_guides; do
  godot --path . --rendering-method gl_compatibility --fixed-fps 60 --script tools/tests/$probe.gd -- /tmp/$probe
done
# La presentación/retención también se verifican a 30 y 60 pasos de presentación:
godot --headless --path . --fixed-fps 60 --script tools/tests/test_ruins_presentation.gd
godot --headless --path . --fixed-fps 60 --script tools/tests/test_ruins_legacy_render_retention.gd
```

El ensayo de estaciones registra también la resolución reducida/espejada (640×360), aviso, vuelco del material y pose real. Verifica los tres espacios táctiles (movimiento, acción y salto) y la ausencia de intersección de las dos acciones. El indicador heredado `espejo` del log se refiere a la variable de entorno; `AJUSTES ESTACIÓN` registra los ajustes efectivos configurados en este arnés. Variables optativas: `RUINAS_ART_STATIONS_PHASE=2|3`, `RUINAS_ART_STATIONS_COMPACT=0|1`, `RUINAS_ART_STATIONS_FOCUS=chamber|principal|legacy`. La composición en modo `quiet` deja caducar las indicaciones de entrada mediante 420 fotogramas normales, sin ocultar el HUD. La escala de grises en los montajes es una simulación sobre la captura, no una opción de juego añadida.

Se verifican **173/173** de presentación y **27/27** de retención en 49f3cdc y nuevamente en 9783722 a 30/60, sin errores de triangulación en los ensayos GL; física y apoyos intactos. En el entorno de software de ambas versiones se notificó V-sync no disponible y no se pudo abrir la caché de shaders del driver; no son errores de script del juego. Se comprueba que las cachés de fresco, lente, relieve y arena granular no se conservan fuera de Ruinas ni al liberar la escena.

### Memoria gráfica GL

| Prueba de carga repetida | Base previa al recorte granular | Con recorte granular |
| --- | ---: | ---: |
| 3-2 activo (primera y segunda entrada) | 260,87 MiB | 261,57 MiB |
| 3-2 liberado | 236,81 MiB | 236,81 MiB |
| Nodos tras salir | 2 | 2 |
| Huérfanos tras salir | 0 | 0 |

El incremento de 0,70 MiB es el raster de 720×256. Repeticiones del perfil exacto en 49f3cdc y 9783722: mismos 261,57 MiB durante las dos entradas en 3-2, mismas dos liberaciones a 236,81 MiB con 2 nodos/0 huérfanos y 0 fallos. Perfil de textura del motor: mundo01/05/07 activo, entradas/salidas consecutivas y W3 repetido, **0 fallos**. Las cuatro cachés son falsas fuera de W3 y tras liberar las dos cargas de 3-2. La cifra total incluye la caché normal del motor y otros recursos; no representa RAM física de Android. Los tiempos de cuadro de llvmpipe dependen de la CPU concurrente y **no prueban 60 FPS en un teléfono**.

### Agrupación y no deformación

En un A/B aislado del agrupamiento de patios y cornisas (idéntico árbol físico, 33 vistas comunes, 32 muestras de llamadas por vista) 24 bajaron, 9 quedaron iguales, ninguna aumentó. Pies, salud y memoria de textura idénticos:

| Resolución | Antes de agrupar | Después de agrupar |
| --- | ---: | ---: |
| 1280×720 | 206,71 | 198,57 |
| 1200×540 | 162,33 | 141,00 |
| 640×360 | 163,83 | 144,50 |
| Media de las 33 vistas | 190,85 | 178,27 |

En el mismo conjunto anterior a toda esta segunda revisión la media era 172,67 (se añaden mecanismos/apoyos y vistas con geometría distinta; no se presentan como una prueba aislada de rendimiento). La optimización conserva el detalle de los mismos atlas y reemplaza numerosos comandos separados por lotes de triángulos. Las salas históricas retienen sus comandos en reposo y las tolvas sólo reconstruyen motas durante avisos/vertido real: tras soltar el reloj ornamental se detiene pero la cuerda y plataforma retornan. No se invalida dibujo a 14 Hz cuando la sala está quieta o fuera de interés.

Las 33 vistas repetidas en `a909469` (relés elevados y paño final) conservan salud3, sin fallos. Veintiuna conservan el pie exacto de la base original; en las otras se registra el apoyo físico que se ha sustituido, no se hace pasar por una comparación a posición idéntica. Respecto al árbol intermedio después de agrupar, las 33 conservan los mismos pies.

| Medias de medianas de llamadas por vista | Base f2a25b4 | Integrado a909469 |
| --- | ---: | ---: |
| 1280×720 | 192,14 | 198,10 |
| 1200×540 | 140,00 | 140,33 |
| 640×360 | 137,17 | 143,83 |
| Media total (33) | 172,67 | 177,73 |

La media aumenta 2,93% respecto a la base, se han añadido mecánicas/apoyos y vistas con distinta composición física. Respecto a las 178,27 anteriores al último pulido baja a 177,73. El punto de entrada 3-3 se mide a 324→369 llamadas (+45) en esa etapa del árbol, antes de la última retención ornamental de las ópticas fuera de cuadro. Es un pico estático de una vista, no una prueba de caída de FPS o stutter físico. No se eliminan símbolos ni apoyos para mejorar el contador artificialmente.


### Coste de las estaciones históricas en acción

A/B focal sobre el mismo árbol físico `6d9744e` y la terminación de los cambios de arte, sin alterar los estados de peso o arena: 7/7 escenas bajan las llamadas instantáneas de la trama, salud y pies coinciden exactamente. Base 7 capturas/15 comprobaciones; final 7/17 (añade los espacios táctiles), ambos sin fallos.

| Estado y apoyo real en 1280×720 | Llamadas antes | Llamadas después |
| --- | ---: | ---: |
| 3-2, tolvas llenando dunas | 295 | 271 |
| 3-2, aviso de rejilla | 315 | 264 |
| 3-2, duna descendiendo | 316 | 265 |
| 3-3, primera cesta en carga | 314 | 275 |
| 3-3, sobre la primera losa | 289 | 251 |
| 3-3, segundo torno en carga | 224 | 185 |
| 3-3, ambas cestas enclavadas | 208 | 171 |
| Media de las siete tramas | 280,14 | 240,29 |

Reducción de la media del contador de llamadas de esas tramas: **14,23%**. No son FPS. En las tres imágenes 3-2 el pie es (40527,0; 599,9883), el descenso medido 8,5292 px en ambas versiones. En 3-3 (27932,0; 599,9883) y luego (28080,06; 453,9865); el nuevo grano sólo añade 0,703 MiB al contador de texturas de esas escenas.

## Comparativas de las tres aventuras

33 vistas comunes en 1280/1200/640, más 21 vistas de composición normal tras dejar caducar la indicación de entrada, **0 fallos** en ambas pasadas del árbol integrado a909469. En las imágenes se conservan los avisos legítimos de Tuti o de colección si se activan al alcanzar un nuevo punto: no se oculta el HUD para aparentar limpieza.

- [3-1 Pórticos y patios](arte/composicion-3-1.webp): siete puntos comunes, apoyo anotado.
- [3-2 Ruina quebrada, cantera y contrafuerte](arte/composicion-3-2.webp): siete puntos comunes, apoyo anotado.
- [3-3 Gradas, pozo vertical y losa ascendente](arte/composicion-3-3.webp): siete puntos comunes, apoyo anotado.
- [Seis puntos compactos 640×360](arte/composicion-640.webp): las dos rutas nuevas de cada aventura, vistas auténticas antes/después, mismos objetivos y cotas de los apoyos físicos indicadas.
- Los **5 relés de entrada** (`SunRuinsStation`, dos en 3-2 y tres en 3-3) se ejercitan en tres tamaños con 30 capturas de estado preparado/alineado: 0 fallos en base y a909469. Después se elevaron los cinco por encima de Diego en 9783722, con nueva aceptación de 30/30 capturas (mismo código de entrada durante ese ensayo). Véase [evidencia de altura de entrada y de los 14 heliostatos históricos de `sun_gate_station`](altura-heliostatos.md), mecanismos distintos.

## Evidencias focales

- [Tolvas y tornos](arte/tolvas-y-tornos.webp): las siete comparativas A/B anteriores. Se aprecia la arena granular, contorno de apoyo intacto, conducto, cesta realmente cargada y la pilastra única en el paño.
- [Cámaras pulidas](arte/camaras-pulidas.webp): comparación entre el montaje intermedio de arena/torno y su último pulido a igual posición de Diego. Hiladas enteras, junta real y luz continua en 1280 y 640. Es una comparación aislada de pintura previa a reubicar definitivamente los premios.
- [Estaciones finales](arte/estaciones-finales.webp): ocho paneles seleccionados de la producción 9783722. Nicho con el reflector enterrado y el premio fuera del cono, Diego sobre la primera bandeja tras subir 30,335 px, doble haz enclavado y salto físico a la galería alta en las ventanas 1280×720 y 640×360 reducido.
- [Compacto y gris](arte/compacto-gris.webp): cuatro paneles adicionales de dos estados reales de la misma producción final a 640×360: haz libre y receptor iluminado, más carga parcial del contrapeso. A la derecha de cada captura nativa con controles espejados, simulación gris al 80% de luminosidad.
- Estaciones 3-2/3-3 con mandos táctiles: 38 capturas, 74/74 comprobaciones, 0 fallos antes del pulido final de juntas; 6 vistas/22 comprobaciones tras el pulido, sin fallos. El pie permanece sobre la bandeja al variar de y535 a y504,665 (30,335 px); alcanza la segunda bandeja, ve el hueco abierto por el haz. En 3-3 suelta la carga antes de fijar, recupera el peso, enclava los dos haces, pisa el peldaño y477,983 y alcanza la galería y377,982. No se modifican máscaras ni invulnerabilidad para esas maniobras. Repeticiones de las salas principales en **49f3cdc y 9783722: 24 capturas, 56/56 comprobaciones, 0 fallos en cada árbol**, salud3 en todas. Los 12 paneles de máxima señal que se incorporan a este informe corresponden exclusivamente a 9783722. En la observación final del nicho se conserva 0/76 soles en vez de recoger sin saltar: el premio es voluntario, fuera del haz. El control de movimiento reducido/espejado afirma movimiento=(480,208,8), salto=(43,13;312,87), acción=(111,26;290) en 640, áreas de salto y acción no intersectan.


- [Guías de elevadores](arte/guias-elevadores.webp): comparativa real anterior/posterior. Cinco transportes históricos × tres posiciones × dos resoluciones = 30 vistas por versión, todas con pies/transportes en las mismas coordenadas y salud completa. Sin modificar el trayecto físico.
- [Pesa y lectura gris](arte/pesa-ciclo-y-gris.webp): ciclo real en la cornisa opcional, reposo sin daño, aviso y balanceo, HUD y fauna vivos; 15 vistas en 1280/1200/640. La silueta y huella de aviso subsisten sin color.
- [Retorno del secreto](arte/retorno-secreto.webp): se reconoce el mismo polígono de rampa, ahora con piedra propia. En el punto ensayado W3 ambos pies coinciden (36204,6; 766,8045). Los 4 controles W6-2 (dos puntos, 1280/640) son píxel a píxel iguales. El montaje de la rampa precede la nueva corrección de cámara en tótem; no pretende certificar esa corrección.
- Las otras aventuras y Escaral conservan el arte de su ámbito: las cachés, los perfiles nuevos de apoyo y las nuevas guías se prueban de forma explícita fuera de W3/aventuras.


**Límite de validación:** estas escenas y métricas se obtienen mediante ejecución y render reales del motor en software y tacto automatizado; no sustituyen una partida humana ni un ensayo de rendimiento en un teléfono físico.
