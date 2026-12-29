# Amatista, guardiana de la geoda

Amatista es una murciélaga de alas de geoda en Cuevas de Cristal. Ramón aprobó el encuentro el 12 de diciembre de 2026: «Apruebo los seis jefes». Cierra el quinto mundo después de las tres aventuras. Arena de resonadores, sin coleccionables ni atajos obligatorios, con los controles y el guardado de campaña.

## La respuesta de la cueva

Los tres cristales emiten un pulso sucesivo a 156 pulsos por minuto. Espera en un hueco. Tras el aviso, cada columna daña solamente durante su pulso. Responde a la secuencia arco, rombo y lanza al engaste.

El picado fija el objetivo al anunciarse. Sal de la sombra. El contacto está activo entre 0,57 y 0,96 s desde el inicio del picado. Contesta con estrella, arco, rombo. La bóveda conserva toda la secuencia y destaca la siguiente nota. El ritmo marca la demostración, sin limitar el tiempo de respuesta. Una nota errónea indica cuál falta y mantiene el prefijo correcto. Hay que volver a saltar para tocar otra nota.

El lanzamiento solo quita el cierre intermedio. El desenlace depende del escenario. Si se agota la oportunidad de tiro, esquiva la marca para volver a abrir el cierre sin repetir el mecanismo. Perder reinicia la arena.

## Ajuste aprobado · 29-12-2026

Tres mesetas de respuesta conservan sus cotas originales de 600 px.
Entre ellas hay dos pequeñas galerías en cristal (cotas de 624 y
627 px) y dos refugios elevados en los huecos sin columna. El perfil
pintado es el perfil de colisión, con continuidad entre los resonadores;
sus bases se empotran en el suelo y los contrafuertes conectan al
estrato posterior. Las proyecciones de las figuras no son plataformas.

El primer intento conserva arco–rombo como aprendizaje. Los reintentos
rotan entre seis pares de figuras y seis tríos completos, sin azar por
fotograma; la variante final también depende del lado del picado.
El pulso de las columnas rota el orden por intento. Escuchar y
responder ya no activa la actuación de aviso dañino. Se mantienen los
símbolos visibles en la bóveda, el prefijo válido y el tiempo ilimitado
de respuesta. Las columnas y el picado comprueban la cápsula efectiva
de Diego para evitar impactos de un cuerpo de pie cuando va agachado.

## Comprobación

La sonda [test_early_guardian_revision.gd](../../tools/tests/test_early_guardian_revision.gd)
comprueba el terreno por rayos físicos, el orden óptico, la cápsula,
el nuevo eco tras reintento y las tres victorias con entradas táctiles,
tanto en normal a 60 Hz como en 640×360 físico, espejo y 30 Hz.
Los ensayos del cambio se han hecho en Godot 4.7.2/Linux; la validación
integral de la compilación Android y en un teléfono corresponde al
seguimiento de entrega. Las mediciones anteriores que siguen se
conservan como comparación, no como duración de primera partida humana.


En Godot 4.7.2 sobre Linux sin pantalla, [test_play_345.gd](../../tools/tests/test_play_345.gd) terminó la ruta conocida en 25,42 s con entradas táctiles a 60 fps y 27,90 s con teclado y movimiento reducido a 30 fps. Conservó los tres corazones. Solo se lanzó una piña básica. La prueba comprobó la victoria con las manos libres, el guardado y el siguiente destino. Quedan pendientes las pruebas físicas con jugadores en Android y Windows.

[Arte y referencias](../../art/characters/amatista/) · [Controlador de los tres encuentros](../../game/features/bosses/campaign_boss_early.gd)
