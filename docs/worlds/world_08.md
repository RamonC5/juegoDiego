# Volcán de Obsidiana

## Ruta principal · válvulas de obsidiana

| Aventura | Qué decide Diego | Cruces físicos |
| --- | --- | --- |
| 8-1 · La calzada de ceniza | Ensaya en suelo firme. Agáchate en una rueda de cobre para enviar refrigerante al canal y elevar tres apoyos. Los antiguos saltos de basalto forman una fragua larga con seis apoyos controlados. | 4 |
| 8-2 · La forja dormida | Abre la palanca y llega con un salto a la bandeja baja de una chimenea; el peso pone en marcha el vapor y Diego asciende de verdad antes del siguiente salto. El circuito refrigerado ofrece la alternativa inferior. | 6 |
| 8-3 · El borde del cráter | La rueda desvía la lava por un aliviadero, baja su superficie y destapa rocas fijas. La palanca deja lava alta y habilita la galería elevada; cambiar de orilla no bloquea la vuelta. | 7 |

Un cruce no aparece al esperar ni tiene una losa automática que lo sustituya:
el interruptor es el propio gesto clásico de agacharse encima de la base
metálica. Los tubos, radios, palancas, manómetros y émbolos anuncian físicamente
qué camino se está formando. La carga dura menos de un segundo; no hay una
ventana contrarreloj. En 8-2, la bandeja espera al pasajero, sube al tocarla y
mantiene altura mientras Diego la pisa. En 8-3, el límite de calor acompaña
la lámina visible de lava. Ambas orillas tienen control. Reaparecer conserva
el circuito de los cruces anteriores al guardado y rearma los posteriores. La
pausa congela presión, ascenso y descenso.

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

- `tools/tests/test_world_08.gd`: 85 comprobaciones, sin fallos. Las tres rutas
  completas desde el inicio hasta la puerta, sin recolocar a Diego, con combate
  aislado. Recorre los 17 cruces con refrigerante y vapor, verifica contacto y elevación
  en las chimeneas de 8-2, y comprueba llaves,
  faroles, paso por los secretos cerrados y victoria persistida.
- `tools/tests/test_biome_wind_heat.gd`: 74 comprobaciones, sin fallos, entre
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


## Lava bajo los saltos · 0.41.1

El cauce empieza en los huecos físicos, no en la lava pintada del fondo. La
cámara deja ver una franja de la superficie cerca de los cruces. Caer resta
exactamente un corazón y vuelve al último farol o al inicio sin curar a Diego
ni quitar llaves. Si era el último corazón, sale el reintento de siempre.

Los surtidores se sitúan en los huecos, no sobre un aterrizaje. El burbujeo
visible dura 1,03 s antes de la bola vertical. La frecuencia y la altura suben
entre las tres fases. Las bolas suben al menos 244, 276 y 312 px desde la
superficie, respectivamente; en los cruces controlados alcanzan también
el arco de salto por encima de los apoyos de la galería alta. La subida
es vertical y deja más de dos segundos de paso libre entre el regreso
de una bola y el siguiente aviso. Al drenar el cauce en 8-3, sus surtidores se apagan. Un
impacto usa el daño normal y no atraviesa plataformas. Los bancos y secretos
permanecen seguros; no cambia Calderón ni el desenlace. La pausa congela la
erupción y una caída invalida el intento de contrarreloj.

Consultar `test_volcano_lava.gd` (caídas, coste exacto, reintento, pausa,
impacto y drenaje) y `test_world_08.gd` (los tres recorridos, sin recolocar a
Diego). Son comprobaciones automatizadas, no una partida en teléfono físico.
