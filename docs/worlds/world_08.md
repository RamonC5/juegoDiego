# Volcán de Obsidiana

| Aventura | Aprendizaje y reto | Llaves |
| --- | --- | --- |
| 8-1 · La calzada de ceniza | Primera losa sobre suelo firme. Una lengua de lava introduce las paradas, un islote permite ensayar el relevo y los bloques bajos enseñan a cruzar saltando. | Cantera, cornisa y calzada. |
| 8-2 · La forja dormida | Alterna pasos de dos losas, roturas de terreno con apoyos inmóviles y subidas por repisas. El último canal combina lo probado sin sumar exigencias al final. | Tenazas, hogar y fragua. |
| 8-3 · El borde del cráter | Ascenso por espolones y tres cruces de dos losas con islotes seguros. La cresta deja ver cada destino y el tramo final vuelve a una losa sencilla antes de la puerta. | Espolón, arco y cumbre. |

Cada ruta tiene 14 tramos de autoría, exactamente tres llaves de obsidiana y tres faroles; no curan. Los tres cristales de cada aventura son opcionales, con repisas relativas a la dificultad del tramo. Cada orilla ofrece suelo firme, las losas paran al llegar y funcionan también en sentido inverso. Se usan enemigos del reparto existente, admiten pisotón y no vigilan los saltos sobre lava. No se altera el guardado ni el movimiento del jugador. La duración de una primera partida, el contraste en el móvil y los reintentos sin ayuda están pendientes de observación; no son duraciones medidas.

## Secretos opcionales

Ramón validó sus ubicaciones y actividades el 12-12-2026: «Apruebo los secretos de los seis mundos».

- **8-1:** tras el primer farol, respiradero en la primera terraza protegida (x = 10 450). Diego se agacha bajo el basalto, recoge hojas entre las cenizas y vuelve por tres peldaños anchos.
- **8-2:** tras el segundo farol, nicho lateral bajo la terraza alta de la forja (x = 24 560). Diego usa un bloque de basalto lento para alcanzar un cristal intermedio, y vuelve por escaleras de piedra fría.
- **8-3:** tras el tercer farol, nicho bajo el borde del cráter (x = 36 500). Una losa ascendente lleva a un cristal máximo; una escalera protegida devuelve a la cresta.

Los tres tótems de obsidiana señalan una losa que se abre solo al agacharse encima. Si Diego sigue caminando, la losa permanece cerrada. Los secretos no condicionan la salida ni las tres llaves, y sus recompensas son opcionales.

## Jefe final

Tras la puerta de la cumbre y las tres aventuras completadas se abre la arena de [Calderón](../jefes/calderon.md), con suelo firme y sin farol adicional.

## Pruebas

`tools/tests/test_world_08.gd` comprueba la geometría y conduce a Diego por las rutas, con combate aislado, desde la escena base. Verifica los tres faroles sin curación, la puerta tras las tres llaves y que Diego pisa la losa cerrada sin activar el desvío. Resultado en Godot sin render: 26 comprobaciones en 8-1, 35 en 8-2 y 39 en 8-3; ningún fallo. No acredita un dispositivo físico ni equilibrio con el combate activo.
