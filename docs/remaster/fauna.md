# Fauna y lectura del ataque

[Catálogo de ataques y contrajuego](../FAUNA_DE_LOS_OCHO_MUNDOS.md) · [Perfiles y regiones](../../game/features/enemies/enemy_acting.gd) · [Malla](../../game/features/enemies/enemy_visual.gd)

**Contraste V9 (25/12):** las 40 familias de campaña, escarabajo de Ruinas, Nimbón y cuatro depredadores de Coral aplican [paletas de material específicas](../../game/features/enemies/fauna/enemy_palette.gd) a las mismas ilustraciones de reposo y gesto. Se mantiene la silueta, identidad, detalle, atlas, región pisable y animación; la galería conserva sus colores históricos. Las tablas siguientes documentan el raster de autoría, no una sustitución de imágenes. [Especificación y comparativas](../specs/gameplay/fauna-contraste-ritmo-v9.md) · [Mediciones](../pruebas/fauna-contraste-v9/RESULTADOS.md).

Las 40 especies de campaña mantenían la misma expresión durante el aviso. En la galería faltaba la reacción al detectar a Diego. Se conservan las ilustraciones de reposo y las articulaciones originales por la identidad de cada silueta y se añade una pose raster de tensión por especie. Las tablas enlazan la ilustración previa y la hoja nueva. Cada fila ocupa una celda de 192 × 192 px, en orden de lectura, con apoyo en (96, 184). La luz viene de arriba a la izquierda.

Las cinco hojas se cargan por pareja de mundos o al abrir el visor. El cambio sucede cuando el gesto de preparación o ataque supera 0,42, o al alcanzar 0,54 de detección en la galería. Las articulaciones se calculan antes de asignar las coordenadas del atlas. Se ajustan los pivotes de las extremidades que cambian de posición. Cada especie tiene su propia frecuencia de respiración y distancia de zancada o frecuencia de vuelo y nado. Cuarenta rostros admiten parpadeo local de 170 ms. Los ojos de botón, las ranuras y otros rasgos estilizados se expresan mediante el cambio de postura. El movimiento reducido elimina el parpadeo y los giros ornamentales de munición, acorta los gestos y mantiene las señales de ataque.

Los gestos se sincronizan con el reloj existente. La derrota por pisotón comprime el cuerpo y amortigua el rebote. Un lanzamiento levanta y gira el dibujo. La montura conserva su recogida de 120 ms. Los sensores permanecen en la posición original. La última columna identifica referencias visuales y posibles confusiones al revisar una partida. La región válida se rige siempre por el sensor de pisotón.

[Munición y ondas](../../game/assets/textures/remaster/faunashots.webp) · [Encargo](../../art/levels/remaster/faunashots.txt). Doce proyectiles ilustrados sustituyen los discos, arcos y rombos de los disparos. Cuatro motivos acompañan las ondas. Las guías y sus límites siguen las trayectorias físicas.

## Bosque Esmeralda

[Hoja de gestos](../../game/assets/textures/remaster/tell01_02.webp) · [Encargo de ilustración](../../art/levels/remaster/tell01_02.txt)

| Celda | Reposo | Silueta y material | Gesto nuevo | Lectura del apoyo |
|---|---|---|---|---|
| 1 | [Bananeco](../../game/assets/textures/characters/bananeco/idle_v002.webp) | Mono ágil de cola prensil y pelaje caramelo. Dos ojos redondos. | El ceño se cierra, alza la fruta y compensa con la otra mano. | Coronilla central. Separar visualmente el plátano de la trayectoria. |
| 2 | [Lengüín](../../game/assets/textures/characters/lenguin/idle_v002.webp) | Camaleón de escamas verdes, cola espiral y gran ojo lateral. | Entrecierra el ojo y abre la mandíbula inferior para la lengua. | Lomo bajo. Mantener el aviso delante de la boca. |
| 3 | [Avellanín](../../game/assets/textures/characters/avellanin/idle_v002.webp) | Ardilla nerviosa de penacho cobrizo, ojo negro y mejilla crema. | Acerca el cuerpo al suelo y levanta la avellana tras la oreja. | Cabeza sobre las patas. La cola queda fuera del apoyo. |
| 4 | [Velaluz](../../game/assets/textures/characters/velaluz/idle_v002.webp) | Polilla dorada con alas oceladas y mirada dulce. | Pliega las alas sobre el cuerpo e inclina el rostro hacia el picado. | Centro del tórax. Vigilar la altura de las alas plegadas. |
| 5 | [Trompiz](../../game/assets/textures/characters/trompiz/idle_v002.webp) | Jabalí macizo de cerdas violetas, ojo blanco y dos colmillos. | Baja el morro y afianza las pezuñas antes de embestir. | Lomo arqueado sobre los apoyos. |

