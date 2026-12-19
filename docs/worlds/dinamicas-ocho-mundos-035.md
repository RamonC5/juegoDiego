# Ocho mundos, ocho maneras de jugar · 0.35

Alcance autorizado el 19-12-2026: implementar las dinámicas presentadas para
los ocho mundos de la campaña, prototipando primero Bosque 1-2 y Coral 2-2.
Las referencias son ideas de diseño, no material reutilizado:
[Donkey Kong Country: Tropical Freeze](https://www.nintendo.com/es-es/games/oms/dkc-tf/gameplay.html)
para la variedad física, [Super Mario Bros. Wonder](https://www.nintendo.com/us/whatsnew/ask-the-developer-vol-11-super-mario-bros-wonder-part-1/)
para transformar tramos concretos y [Rayman Legends](https://www.ubisoft.com/en-gb/games/rayman-legends)
para pistas rítmicas con un equivalente visual.

## Criterios de la entrega

- Enseñar primero en un punto seguro, combinar con una habilidad conocida
  y dejar un objetivo opcional difícil sin castigar al jugador por saltárselo.
- No añadir botones ni exigir precisión de un solo fotograma. Reutilizar
  dirección, salto, brazada y arrojar; las señales físicas deben leerse sin sonido.
- Mantener la distancia de las 24 aventuras, tres llaves, dos faroles sin curación,
  los secretos confirmados, los jefes y la distribución de enemigos.
- Los premios son los mismos identificadores del inventario de 0.34.0. No se
  añaden objetos. El recorrido puede cambiar la posición física de un ID.
  Se conservan 74/80/86 piezas opcionales, perfil, vestuario y umbrales.
- Hielo conserva cuatro descansos de nieve, la postura erguida y el avance
  inercial. Coral conserva la línea del agua fija y la orilla física gradual.
- El ritmo de primera partida y la sensación táctil se evalúan en teléfono real:
  las pruebas sintéticas no acreditan el rendimiento de ese dispositivo.

## Progresión en las aventuras existentes

| Mundo | Primer encuentro | Práctica y aplicación |
| --- | --- | --- |
| Bosque Esmeralda | Rama baja con rebote al pulsar mientras recupera su forma. | En 1-2, rama, liana y copa junto a Bananeco; en 1-3, dos ramas encadenadas. La ruta de suelo sigue abierta. |
| Costa de Coral | Pecio abierto para aprender a leer burbujas y descubrir el remanso. | En los muelles, costillas de remanso y escotillas con flujo alterno; en el faro, corrientes pulsadas. Siempre queda un carril de nado sin escotilla. |
| Ruinas del Sol | Un giro de espejo mueve una pareja de apoyos del contrapeso. | Elegir cuál queda alto, seguir el haz y llegar al balcón por una ruta distinta. Los heliostatos anteriores siguen abriendo sus propias puertas. |
| Cumbres de Hielo | Curva corta y recepción ancha. | Descenso peraltado y elección de trayectoria; en 4-3, el salto con velocidad da acceso a un atajo alto. Saltar antes o no saltar deja la ruta inferior. |
| Cuevas de Cristal | Veta de eco con una repisa de observación. | Leer pulsos de luz y movimiento antes de enlazar cubiertas; seguir la alineación para alcanzar esquirlas. Las placas de la geoda no cambian. |
| Pantano de Raíces | El peso de Diego inclina el tronco cuando se acerca al extremo. | Cambiar de lado para elevar la salida; en 6-3, lanzar un objeto a la cesta sostiene el contrapeso sin cerrar el sendero inferior. |
| Islas del Cielo | Planeo desde la vela marcada con mangas de viento. | Mantener el salto para abrir la cometa, seguir dos ráfagas y soltar para bajar a la repisa. Los demás transportes conservan su comportamiento. |
| Volcán de Obsidiana | El manómetro carga mientras sale vapor y después eleva el pistón. | Pasar de una cámara a otra cuando cambia la presión; el tiempo útil en lo alto marca el acceso a las brasas. |

Fichas específicas: [ramas y lianas](../dinamicas/ramas_elasticas.json),
[remansos del pecio](../dinamicas/remansos_pecios_coral.json),
[contrapesos solares](../dinamicas/contrapesos_solares.json) y
[veta de eco](../dinamicas/veta_de_eco.json) y
[curvas peraltadas](../dinamicas/curvas_peraltadas_hielo.json).
Véanse también [las cometas en Islas](world_07.md) y
[los mecanismos del Pantano y el Volcán](pantano-y-volcan-rutas-activas.md).

## Comprobaciones

- Contrato de 24 escenas: 168 comprobaciones. Se contrastan posiciones de
  inicio/meta/llaves/faroles, IDs activos de colección y un premio físico en el reto.
- Pruebas táctiles de ramas (27), curvas (37), cometa (38), máquinas (50) y
  pecios (48); espejos y ecos (72). Se prueban rutas alternativas de abajo
  sin exigir los mecanismos, y se validan fauna, secretos y arte en escena.
- Las pruebas con entradas sintéticas y las capturas Compatibility no
  sustituyen una primera partida en un teléfono. El flujo Android valida
  la instalación y un recorrido básico, no las 24 aventuras en emulador.
