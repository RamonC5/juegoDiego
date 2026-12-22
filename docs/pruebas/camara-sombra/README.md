# Cámara y sombra de Ramón · validación integrada

Base PR #13 `8e832a1782dd2e084fdadcb08576d477c516eeb0`. Véase el [encargo](ENCARGO.md) y el [contraste de cámara](../camara-giro/README.md). La corrección no cambia controles, cuerpos, colección, progreso, llaves, faroles, ni rutas. La sombra solo afecta a Ramón en Bosque 1-2.

## Resultados en Godot 4.7.2, Linux

| Prueba | 30 FPS simulados | 60 FPS simulados |
|---|---:|---:|
| Cámara con entradas táctiles de los ocho mundos | 134/134 | 134/134 |
| Sombra física; salto, aleteo, repisas, tronco, borde, desmontaje y farol | 23/23 | 23/23 |
| Encuadre de puentes del Bosque | 72/72 | 72/72 |
| Encuadre de jefes | 6/6 | 6/6 |
| Orientación en agua | 210/210 | 210/210 |
| Mecánicas de hielo | 37/37 | 37/37 |
| Encuadre y ritmo del hielo (640 × 360 incluido) | 38/38 | 38/38 |
| Puentes de volcán | 86/86 | 86/86 |
| Dianas con Ramón | 33/33 | 33/33 |
| Movimiento de Diego (reloj de prueba de 60) | 46/55* | 55/55 |
| Montura táctil (reloj de prueba de 60) | 8/18* | 22/22 |
| Entrada/acción/montura real (reloj de prueba de 60) | 17/18* | 18/18 |
| Cambio de fase ida/vuelta (24 escenas) | — | 169/169 |

*Los tres guiones históricos marcados con asterisco avanzan con `physics_frame` y `process_frame` consecutivos, suponiendo una relación de uno a uno. A 30 FPS registran exactamente los mismos fallos, etiquetas y número de comprobaciones en la base sin modificar (9, 10 y 1). No se silencian ni se modifica el resultado; sus comprobaciones a 60 FPS se conservan. Los dos nuevos guiones están preparados para las dos cadencias y pasan completos. Los cambios de escena dejan cero nodos huérfanos y pico de 1.753 nodos.

La cámara anterior retrocedía hasta 168,58 px durante un salto aún hacia delante y hasta 190,96 px en una pista de hielo; ahora 0 px en los ensayos. El fondo de Coral se alinea al final de su encuadre especial. La posición y velocidad horizontal de Diego coinciden en 3.375 muestras pareadas sin cambiar controles. La sombra se separa de la montura durante el salto y se proyecta en una superficie de colisión, con desvanecimiento por altura y recorte al borde. La base no cumple siete de las nuevas comprobaciones de sombra en cada cadencia.

Se añaden las dos suites a CI Linux y Windows, antes del resto de pruebas nativas del bioma. El fallo nativo previo de Windows en el cierre de la suite de liana permanece independiente: no se ignora su código de salida. Pendiente comprobar la nueva compilación de Android en emulador y un teléfono físico. No se certifican FPS reales a partir del reloj fijo.
