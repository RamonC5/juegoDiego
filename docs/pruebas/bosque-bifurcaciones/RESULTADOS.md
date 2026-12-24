# Bosque · decisión entre suelo y copas

Base de la intervención: `a888b5cda98320cb51771cfc34748ab7e3c86765`. Se añade exclusivamente a las tres escenas reales de Bosque. El método de instalación comprueba mundo, aventura, catálogo y recurso de campaña. Nueve elecciones nuevas con 31 ramas físicas, tres de ellas elásticas, y dos lianas de trepa voluntaria. No se alberga ninguna llave, farol ni portón en un camino exclusivo. El suelo no cambia; las nuevas ramas son plataformas unilaterales.

## Inventario autoral

Las x iniciales se proyectan, la anchura se expresa en píxeles jugables. Distintas formas de enlace, subidas, crestas y salidas; tres ramas no equivalen a tres premios nuevos.

| Fase | Entradas de autoría (x) | Anchos | Apoyos por decisión |
| --- | --- | --- | --- |
| 1-1 | 10665, 38365, 40260 | 770, 650, 755 | 3, 3, 3 |
| 1-2 | 9685, 28955, 62490 | 1050, 805, 1045 | 4, 3, 4 |
| 1-3 | 4885, 33685, 54680 | 885, 1050, 915 | 3, 4, 4 |

Reutiliza `canopy_tree_v001.png`, `canopy_limb_v003.webp` y arte original de la liana. Las tres ramas elásticas conservan impulso, recuperación y anclaje real. Las dos lianas se incorporan debajo de la rama más alta de las decisiones 1-2.1 y 1-3.3 con Arriba, sin alterar los saltos ordinarios. No se creó una textura adicional ni se usaron recursos de otros juegos.

## Pruebas focales en escenas reales

Godot v4.7.2, Linux. Entrada por `ForestAdventureCatalog.scene_for`, arrastre y toque en controlador táctil clásico; normal 1280×720 y compacto 640×360 en espejo. En el caso de la trepa se pulsa Arriba mediante `PlayerInput`; no se asigna artificialmente la liana ni la posición durante el salto. En todos los casos se sitúa inicialmente a Diego en un banco real, se registran contactos de suelo de cada rama por el collider de jugador, se estabiliza antes del salto siguiente y se vuelve al banco por movimiento real. No se teletransporta a Diego entre apoyos. Dos itinerarios de recorrido por decisión, no dos nombres del mismo trayecto. En la primera pasada se desactivó locomoción/colisión de fauna para aislar la geometría; en la segunda se mantuvieron los enemigos vivos y se usó salto de evasión normal ante los cercanos.

| Configuración física / controles | Alcance | Resultado |
| --- | --- | --- |
| 30 Hz normal | Las 9 decisiones por los dos carriles, 31 contactos, 2 lianas | 59/59 |
| 60 Hz normal | Ídem | 59/59 |
| 30 Hz compacto espejo | Ídem | 59/59 |
| 60 Hz compacto espejo | Ídem | 59/59 |
| 60 Hz normal (fauna viva) | Segunda decisión de cada fase, ambos caminos | 27/27, 3 corazones al reencuentro |
| 30 Hz compacto espejo (fauna viva) | Segunda decisión de cada fase, ambos caminos | 27/27, 3 corazones al reencuentro |

Total 290 comprobaciones / 0 fallos. Las 59 incluyen inicio firme, recorrido bajo, colisión de cada apoyo (agrupada por bifurcación), salida, cuerpo dentro del cuadro en los apoyos, tres llaves, dos faroles, presupuesto de colección, un premio del roster por decisión y lianas. Las 27 vivas excluyen lianas (la muestra se encuentra en la segunda decisión). Durante la revisión se corrigió el desnivel/espaciado del segundo apoyo de 1-2.3 y el conductor esperó el apoyo estable, evitando confundir un contacto de borde con el comienzo de otro salto. El primer intento vivo sobre las primeras decisiones no se completó sin contrajuego; el muestreo posterior eligió la segunda de cada una y empleó saltos normales de evasión. No se acredita un recorrido perfecto por todo el Bosque con fauna activa.

Comandos: `godot --headless --path . --fixed-fps 30 --script tools/tests/test_forest_campaign_forks.gd -- --ticks=30 [--compact] [--live]` y equivalente de 60. `--live` usa la segunda elección por fase. Para capturas: `godot --path . --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 60 --script tools/tests/capture_forest_campaign_forks.gd -- /tmp/bosque-forks-captures` bajo X11 virtual. No confundir tasa física fijada con FPS medidos.

### Conservación

Comparación de escenas instanciadas con checkout anterior equivalente en Bosque (`4bd6ffe`, sin cambios W1 frente a la base a888b5c): ningún ID de los 71/80/86 coleccionables de las distintas fases se añadió ni perdió; los tres fragmentos del primero se conservaron. Los totales opcionales permanecen 74/80/86; familia 3/4/5 y listado de fauna idénticos, dos faroles y sus coordenadas, posición de tres llaves, secretos, meta y presencia de Ramón sin diferencias. Las nuevas recompensas son sitios de los IDs permanentes, no nuevas piezas. `test_forest_spring_route.gd` dio 32/33 a 60 tanto en candidato como en referencia: el mismo caso de Bananeco y su anuncio/lanzamiento falla antes de la intervención. No se atribuye al cambio ni se corrige fuera de este alcance.

### Revisión visual

Comparativas con el mismo punto inferior y resolución, lado alto en candidato. 12 imágenes nuevas y 6 de referencia capturadas por Compatibility/llvmpipe con fauna inmovilizada. Se revisó unión de los troncos y ramas, lectura del relieve y encuadre del personaje en ambas resoluciones. Las láminas reúnen muestras de los tres aventuras de Bosque (1-1/1-2/1-3); las filas de 1280×720 se muestran reducidas y las de 640×360 a tamaño nativo. La escena real del juego no tiene estos rótulos.

- [1-1](comparativa-1-1.webp)
- [1-2](comparativa-1-2.webp)
- [1-3](comparativa-1-3.webp)

Pendiente: partida completa cronometrada de las tres aventuras desde inicio hasta portón, recorrido físico alternativo con las llaves/faroles de toda la fase, más muestras de fauna viva, pausa/reaparición específica de lianas y comprobación humana en móvil Android y Windows. No se afirma fluidez de teléfono real ni prueba con un menor. No se lanzó suite completa automáticamente.
