# Entradas de fauna en las 24 aventuras

La primera instancia de la especie de 2/3 lleva una señal ambiental, al
igual que dos o tres momentos separados de cada recorrido. No se mueve
ninguna plaza ni se agregan enemigos, sensores o nodos de dibujo. En lugar
de mostrar a todos patrullando de antemano, la figura se revela al acercarse
Diego: cae un pliegue de hojas, se mueve el arrecife, se abomba la arena,
se agrieta la nieve, vibra una veta, burbujea el fango, pasa una nube o una grieta
del volcán se enciende. Más adelante la misma especie combate junto a las
conocidas, con sus ataques ya anunciados.

- Distancia corta y cota compatible para empezar, en cualquier dirección.
  La entrada del arrecife exige nadar en el mismo volumen. Las rayas
  conservan su movimiento y ataque submarinos; tampoco se altera el salto
  del pez de la balsa abierta.
- El aviso dura 0,76 s; 0,92 s para el primer ejemplar. La figura no tiene
  cuerpo, pisotón, alcance de lengua ni vulnerabilidad a un objeto arrojado
  mientras aún esté oculta. Si Diego corre hasta tocar la silueta, no se hace
  sólida hasta que sus cuerpos se separen.
- La entrada sustituye al descanso inicial; no acorta el aviso de ataque. No congela
  a Diego, añade barreras ni fuerza a esperar. La movilidad se mantiene al
  salir de la animación.
- Los faroles protegen también frente al aviso; reaparecer los rearma en
  el tramo por jugar, no en el tramo consolidado. Se mantiene la proporción
  3/4/5, las llaves, el bestiario, la reunión de fauna y las coordenadas.
- Las señales usan el dibujo del enemigo existente. Solo se redibujan al
  producirse una llegada o cuando se redibuja un ataque de la misma figura,
  sin otro `_process` o bucle ambiental.

`test_fauna_entrances.gd` comprueba las 24 escenas de campaña, el primer
origen elegible de cada especie nueva, el estado del aviso y del cuerpo,
proyectil, pisotón y lengua, el solape sin daño, el farol cercano y un
acercamiento por gesto táctil clásico real. No reemplaza una partida
humana en móvil.
