# Ruinas del Sol · segunda revisión de mecánica y decisión

Base: `f2a25b494c92c7a5039e77f40be47e929ac3af1d` (PR16 fusionada). Se revisaron las intervenciones ya acreditadas en [óptica](optica.md), el spec `docs/specs/gameplay/03-ruinas.md`, los contratos de [ritmo](../../worlds/ritmo-entre-fases.md) y mecanismos remasterizados. No se repite el puzle de la PR16 ni se cambia el mando global, la historia, versión, boss, llaves o guardados.

## Diagnóstico antes de sustituir

- La primera puerta y las galerías ópticas funcionaban, pero el pronóstico punteado sólo se dibujaba durante el giro. Al llegar al pedal, el jugador aún debía adivinar.
- El trazado físico comprobaba la dirección real de un rayo que alcanzaba la tolerancia circular de un receptor; sin embargo, el dibujo final ajustaba su extremo al centro, pudiendo dibujar sobre una piedra que no estaba en la recta comprobada. La revisión independiente reprodujo el caso con un rayo horizontal a un receptor ligeramente descentrado.
- LluviaDeArena02 decidía una rama y luego se ascendía por tres gradas inmóviles; una vez abierta la galería, la alternancia dejaba de afectar al recorrido de Diego.
- ContrapesosDeArena03 exigía al fijar las dos lentes volver desde la palanca a la primera grada. La carga ilustrada no era un apoyo que pudiera aprovechar.
- Las entradas de 3-2/3-3 todavía dibujaban reflejos de una cadena activada por contador: la colisión del portón desaparecía antes que gran parte de la hoja de piedra. En las antiguas cámaras de arena, el cruce temprano por abajo no cabía en la ventana temporal: el revisor midió a Diego todavía en x426,23 de la primera sala y x50,04 de la última al cerrarse el paso. Los contrapesos de las dos primeras salas de 3-3 se movían automáticamente después de un toque de 0,17 s, sin consecuencias por soltar.

## Cambios físicos

### 3-1 · Leer antes de accionar, no probar al azar

En la primera puerta y los cuatro relés de galería, acercarse y detenerse ante el pedal anticipa la próxima orientación mediante la **misma consulta óptica a piedra y arena** que el haz real. No se marca un índice de solución ni se enciende el receptor anticipado. La muesca angular y el trazo punteado van anclados al espejo. Tras girar, se suelta la pulsación para elegir otro detente; mantenerla no vuelve a girar.

El trazado devuelve el extremo exacto de la recta consultada, dentro de la apertura circular si hay impacto lateral; no se ajusta el raycast a otra trayectoria en el dibujo. En 3-2, si durante el giro el selector alcanza el reflector fuera del centro, el segundo tramo nace de ese impacto real. Se mantiene la oclusión de origen dentro de un sólido y el bloqueo por polígonos de arena dibujados.

### 3-2 · La arena sigue cambiando la ruta después de abrir la puerta

En la cámara intermedia óptica, la próxima rama se previsualiza antes del giro: uno o dos segmentos punteados, interrumpidos por el montón real si la montura está cubierta. Se sustituyen dos gradas inmóviles por bandejas ancladas con superficie física animable. La primera (x151–309 de la sala) parte de y535 y sube con la cobertura del reflector izquierdo hasta y503; la segunda (x221–404) parte de y454 y sube hasta y420. El nicho (y502) y la cresta (y378) permanecen fijos. Cada bandeja transporta al jugador por contacto de pie, permite saltar cuando conviene y retorna a su cota segura cuando drena; no teletransporta ni daña. El grano, conducto, sombra y nivel se dibujan a la cota real. La puerta enclavada no se cierra al alternar las bandejas.

Las otras dos cámaras de arena dejan de repetir una descarga única:

- **Primera sala:** aviso 1,30 s y llenado escalonado 2,60 s. La ruta baja es alcanzable mediante carrera y agachado reales antes de que se entierre, y la alta puede esperarse en seguro. Si se cruza abajo, se enclava su regreso y el sobrante puede drenarse. Si se espera, el montón bajo sí se convierte en sólido, con la profundidad real creciendo desde el suelo.
- **Última sala:** un torno explícito en x102/y600 inicia la descarga; sin accionarlo, se puede escoger el paso bajo y llegar por las gradas del otro lado a la llave alta. Otro torno en x607/y378 permite abrir arriba al volver. No sepulta un paso ya elegido ni una cápsula en el vano. Una vez abierta la galería alta, dos dunas inferiores alternan descenso y relleno (38 px, aviso 1,0 s, movimiento 1,25 s, período 4,85 s); la tercera permanece firme. La caída o salto fallado permite recuperar por una grada real.

Para el último borde de duna que entra junto al dintel, el ascenso comprueba la altura de la cápsula que usa Diego en ese momento: mantiene margen de 4 px por encima de la cabeza si hay pies cerca del propio apoyo y el paso bajo está libre. El tramo conserva su ancho de salida superior; al salir del vano, ninguna duna salta a una cota atrasada del reloj (velocidad máxima de subida/bajada 205 px/s). La hoja superior retira su rectángulo de colisión sincronizado con su silueta. No se vuelve a cerrar sobre el jugador.

### 3-3 · Fijar y usar la carga como apoyo

