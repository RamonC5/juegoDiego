# Ventisquín, vigía del observatorio

**Concepto y combate aprobados el 12-12-2026:** «Apruebo los seis jefes». Pingüino explorador de Cumbres de Hielo, con capucha de montaña y medallón pálido. Arena propia en el observatorio después de la tercera aventura. No exige llaves, secretos, ropa ni ayudantes.

## La curva de hielo

La nieve recupera el frenado habitual al abandonar la franja de hielo. El sensor comprueba el avance real sobre el hielo, más de 118 píxeles por encima de 100 píxeles por segundo, y el apoyo en la nieve. La primera carga se fija al reducir la velocidad por debajo de 60 píxeles por segundo. Salta al acercarse Ventisquín y lanza a la hebilla cuando se detenga.

La ráfaga cubre la izquierda durante 0,85 s. Espera en la nieve de la derecha y toma impulso hacia la izquierda. Cambia de sentido al llegar a la nieve del extremo opuesto. Al fijarse la carga, salta hacia el centro y aterriza en la repisa. La carga avanza a 550 píxeles por segundo sin desviarse. Llegar a la repisa antes de atraerla no cuenta. Si fallas, el guardián vuelve al punto de partida sin provocar daño en el regreso.

El lanzamiento solo quita el cierre intermedio. El desenlace depende del escenario. Si se agota la oportunidad de tiro, esquiva la marca para volver a abrir el cierre sin repetir el mecanismo. Perder reinicia la arena.

## Ajuste aprobado · 29-12-2026

La franja plana de 328 px se sustituye por una cubeta de hielo física:
la cota baja desde 600 px, alcanza 643 en el centro y vuelve a 600 en
el banco opuesto. La trayectoria de patines y la zona de carga siguen
esa misma cota. Las pendientes de ambos sentidos añaden impulso al
movimiento solo mientras hay apoyo real; la nieve recupera el frenado,
la repisa conserva la posibilidad de saltar y no hay cambio de altura
sin colisión. Los bancos y las marcas de frenado se distinguen aun
sin efectos. El contrafuerte de la repisa está en el plano posterior
para permitir el paso inferior delante de él.

En la fase final la carga termina en x=315, dentro del ventisquero
izquierdo y fuera de la cruceta de referencia, en vez de bajo ella a
x=246. El modelo llega allí recorriendo el terreno antes de la derrota.
El golpe usa la cápsula real de Diego, con tamaño reducido al agacharse.
La victoria conserva el salto elevado desde la nieve, sin añadir salud
ni exigir otro lanzamiento.

## Comprobación

La sonda [test_early_guardian_revision.gd](../../tools/tests/test_early_guardian_revision.gd)
comprueba el terreno por rayos físicos, el orden óptico, la cápsula,
el nuevo eco tras reintento y las tres victorias con entradas táctiles,
tanto en normal a 60 Hz como en 640×360 físico, espejo y 30 Hz.
Los ensayos del cambio se han hecho en Godot 4.7.2/Linux; la validación
integral de la compilación Android y en un teléfono corresponde al
seguimiento de entrega. Las mediciones anteriores que siguen se
conservan como comparación, no como duración de primera partida humana.


En Godot 4.7.2 sobre Linux sin pantalla, [test_play_345.gd](../../tools/tests/test_play_345.gd) terminó la ruta conocida en 19,50 s con entradas táctiles a 60 fps y 20,52 s con teclado y movimiento reducido a 30 fps. Conservó los tres corazones. Solo se lanzó una piña básica. La prueba comprobó la victoria con las manos libres, el guardado y el siguiente destino. Quedan pendientes las pruebas físicas con jugadores en Android y Windows.

[Arte y referencias](../../art/characters/ventisquin/) · [Controlador de los tres encuentros](../../game/features/bosses/campaign_boss_early.gd)
