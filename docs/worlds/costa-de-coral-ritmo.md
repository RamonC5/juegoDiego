# Costa de Coral · ritmo de las aventuras (0.18.1)

Las tres aventuras usaban casi exclusivamente Goterones a ras de suelo, con
largas transiciones entre balsas y elevadores. La inspiración de Mario y Donkey
Kong aquí es de diseño, no de personajes ni de arte: enseñar una acción, darle
una variante y combinarla después; alternar alturas y ofrecer una salida segura
si se falla el salto. No se amplía la longitud ni se añaden esperas obligatorias.

| Aventura | Cambio jugable | Refuerzos |
| --- | --- | --- |
| 2-1 · La ruta de la marea | Saltos cortos entre repisas siguiendo las hojas, o arena con patrullas espaciadas. Se repite la elección en la isla y antes de la salida. | 6 Goterones |
| 2-2 · Los muelles de la marea | El primer Nóctilo sobrevuela una playa transitable por debajo. En las terrazas, alternar entre arriba y abajo permite esquivar a Moflete, que se prepara antes de perseguir. | 3 Goterones, 2 Mofletes, 2 Nóctilos |
| 2-3 · El faro de las mareas | Desde las repisas se puede enlazar salto, pisotón y rebote sobre el vuelo. Se vuelve a plantear en el paseo y al final; el suelo seco permite evitar perseguir el vuelo. | 3 Goterones, 2 Mofletes, 3 Nóctilos |

Los enemigos de esta revisión se colocan sobre tramos secos: no defienden una
llave, un embarque o un estrechamiento de balsa. Las nuevas repisas conservan
los apoyos anteriores y las hojas comunes nuevas no cambian IDs existentes. Se
conservan tres llaves y tres faroles por aventura, las zonas secretas, los
coleccionables especiales, los controles y Corazán. No se cambian el daño, las
vidas ni los parámetros generales del salto. Las pistas se ofrecen con el
sistema existente y no son necesarias para reconocer el camino.

## Verificación

- `tools/tests/test_coral_rhythm.gd`: carga las tres escenas reales, comprueba los
  apoyos de cada patrulla, salta por dos repisas evitando enemigos activos,
  atraviesa por debajo de vuelos activos sin daño y hace un pisotón con rebote
  después de saltar de una repisa.
- Las pruebas de ruta de 2-1, 2-2 y 2-3 aíslan el combate durante el recorrido
  completo; comprueban balsas, elevadores, llaves, faroles, secretos y salida.
  Corazán tiene una prueba separada.
- La comprobación de exportación compara el binario del APK con los recursos
  de las tres aventuras. Sigue pendiente observar una partida en un móvil real
  para ajustar dificultad y tiempos al público objetivo.
