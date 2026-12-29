# Escaral, guardián de la arenisca

**Validado por Ramón el 12-12-2026:** «Apruebo los seis jefes». Escarabajo de arenisca, con relieves ocre y sello turquesa. Espera en un patio seco después de la tercera aventura de Ruinas del Sol.

## El sol dividido

El primer espejo dirige el haz hacia el cerrojo al caer sobre el pedal izquierdo. Cada nuevo aterrizaje cambia la orientación una sola vez. Caminar, permanecer agachado o recoger una piña sobre el pedal no lo gira. La línea de previsión y el haz activo comparten la trayectoria. El contacto utiliza la cápsula de Diego contra los segmentos, incluyendo el reflejo. La descarga dura 0,46 s. El aviso se reinicia al girar un espejo.

El primer reflejo activa la ráfaga baja. Sube a la repisa central y salta desde ella durante el paso de la ráfaga. Si fallas, el primer espejo sigue orientado. Lanza una piña al cierre y aparecerá el espejo derecho. Orienta ambos espejos, observa las dos partes del sol y deja que se produzca el doble rebote sin cruzar el haz.

El lanzamiento solo quita el cierre intermedio. El desenlace depende del escenario. Si se agota la oportunidad de tiro, esquiva la marca para volver a abrir el cierre sin repetir el mecanismo. Perder reinicia la arena.

## Comprobación

En Godot 4.7.2 sobre Linux sin pantalla, [test_play_345.gd](../../tools/tests/test_play_345.gd) terminó la ruta conocida en 24,05 s con entradas táctiles a 60 fps y 25,75 s con teclado y movimiento reducido a 30 fps. Conservó los tres corazones. Solo se lanzó una piña básica. La prueba comprobó la victoria con las manos libres, el guardado y el siguiente destino. Quedan pendientes las pruebas físicas con jugadores en Android y Windows.

[Arte y referencias](../../art/characters/escaral/) · [Controlador de los tres encuentros](../../game/features/bosses/campaign_boss_early.gd)
