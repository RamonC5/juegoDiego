# Volcán de Obsidiana

## Ruta principal · válvulas de obsidiana

| Aventura | Qué decide Diego | Cruces físicos |
| --- | --- | --- |
| 8-1 · La calzada de ceniza | Ensaya en suelo firme. Agáchate en una rueda de cobre para enviar refrigerante al canal y elevar tres apoyos. Los antiguos saltos de basalto forman una fragua larga con seis apoyos controlados. | 4 |
| 8-2 · La forja dormida | Elige entre enfriar el paso bajo con la rueda de radios o dirigir vapor a la pasarela alta con la palanca. La rueda queda más atrás y la palanca más cerca del borde; ambos circuitos pueden recorrerse en sentido contrario. | 6 |
| 8-3 · El borde del cráter | Encadena canales, recodos de fragua y dos pisos de pistones. Decide antes de cada salto si prefieres mantener la ruta baja o ganar altura con otro circuito. Ambas rutas dejan visible el destino antes del salto. | 7 |

Un cruce no aparece al esperar ni tiene una losa automática que lo sustituya:
el interruptor es el propio gesto clásico de agacharse encima de la base
metálica. Los tubos, radios, palancas, manómetros y émbolos anuncian físicamente
qué camino se está formando. La carga dura menos de un segundo; no hay una
ventana contrarreloj. El paso se mantiene desplegado para retroceder y ambas
orillas tienen control. Reaparecer conserva el estado de los cruces anteriores
al guardado y rearma los posteriores. La pausa congela la presión.

No se ha ampliado el trazado horizontal ni se han añadido llaves, faroles,
enemigos o coleccionables. Exactamente tres llaves de obsidiana y dos faroles
sin curación; los claros restantes siguen siendo descansos. El taller
opcional conserva su pequeño ciclo antiguo para quien busque las brasas,
pero no reemplaza ni evita las válvulas del trayecto principal.

## Secretos opcionales

Ramón validó sus ubicaciones y actividades el 12-12-2026: «Apruebo los secretos de los seis mundos».

- **8-1:** tras el primer farol, respiradero en la primera terraza protegida (x = 10 450). Diego se agacha bajo el basalto, recoge hojas entre las cenizas y vuelve por tres peldaños anchos.
- **8-2:** tras el segundo farol, nicho lateral bajo la terraza alta de la forja (x = 24 560). Diego usa un bloque de basalto lento para alcanzar un cristal intermedio, y vuelve por escaleras de piedra fría.
- **8-3:** tras el tercer farol, nicho bajo el borde del cráter (x = 36 500). Una losa ascendente lleva a un cristal máximo; una escalera protegida devuelve a la cresta.

Los tres tótems de obsidiana señalan una losa que se abre solo al agacharse encima. Si Diego sigue caminando, la losa permanece cerrada. Los secretos no condicionan la salida ni las tres llaves, y sus recompensas son opcionales.

## Jefe final

Tras la puerta de la cumbre y las tres aventuras completadas se abre la arena de
[Calderón](../jefes/calderon.md), con suelo firme y sin farol adicional.
Cuando anuncia los tres respiraderos, agacharse en una rueda desvía su
columna conectada y concede 0,65 s más de apertura. Las otras columnas
siguen activas. La válvula no daña: se necesita acertar con objetos lanzados
cuando el corazón está expuesto. El siguiente ataque y el reintento limpian
las válvulas. El rescate y el resultado guardado son los mismos.

## Pruebas

- `tools/tests/test_world_08.gd`: 83 comprobaciones, sin fallos. Las tres rutas
  completas desde el inicio hasta la puerta, sin recolocar a Diego, con combate
  aislado. Recorre los 17 cruces con refrigerante y vapor, y verifica llaves,
  faroles, paso por los secretos cerrados y victoria persistida.
- `tools/tests/test_biome_wind_heat.gd`: 91 comprobaciones, sin fallos, entre
  Cielo y Volcán. Gesto clásico real normal y con lados invertidos, pausa,
  retorno cambiando de circuito y rearme selectivo de los faroles.
- `tools/tests/test_campaign_main_rhythm.gd`: prueba cada ruta real y aterriza
  físicamente sobre los apoyos activados de Volcán.
- `tools/tests/test_late_guardian_arenas.gd`: 51 comprobaciones, sin fallos,
  incluidas la anulación de una sola columna, la apertura ampliada,
  el reintento y el lanzamiento real de una piña contra Calderón.
- `tools/tests/test_campaign_pickup_routes.gd`: 209 comprobaciones, sin fallos.
  Conserva 74/80/86 piezas opcionales, IDs históricos, separación de llaves
  y posiciones fuera de los sólidos (incluidas las carreras de los pistones).

Godot 4.7.2, física de 60 Hz. No sustituye una primera partida en teléfono
real ni mide duración humana, rendimiento Android o combate activo de ruta.
