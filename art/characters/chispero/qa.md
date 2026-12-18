# Chispero · revisión v001

- PNG de juego RGBA válido; una celda 1000 × 452 px; al menos 7 px transparentes en todos los bordes. [Informe](sprite_check.json).
- Vista estática comparada a 62 px de alto sobre un fondo oscuro y otro claro: silueta, cara y miembros visibles. La gran curva suelta de la cola y la línea horizontal del vientre dan un contorno muy distinto al roedor erguido y al caparazón oval de Pinzote.
- La referencia de origen y el PNG de juego permanecen separados. Pivote de composición en el centro inferior; recorte UV completo. Las coordenadas orientativas de miembros se encuentran en [metadatos](character.json).
- No se ha certificado aquí el ciclo en movimiento, su lectura durante persecución ni la prueba en dispositivo Android/Windows físico. Eso corresponde a la integración de animación y combate.