## Costa de Coral

[Hoja de gestos](../../game/assets/textures/remaster/tell01_02.webp) · [Encargo de ilustración](../../art/levels/remaster/tell01_02.txt)

| Celda | Reposo | Silueta y material | Gesto nuevo | Lectura del apoyo |
|---|---|---|---|---|
| 6 | [Brincamar](../../game/assets/textures/characters/brincamar/idle_v002.webp) | Pez naranja de escamas estriadas, aleta grande y ojo brillante. | Arquea la cola hacia arriba y crispa la boca antes del salto. | Dorso, delante de la cola. Verificar el cruce de la superficie. |
| 7 | [Pinzamarea](../../game/assets/textures/characters/pinzamarea/idle_v002.webp) | Cangrejo rojo con ojos en pedúnculos y pinzas asimétricas. | Frunce los ojos y abre la tenaza grande sobre el hombro. | Centro entre las pinzas. El alcance lateral se marca aparte. |
| 8 | [Tintapop](../../game/assets/textures/characters/tintapop/idle_v002.webp) | Pulpo violeta de manto redondeado y ojos verticales. | Infla las mejillas, tensa los tentáculos y expulsa tinta. | Cúpula central. La onda delimita el área activa. |
| 9 | [Rayaleta](../../game/assets/textures/characters/rayaleta/idle_v002.webp) | Raya turquesa de aletas triangulares y ojo perfilado. | Eleva ambas puntas y ladea el rostro antes de la diagonal. | Eje del cuerpo. Revisar tanto planeo como nado. |
| 10 | [Erifaro](../../game/assets/textures/characters/erifaro/idle_v002.webp) | Erizo rosado de púas faceteadas con ojos negros y cejas marcadas. | Tensa la cara y eriza las púas radiales. | Corona en recuperación. Conservar el aviso de expansión. |

## Ruinas del Sol

[Hoja de gestos](../../game/assets/textures/remaster/tell03_04.webp) · [Encargo de ilustración](../../art/levels/remaster/tell03_04.txt)

| Celda | Reposo | Silueta y material | Gesto nuevo | Lectura del apoyo |
|---|---|---|---|---|
| 1 | [Arcilón](../../game/assets/textures/characters/arcilon/idle_v002.webp) | Vasija de barro grabado con asa, pies y ojo solar. | Gira el pico, entorna el ojo y levanta un pie para soplar. | Boca superior de la vasija. Comprobar el arco de arena. |
| 2 | [Tablizo](../../game/assets/textures/characters/tablizo/idle_v002.webp) | Cometa pétrea con ojo triangular y cola de tela. | Orienta el relieve y tira de la cinta para fijar el rayo. | Centro del rombo. La tela queda fuera. |
| 3 | [Dunizco](../../game/assets/textures/characters/dunizco/idle_v002.webp) | Zorro de arenisca, ojo encendido y cola anillada. | Recoge las patas y baja las orejas antes de saltar. | Dorso tras el cuello. |
| 4 | [Pilastrón](../../game/assets/textures/characters/pilastron/idle_v002.webp) | Columna robusta con puños tallados y ojos en ranura. | Flexiona hombros y levanta los dos puños. | Remate plano de la columna. Evitar confundir los puños con apoyo. |
| 5 | [Solrueda](../../game/assets/textures/characters/solrueda/idle_v002.webp) | Disco de cobre con radios hundidos y ojo entrecerrado. | Abre el pico y adelanta el aro en la carga. | Arco central superior cuando frena. |

## Cumbres de Hielo

[Hoja de gestos](../../game/assets/textures/remaster/tell03_04.webp) · [Encargo de ilustración](../../art/levels/remaster/tell03_04.txt)

