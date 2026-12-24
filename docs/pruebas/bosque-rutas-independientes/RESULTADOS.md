# Bosque V2 · Dos aventuras por fase: copas y sotobosque

Base `cc2ffd2`. Complementa la [especificación de bifurcaciones](../../specs/gameplay/01-bosque-bifurcaciones.md). En vez de eliminar los desvíos de V1, se incorporan tres corredores largos (uno por aventura): ramas de copa, recorrido inferior de raíces con obstáculos reales, y fauna independiente en cada carril. Solamente el reencuentro vuelve a la aventura común. Se conserva el resto de la fase; no se afirma que toda su longitud tenga dos trazados separados.

| Fase | Entrada y reunión (x compactada) | Anchura | Apoyos altos | Raíces bajas | Fauna de dosel / sotobosque (histórica y nueva) |
|---|---|---:|---:|---:|---:|
| 1-1 | 21000–23915 | 2915 px | 10 | 3 | 2 / 5 |
| 1-2 | 48190–52420 | 4230 px | 13 | 3 | 4 / 5 |
| 1-3 | 53245–57245 | 4000 px | 12 | 3 | 4 / 6 |

Un apoyo adicional de rescate bajo el vano alto de Bananeco en 1-3 recibe a Diego después de un empujón. Está fuera de la cuenta de apoyos del camino principal y no cura ni modifica colisión/detección de daño. En 1-1 la salida unilateral supera la terraza preexistente para no caer sobre su patrullero bajo; no impide usar el resorte del paso natural. En 1-2 y 1-3 se integran las copas antiguas sin duplicar colisión y se deja el paso real de los elevadores. Los recorridos no atraviesan dianas ni cerraduras obligatorias. Se reutiliza el arte original ilustrado de árboles, ramas, corteza y musgo; no se añaden recursos de otros juegos, música ni una UI nueva.

## Travesías completas de los corredores y encuentros vivos

Godot v4.7.2, Linux; 30/60 pasos físicos reales, tamaño 1280×720 y 640×360 en espejo. Se instancia cada aventura del catálogo, se sitúa inicialmente a Diego en el banco común y se cruza cada itinerario solo con toque/arrastre y saltos del controlador. Se registran los contactos con los 35 apoyos en el alto, se salvan las raíces/suelos físicos del bajo, se llega al mismo banco y se consulta detección/ataques en territorios. No se recoloca en mitad del corredor y no se cambian inmunidades, vidas, máscaras o física enemiga. La prueba geométrica inicial de 60 Hz aisló fauna y dio 39/39; los resultados siguientes son con fauna viva.

| Perfil | 1-1 alto/bajo (corazones al reunir) | 1-2 alto/bajo | 1-3 alto/bajo | Verificaciones |
|---|---|---|---|---:|
| 30 Hz normal | 3 / 3 | 2 / 2 | 2 / 2 | 45/45 |
| 30 Hz compacto espejo | 3 / 1 | 3 / 2 | 3 / 3 | 45/45 |
| 60 Hz normal | 3 / 2 | 2 / 2 | 2 / 3 | 45/45 |
| 60 Hz compacto espejo | 3 / 2 | 3 / 2 | 3 / 3 | 45/45 |

**180/180 verificaciones de recorrido vivo:** para cada formato se suman 30 verificaciones de las fases 1-1 y 1-2 de las corridas finales y las 15 de 1-3 repetidas tras el ajuste localizado de la horquilla. Total 24 cruces de los corredores largos. Cada fase registra el número de familias, fauna propia por carril, misión, inicio físico, contactos en la copa, reunión, distancia dentro del territorio y detección propia. En los 24 cruces, **cero ataques o detecciones de la otra ruta cuando Diego pertenece a su carril**. Los ataques de la propia ruta se ejecutaron donde hubo oportunidad, sin obligar a quien elude el enemigo a esperar una carga. No todos los cruces tienen ataque (una evasión a tiempo es válida).

