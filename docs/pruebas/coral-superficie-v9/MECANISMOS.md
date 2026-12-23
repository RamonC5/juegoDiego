# Costa de Coral V9 · Rompientes, balsas y remontada

## En juego

- **2-1:** la espuma de las rompientes barre dos isletas de las pozas saltables de la ruta de superficie; no es una ola que adorna una sala submarina. El contacto real con la repisa, durante el paso de la cresta, añade una fuerza horizontal acotada. Saltar evita el empuje. Si el personaje se acerca demasiado al canto, puede caer al mar y volver por las orillas físicas, sin daño automático. La superficie general del mar no se eleva ni gira. Una surgencia del lecho y un par de apoyos de altura distinta enseñan la remontada.
- **2-2:** las balsas existentes de los muelles empiezan y terminan en sus atraques originales; en aguas libres cabecean con el oleaje, y el peso real del pasajero modifica el trim y la velocidad. Los cabrestantes conservan sus posiciones, colisiones y paradas; el anclaje, mástil y polea se ven en el terreno. Las cubiertas de navegación se pueden cruzar desde abajo mediante la colisión de una cara del contrato de transporte ya existente.
- **2-3:** rompientes sobre las dos isletas de las pozas de superficie, surgencia pulsada bajo el agua y dos recepciones escalonadas junto a una caída visible. El chorro **asciende realmente a Diego mediante la corriente de CoralWater**, no mediante un traslado de coordenadas. El agua de la cascada cae por el canto de la repisa elevada; la surgencia inferior es otro flujo.

Se preservan el plano horizontal del agua, mandos, botones, salud, guardados y el contrato de balsa con Diego. La nueva clase se activa únicamente en las tres aventuras de Costa V9; no cambia las balsas del Pantano ni los transportes *visual_only* de la cueva secreta aprobada. Las rompientes y las surgencias escuchan la señal espacial de recuperación; los transportes mantienen `reset_cycle` y la pausa del árbol.

La artesa y su collider comparten el transform físico `AnimatableBody2D` (máximo de inclinación 4,5º, con margen para embarcar). La cuerda de los polipastos acaba en la argolla de la pieza raster y nace en una guía anclada, al fondo; los transportes altos horizontales dejan de parecer barcas que vuelan. Se conserva la proporción del raster original de barca/campana. El acabado de agua utiliza el atlas pintado original, la ola de espuma ilustrada y los apoyos coralinos proporcionales con transparencia gradual; no se ha estirado la ilustración para fabricar el borde físico. La máscara de la corona trasera evita sugerir un borde transitable que no existe.

En el primer planteamiento de la surgencia de 2-3 había un tablón del naufragio sobre la columna de ascenso: se detectó en contacto real y se descartó esa ubicación. La selección final comprueba los pecios, el relieve montado, el barrido de los transportes y las plataformas, además de llaves y claros. El resultado final evita esa interferencia.

## Banco focal reproducible

`tools/tests/test_coral_surface_mechanics_v9.gd` carga las **escenas reales** 2-1, 2-2 y 2-3. En cada maniobra se prepara la posición inicial, se aísla fauna de esta suite geométrica, y desde allí se usan el cuerpo y mandos reales. No se dan victorias simuladas ni se desactivan los colliders físicos. La suite no representa un recorrido completo o una partida humana.

| Comprobación | 60 Hz, 1280×720 | 30 Hz, 640×360 reducido |
|---|---:|---:|
| Total | **46/46** | **46/46** |
| Balsa: tiempo apoyado medido | 120/120 cuadros por aventura | 60/60 cuadros por aventura |
| Balsa: desplazamiento (2-1/2-2/2-3), px | 434 / 422 / 284 | 427 / 415 / 276 |
| Balsa: cabeceo máximo medido | 1,47° / 1,46° / 1,45° | 1,41° / 1,30° / 1,17° |
| Balsa: calado dinámico máximo | ≈5,55 px | ≈5,63 px |
| Balsa: rayos válidos y error máx. borde/collider | 72, ≤0,249 px | 36, ≤0,455 px |
| Cabrestante: ascenso con pasajero | 261 px | 263 px |
| Rompiente: empuje por contacto 2-1/2-3 | 82 / 103 px | 87 / 124 px |
| Rompiente: daño / repeticiones por ola | 0 / 1 | 0 / 1 |
| Rompiente evitada saltando 2-1/2-3 | 0 impactos | 0 impactos |
| Surgencia: empuje real vertical | −86 px/s | −86 px/s |
| Surgencia: desplazamiento ascendente 2-1/2-3 | 72,64 / 73,10 px | 70,67 / 73,57 px |
| Cascada: salto desde recepción baja hasta alta | 2/2 | 2/2 |
| Tres vidas y sin muerte, pausa/reinicio | Confirmado | Confirmado |

```bash
godot --headless --path . --script tools/tests/test_coral_surface_mechanics_v9.gd --fixed-fps 60 -- --fps=60
godot --headless --path . --script tools/tests/test_coral_surface_mechanics_v9.gd --fixed-fps 30 -- --fps=30 --compact
```

La cifra de cuadros corresponde al reloj de simulación, **no** al FPS medido en un dispositivo real. Posición de inicio y geometría real están descritas en el código de la prueba; el salto de evasión usa la entrada actual. En 30 Hz la cresta más tardía llega más lejos en 2-3 (salto preventivo y caída recuperable); no se sostiene que la distancia sea idéntica entre tasas.

## Arte en la escena real

`tools/tests/capture_coral_surface_mechanics_v9.gd` realiza las cuatro vistas editoriales con GL Compatibility (Mesa llvmpipe), tras colocar a Diego para la maniobra focal y esperar contacto real. Material y física coinciden; la cámara se fija para leer los apoyos. La GPU disponible no permitió caché de shaders; no es un fallo de lógica de juego ni una prueba de rendimiento en Android.

- [2-1 · Rompiente sobre la isleta](mecanismos-2-1-rompiente.webp)
- [2-2 · Barca bajo peso y oleaje](mecanismos-2-2-barca.webp)
- [2-2 · Polipasto y mástil anclados](mecanismos-2-2-polipasto.webp)
- [2-3 · Surgencia y recepciones de cascada](mecanismos-2-3-cascada.webp)

No se ha realizado una prueba humana en un teléfono físico.
