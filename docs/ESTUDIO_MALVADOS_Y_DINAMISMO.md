# Estudio de animación y dinamismo · Super Diego 0.18.0

**Encargo de Ramón (15 de diciembre de 2026):** hacer menos robóticos a los malvados y dar más dinamismo a la campaña para el perfil de 10 años. La referencia es 0.17.1, commit `46efbc3`: conserva los recortes y controles táctiles de esa revisión. El objetivo no es acelerar todo; es que se entienda qué está ocurriendo y que haya formas distintas de avanzar.

## Qué daba sensación de robot

La malla de los enemigos ya articulaba los apoyos, pero cambiaba el espejo en un fotograma al cambiar de dirección. La transferencia de peso era casi idéntica en rastreadores, gel y vuelo, y los movimientos secundarios tenían poca diferencia respecto al gesto principal. Los guardianes reutilizaban una misma subida y bajada del miembro en todos los avisos; durante ciertas cargas el cuerpo visible volvía al punto de origen sin una transición clara.

Se diferenció el peso de los enemigos normales: hay un breve giro antes de invertir la silueta, anticipación de la persecución sin adelantar el daño, zancada unida al avance y un golpe de ala más rápido que su recogida. Las partes blandas siguen otro acento. Nudor carga el peso en las raíces y las muñecas se retrasan respecto a los hombros. Corazán apoya el caparazón en las patas, levanta la pinza con el codo y amortigua el final con la muñeca. Los seis guardianes restantes usan amplitudes y seguimientos propios de sus cuerpos, no un único balanceo. Las formas de aviso, las ventanas, el daño y las colisiones no cambiaron. En movimiento reducido desaparecen los acentos decorativos, no las señales de ataque o vulnerabilidad.

El principio de separar anticipación, gesto y movimiento residual se apoya en [los principios de animación revisados por Jantzen et al.](https://pmc.ncbi.nlm.nih.gov/articles/PMC11371733/). Es una referencia de animación, no una prueba con niños.

## Qué hacía monótono avanzar

Los mundos tienen mecánicas diferentes, pero parte de cada recorrido encadena una sola respuesta: caminar en línea, esperar el mismo transporte o resolver otra pareja de obstáculos. Recortar trayecto ayuda a la duración, no añade decisiones. La alternativa de «más enemigos y más velocidad» castigaría el aprendizaje de los gestos en móvil.

Se añade una elección física y visible a cada una de las 24 aventuras. Diego puede seguir por terreno firme sin aprender nada nuevo o probar un rebote, una repisa o un transporte en un entorno seguro, con regreso al mismo suelo. Ejemplos: la seta de Bosque permite subir a una copa; en Costa se puede practicar la balsa sobre tierra; Cristal ofrece una diana de rebote con aterrizaje ancho. No se añaden llaves, cronómetro, premios, texto flotante ni una obligación de explorar. No se mueven los secretos aprobados ni se alarga el camino directo. [Variantes por mundo y por aventura](ELECCIONES_DE_RUTA.md).

El diseño toma como referencia las [observaciones de Ryan, Rigby y Przybylski sobre autonomía y competencia percibidas](https://selfdeterminationtheory.org/SDT/documents/2006_RyanRigbyPrzybylski_MandE.pdf) y la [charla de Koichi Hayashida sobre la enseñanza de una mecánica en un plataformas](https://www.gdcvault.com/play/1015833/Thinking-In-3D-The-Development). Se aplican como hipótesis de diseño. Para saber si la mezcla engancha a una persona de 10 años, hace falta observar una primera partida, no extrapolar desde los tests.

## Comprobar la mejora sin sugerir la respuesta

En móvil, proponer una primera partida corta de Bosque 1-1 con una partida de prueba. No señalar la alternativa ni explicar por adelantado el aviso de los malvados. Observar si se entiende cuándo van a actuar, si se descubre al menos una forma adicional de avanzar y qué se intenta tras fallar. Separar las dudas con los controles de los problemas del nivel. Si se ignora la alternativa porque no se ve, mejorar su lectura antes de hacerla obligatoria; si se ignora por elección, el suelo firme está cumpliendo su función.

Los controles, la colección y la dificultad prevista siguen siendo los mismos. Las suites automáticas prueban los dos caminos en contextos controlados y los combates por separado; no miden interés, accesibilidad física ni rendimiento de un móvil concreto.
