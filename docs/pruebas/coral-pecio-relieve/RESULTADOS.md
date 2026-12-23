# Costa de Coral 2-2 · pecio inclinado

Base de trabajo `fd09cbb`. Se aplica al pecio con `boarded and controllable`, que la escena asigna exclusivamente a las tres plazas de 2-2 de campaña. Pecio de aprendizaje 2-1, pecios pulsados 2-3, versiones legadas y Corazán conservan geometría y presentación anteriores.

## Diseño físico y visual

- El tablón de proa, el de popa y el techo usan perfiles de ±12,407° según dirección del flujo y grosor perpendicular de 38/38/32 px. Se crean tres `ConvexPolygonShape2D` estáticos con los mismos cuatro vértices que el dibujo. No se rota el nodo del pecio ni el agua. Extremos del perfil de cubierta: aproximadamente +4,56 y −104,56 px respecto al origen; techo −232,76 y −317,24 px. La huella reservada de autoría (x ±270, y −319…101) se conserva.
- Casco partido representado con dos recortes de la barca ya existente, orientados con cada tablón, manteniendo escala isotrópica. Las cuadernas y los restos de casco del fondo no se presentan como otro suelo. Los tablones usan recorte opaco de veta de madera del mismo raster, sin estirar la imagen sobre la pendiente, borde de contacto visible y pernos. Una repisa rocosa irregular y sólida, con arte de peñasco del paisaje, soporta el extremo hundido y termina en y55; por debajo subsiste el canal de paso y166, con un gálibo de 111 px (13 px adicionales a la cápsula de 98 px). Se conserva el hueco físico de 146 px de escotilla.
- Rueda, red/carga de la bodega, ancla de hierro, colisiones y fases del mecanismo, corriente/dirección, remanso, posición/ID de conchas, registro de dominio y reinicio conservan coordenadas originales. Solo se vuelve a sujetar visualmente al nuevo techo el extremo de cuerda y polea; se engarza el pivote de la compuerta en el borde real. Las burbujas de flujo no se dibujan dentro de la madera o roca, sin cambiar el campo físico.
- La bodega conserva las dos rutas: inferior sin accionar nada ni exigir brazada especial, superior desde escotilla y proa con red elevada, ambas desandables. No se modifica la cápsula de Diego, velocidad del nadador ni cámara.

## Prueba

`godot --headless --path . --script tools/tests/test_coral_inclined_wreck.gd -- --ticks=60` (o 30). Carga selector real de 2-2, comprueba los tres pecios y legado aislado, lanzamiento de rayos físicos y normales de apoyo, escotilla y paso inferior, corriente/remanso y navegación táctil reentrante con rueda/carga/concha. Como la suite histórica `test_coral_wrecks`, aísla fauna para estudiar la geometría: no equivale a partida completa. Ejecuciones coordinadas y completas, abajo.

## Resultados de pruebas reales

| Contrato | 1280×720 · 60 Hz | 640×360 · 30 Hz |
|---|---|---|
| Selector, 3 pecios, 80 opcionales, 3 llaves, 2 faroles | Sí | Sí |
| 9 raycasts en bordes de tablones, coinciden a <1 px | 9/9 | 9/9 |
| Normales de techo/cubierta según dirección | (−0,214862; −0,976644) / (+0,214862; −0,976644) | Idénticas |
| 3 apoyos de roca físicos y 3 escotillas/canales inferiores libres | Sí | Sí |
| Canal inferior ida y vuelta, rueda, desvío de corriente | 3/3 | 3/3 |
| Proa y popa por cotas distintas, retorno y descenso al canal sin recolocar | 3/3 | 3/3 |
| Concha original recuperada y tres corazones durante el ensayo focal | 3/3 | 3/3 |
| Red de carga elevada, dominio de bodega registrado y reinicio | Sí | Sí |
| Pecio legado con 3 rectángulos originales | Sí | Sí |
| **Total** | **43/43**, código 0 | **43/43**, código 0 |

Ruta focal: y166 bajo el casco antes de ascender por el centro, proa y−114 entre red elevada y tablón alto, popa y−86 para pasar bajo el tramo descendente de techo, regreso por escotilla al paso inferior. Todo lo realiza el contacto táctil clásico real, sin forzar la posición tras la entrada inicial. La prueba compacta selecciona un punto libre dentro de la zona de dirección, como el ensayo del catálogo de Coral, porque el botón de recompensa ocupa una franja intermedia de esa pantalla.

Incidencias resueltas: (1) corrida previa detectó normales incorrectas por orientar `orthogonal()` hacia arriba; se sustituyeron por normales explícitas de grosor hacia abajo. (2) El driver compacto simulaba una pulsación sobre el botón de recompensa visible y correctamente excluido; el diagnóstico mostró contacto no capturado y dirección virtual cero. Se corrigió exclusivamente el punto de contacto del conductor, no el control del juego. En ambas tasas se comprobó la ruta definitiva, sin alterar estadísticas de combate V5.

La prueba histórica `test_coral_wrecks.gd` adapta únicamente las coordenadas del conductor del pecio inclinado (centro bajo antes de subir y salida por proa a y−114); las antiguas aserciones de paso, brazada, premio, rueda, lanzamiento y guardado se conservan, igual que los trayectos legados 2-1/2-3. `--check-only` final código 0; la ejecución completa de esta suite no se realizó en este turno. La focal anterior comprueba una vuelta adicional por las dos bocas de los tres pecios.

Reproducción compacta: `SUPER_DIEGO_CORAL_WRECK_COMPACT=1 godot --headless --path . --fixed-fps 30 --script tools/tests/test_coral_inclined_wreck.gd -- --ticks=30`. Godot 4.7.2 Linux. Fijar ese reloj reproduce los pasos físicos, no es una medición de rendimiento. No se declaran capturas GL específicas del pecio ni pruebas de teléfono físico/campaña completa; la coincidencia entre geometría dibujada y colisión se establece por sus vértices compartidos y raycasts.

### Revisión del anclaje en captura A/B

La captura de 2-2 mostraba el labio rocoso sólido de y55 aislado visualmente del lecho. Se añadió únicamente `WreckRearFoundation`: el mismo generador de arcos posteriores con roca pintada del relieve, en plano Z −5 y modulación mate. Consulta las dos cotas locales reales de `CoralWater.floor_y_at` bajo el labio, y sus pies se entierran visualmente en esas cotas; el hueco queda en el plano posterior y Diego nada por delante. El `Deck`, sus tres polígonos, la repisa, el ancla y la red no se modificaron, no hay `CollisionObject2D` nuevo, y el gálibo de 111 px permanece exactamente igual. Este cambio de anclaje visual se realizó después de las pruebas físicas anteriores; queda pendiente la recaptura visual del equipo de arte.