El primer intento completo a 30 Hz normal de 1-3 recibió un golpe de Bananeco y cayó a las raíces. Se ensanchó su plataforma de combate y se añadió la recepción de rescate a y218, todavía dentro del territorio de copa. En la repetición recibió un golpe también, pero aterrizó y se reincorporó, cruzó 12/12 apoyos y volvió con 2 corazones; no se quitaron daño, alcance o ataque. Las otras tres variantes de 1-3 se repitieron después del cambio y dieron 15/15 cada una. En 1-1 se detectó una caída sobre el patrullero de la terraza histórica, por eso se añadió la salida superior final (10.º apoyo) y se comprobó el retorno previo a la raíz del paso natural.

## Ataque efectivo y no interferencia

La prueba `--combat` presenta a Diego una sola vez, sobre apoyo físico junto al atacante territorial, para permitir una oportunidad de ataque real. No cuenta como recorrido del corredor. Se deja actuar al enemigo sin inmunidad añadida; el ataque incrementa su contador y se pierde un corazón.

| Fase / vía | Atacante | Ataques | Salud | Ataques de la otra vía |
|---|---|---:|---:|---:|
| 1-1 alto | Bananeco | 1 | 3 → 2 | 0 |
| 1-1 bajo | Lengüín | 1 | 3 → 2 | 0 |
| 1-2 alto | Bananeco | 1 | 3 → 2 | 0 |
| 1-2 bajo | Lengüín | 1 | 3 → 2 | 0 |
| 1-3 alto | Bananeco | 1 | 3 → 2 | 0 |
| 1-3 bajo | Trompiz | 1 | 3 → 2 | 0 |

24/24 a 60 Hz normal, antes de añadir la horquilla de rescate de 1-3 (esa corrección no altera el ataque). Las pruebas de recorrido final mantienen los ataques y detección real, incluida la recuperación de 1-3 a 30 Hz. No se atribuye aquí al ensayo de daño una partida completa.

## Conservación de la campaña

Contra el manifiesto capturado en V1: mismos **71/80/86 IDs de coleccionables**, sin diferencia de conjunto, además de los tres fragmentos del primer nivel; 74/80/86 opcionales totales. Tres llaves, dos faroles jugables y sus posiciones, secretos, meta, montura y familias 3/4/5 idénticos. Censo 45→49, 66→71, 66→71; catorce nuevas plazas territoriales sin eliminar las antiguas. Los sitios de premio de V1 se respetan y se redistribuyen algunas piezas normales existentes en los dos nuevos itinerarios. `test_forest_campaign_forks.gd` dio 59/59 a 60 Hz normal tras integrar los corredores, antes de ajustes locales de la nueva salida/horquilla alejadas de esas elecciones. No es una acreditación de 24 fases ni ocho jefes recorridos de principio a fin.

## Reproducción

```sh
godot --headless --path . --fixed-fps 60 --script tools/tests/test_forest_long_canopy.gd -- --ticks=60
godot --headless --path . --fixed-fps 30 --script tools/tests/test_forest_long_canopy.gd -- --ticks=30 --compact
godot --headless --path . --fixed-fps 30 --script tools/tests/test_forest_long_canopy.gd -- --ticks=30 --phase=3
godot --headless --path . --fixed-fps 60 --script tools/tests/test_forest_long_canopy.gd -- --ticks=60 --combat
```

Variantes `--compact` (espejo), `--phase=N`, `--isolated` (geometría, no combate). Captura real con Godot Compatibility bajo pantalla X virtual: `godot --path . --rendering-method gl_compatibility --fixed-fps 60 --script tools/tests/capture_forest_long_canopy.gd -- /tmp/forest-long-caps`. Las láminas reúnen doce imágenes, misma x dentro de cada fase, cámara normal del juego y dos tamaños; fauna inmovilizada para inspección, no para el ensayo vivo anterior. Se revisó que el alto muestra cielos y copas, mientras el bajo muestra suelo de raíces, troncos y enemigos diferentes. Las filas de 1280×720 se muestran reducidas y las de 640×360 al tamaño original. No se generó arte nuevo.

- [1-1, ambos itinerarios](dos-rutas-1-1.webp)
- [1-2, ambos itinerarios](dos-rutas-1-2.webp)
- [1-3, ambos itinerarios](dos-rutas-1-3.webp)

Pendiente: partida humana, teléfono Android y Windows físicos, medir rendimiento y completar desde inicio hasta portón las tres aventuras con elección voluntaria. No afirmar 60 FPS reales a partir de `--fixed-fps`. La nueva parte ocupa varias pantallas por fase, no toda la aventura.
