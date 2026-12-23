# Fauna V5 · Cinco biomas, 15 aventuras

Encargo del 23/12/2026, 19:36 CET. Base exacta main
`1abda89301224c3bc851918679612e1be8b55823` (árbol
`7ca08793c1c12a90ad5ec5ea85832b75174b1350`, APK #434).
Cinco líneas de trabajo paralelas, con especificación, adaptador de
comportamiento y prueba focal propios. La política de percepción se comparte
solo entre los cinco adaptadores de esta revisión.

| Mundo | Spec propia | Adaptador | Evidencia |
|---|---|---|---|
| 4 Hielo | [04-hielo-fauna-v5](../../specs/gameplay/04-hielo-fauna-v5.md) | `ice_enemy.gd` | [Pruebas](../hielo-fauna-v5/RESULTADOS.md) |
| 5 Cristal | [05-cristal-fauna-v5](../../specs/gameplay/05-cristal-fauna-v5.md) | `crystal_enemy.gd` | [Pruebas](../cristal-fauna-v5/RESULTADOS.md) |
| 6 Pantano | [06-pantano-fauna-v5](../../specs/gameplay/06-pantano-fauna-v5.md) | `swamp_enemy.gd` | [Pruebas](../pantano-fauna-v5/RESULTADOS.md) |
| 7 Cielo | [07-cielo-fauna-v5](../../specs/gameplay/07-cielo-fauna-v5.md) | `sky_enemy.gd` | [Pruebas](../cielo-fauna-v5/RESULTADOS.md) |
| 8 Volcán | [08-volcan-fauna-v5](../../specs/gameplay/08-volcan-fauna-v5.md) | `volcan_enemy.gd` | [Pruebas](../volcan-fauna-v5/RESULTADOS.md) |

## Alcance e invariantes

Comparación de las 24 aventuras por el selector verdadero, usando
`probe_fauna_reactiva_scope.gd` en la base exacta y la candidata:
nueve aventuras de los mundos 1–3 idénticas; en las quince de 4–8,
254 plazas existentes, sin añadir ni eliminar enemigos. Todas las filas
conservan índice, especie, origen, posición de autoría, patrulla,
territorio, apoyo, alcance nominal, tipo de ataque, altura, anchura y
contorno de pisotón. Solo cambian las cadenas warning/counter de
lectura corporal y, en Hielo y Volcán, el script nativo. El diccionario
de cada variante es idéntico campo a campo excluyendo esos dos textos.
Los demás hashes de la aventura son exactos, incluidos terreno,
llaves, secretos, mecanismos, navegación, progresión, coleccionables,
mandos y tamaño. La referencia histórica de portones no se regenera:
se añadió un delta explícito por plaza que solo admite esos textos y
scripts verificados.

- Test de aislamiento histórico reforzado: 1.117 comprobaciones, 0
  fallos, a 30 y 60 FPS fijos (1.117/1.117 en cada pasada); también comprueba 62 nuevas plazas de especies
  introducidas en fases 2/3 y la protección de su descubrimiento.
- Censo y progresión 3/4/5: 6.457 comprobaciones, 0 fallos.
- Portones y avance de las 24 fases: 288 comprobaciones, 0 fallos.
- Gestos y rasters aprobados: 621 + 127 comprobaciones, 0 fallos.
- CI: comprobador de configuración correcto; 15 pasos automáticos de
  construcción/integridad, 58 pasos de validación solo manual, Windows
  manual. No se lanzó la suite completa.

## Diseño e implementación

Al avistar físicamente a Diego, las criaturas aceleran por encima de
su patrulla. Mantienen observación durante el gesto del ataque, ajustan
rumbo, posición, origen y cota, y siguen durante el rearme. La pérdida de
visión no sigue la posición oculta: memoria de la última observación y
retorno físico. La cámara no resetea una caza próxima; no se inicia daño
fuera de cuadro. Se limita el contacto por el apoyo real, refugios,
orillas, portones y zonas de introducción. Una criatura que sale del radio
de simulación duerme sin transportarse instantáneamente a su origen.
Los proyectiles o trayectorias comprometidas no hacen homing.
No se añaden indicadores de detección ni dianas de predicción. Se
conserva la articulación y el raster original. Las bocas del Lodolapo y
Magmalandra y los orígenes de Forjillo y Cenizal se ajustan a sockets
anatómicos de las láminas existentes.

Hielo mantiene nieve, pista y ventisca; Cristal, el eco de resonancia
y las recepciones; Pantano, el cauce y las balsas; Cielo, las islas,
velas y seguridad de aterrizaje; Volcán, la lava, los pesos y balancines.
Los eventos ambientales físicamente ligados a un punto o mecanismo
no se convierten en persecuciones flotantes arbitrarias.

## Resultado de pruebas jugables

Las pruebas específicas comparan el cuerpo y el mando real de Diego a
210 y 330 px/s, 30/60 pasos físicos reales y controles táctiles clásicos
en 640×360. La prueba de una plaza comienza en su posición real, no
simula los estados de combate. Se informa por separado el recorrido
completo con fauna activa y las regresiones de mecanismos que aíslan
combate. Un ensayo a frecuencia fija no es un perfil de FPS; no se
ha realizado una sesión humana en un teléfono físico.

| Bioma | Prueba nueva de persecución | Recorrido y regresiones adicionales |
|---|---:|---|
| Hielo | 774/774 (cuatro variantes) | 418/418 de mecanismos, variedad y recorrido aislando combate; 82/82 de recorrido completo vivo en las tres aventuras, 3 corazones en todas. |
| Cristal | 622/622 (cuatro variantes) | Recorrido táctil vivo de las tres aventuras a 60 Hz normal y compacto espejo: 284/284, finales de 3, 1 y 3 corazones; seguridad histórica 297/297. |
| Pantano | 186/186 (30 compacto espejo + 60 normal) | Cinco itinerarios activos hasta llave 2: 90/90, todos 3→3 vidas; 71/71 fauna histórica, 118/118 física (cadencia de render). |
| Cielo | 180/180 (cuatro variantes) | 79/79 recorrido vivo de las tres aventuras; 46 cruces, seis faroles, nueve llaves, tres portones, tres corazones. 509/509 regresiones focales. |
| Volcán | 212/212 (cuatro variantes) | 28/28 cruces vivos de puentes, 110/110 recorrido aislado, 86/86 basculantes, 66/66 lava. |

Resultados de recorridos no equiparables: algunas pruebas abarcan
inicio a portón y otras sectores concretos. Los ensayos vivos detectaron
bloqueos de paso en dos mundos y permitieron corregirlos: en Cristal
se reservó el espacio físicamente necesario para resolver placas y
estaciones; en Pantano se elevó la posición de caza de Nenúflig para
que el cuerpo volador no bloquee los pies del jugador. La balsa y el
parapente siguen requiriendo maniobra normal de esquiva.
