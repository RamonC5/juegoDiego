# Continuidad: la cinta de Tuti · captura y primer mojón

Cambios de la V4 a partir de `f70bd61358164bc3cb25a8ac48bc4db23378cc62`. La secuencia de la jaula continúa durando 10,65 segundos. La puerta, el cerrojo, las cuerdas y los ocho guardianes conservan la actuación original de sus respectivas anatomías en las arenas. No hay un encuentro de combate nuevo ni una condición extra para avanzar.

Tuti no es una carga pasiva: a los 5,82 s extiende las manos y sujeta la cinta, antes de decir a Diego que siga sus señales. Su centro de agarre se ha medido sobre la mano pintada de la pose aprobada, no sobre un rectángulo genérico. A los 6,40 s arroja suavemente el nudo hacia atrás; este cae hacia la parte superior de una rama baja ya presente en el claro, junto a Diego. A los 7,60 s entra en contacto con madera y emite una sola señal `cinta_depositada`. La posición cambia de la palma a una trayectoria de caída en coordenadas del mundo y queda fija tras el contacto. La raíz de la rama descansa sobre el terreno existente; la geometría no ofrece una plataforma falsa. Al marchar los guardianes, la cinta permanece; en el modo de movimiento reducido no tiene balanceos ornamentales. La tarjeta final y la escena de Bosque 1-1 utilizan exactamente el mismo raster de cinta, con el nudo en la coordenada (48,26), en vez de añadir tutoriales o modificar los guardados.

La escena abreviada al escoger directamente Bosque 1-1 conserva su propia introducción breve y su posibilidad de omitirla. El primer mojón existente tiene la cinta anudada sobre el poste. Después de haber completado u omitido el Mundo 0, Bosque muestra la pista sin repetir el secuestro. Los ocho diálogos del prólogo se despachan por ID estable: `order`, `promise`, `trail` en la captura, con el nombre narrativo obtenido del manifiesto canónico.

## Verificación

| Escena/prueba | Resultado final |
|---|---:|
| Director, 1280×720 y física 60 Hz | **60/60** |
| Director, pantalla 640×360 con área lógica 1280×720 y física 30 Hz | **60/60** |
| Director, 960×720 (4:3) y física 60 Hz | **60/60** |
| Historia y acceso al Bosque, 30 Hz reales, sin pantalla | **63/63** |
| Historia y acceso al Bosque, 1280×720 y 60 Hz reales | **63/63** |

Los controles de escena prueban que el nudo parte de la mano, vuela en coordenadas del mundo, toca madera opaca, emite una sola señal y no vuelve a moverse con la jaula. Una sonda de proyección comprueba que la rama al recibirlo ya no coincide con los límites visuales de los porteadores. Las ocho anatomías, cabos, puerta, orden de diálogos, pausa, replay y salida conservan sus contratos. La historia de campaña comprueba también las ocho presentaciones de historia tras señal de victoria —las victorias por combate pertenecen a su propia suite—, portón real del desenlace, válvulas, abrazo, créditos, retorno y guardados intactos.

**Corrección a partir de inspección real:** el primer planteamiento tenía una rama dentro de la proyección de la jaula; aunque el nudo coincidía con madera, Nudor lo cubría al llegar y desaparecía en la captura reducida. Se movió la rama a un margen visible junto a Diego y se prolongó la caída hacia atrás hasta 7,60 s. La revisión independiente del raster final por ocultación diferencial (umbral de diferencia RGB >8 y control A/A idéntico) confirma **104 píxeles** visibles en mano, **104** durante la caída, **102** sobre la rama y **102** en movimiento reducido a 640×360; en Bosque 1-1 tras el prólogo, **324** a 1280×720. Véase [mediciones del render](../arte/visibilidad-render.json).

Capturas reales de Godot 4.7.2, Compatibility/OpenGL 4.5 en Mesa llvmpipe. Los pasos de 30/60 corresponden a frecuencia de simulación, no a FPS medidos en móvil físico. La toma en gris deriva de la captura real en color sin modificar el encuadre. No hay prueba con niños ni certificación de dispositivo físico.

- [Los ocho guardianes y la jaula abierta · 4:3](01-jaula-abierta-4x3.webp)
- [La cinta sale de la palma · 1280](02-cinta-en-mano.webp)
- [El nudo viaja desde la jaula · 1280](03-cinta-en-caida.webp)
- [Contacto con la rama · 640](04-contacto-rama.webp)
- [Contacto sin depender de color · 640 en gris](04b-contacto-en-gris.webp)
- [La señal en movimiento reducido · 640](05-cinta-movimiento-reducido.webp)
- [La señal queda fija mientras la jaula se aleja · 1280](06-rama-y-escolta-en-marcha.webp)
- [Bosque por entrada directa · 1280](07-bosque-entrada-directa.webp)
- [Bosque después de Mundo 0, sin repetir secuestro · 1280](08-bosque-tras-prologo.webp)

Reproducir con `tools/tests/test_prologue_capture.gd -- --hz=30|60` (variable `SUPER_DIEGO_CAPTURE_VISUAL` para evidencia, `SUPER_DIEGO_CAPTURE_ASPECT=mobile|4:3` según el encuadre) y `tools/tests/test_tuti_story.gd -- --ticks=30|60` (variable `SUPER_DIEGO_TUTI_CAPTURE` para capturas). Usar `--fixed-fps` del mismo valor, perfil de usuario temporal y renderer Compatibility. En ambos casos la prueba abre las escenas de juego; la prueba focal coloca al héroe en el claro para medir el secuestro, la prueba de historia pasa por la entrada de Bosque real tras el indicador narrativo de Mundo 0 y por el resto de la campaña.
