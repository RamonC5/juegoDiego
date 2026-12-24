# Ruinas · expediciones V2, 24-12-2026

[Spec ampliada](../../specs/gameplay/03-ruinas-bifurcaciones.md). Base `cc2ffd2`, Godot 4.7.2 Compatibility Linux.

## Resultado

Se sustituyó la decisión principal de las tres aventuras por una expedición de **2.880 px de avance** con dos rutas de geografía y fauna independientes. La entrada y reunión son las mismas, no hay cambio de escena. El núcleo exterior es el propio techo de piedra sólida del templo; sus escalones se recorren por arriba y no se puede caer al recorrido inferior en el núcleo. El exterior tiene su propio contrapeso, placa de presión y hoja física antes de volver al suelo. El interior tiene su propio escenario, guardias, dos sillares desprendidos (3-1), o los dos cruces de losa de piedra reales (3-2 y 3-3). Un tercer sillar desprendido separa al Pilastrón del primer embarque de 3-2. Las alternativas menores V1 se conservan.

Cada ruta contiene dos criaturas asignadas a su territorio. Dos nuevas plazas de especies existentes se añaden al exterior; las dos plazas históricas interiores conservan su índice y especie y se recolocan dentro de su ruta. La defensa de los dos embarques aplica el guardia de aterrizaje histórico a esas plazas de Tablizo, y el guardia final de 3-3 continúa persiguiendo dentro de su vano de desembarco. No se modifican el combate de los guardianes ni la velocidad de otros enemigos. La cámara lee apoyos reales, no los relieves del fondo.

## Evidencia visual

A la misma abscisa se ven dos escenas jugables distintas: exterior abierto de la pirámide, o galería interior de mecanismos y relieves. Los recortes de atlas originales conservan proporción; la hoja, su contrapeso y la piedra superior tienen soporte y movimiento correspondientes. Los recortes de fustes y arcadas de la remasterización anclan los peldaños de entrada y descenso. No se generó arte nuevo externo.

| Fase | Exterior | Interior |
|---|---|---|
|3-1|[1280×720](3-1-azotea-1280.webp)|[1280×720](3-1-galeria-1280.webp)|
|3-2|[1280×720](3-2-azotea-1280.webp)|[1280×720](3-2-galeria-1280.webp)|
|3-3|[1280×720](3-3-azotea-1280.webp)|[1280×720](3-3-galeria-1280.webp)|
|3-2 compacto|[640×360](3-2-azotea-640.webp)|[640×360](3-2-galeria-640.webp)|

Capturas de posición diagnóstica, no partidas ni medición de rendimiento. Mesa llvmpipe real en Godot.

## Rutas jugables con fauna activa

```bash
SUPER_DIEGO_TEST_HZ=60 godot --headless --audio-driver Dummy --path . --fixed-fps 60 --script tools/tests/test_ruins_expeditions.gd
SUPER_DIEGO_TEST_HZ=30 RUINAS_ROOF_COMPACT=1 RUINAS_TOUCH_MIRROR=1 godot --headless --audio-driver Dummy --path . --fixed-fps 30 --script tools/tests/test_ruins_expeditions.gd
```

El ensayo instancia escenas reales desde catálogo con salud y máscaras originales e introduce eventos táctiles, no posiciones intermedias ni inmunidad. Una única colocación diagnóstica inicial en la entrada común por ruta. Abre la hoja superior mediante la presión real y atraviesa por el apoyo superior; la inferior salta sillares y embarca en las losas existentes. En cada núcleo registra detección de ambas criaturas propias y ausencia de detección de las ajenas; comprueba el reencuentro en firme, la silueta y los gestos. Los tiempos son de física en territorio central, no duración total de fase.

|Fase|Física / formato|Exterior: salud, segundos en territorio|Interior: salud, segundos en territorio|
|---|---|---:|---:|
|3-1|60 normal|2/3, 14.03|3/3, 15.17|
|3-2|60 normal|3/3, 14.78|2/3, 29.33|
|3-3|60 normal|3/3, 15.20|2/3, 25.95|
|3-1|30 compacto espejo|2/3, 14.47|2/3, 15.10|
|3-2|30 compacto espejo|3/3, 14.63|3/3, 27.83|
|3-3|30 compacto espejo|3/3, 14.40|2/3, 25.30|

Las seis elecciones al fin de la referencia final de 60 Hz: 45/45, incluyendo repetición 3-2 después de añadir el sillar. En compacto se acreditan las dos de 3-1 y las repeticiones independientes de 3-2 y 3-3: 15/15 por fase. Las primeras pasadas habían descubierto excesivo agrupamiento de fauna inferior y golpe cerca del tajo; se redistribuyó el mismo repertorio, se desplazó el Tablizo al desembarco, se conservó el guardia de aterrizaje y se colocó la separación física en 3-2. No se presentan esas primeras pasadas como verdes. El 30 Hz con fauna aislada, 39/39; 60 Hz con fauna aislada, 39/39 antes del último sillar. Las tres bifurcaciones menores V1, 36/36 en 30 Hz compacto.

## Invariantes

Comprobación de inventario base V1 frente a candidato V2 en las escenas reales: **74/80/86 IDs exactos**, mismos tres IDs/posiciones de llaves, faroles, portón y secreto (datos y posición). Se recolocó solamente una pieza común histórica por fase: leaf/40770/551 en 3-1, leaf/37860/490 en 3-2 y leaf/7180/551 en 3-3. Fauna 25→27, 19→21, 20→22; se preservan todos los índices y especies históricas, familias 3/4/5. No se crean llaves ni secretos nuevos. La restricción de territorio no se guarda en el progreso.

Pruebas continuas de misión `test_ruins_journey_routes.gd` (fauna aislada), actualizadas para saltar los sillares físicos: **135/135** distribuidas en 40/40 de 3-1, 45/45 de 3-2 y 50/50 de 3-3. Respectivamente 196.53, 238.78, 255.22 segundos simulados, 4/3/3 salas, tres llaves, dos faroles, portón atravesado y victoria leída del guardado en cada aventura. Este conductor no acredita una misión completa con fauna activa; la prueba con fauna activa de este documento es focal. No se ha medido el rendimiento físico Android ni Windows, ni una partida humana con un niño.
