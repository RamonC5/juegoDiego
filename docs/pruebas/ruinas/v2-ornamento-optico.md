# Ruinas del Sol · ornamentación óptica fuera de cuadro

La retención de la puerta de entrada no cubría aún las galerías interiores ni las cámaras ópticas de arena y de pesos. En el caso de la sala de arena, a una distancia que todavía activa la física (`x27075`, sala `x28005`, 1200×540 lógico), el ritmo periódico de motas seguía enviando comandos de dibujo aunque la sala estuviera completamente fuera del encuadre. El mismo patrón existía en la galería y el contrapeso.

## Cambio exclusivamente de presentación

Un único recinto de visibilidad ornamental en coordenadas reales de cada cámara (`x−72..632`, `y40..680`) abarca rayos, halos, espejos, tolvas, arena, cestas y sus motas, sin exigir que el fondo estático o un retorno lejano permanezcan animados. La transformación de cámara y el rectángulo real del viewport deciden si ese recinto se ve.

- Si no se ve o se elige movimiento reducido, no avanza `_clock`/`_light_clock` y desaparece la invalidación **periódica** por decoración. Si se ve, recupera su cadencia anterior. No se toca el reloj de arena ni la carga física.
- Se conserva el hash de ángulos, extremos de haz, aviso, arena, presión, altura de apoyos y apertura, incluso fuera de cámara. Una modificación física sigue invalidando si corresponde; no se retiene incorrectamente un escalón o un haz al volver. El cambio de modo/visibilidad ornamental queda también en la firma. La consulta de rayos, controles y colisiones en estas cámaras sigue siendo por tick, sin trasladar a ellas el muestreo de reposo exclusivo de la estación de entrada.
- La pausa congela ambos relojes. No se cambia arte, calidad, botones ni ruta.

## Comparación limpia a 60 FPS

Base `2207836d49654cd911fc6bb5087799f68a3ac75c`, Godot 4.7.2 oficial con textura granular nueva importada. Se mide la señal `draw` del Nodo2D en la escena de catálogo. Los puntos iniciales son apoyos de suelo real, dentro de la distancia de proceso físico pero fuera del recinto de cámara. Viaje de ida y vuelta mediante gestos reales, sin modificar cámara ni tiempo de mecanismos.

| Recinto óptico, estado físico quieto | Punto inicial local | Base 3,016s fuera: draw | Candidato 3,016s fuera: draw |
|---|---:|---:|---:|
| Galería 3-1 | (−815,600) | 46 | 0 |
| Arena 3-2 | (−930,600) | 46 | 0 |
| Pesos 3-3 | (1325,600) | 46 | 0 |

En los tres casos los extremos de haz son idénticos al inicio y final. Tras llegar caminando a campo visible se conservan 10 señales draw en 0,667 s, tanto antes como después; bajo movimiento reducido se retienen los comandos estáticos. Al volver a alejarse en sentido inverso, la base hacía 12 señales en 0,800 s; el candidato 0. En la galería se frena el regreso 15 px antes del punto de preparación para no superar, por la inercia de desplazamiento de la prueba, el límite de procesamiento −830 a 30 FPS.

En la cámara de arena se inicia el ciclo de derrame por aproximación real y se retrocede fuera del recinto de cámara manteniendo los pies dentro del alcance del mecanismo. Se verifica que `sand_elapsed` continúa, una bandeja física cambia de altura más de 4 px y cambia su hash de dibujo mientras el reloj de motas queda fijo; se pausa y se conserva la posición/tiempo real; se vuelve a campo visible y el ciclo que ya estaba en marcha sigue sin rearmarse ni perder corazones. No es una optimización obtenida por congelar la arena o retirar detalles.

Prueba reproducible `test_ruins_optical_offscreen.gd`: base limpia 21/28 (siete fallos de retención esperados); candidato ampliado 29/29 a 30 y 60, mando normal 1200×540 y espejo 640×360. La fauna se aísla sólo para medir los mecanismos. La métrica es invalidación/dibujo en escena, no FPS o batería medidos en un teléfono real.

```bash
godot --headless --audio-driver Dummy --path . --script res://tools/tests/test_ruins_optical_offscreen.gd --fixed-fps 30
RUINAS_OPTICS_COMPACT=1 godot --headless --audio-driver Dummy --path . --script res://tools/tests/test_ruins_optical_offscreen.gd --fixed-fps 60
```