| Celda | Reposo | Silueta y material | Gesto nuevo | Lectura del apoyo |
|---|---|---|---|---|
| 6 | [Patifilo](../../game/assets/textures/characters/patifilo/idle_v002.webp) | Ave de plumaje azul y vientre blanco con ojo acerado. | Abre el pico, recoge una pata y eleva el ala de equilibrio. | Lomo sobre las patas, al aterrizar. |
| 7 | [Copalud](../../game/assets/textures/characters/copalud/idle_v002.webp) | Ardilla blanca de cola mullida y ojos estrechos. | Agacha el hocico y carga el peso en las patas delanteras. | Nuca. La cola queda detrás durante la doble descarga. |
| 8 | [Balumba](../../game/assets/textures/characters/balumba/idle_v002.webp) | Roca esférica de hielo con ranuras oscuras. | Encaja sus fragmentos dejando una grieta diagonal. | Placa central encima del núcleo. |
| 9 | [Estalino](../../game/assets/textures/characters/estalino/idle_v002.webp) | Raya de hielo translúcido, ojo blanco y filamentos dobles. | Curva las aletas y recoge la punta antes de caer. | Eje entre las aletas, al recuperar altura. |
| 10 | [Ventón](../../game/assets/textures/characters/venton/idle_v002.webp) | Gigante peludo azul de cejas heladas y puños de piedra. | Los ojos se fijan en el suelo. Eleva los dos puños antes del golpe. | Cresta entre los brazos tras la onda. |

## Cuevas de Cristal

[Hoja de gestos](../../game/assets/textures/remaster/tell05_06.webp) · [Encargo de ilustración](../../art/levels/remaster/tell05_06.txt)

| Celda | Reposo | Silueta y material | Gesto nuevo | Lectura del apoyo |
|---|---|---|---|---|
| 1 | [Geodín](../../game/assets/textures/characters/geodin/idle_v002.webp) | Tortuga de placas de amatista y ojos turquesa. | Contrae el cuello y adelanta el caparazón. | Geoda superior aplanada. |
| 2 | [Pulsarra](../../game/assets/textures/characters/pulsarra/idle_v002.webp) | Medusa mineral, ojos de ámbar bajo una visera y lengüetas flexibles. | Gira la visera y abre las lengüetas en abanico. | Casco claro sobre la franja ocular. |
| 3 | [Prismaleta](../../game/assets/textures/characters/prismaleta/idle_v002.webp) | Insecto alado con ojos puntuales y facetas de ámbar. | Repliega en vertical las alas, acercando sus puntas. | Tórax oscuro. Revisar la reducción del ancho durante la anticipación. |
| 4 | [Resonajo](../../game/assets/textures/characters/resonajo/idle_v002.webp) | Saltamontes de cuarzo con antenas y ojos rasgados. | Se agazapa y curva las antenas para el doble disparo. | Cabeza entre las antenas. |
| 5 | [Esquirlín](../../game/assets/textures/characters/esquirlin/idle_v002.webp) | Mantis de placas violetas, mirada azul y pinzas de marfil. | Eleva la segunda hoja y abre las pinzas en oposición. | Casco central sobre las patas. |

## Pantano de Raíces

[Hoja de gestos](../../game/assets/textures/remaster/tell05_06.webp) · [Encargo de ilustración](../../art/levels/remaster/tell05_06.txt)

| Celda | Reposo | Silueta y material | Gesto nuevo | Lectura del apoyo |
|---|---|---|---|---|
| 6 | [Lodolapo](../../game/assets/textures/characters/lodolapo/idle_v002.webp) | Sapo de barro rojizo con párpados gruesos y cresta de musgo. | Infla la garganta rugosa y adelanta la cara. | Centro musgoso, con la lengua recogida. |
| 7 | [Raizanco](../../game/assets/textures/characters/raizanco/idle_v002.webp) | Tocón inclinado de tronco rugoso, ojos ocultos y patas de raíz. | Abre apoyos y adelanta la copa antes de la onda. | Corte superior del tronco. |
| 8 | [Nenúflig](../../game/assets/textures/characters/nenuflig/idle_v002.webp) | Insecto verde de capucha de hoja y ojos negros oblicuos. | Dobla las alas rojizas bajo la hoja e inclina los ojos. | Centro de la hoja. |
| 9 | [Turbiona](../../game/assets/textures/characters/turbiona/idle_v002.webp) | Pez anfibio azul de ojos saltones y cresta dentada. | Curva la cola, abre la boca y prepara la aceleración. | Espalda sobre el torso, en el agua. |
| 10 | [Cascarisco](../../game/assets/textures/characters/cascarisco/idle_v002.webp) | Cangrejo de barro, ojos hundidos y costras de arcilla. | Separa las tenazas y adelanta el caparazón. | Placa dorsal entre los ojos. |

