# Pinzote · revisión v001

- PNG de juego RGBA válido; una celda 1000 × 410 px; al menos 7 px transparentes en todos los bordes. [Informe](sprite_check.json).
- Vista estática comparada a 62 px de alto sobre un fondo oscuro y otro claro: silueta, cara y miembros visibles. El techo bajo del caparazón, las pinzas muy distintas en tamaño y el contorno abierto de las patas lo separan tanto de un bloque de tierra como de Corazán y Goterón.
- La referencia de origen y el PNG de juego permanecen separados. Pivote de composición en el centro inferior; recorte UV completo. Las coordenadas orientativas de miembros se encuentran en [metadatos](character.json).
- No se ha certificado aquí el ciclo en movimiento, su lectura durante persecución ni la prueba en dispositivo Android/Windows físico. Eso corresponde a la integración de animación y combate.