En la cámara final, se anticipa también la próxima normal baja y la futura normal alta desde su cota nominal, físicamente consultadas. El diagnóstico de alineación superior nominal no activa el receptor de altura real. Con la carga y ambos haces, la losa principal mantiene su recorrido anterior y535→378. Un torno de carrera reducida hace descender un apoyo auxiliar real al lado, x425–485, y415→478 (63 px, espesor 18). No atraviesa la repisa superior y su cara inferior queda por encima de la cápsula restante en el pedal; tampoco intercepta el haz bajo en su altura final. Al fijarse ambos, se puede saltar desde el peso al apoyo auxiliar y después a la cresta sin recorrer hacia atrás las primeras gradas; la ruta antigua por la losa de la lente continúa disponible. Soltar antes de fijar devuelve ambos apoyos.

Las dos primeras salas distinguen aprendizaje y relevo:

- Variante 0: una carga mantenida eleva primero y después acopla la segunda losa. Ambas deben llegar **físicamente** a sus cotas de trabajo para enclavarse. Soltar temprano devuelve las dos.
- Variante 1: la primera se fija por presión sostenida. La segunda requiere apoyar los pies sobre la primera losa real y mantener su torno hasta enclavarla. Soltar demasiado pronto devuelve la segunda, no el apoyo seguro ya alcanzado. La puerta sólo empieza a ascender después del enclavamiento; colisión y silueta acompañan la misma cota.

Las dos entradas históricas (3-2 y 3-3) conservan sus posiciones y orden de pedales, pero cada uno ahora es un relé óptico local real, con emisor y receptor anclados sobre el suelo, una agachada deliberada, giro de la normal y carga física al alcanzar su medalla. Futuras posiciones no se premian por contador: si se bloquea el relé, puede esperar a que el haz se libere o soltar y volver a presionar para cancelar/reintentar el detente. Los receptores y pestillos tienen símbolos gemelos; no se dibuja un haz largo cruzando paredes para representar una transmisión interna. La hoja se eleva en 0,58 s, con profundidad de piedra y colisión idénticas. Los heliostatos históricos de los demás portones se revisan aparte; conservan sus IDs de guardado.

Todas estas escenas siguen en modo pausado por la pausa normal. Movimiento reducido afecta a polvo/animación ornamental, no detiene posición física, sombra, presión o derrame. `support_targets()` y `camera_preview_points()` ofrecen posiciones superiores y piezas reales actuales para las cámaras compactas sin inventar apoyos ni anticipar extremos de rayos errados.

## Evidencia local, motor Godot 4.7.2 oficial

```bash
godot --headless --path . --import
godot --headless --audio-driver Dummy --path . --fixed-fps 30 --script tools/tests/test_ruins_optical_physics.gd
godot --headless --audio-driver Dummy --path . --fixed-fps 60 --script tools/tests/test_ruins_optical_physics.gd
godot --headless --audio-driver Dummy --path . --fixed-fps 30 --script tools/tests/test_solar_pyramid_routes.gd
godot --headless --audio-driver Dummy --path . --fixed-fps 60 --script tools/tests/test_solar_pyramid_routes.gd
godot --headless --audio-driver Dummy --path . --fixed-fps 60 --script tools/tests/test_biome_solhielo.gd
```

| Suite | 30 FPS | 60 FPS | Qué observa |
|---|---:|---:|---|
| `test_ruins_optical_physics` | 148/148 | 148/148 | Tres escenas reales, anticipación antes de pulsar (no activa), todas orientaciones y retornos de galerías, 5 relés históricos con apoyos comprobados por raycast, obstáculo físico/reintento deliberado, grosor de puerta y pausa, arena y contacto móvil, peso y dos rayos reales, ascenso nuevo y antiguo, ambas llaves/recuperaciones. |
| `test_solar_pyramid_routes` | 91/91 | 91/91 | Selector y mando táctil en ambas manos, variantes altas y bajas, regreso manual por bajo, dunas escalonadas con contacto, pesos mantenidos y abortados, todas cámaras/llaves y reaparición. Repetida después de revisar el dintel. |
| `test_biome_solhielo` | — | 113/113 | Contratos históricos de las seis aventuras, sin cambios de código en Hielo. |

Las sesiones focales registraron en ambas tasas 447/447 contactos de pie sobre la primera bandeja mientras su superficie recorría de verdad y503..535 (32 px), con una pausa en plena transición. Diego aterrizó sobre la plataforma de contrapeso auxiliar fijada mediante un salto normal desde el peso y subió al apoyo de y378, después también recorrió la ruta antigua. La prueba de sincronía interrumpe las hojas en plena apertura y compara su forma con la profundidad dibujada a tolerancia de 0,05 px. Se prueba el giro incorrecto incluso a altura física máxima, y el correcto ante sólidos que ocluyen el emisor o espejo.

La revisión independiente había medido 2,339 px de intrusión máxima y cuatro intersecciones reales de la cápsula con el techo bajo de LluviaDeArena01. Tras el resguardo, en la integración `339d64b`, `test_ruins_legacy_stress.gd` dio 127/127 a 30 y 60 imágenes/s: invasión máxima 0,000 px y cero intersecciones de techo en ambas cámaras de arena, incluyendo quedarse dentro, soltar abajo, esperar el llenado completo y salir sano. Esa suite valida también la caída y recuperación de pesos y farol con llave ya recogida. Estos resultados son del motor y escenas reales desde selección o entradas reproducibles, con fauna aislada en el foco donde es preciso medir geometría. No equivalen a FPS reales, partida humana o validación en teléfono/Windows físico. Las suites con fauna activa, cámara compacta, recorridos completos y empaquetado corresponden a revisiones separadas.