## Islas del Cielo

[Hoja de gestos](../../game/assets/textures/remaster/tell07_08.webp) · [Encargo de ilustración](../../art/levels/remaster/tell07_08.txt)

| Celda | Reposo | Silueta y material | Gesto nuevo | Lectura del apoyo |
|---|---|---|---|---|
| 1 | [Cometín](../../game/assets/textures/characters/cometin/idle_v002.webp) | Planeador turquesa de ojos dorados y dos cintas caudales. | Lleva las alas atrás y clava la mirada en la diagonal. | Centro claro entre las alas, fuera de las cintas. |
| 2 | [Nubalto](../../game/assets/textures/characters/nubalto/idle_v002.webp) | Liebre de pelaje violeta con orejas en rayo y ojos de miel. | Pliega orejas, recoge las patas y agacha la cabeza. | Dorso entre orejas y grupa. |
| 3 | [Giravela](../../game/assets/textures/characters/giravela/idle_v002.webp) | Caracol de cuerpo esmeralda, ojos dorados y vela ocre. | Frena la vela e impulsa el brazo por delante de la cara. | Base de la vela sobre el cuerpo. Revisar separación del mástil. |
| 4 | [Trompaviento](../../game/assets/textures/characters/trompaviento/idle_v002.webp) | Anfibio ocre de piel moteada, ojos altos y boca de trompa. | Infla las mejillas y ensancha la boca antes de soplar. | Cráneo entre las protuberancias. |
| 5 | [Paracaidita](../../game/assets/textures/characters/paracaidita/idle_v002.webp) | Semilla púrpura, ojos cerrados y copa de nube suave. | Abre los ojos y tensa los tallos antes de caer. | Centro de la copa redonda. |

## Volcán de Obsidiana

[Hoja de gestos](../../game/assets/textures/remaster/tell07_08.webp) · [Encargo de ilustración](../../art/levels/remaster/tell07_08.txt)

| Celda | Reposo | Silueta y material | Gesto nuevo | Lectura del apoyo |
|---|---|---|---|---|
| 6 | [Carbonujo](../../game/assets/textures/characters/carbonujo/idle_v002.webp) | Armadillo gris de placas volcánicas y ojo estrecho. | Encaja las placas y hunde el hocico para el doble pulso. | Centro del lomo al replegarse la onda. |
| 7 | [Forjillo](../../game/assets/textures/characters/forjillo/idle_v002.webp) | Autómata de cobre con ranuras encendidas y guantes metálicos. | Sube el guante lejano y orienta la rejilla del horno. | Sombrerete del horno. |
| 8 | [Obsidionte](../../game/assets/textures/characters/obsidionte/idle_v002.webp) | Bestia de vidrio negro, ojo de jade y cuerno violeta. | Encoge las patas y apunta el cuerno al frente. | Plancha dorsal al relajarse las púas. |
| 9 | [Magmalandra](../../game/assets/textures/characters/magmalandra/idle_v002.webp) | Salamandra de lava, ojo dorado y cola de fuego. | Eleva la llama y aplasta el cuello para sacar la lengua. | Lomo delante de la cola. |
| 10 | [Cenizal](../../game/assets/textures/characters/cenizal/idle_v002.webp) | Polilla gris con ojos verdes y alas de ceniza. | Abre las alas sobre el tórax y enfoca la descarga. | Tórax bajo las alas. Comprobar lectura de los tres fragmentos. |

## Galería

[Hoja de gestos](../../game/assets/textures/remaster/tellGallery.webp) · [Encargo de ilustración](../../art/levels/remaster/tellGallery.txt)

