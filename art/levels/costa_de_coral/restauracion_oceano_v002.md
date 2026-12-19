# Restauración visual de Costa de Coral

Esta revisión afecta solo al dibujo de las tres aventuras. Conserva
la superficie física en y=618, sus orillas, colisiones, llaves, faroles,
secretos, corrientes, fauna, controles de nado y enfoque de cámara. No se
cambia la arena de Corazán.

## Referencia y diagnóstico

Se contrastó la escena jugable de 2-1 en `5fdccf24` con los recursos
originales, presentes antes del 18 de diciembre en `83d88ac5`:
`forest_backdrop_v001.png`, `forest_terrain_v001.png` y
`sandbank_v001.webp`. Los criterios son profundidad atmosférica,
textura fina, sombras suaves, iluminación lateral y separación clara
entre la ruta que Diego toca y los volúmenes del fondo. La revisión no
adopta los recursos ni personajes de otros juegos.

En el mar anterior, doce bandas y grupos de rayos geométricos repetían
la misma estructura; los refugios y pasos usaban rectángulos rayados; el
talud y el terreno plano no compartían texel en el borde y acumulaban
varias capas estiradas. Se conserva el diseño físico de ese recorrido,
pero se devuelve su acabado a los materiales y a la profundidad del arte
original.

## Recursos

Generaciones con referencias del propio juego, mediante ImageGen:

- **Panorama**, `abismo_v002.webp`: vista lateral apaisada del arrecife,
  con arcos de caliza en bruma y caústicas difusas, sin cielo ni línea de
  superficie pintada. Referencias: fondo de Bosque y antigua imagen del
  abismo. La superficie sigue dibujándose a la altura jugable.
- **Sedimento**, `estratos_v002.webp`: corte lateral continuo de caliza
  arena, granos y guijarros discretos, con las muestras de terreno de
  Bosque y arena de Coral como referencias. Se recorta el margen no
  aprovechable y se integra el color de profundidad en el shader.
- **Objetos del arrecife**: columna, red de pescador, esclusa de bronce,
  repisa, ancla y concha nacarada, recortados de un atlas transparente.
  Se conservan las texturas de la referencia de Bosque, los detalles de
  la arena de Coral y la geometría de lectura jugable. La hoja no se usa
  completa en el juego: los recortes tienen margen transparente limpio y
  solo se usa el elemento necesario.

Los recursos son WebP con alfa en los objetos. El panorama se desplaza
con paralaje, sin cuadros de luz pintados sobre el jugador. Los reflejos
breves señalan la corriente y el burbujeo sigue sujeto a las fuerzas
reales. La arena plana y el talud tienen una muestra de textura común
en coordenadas de mundo, sin una partida visible entre materiales. Cada
talud se construye en una sola malla estática. Se mantiene la animación
de espuma cercana.

## Revisión local

Godot 4.7.2-stable y Compatibility. Nueve capturas de las escenas
jugables: playa, fondo y equipamiento para cada una de las tres
aventuras. Los diseños se comprobaron en pantalla, no solo en el atlas.
La exportación Android queda a cargo del flujo de la versión.

También se generaron un peñasco lateral de gran tamaño, para las grandes
plataformas de recuperación, y una hoja transparente para la barca de
madera y la campana de bronce. Comparten material con roca, ancla y
esclusa; las cubiertas y la argolla se alinean con los recorridos y el
cable. La vía recta anterior se conserva en los datos para su movimiento,
pero no se pinta atravesando la campana.
