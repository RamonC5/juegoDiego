# Bosque y Costa: tres recorridos, no un solo patrón

**Bosque Esmeralda.** En 1-1 el reto principal de las tres llaves sigue siendo dominar el rebote de las ramas y alcanzar las copas. En 1-2 la lengua de Ramón suelta una pasarela física hacia la copa del Bananeco: la inclinación de las raíces comunica la conexión con la diana. La ruta original de rama y liana sigue libre para quien no lleve montura. En 1-3 se anticipa el soplo con hojas y brotes antes de que el aire acerque las lianas por parejas. Al salir del barranco, se puede encadenar la rama con la liana de la copa sobre una raíz o bien abrir el camino anterior con las dos dianas.

**Costa de Coral.** En 2-1 las corrientes transversales alternan con agua tranquila tras relieves físicos; las burbujas verticales señalan dónde descansar. En 2-2 la rueda de cada pecio desvía el chorro desde la escotilla al paso inferior y viceversa. Aprovechar el paso alto con una brazada o navegar por debajo es posible con la misma dirección de nado. Acción gira la rueda cerca y con manos vacías; si Diego ya lleva un objeto, lo lanza. En 2-3, las luces ámbar anuncian el chorro antes del empuje y los refugios alternan de lado. No hace falta esperar: se mantiene el paso inferior y la vuelta.

No se cambia la superficie de agua, el buceo de Corazán, los controles de superficie, los dos faroles, los objetos únicos ni los identificadores de las tres llaves. Los cambios transitorios posteriores al farol se rearman. Los recorridos automatizados no sustituyen una partida en teléfono.

**Pruebas.** `test_forest_mount_targets.gd` lleva la lengua y una colisión de pie hasta la nueva pasarela; `test_forest_level_03.gd` cruza de punta a punta con los tres barrancos activos; `test_forest_canopy_keys.gd` prueba las tres rutas altas de ida y vuelta con gestos clásicos, sin disparar a las dianas. `test_coral_wrecks.gd` prueba los dos modos táctiles, la prioridad de objetos y el rearmado; `test_coral_ocean_route.gd` prueba cobertura, aviso, movimiento físico y el paso por los faroles.

## Alternativas de impulso, sorpresa y acción encadenada

- **1-1 — Doble impulso.** Más adelante se sustituye la segunda copa plana
  por otra rama con rebote. Se pueden encadenar desde el mismo tramo,
  agarrar la liana a la salida del segundo salto y aterrizar arriba; la
  repisa inferior recupera una suelta tardía.
- **1-2 — Rama del fruto.** Cerca de Ramón se conserva la diana baja y se añade
  un fruto elevado. No reacciona a proyectiles ni cuenta como presa. Ramón
  gana alcance saltando desde la rama elástica, y su lengua tira del
  contrapeso que despliega una rama física hacia la copa. A pie queda la
  ruta de liana; el retorno anterior al mecanismo rearma el fruto.
- **1-3 — Apoyo de sotavento.** La última salida alta sobre una raíz ofrece
  una repisa intermedia de recuperación después de soltar la liana. Los dos
  accesos a la raíz, las dianas bajas y las llaves se conservan.
- **2-1 — Rebufo del casco.** En el pecio abierto se aprende a enganchar la
  corriente con una brazada a favor. La fuerza se desvanece fuera de la
  apertura; no se baja el agua ni se arrastra a Diego fuera del arrecife.
- **2-2 — Bodega de la marea.** La primera rueda desvía el chorro y mueve
  una polea que repliega una red con colisión. La ruta alta sale por
  debajo de la red recogida. La caña y uñas del ancla son sólidas, cerca
  de un remanso físico, y el carril inferior conserva retorno en ambos
  sentidos con o sin activar el mando.
- **2-3 — Pulsos del faro.** Los focos de los pecios acentúan el caudal
  máximo y la brazada a favor aumenta la altura en el pulso fuerte.
  No hay una espera obligatoria: la salida inferior no depende del ciclo.

Pruebas: `test_forest_spring_route.gd`, `test_forest_mount_targets.gd`,
`test_forest_canopy_keys.gd`, `test_forest_level_03.gd`,
`test_coral_wrecks.gd`, `test_coral_ocean_route.gd` y `test_coral_rhythm.gd`.
No se mide dificultad de primera partida ni rendimiento en dispositivo físico.