El visor alterna patrulla, detección y persecución. Las apariciones del reparto histórico no sustituyen al catálogo de campaña.

| Celda | Reposo | Silueta y material | Gesto nuevo | Lectura del apoyo |
|---|---|---|---|---|
| 1 | [Terrón](../../game/assets/textures/characters/terron/idle_v001.png) | Bloque de tierra y musgo, ojo ámbar adormilado. | Frunce el ojo y afianza las dos raíces. | Lomo de musgo. |
| 2 | [Moflete](../../game/assets/textures/characters/moflete/idle_v001.png) | Roedor de pelaje cobrizo, mejilla crema y ojo redondo. | Abre la boca y alza ambas manos ante el pecho. | Coronilla por encima de las mejillas. |
| 3 | [Goterón](../../game/assets/textures/characters/goteron/idle_v001.png) | Gel azul translúcido con dos ojos oscuros. | Alarga el cuello y redondea la boca. | Masa de gel central. |
| 4 | [Vainete](../../game/assets/textures/characters/vainete/idle_v001.png) | Vaina segmentada de tres lóbulos, ojos sesgados y bigotes de fibra. | Eleva las patas delanteras y mantiene el ritmo de las raíces. | Lóbulo central. |
| 5 | [Plumín](../../game/assets/textures/characters/plumin/idle_v001.png) | Ave azul de pecho blanco y párpados cerrados. | Abre ojo y pico y eleva el ala plegada, sin despegar. | Cabeza sobre las patas. |
| 6 | [Remiendo](../../game/assets/textures/characters/remiendo/idle_v001.png) | Muñeco cosido con remiendo verde y ojo de botón. | Inclina el torso y recoge los brazos acolchados. | Parte superior de tela. |
| 7 | [Nóctilo](../../game/assets/textures/characters/noctilo/idle_v001.png) | Murciélago oscuro de orejas altas y ojo luminoso. | Baja las membranas cobrizas y enfoca la mirada. | Centro entre orejas. |
| 8 | [Pinzote](../../game/assets/textures/characters/pinzote/idle_v002.webp) | Cangrejo naranja de caparazón verde y ojos en pedúnculos. | Abre la pinza larga bajo los dos ojos. | Caparazón central. |
| 9 | [Chispero](../../game/assets/textures/characters/chispero/idle_v002.webp) | Salamandra moteada de ojo negro, piel naranja y cola enrollada. | Levanta la cola y adelanta una mano. | Dorso detrás de la nuca. |
| 10 | [Briznón](../../game/assets/textures/characters/briznon/idle_v002.webp) | Escarabajo esmeralda de ojos claros y élitros de metal. | Abre los élitros y despliega las alas pálidas. | Centro del tórax, sin incluir las puntas. |

## Evidencia y límites

- Verificación de cada WebP decodificado a PNG RGBA. Las 50 celdas superaron el comprobador de sprites con margen transparente mínimo de 8 px. Revisión de las ilustraciones de reposo y tensión sobre fondos de contraste.
- Godot 4.7.2 sin pantalla. Las doce pruebas de fauna, persecución y encuentros sumaron 8750 comprobaciones sin fallos, incluidas las 621 de [test_fauna_acting.gd](../../tools/tests/test_fauna_acting.gd). Se comprueban alfa, celdas independientes, ausencia de cortes opacos, cambio de pose, pausa, regreso al reposo, espejo, visibilidad fuera de cámara, parpadeo y conservación del sensor.
- [Secuencia de campaña](../../tools/tests/capture_fauna_acting.gd). Veinte imágenes a 1280 × 720 con las cinco especies por columna, de izquierda a derecha por mundo. El fotograma 00 muestra la patrulla, el 10 la anticipación y el 19 la recuperación. Se fija la transformación global y se compara la diferencia de píxeles por actor al renderizar. [Secuencia de galería](../../tools/tests/capture_enemy_motion.gd). Dos ciclos y tres muestras pequeñas de movimiento local.
- El modo sin pantalla ejecutó los cambios de pose de campaña. Las imágenes y la lectura en movimiento requieren ejecución gráfica. La secuencia de autoría no recorre las aventuras ni acredita la precisión del pisotón en un teléfono físico.
