# Bosque · Alcance anatómico por talla

Base: `74d5c7bd60ec57345044012be9d9acd6fbb8deb7`; encargo aprobado en
`docs/specs/gameplay/01-bosque-fauna-v2.md`.
La revisión conserva el censo, las plazas y el cuerpo de los enemigos de
la remasterización 0.45. No crea una criatura suplementaria, no mueve un
farol ni altera la vida ni el daño. Los números de la tabla son el
**presupuesto de alcance máximo en espacio comparable despejado**, no
una demostración por sí solos de que un golpe llega a esa distancia. El
plan de ataque y la colisión deben demostrarlo en juego, con el recorte
de cada obstáculo real y sin ignorar los refugios.

## Diagnóstico

El catálogo separaba cuerpo/arte de comportamiento, pero los rangos de
ataque medianos y grandes heredaban el mismo alcance nominal. Peor aún,
`BigEncounterPlan` limitaba el alcance grande a 215 px incluso para el
Trompiz del Bosque cuyo normal declara 276 px. El cuerpo que avanzaba en
la embestida estaba limitado globalmente a 220 px. La comparación válida
para una talla no es sólo la diferencia de ese número, sino el avance
real del contacto delantero o la longitud desde hocico/mano hasta la
punta/intersección del objeto. La percepción y la preparación no pueden
contarse como alcance dañino.

## Perfiles explícitos

Alturas de autoría existentes y distancias en px de mundo lógico.

| Especie | Altura habitual → variantes | Presupuesto anatómico (normal → variantes) | Aumento respecto de normal |
|---|---|---|---|
| Lengüín | 39 → 50 | 143 → 182 | +27,3% |
| Bananeco | 58 → 68/84 | 320 → 382/440 | +19,4% / +37,5% |
| Velaluz | 47 (catálogo) → 58 | 230 → 276 | +20,0% |
| Avellanín | 54 → 76 | 240 → 312 | +30,0% |
| Trompiz | 49 → 62/106 | 235 → 295/355 | +25,5% / +51,1% |

Los valores normales de lanzamiento/picado/carga se calibran dentro de
los límites de la especificación de alcance **efectivo**, no se copian
los viejos números nominales de detección. La carga se mide como avance
del contacto delantero respecto de la salida: no se suma además la
anchura del cuerpo. La lengua se mide desde la boca; el lanzamiento desde
su anclaje real. El hitbox no debe ampliarse sin correspondencia visual.

| Talla | Aviso adicional a catálogo | Tramo final fijo mínimo | Recuperación adicional |
|---|---:|---:|---:|
| Normal | 0 s | 0,42 s | 0 s |
| Mediana/robusta | 0,16 s | 0,52 s | 0,38 s |
| Grande | 0,32 s | 0,65 s | 0,60 s |
| Gigante | 0,40 s | 0,65 s | 0,70 s |

La ficha de talla previa puede pedir más aviso/descanso, nunca menos.
Un cazador puede percibir a 1,30 × su alcance (redondeo hacia arriba),
orientarse/aproximarse en 1,15 ×, pero no dañar desde esa distancia. El
núcleo debe respetar el presupuesto, el fin del soporte y el carril
libre de obstáculos. La velocidad normal de patrulla y la potencia se
conservan. Las persecuciones, avisos y ataques no deben alcanzar el
arranque, los claros ni las llaves. Los recién llegados de 1-2 y 1-3
obtienen un límite adicional de objetivo al 20% de la ruta.

`forest_combat_profile.gd` se aplica después del plan de tamaños ya
existente: `ForestSizes.profile` decide la anatomía, `BigEncounterPlan`
conserva el mismo gigante en la misma plaza y aplica el presupuesto del
Bosque sólo en sus tres aventuras de autoría. El resto de biomas conserva
el antiguo clamp, intencionado para esas tácticas. El catálogo stock y
los visores no reciben los nuevos parámetros. Para el consumidor, los
campos `attack_reach`, `attack_travel`, `vision_range`, `engage_range`,
`strike_speed`, `windup`, `fixed_warning` y `recovery` son datos
separados. `reach` acompaña el nuevo presupuesto por compatibilidad y
no debe confundirse con la visión. El perfil se restaura con la misma
plaza al reaparecer, sin aleatoriedad ni estado persistido.

## Comprobaciones de los perfiles aislados

Godot 4.7.2 Compatibility/headless, escenas reales vía catálogo, sobre
el cambio de perfiles y antes de integrar la nueva IA/animación:

