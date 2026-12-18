# Aparición progresiva de los malvados · 0.27

Cada mundo mantiene cinco diseños exclusivos, pero no los presenta a la vez. La primera aventura tiene tres. En la segunda se añade uno y en la tercera entra el último. El recién llegado lidera **su** aventura: aparece más veces que cada especie anterior por separado. Los anteriores se conservan; los voladores y los guardianes de hábitat se reparten donde tienen una función jugable, como las emboscadas de Bananeco en las copas avanzadas.

| Mundo | Primera aventura | Se añade en la segunda | Se añade en la tercera |
| --- | --- | --- | --- |
| Bosque Esmeralda | Lengüín, Bananeco, Velaluz | Avellanín | Trompiz |
| Costa de Coral | Pinzamarea, Brincamar, Rayaleta | Erifaro | Tintapop |
| Ruinas del Sol | Arcilón, Dunizco, Tablizo | Pilastrón | Solrueda |
| Cumbres de Hielo | Patifilo, Copalud, Estalino | Balumba | Ventón |
| Cuevas de Cristal | Geodín, Pulsarra, Prismaleta | Resonajo | Esquirlín |
| Pantano de Raíces | Lodolapo, Turbiona, Nenúflig | Raizanco | Cascarisco |
| Islas del Cielo | Nubalto, Cometín, Paracaidita | Giravela | Trompaviento |
| Volcán de Obsidiana | Carbonujo, Forjillo, Cenizal | Magmalandra | Obsidionte |

El recién llegado no influye en el primer 20 % del avance horizontal hacia la salida. Se tiene en cuenta dónde empieza su patrulla, la distancia a la que avisa/ataca y, en los cazadores, su aproximación. Tras el primer encuentro, sus apariciones se espacian entre las ya conocidas. El porcentaje es **distancia**, no duración de una partida.

Las aventuras reutilizan plazas, ramas y carriles físicos. En Costa los peces, rayas y pulpos mantienen zonas compatibles con el agua y Brincamar conserva las balsas; la protección de llaves, faroles y secretos no se usa como lugar para reforzar una especie. No se modifican los jefes, los controles, el repertorio, las llaves, los faroles ni los guardados.

## Verificación

`test_biome_fauna.gd` recorre las 24 escenas reales: coteja tres, cuatro y cinco especies distintas, la inclusión de las anteriores, sus cantidades, el umbral inicial y el arte y la colocación. `test_coral_ocean_fauna.gd` cubre además los carriles y ataques propios del agua. Se mantienen los bancos de combate y las pruebas de llaves y secretos. Las comprobaciones del motor no sustituyen una partida en un teléfono.
