# Bosque Esmeralda · lectura y causalidad de los mecanismos

Revisión de los mecanismos de las tres aventuras encargada el 22 de diciembre de 2026, tras integrar la PR #12 (referencia de partida: `888e87ba77b3a83aacb13e901eb02c9dda59d2c8`). Contraste con `docs/specs/gameplay/01-bosque.md`, `docs/PROMPT_REMASTER_DEFINITIVA.md` y la ficha [Impacto, amarres y raíces](../../dinamicas/acabado_mecanismos_bosque.json).

## Decisión de diseño

No añadir otra sucesión de interruptores. Hacer que la consecuencia de cada impacto sea física y reconocible, manteniendo el dibujo raster pintado de la remasterización, las rutas alternativas, las posiciones, los ID y los tiempos totales de los mecanismos. La ficha de acabado no añade minutos al recorrido. La revisión de itinerarios anterior permanece intacta: las dianas retiradas no reaparecen.

| Mecanismo | Antes | Candidato de esta revisión |
| --- | --- | --- |
| Diana | El contorno de fragmentos podía dibujarse sobre zonas transparentes del disco; algunos soportes elevados parecían quedar suspendidos. | 19 piezas irregulares conservan la textura y alfa del disco. La dirección del impacto de piña o lengua determina su salida, con un destello pequeño de un elemento pintado existente. Las piezas desaparecen sin contornos fantasma ni collider dañino. Soporte alto anclado a la repisa real. |
| Puente | Se dibujaba una guía punteada en el hueco y el extremo de la textura crecía desde una sola orilla. | Ambas raíces nacen plegadas desde anclajes pintados y se alinean en 0,60 s. El paso no puede sostener a Diego hasta coincidir con la superficie asentada. |
| Portón | Las marcas coloreaban el estado y la madera se esfumaba después de retirar el collider. | Cuerpo compacto de raíz pintada, dos amarres reales y liberación individual de los cabos. Tras la última marca, la abertura desplaza el cuerpo sólido y su collider juntos en 0,45 s, incluido el pequeño gesto del amarre. Las raíces altas se levantan; las dos barreras bajas de 172 px de 1-3 se recogen en el suelo para no invadir la liana superior. |

No hay un panel nuevo ni señales que dependan exclusivamente del color o del sonido. En movimiento reducido el destello desaparece y la dispersión de astillas es menor; los mecanismos conservan el movimiento necesario para indicar el estado sólido. Pausar detiene las animaciones; recuperar tras un farol recompone exactamente los elementos no consolidados, ni añade una condición de ataque ni cierra un paso de forma espontánea. Las ramificaciones de acabado se limitan al Bosque.

## Comparativa capturada

Godot 4.7.2, campo real de las escenas de fase en **Compatibility** (OpenGL, llvmpipe), con los sprites originales. Base y candidato capturados por el mismo script, en los mismos encuadres; las capturas del candidato son de esta revisión de mecanismos antes de integrar la revisión paralela de fauna. Las composiciones únicamente redimensionan las capturas y añaden rótulos fuera del área de juego.

- [01 · Rotura y formación del puente](01-rotura-puente.webp)
- [02 · Amarres y retirada de la raíz alta](02-amarres-porton.webp)
- [03 · Raíz baja de Enlazar Alturas](03-raiz-baja.webp)
- [Lectura sin color a 640 px de ancho](lectura-640-gris.webp)

El script captura el impacto con un proyectil real; activa directamente las marcas del portón para encuadrar sus estados, en especial cuando quedan fuera de cámara. **No es una prueba de completar el recorrido**; las interacciones reales, el collider y el cruce del personaje se verifican por separado. Se obtuvieron 39 fotogramas por condición en 1280 × 720 y 1200 × 540, sin errores de captura. En la primera captura compacta, el margen visible bajo suelo era pequeño. La inspección del conjunto integrado detectó que las raíces en apertura se recortaban a 1200×540 lógicos. El ajuste final amortigua únicamente el encuadre vertical cerca de los puentes de Bosque cuando la ventana lógica es baja; deja ver los anclajes y el hueco, sin modificar zoom, física ni controles. [Comparación antes/después del encuadre localizado](encuadre-compacto.webp). La sonda `test_forest_bridge_framing` verifica 72/72 casos a cada tasa, incluyendo 1280×720, 1200×540, espejo, pausa, salto y volver al encuadre normal.

## Pruebas ejecutadas

Pruebas deterministas Linux con la misma versión de Godot. Las tasas fijas son de simulación, **no una medición de rendimiento**.

| Suite | 30 | 60 |
| --- | ---: | ---: |
| `test_forest_mechanism_finish.gd` | 155/155 | 155/155 |
| `test_forest_campaign_acceptance.gd` | 176/176 | 176/176 |
| `test_forest_canopy_keys.gd` | 40/40 | 40/40 |
| `test_forest_mount_targets.gd` (antes de ajuste visual de raíces bajas de 1-3) | 33/33 | 33/33 |

Prueba focal: impacto real desde ambos lados en cada fase; dirección y desvanecimiento de los fragmentos; collider ausente durante el crecimiento y suelo real al final; marcas con proyectiles reales, cabo desprendido, pausa durante apertura, retorno a estado original y cruce del jugador; las raíces bajas se retraen, dejan de dibujarse al quedar enterradas y recuperan los 172 px sin afectar al camino de copas. Se verifica el acabado inactivo en la primera fase de cada uno de los otros siete mundos.

Las tres aventuras se recorrieron de inicio a meta, con controles del jugador, tres llaves, dos faroles, reintentos, perfil y acceso a la escena de Nudor, aislando el combate para examinar las rutas. Duraciones simuladas: 236,92 / 391,97 / 427,25 segundos; no cambiaron respecto a la referencia de rutas. No son tiempos de una primera partida humana.

La suite ampliada de fauna/expansión dio 70/70 a 60; a 30 fallaron dos aserciones de Lenguín (anticipar ataque y retomar detección tras quitar pared) reproducidas también en la referencia anterior sin cambios. No atribuir ese fallo al acabado; queda por comprobar con la revisión de fauna integrada.

Se mantienen las 19 piezas que ya existían, se eliminan sus nodos Line2D de contorno y se utiliza un único nodo de dibujo para la raíz en lugar de cuatro sprites. No se crea un proceso permanente por amarre: la animación se actualiza sólo cuando hay cambio de estado. Estas decisiones acotan el coste; no prueban una mejora de FPS.

## Reproducción

```sh
godot --headless --audio-driver Dummy --fixed-fps 30 --path . --script tools/tests/test_forest_mechanism_finish.gd
godot --headless --audio-driver Dummy --fixed-fps 60 --path . --script tools/tests/test_forest_mechanism_finish.gd
godot --headless --audio-driver Dummy --fixed-fps 60 --path . --script tools/tests/test_forest_campaign_acceptance.gd
godot --audio-driver Dummy --rendering-method gl_compatibility --fixed-fps 60 --path . --script tools/tests/capture_forest_mechanism_finish.gd -- /tmp/bosque-capturas compact
```

Pendiente probar la ergonomía en un Android físico, el ritmo de una primera partida con combate y el público de 10 años. La revisión local de estas mecánicas no sustituye la CI de Windows/Android de la integración completa.
