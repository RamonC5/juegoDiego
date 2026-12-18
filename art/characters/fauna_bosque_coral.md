# Fauna de Bosque Esmeralda y Costa de Coral

Los diez personajes son originales. Se partió de bocetos de silueta propios y se convirtió la hoja de conceptos en arte raster mediante ImageGen. Los retratos finales se recortaron por componente alfa, sin fondo ni sombra exterior, con 7 px de margen transparente por lado. Las siluetas se revisaron reducidas a 64–69 px sobre verde y arena. Todos miran a la derecha; las texturas de juego son `game/assets/textures/characters/<id>/idle_v001.png`.

| ID | Identidad visual | Movimiento / ataque | Señal que interesa ver |
| --- | --- | --- | --- |
| `bananeco` | Mono ámbar con cola en C y plátano | Balanceo / parábola desde la rama | Levanta el plátano |
| `lenguin` | Lagarto lima bajo, ojo saliente | Acecho / lengüetazo recto y bajo | Se aplana antes de sacar la lengua |
| `avellanin` | Ardilla cobriza con cola en penacho | Saltitos / avellana que rueda | Se para y muestra la avellana |
| `velaluz` | Polilla ámbar de alas lobuladas | Aleteo suspendido / picado | Se detiene y cierra las alas |
| `trompiz` | Jabalí ciruela, hocico rosa y colmillo | Marcha / embestida a ras del suelo | Baja el hocico y rasca el suelo |
| `brincamar` | Pez naranja con cola ahorquillada | Vaivén bajo la balsa / salto desde el agua | Ondas y burbujas |
| `pinzamarea` | Cangrejo coral con pinza delantera grande | Pasos laterales / cierre de pinza | Abre la pinza |
| `tintapop` | Pulpo lila, brazos de puntas enrolladas | Anclado bajo el agua / pulso de tinta | Levanta los brazos |
| `rayaleta` | Raya turquesa de alas en cometa y cola fina | Planeo sobre la espuma / picado de una raya fantástica | Inclina las aletas y deja estela |
| `erifaro` | Erizo magenta con púas radiales y rostro dorado | Deslizamiento de orilla / extensión de púas | Se encoge antes de abrirse |

Bananeco tiene una rama alcanzable en cada aventura del bosque. En las tres aventuras de Costa, Brincamar sale a un cruce en balsa real, Tintapop ocupa un canal distinto, y Rayaleta planea junto a las repisas de costa. No se colocaron apariciones acuáticas en rutas secretas. La tabla de datos utiliza posiciones previas a la compactación; las llaves, faroles y plataformas no cambian.

Cada enemigo tiene pivotes UV propios en el perfil: pezuñas o patas que apoyan, cola, aletas, alas o brazos blandos según su silueta. Se deforma la textura, no la colisión, y no se reutilizan pivotes de pies en animales acuáticos o voladores.

## Costa sumergida

La versión 0.26 usa los mismos cinco malvados en sus nuevas aguas. Brincamar conserva la salida a las balsas, y también sube desde el fondo tras anunciarse en una columna de burbujas: Diego puede apartarse hacia un lado. Pinzamarea se agarra al arrecife y abre la pinza hacia un lado; se puede nadar por encima. Tintapop deja un pulso de tinta circular que se evita cambiando de carril. Rayaleta nada con ondulaciones a distintas alturas y marca la diagonal de su aceleración; su trayectoria se fija antes de arrancar. Erifaro se apoya en el sustrato y anuncia la extensión de las púas; por arriba queda otra ruta.

Las nuevas ubicaciones se eligen con los volúmenes y colliders reales de cada aventura, fuera de las zonas de llaves, faroles y secretos. Las balsas y sus peces mantienen su posición anterior.