- `test_forest_combat_profiles.gd` 1273/1273 a cada cadencia fija 30 y 60.
  Comprueba las 177 plazas: alcance, progreso, talla, censo, tipo de ataque,
  patrulla y tiempos; prueba protección de arranque y comparación del perfil
  grande/no grande en los otros siete biomas. 1-1 35 Lengüín, 8 Velaluz,
  2 Bananeco; 1-2 25/9/3/29 Avellanín; 1-3 15/8/4/15/24 Trompiz.
  Se mantiene el gigante de x32695. En el reparto vigente **todos** los
  Velaluz tienen 58 px; la talla de catálogo 47 se usa como referencia
  contrafactual del perfil, no se introduce una nueva plaza.
- `test_biome_fauna.gd` 6457/6457 a 60 con las 24 aventuras (sin añadir
  posiciones), incluidos los umbrales de debut y la progresión 3/4/5.
- Se actualiza solamente la antigua aserción de inventario que requería
  `reach == stock.reach`: en la especificación aprobada ese comportamiento
  es precisamente el defecto. Ahora se exige un presupuesto estrictamente
  mayor y aviso y recuperación mayores, sin cambiar ataque, movimiento,
  velocidad de patrulla ni cuerpo. Las pruebas de contrajuego vivo quedan
  separadas y deben seguir pasando en el conjunto integrado.

Estas mediciones son parámetros y alcance potencial, no recorrido vivo ni
medición de FPS de un móvil. La aceptación del combate completo exige además
las suites de trayectorias y los casos visuales del conjunto integrado.

`godot --headless --path . --fixed-fps 30 --script tools/tests/test_forest_combat_profiles.gd`

Repetir con 60. No se modifica la versión de aplicación ni se genera un APK
validado hasta ejecutar el workflow de Android correspondiente al commit.

## Medición física tras integrar la IA y los anclajes

`test_forest_physical_reach.gd` (núcleo `855a7ede`, arte integrado) ejecuta
48 encuentros por cadencia: las 12 combinaciones especie/talla, a ambos
lados, con Diego permaneciendo quieto y esquivando después del compromiso.
El terreno aislado mide 2048 px, sin huecos ni obstáculos; la altura real
es la de cada ficha, el suelo tiene colisión, y se usa el `CharacterBody2D`,
la cápsula de Diego, los rayos, trazas y proyectiles de producción. Sólo se
activa el modo Bosque v2 expresamente en el banco; el aviso y la ejecución
no se fuerzan. Diego está fijo mientras se aísla el alcance, y se coloca
fuera del carril después del aviso en el ensayo de esquiva. La prueba de
progresión y las pruebas de encuentros/recorridos reales son independientes.

Se leen la raíz y punta vivas de la lengua, la posición de cada proyectil
respecto del origen real de su lanzamiento, y el desplazamiento del frente
corporal de picado/carga. Se muestrea **cada paso físico**; en proyectiles,
el último punto vivo es previo a su retirada en el paso de alcance final.
No se contabiliza el mero campo de visión o la longitud de un aviso.

| Especie | Física observada 30 FPS (px de mundo) | Física observada 60 FPS (px de mundo) | Diferencia observada frente a talla stock |
|---|---|---|---|
| Lengüín | 143,00 → 182,00 | 143,00 → 182,00 | +27,3% |
| Bananeco | 304,43 → 364,10/421,71 | 304,31 → 364,12/421,90 | +19,6–19,7% / +38,5–38,6% |
| Velaluz | 225,78 → 271,77 | 225,78 → 271,77 | +20,4% |
| Avellanín | 240,00 → 312,00 | 240,00 → 312,00 | +30,0% |
| Trompiz | 235,00 → 295,00/355,00 | 235,00 → 295,00/355,00 | +25,5% / +51,1% |

Bananeco se mide con destino lejano ligeramente interior al alcance de la
mano móvil; el arco acaba en el extremo anunciado y no prolonga su daño
silenciosamente. Las pequeñas diferencias de muestreo no alteran la
proporción; la talla normal de Velaluz es comparativa, no una plaza nueva.

- **278/278** comprobaciones en cada ejecución fija a 30 y 60, sin errores
  de script: aviso completo para cada talla, alcance físico dentro del
  presupuesto, intervalos porcentuales del spec, todos los 24 objetivos
  estacionarios reciben exactamente un corazón y los 24 que esquivan
  conservan tres.
- Detecciones corregidas gracias a este banco: la balística de fruta
  calculada no se trasladaba a la trayectoria física por `Dictionary.merge`
  sin sobrescritura; el primer límite de enganche del lagarto se medía desde
  el cuerpo, no desde su mandíbula. No se contabiliza una animación o un
  aviso como un ataque real.

Reproducción: `godot --headless --path . --fixed-fps 30 --script tools/tests/test_forest_physical_reach.gd`
(y repetir con 60). El resultado no implica que todos los escenarios
reales permitan disparar a alcance máximo: las ramas, los huecos, los
refugios y otros cuerpos siguen limitando cada encuentro.
