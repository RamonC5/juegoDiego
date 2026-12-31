# Arquitectura de Super Diego

## Guardianes infantiles V2 · 0.46.0 (candidato)

La [spec de 19 apartados](specs/gameplay/jefes-infantiles-v2.md) conserva una arena por cada mundo y tres variantes, accesibles desde las tres estrellas de la tarjeta del guardián.
`guardian_adventure.gd` lleva la selección transitoria por SceneTree y la consume antes de iniciar la escena. No añade autoload ni IDs de guardado y no cambia la ruta de aventuras. Cada rival tiene vida real 3/4/5, aviso, ataque, apertura, daño y derrota. El control de impactos impide doble daño por apertura y acepta únicamente lanzamientos originales, pisotones descendentes con sensor o impulso subacuático en vulnerabilidad. Los reintentos vuelven al inicio de su arena, mantienen dificultad y dan asistencia, incluido un corazón opcional si se agotan oportunidades.
`GuardianActor` conserva el atlas de actuación; la HUD gráfica independiente usa retratos animados y segmentos ligados a la salud. El punto débil y la zona de pisotón acompañan el actor en mundo; no dependen de la resolución. Ver [auditoría, decisiones y pruebas](JEFES_JUGABILIDAD_INFANTIL.md). Esta sección sustituye el contrato anterior de resolver mecanismos y dañar solo por lanzamiento en las arenas.

**0.46.1 candidata:** [Actuación natural y arsenal temático](specs/gameplay/jefes-infantiles-v2-actuacion-arsenal.md). El rig de guardián compone la zancada o batida por desplazamiento real con sus poses y gestos de aviso/ataque; los apoyos y extremos anatómicos conservan perfiles propios. El material admite más articulaciones solo en los guardianes y conserva la malla original. La fauna común mantiene su contrato de 8 articulaciones. `BossArsenal.basic_for` y `definition_for` conservan la física de los seis recursos originales e identidad de premios, duplicando únicamente nombres y recursos visuales del bioma; las estaciones de jefe reciben esas definiciones, sin cambiar las aventuras/entrenamiento. La página ilustrada de Información de guardián/resultado usa la definición del mismo suministro. Respeta las tres estaciones renovables y los umbrales de colección. No fusionar.

## Guardianes · revisión V2

La aprobación del 29/12 concreta [la revisión de los ocho guardianes](specs/gameplay/jefes-finales-revision-v2.md).
`GuardianActor` conserva la identidad de cada atlas `acting_v002` a través de un rig articulado común con perfiles por criatura y patrón. El punto débil del atlas se utiliza en la apertura, sin ampliar su asistencia de impacto.
`GuardianTouchReadability` proyecta actor y cápsula de Diego al lienzo de mandos; solo atenúa relleno y símbolos superpuestos, sin mover regiones táctiles ni afectar a las aventuras.
Cada controlador conserva sus cierres, estado de intento, rutas de retorno y señal de victoria. Las nuevas geometrías pertenecen a la arena, no a las 24 aventuras.
El APK rápido comprueba importación de los atlas, scripts y arranque del paquete; las suites completas se mantienen manuales. [Seguimiento y pruebas](REMASTER_JEFES_PROGRESS.md).

## Alcance y estado

La campaña 0.21 conserva los ocho mundos y separa su jugabilidad a través de
[dinámicas de bioma](MUNDOS_CON_MECANICAS_PROPIAS.md). `CampaignBiomes` compone
las seis dinámicas posteriores a Coral cuando el nivel ya tiene terreno, llaves,
faroles y secretos. Las arenas de jefe quedan fuera. Coral activa su modo de
nado solo dentro de los volúmenes del mar; al salir vuelve a los controles secos.
El atlas de suelo se recorta por mundo y no dirige la colisión.

Los componentes que deben recuperar su estado escuchan la reaparición de la
etapa. El progreso anterior se conserva; el estado temporal de agua, viento o
calor no se añade al perfil ni sustituye los IDs de colección. Las secciones
siguientes incluyen antecedentes de versiones anteriores.

Esta base configura un juego de plataformas lateral 2D para Android y Windows. Mantiene los ocho mundos, la posibilidad de volver a niveles superados, la eliminación de enemigos al saltar sobre ellos y los combates contra jefes mediante objetos lanzables como requisitos del desarrollo posterior.

`game/boot/entrance.tscn` inicia la presentación de aventuras y el mapa de ocho mundos. Bosque Esmeralda abre la selección `game/boot/forest_adventures.tscn`. Costa de Coral abre la selección `game/boot/coral_adventures.tscn`; los seis mundos restantes tienen su selector de campaña. Los ocho mundos, 24 aventuras y ocho guardianes se pueden elegir desde una partida nueva. El prólogo está disponible en el mapa y el desenlace se conserva como recompensa por vencer a Calderón. Véase [entrada y mundos](ENTRADA_Y_MUNDOS.md). El entrenamiento se conserva en `game/features/player/practice.tscn` con cuerpo 2D, entrada, 16 estados de animación, sensores, seis objetos arrojadizos, plataformas, dianas, cámara, HUD, pausa y opciones persistentes de control. Los niveles del bosque integran a Terrón y Moflete, tres puntos de control, coleccionables, meta y progreso local. No hay autoloads. Desde 0.6.0 Bosque Esmeralda incluye música instrumental en bucle, volumen persistente y pausa del audio; Nóctilo añade vuelo jugable en Bosque 1-2 desde 0.14.0; Goterón patrulla las dos fases de Costa de Coral y los otros tres enemigos conservan su alcance de visor. Desde 0.5.1 el nombre visible es Super Diego y el icono original del protagonista está en `game/assets/branding/`. El paquete Android `com.ramonc5.saltoheroes`, el directorio de datos `SaltoHeroes` y los identificadores internos se mantienen para conservar actualizaciones y guardados. [Identidad visual](IDENTIDAD_VISUAL.md).

Se conserva la elección artística «opción A» del plan previo, sin redefinirla en esta entrega. El proyecto usa escenas y recursos 2D; la especificación visual detallada y los recursos se incorporarán cuando se trabaje el arte.

## Carga de entrada · 0.45

`startup.tscn` es la escena de arranque. Reproduce la película mientras
Godot carga las texturas de `entrance.tscn` en segundo plano. Los scripts
de la portada reutilizan esas texturas y se preparan en el hilo principal.
La escena de carga no se reutiliza al volver del mapa o de una aventura.
Si el usuario salta antes de que termine el trabajo, mantiene la pantalla
de carga hasta que la portada esté lista. Un fallo de vídeo no impide
jugar. Movimiento reducido abre la portada sin reproducir la película.
La repetición manual se hace en la portada y no usa la carga de arranque.

## Dos guardados por aventura · 0.32

Las 24 aventuras reales activan dos claros interiores de la ruta. Si el
último claro queda al borde de la meta, como en Volcán, el central es el
segundo guardado. El claro sin señal conserva su
geometría, los márgenes de enemigos y su papel como refugio: en Coral
sigue seco y en Cumbres sigue siendo una de las cuatro zonas de nieve.
Solo los dos guardados reales tienen sensor y señal. La reaparición
espacial y el guardado de progreso conservan sus IDs y reglas; no se
cura al activar un punto ni se añaden puntos a entrenamientos o arenas.

## Costa de Coral sumergida · 0.26

`CoralStage` compone los corredores continuos, arrecifes y zanjas sobre la ruta
compactada. Mantiene los canales de balsa anteriores y excluye las islas de
faroles y los desvíos aprobados. `CoralWater` aporta su propia superficie, fondo y
corriente local al controlador de nado; las cámaras selladas no permiten salir
por arriba. No modifica la orientación del cuerpo físico de Diego.
`CoralBossStage` usa una cámara sellada y fija el encuadre para que las franjas
de ataque de Corazán y las posiciones seguras se vean al mismo tiempo.
El modo subacuático de los arrojadizos conserva su barrido y la serialización
de impactos. [Diseño y verificación](worlds/costa-de-coral-sumergida.md).

## Fauna exclusiva de 0.24

`BiomeFauna` da identidad local a las plazas seguras de las aventuras reales y añade
puntos concretos de copa, vuelo o agua cuando el diseño los requiere. La proyección
por ritmo se aplica una sola vez. Las definiciones de nivel, los IDs guardados, el
entrenamiento, las escenas de laboratorio y las ocho arenas no se reescriben.
`BiomeEnemy` conserva el pisotón y el arrojadizo de `ForestEnemy` y separa patrulla,
aviso, ataque y recuperación. Los ataques respetan el terreno y la zona neutra
de cada farol; la pausa congela su reloj y reaparecer los reinicia.
[Reparto, contrajuego y arte](FAUNA_DE_LOS_OCHO_MUNDOS.md).

## Campaña: mundos 3 a 8

Los recursos editables de los seis mundos viven en `game/data/worlds`; los generadores y pruebas de cada mundo conservan sus IDs estables. `CampaignStage` reutiliza física, recuperación y colección, aplica paletas a terreno raster y dibuja lava en los vacíos de Volcán. `campaign_level.gd` usa los fondos existentes de la entrada, los seis temas originales del generador de audio y los mismos controles.

El catálogo normal conserva el acceso histórico a Bosque y Costa. Ruinas y los mundos siguientes se abren al vencer al jefe inmediatamente anterior. El ajuste `super_diego/preview_routes` solo se activa en la compilación separada de pruebas; no se guarda en el progreso y permite abrir las rutas para pruebas. La escena de cierre exige la victoria real del último jefe. [Seguimiento](PLAN_CAMPAÑA.md).

### Desvíos y guardianes de los seis mundos

`CampaignSecret` carga datos por nivel, añade una ruta subterránea o elevada y registra los premios mediante el manifiesto común. La losa inferior permanece cerrada mientras Diego cruza de pie y solo abre al agacharse encima. Los seis guardianes usan ataques tipados con avisos sin daño, ventanas para lanzamientos y articulaciones raster sin dependencia física. La victoria de cada uno usa su propio ID y se puede rejugar. Los datos JSON, sprites, música y recursos binarios se comprueban dentro del paquete Android.

## Costa de Coral 2-1 · La ruta de la marea

`coral_level_01.tscn` inyecta su recurso independiente en la composición compartida. `CoralStage` dibuja la costa y construye la gruta aprobada. Reutiliza el movimiento de plataformas para cinco balsas horizontales con parada en ambas orillas y los servicios existentes de colección y progreso. Goterón tiene patrulla terrestre sin persecución, con el mismo contrato de daño lateral, pisotón y arrojadizos. Los tres faroles conservan las vidas al activarse. [Ficha del nivel](niveles/world_02_level_01.json).

## Costa de Coral 2-2 · Los muelles de la marea

`coral_level_02.tscn` comparte la composición de Costa e inyecta sus propios datos. El selector reutiliza el menú del Bosque con el catálogo de Costa. Tanto el selector como el botón de continuación tras 2-1 consultan la victoria por ID en el guardado existente. Los elevadores reutilizan el transporte físico y la recuperación espacial de las balsas. El secreto tiene entrada y salida físicas bajo una cubierta que se puede cruzar por arriba. [Ficha del nivel](niveles/world_02_level_02.json).

## Costa de Coral 2-3 · El faro de las mareas

`coral_level_03.tscn` reutiliza la composición del mundo e inyecta el recurso generado por `build_coral_level_03.py`. El selector y la victoria de 2-2 consultan el ID completado en el guardado existente. La cubierta ofrece ruta por encima de la cueva; debajo, un elevador y dos balsas se reinician con la lógica espacial del farol y una rampa física devuelve a la orilla. La colección usa el mismo servicio y esquema. Tras las tres aventuras, Corazán abre su arena propia y registra la victoria por ID. No abre un mundo todavía.

La extracción para validar Android distingue recursos con el hash de la ruta completa, no por el nombre compartido entre mundos. Las pruebas leen los binarios exportados de Bosque, Nudor y Coral 2-1 a 2-3. [Ficha y alcance](niveles/world_02_level_03.json).

## Tercera aventura y Nudor · 0.15.0

`forest_level_03.tscn` inyecta `level_03.tres`, compuesto por `build_forest_level_03.py`, en el mismo `main.gd`. Dieciséis tramos, 65 enemigos, tres llaves y tres faroles sin curación. La colección máxima opcional usa IDs independientes. Secreto propuesto junto al segundo farol pendiente de validación; ambos campos de secreto permanecen desactivados. [Recorrido](BOSQUE_1_3.md).

`ForestAdventureCatalog` añade 1-3 tras 1-2 y el encuentro de Nudor tras las tres aventuras. El selector desplaza solo las aventuras y conserva Volver al mapa fijo; estados, foco y controles accesibles. `main.gd._create_stage()` permite que `forest_boss.gd` reutilice composición, controles, pausa, música y colección con `ForestBossStage`. El claro no añade un cuarto farol: reintenta desde su entrada, sin repetir aventuras completadas.

`NudorBoss` tiene estados explícitos, avisos, dos ataques alternados y apertura de pecho. Solo acepta un arrojadizo válido por apertura y por número de lanzamiento. `ThrowableObject.launch_serial` distingue nuevos lanzamientos del mismo objeto sin cambiar el consumo físico del impacto. Dos piñas renovables evitan agotar munición. Victoria única con resultado `world_01_boss`, guardado v1 y sin abrir otros mundos. `NudorVisual` mantiene colisión independiente de malla/raster. [Contrato](jefes/nudor.md) · [Pruebas y límites](pruebas/bosque-1-3-nudor.md).

## Vuelos de Nóctilo · 0.14.0

`ForestEnemy` conserva combate y recuperación compartidos y añade una rama aérea exclusiva de `noctilo`. Su ruta usa los límites de `enemy_spawns`, altura de origen y fase estable por índice; un reloj local calcula el movimiento periódico con giros suaves y oscilación vertical de 12 px. No consulta visión ni destino del jugador, no aplica gravedad ni soporte terrestre. La pausa y la suspensión lejana congelan el reloj y el rig. El cuerpo de contacto mide 54 × 40 px, bajo las membranas; el sensor superior conserva pisotón y el contrato de arrojadizos.

El generador de 1-2 añade ocho patrullas al final: grupos de 2, 3 y 3 en los tramos 2, 9 y 13 (índices desde cero). Se conservan los 58 índices anteriores, llaves, colección, secreto y tres faroles. La recuperación espacial existente repone derrotas y ciclos posteriores al farol. No se genera arte nuevo; se reutiliza el raster y el perfil articulado de Nóctilo. [Pruebas y límites](pruebas/vuelos-0.14.0.md).

## Segunda aventura del bosque · 0.13.1

`WorldCatalog` dirige el bosque a `forest_adventures.tscn`. `ForestAdventureMenu` usa `ForestAdventureCatalog` para ofrecer todas las escenas jugables sin prerrequisitos. `LevelProgress.is_completed()` controla el foco recomendado, las victorias y el contrarreloj; conserva el esquema 1. `forest_level_02.tscn` inyecta `level_02.tres` en la misma composición `main.gd`, sin autoload. El HUD y el resultado toman el número real de nivel; al terminar 1-1 se ofrece continuar.

`ForestLevelDefinition` añade número, pistas del recorrido y posiciones de setas. `ForestSpringPad` reutiliza el contacto unilateral de `ForestVineTarget` y un recorte del atlas existente; su impulso y compresión no alteran el movimiento de 1-1. Los reinicios posteriores al farol incluyen las setas. Se conservan los servicios de colección, equipo y música. El vestuario consulta los fragmentos de Luci en 1-1 incluso al jugar 1-2.

El recurso nuevo define 16 tramos, 58 enemigos, cuatro setas y tres llaves/cristales/faroles. El generador independiente es `tools/authoring/build_forest_level_02.py`. La elección del usuario del 19-10-2026 añade `canopy_secret` y `ForestCanopySecret`: liana de 800 px con balanceo suave, cinco copas anchas, 21 hojas, brote de vida único y tres ramas de bajada. `ForestCanopyBranch` hereda la colisión unilateral y dibuja ramas raster; el árbol completo transparente es `canopy_tree_v001.png`, con ficha de origen y prompt en `art/levels/bosque_esmeralda/canopy_tree_v001.md`. La terraza existente de y=345 sirve de peldaño intermedio sin duplicar su cuerpo. La longitud de cada liana gobierna el límite de trepa, agarre, velocidad y dibujo; las de barranco conservan 335 px. Reaparición suelta y reinicia el ciclo posterior al farol, conservando el premio del intento. Luci distingue secretos superiores y subterráneos; véanse [diseño y estado](BOSQUE_1_2.md) y [pruebas](pruebas/bosque-1-2.md). No se ha modificado el recurso anterior ni sus IDs.

## Tres puntos de guardado sin curación · 0.11.2

Cada nivel dispone de exactamente tres puntos. El bosque define posiciones (12390, 600), (24390, 600) y (36390, 600) en `level_01.tres` y en su generador, formando cuatro tramos sobre suelo seguro. Se retiran los otros nueve faroles del recurso y de su composición visual e interactiva. El campo singular de compatibilidad `checkpoint` apunta al primero.

`ForestStage._on_checkpoint()` actualiza reaparición y consolidación espacial, sin llamar a `recover_energy()` ni modificar salud o máximo; revisitar un punto anterior o el actual tampoco cura. Rechaza índices fuera de la lista. La reaparición tras morir sigue usando `DiegoPlayer.respawn()`; el brote secreto conserva su función propia. No se añade guardado del intento entre sesiones.

Las suites de ampliación y recuperación real comprueban contacto físico sin curación, salud parcial con tres y cuatro corazones, tres posiciones reales y restauración de portones a ambos lados de cada punto. El chequeo del recurso binario exige las tres posiciones en el APK. El skill y su comprobador exigen tres entradas con `restaura_vidas: false` y ajustan intervalos sin añadir faroles.

## Colección permanente · 0.8.0

`CollectionProgress` (0.8.0) añade colección permanente por ID, vestuario y ayudante. Es un servicio `RefCounted` separado de `LevelProgress`, del intento y de las opciones. `boot/main.gd` lo compone e inyecta en `ForestStage`, `CollectionMenu` y `ForestFirefly`. `CollectionRewards`, bajo `core/contracts`, define hitos de 12, 45, 60, 80, 100 y 150 hojas, tres fragmentos y los IDs de vestuario; no se añade autoload.

Las recogidas validan ID y tipo contra el manifiesto antes de ocultar el objeto. `collection.json`, esquema 1, persiste cada operación con temporal y renombrado, copia de seguridad y reversión ante error. Morir, cerrar o rejugar conserva colección y equipo; llaves y mecanismos mantienen las reglas del intento. Los resultados anteriores permanecen en `progress.json` y no se convierten en monedas sin IDs.

`PlayerWardrobe` aplica material propio sobre todas las poses raster existentes, con máscaras de material y tejido de helechos generado, conservando manos, agarre, movimiento y colisiones. `CollectionMenu` presenta vista previa, hitos, equipo, foco, scroll, zona segura y acciones de al menos 48 px. `ForestFirefly`, en `features/companions`, integra el acompañante sin colisión ni daño: aleteo de cuatro poses, pista lenta de secreto y recogida de hojas cercanas con oclusión contra el entorno. Los fragmentos se declaran en el recurso de nivel y su generador.

[Reglas de recompensas](RECOMPENSAS.md) · [Ficha](dinamicas/coleccion_bosque.json) · [Pruebas y límites](pruebas/coleccion-0.8.0.md). La posición del intento sigue sin guardarse. Android y Windows físicos pendientes.

## Presentación de recompensas · 0.10.0

El catálogo añade paletas y tratamiento visual explícitos por ID. `PlayerWardrobe` aplica esos datos a cada material del jugador, miniaturas y vista previa; el shader cubre también sombra y tonos medios, sin cambiar animaciones ni colisiones. La trama es procedural y ya no necesita muestrear el tejido raster auxiliar.

`CollectionMenu` separa cabecera fija, cuerpo con catálogo desplazable y estado inferior. Un `Panel` sin mínimo de contenido evita el desbordamiento que ocultaba Volver. La cabecera ofrece volver a pausa o seguir jugando; Android Atrás usa el mismo flujo de pausa que Escape/Start. Los gestos se limpian al continuar y no se reanuda un nivel completado. El HUD muestra equipaciones obtenidas. La regresión de presentación usa clics/toques reales y tamaños compactos; el guardado sigue en esquema 1.

## Rareza en vestuario · 0.11.1

Dos recompensas especiales amplían el catálogo sin migrar `collection.json`: `ladybug_hero` (100 hojas) y `ladybug_legend` (150 hojas). Las equipaciones se desbloquean únicamente por hojas acumuladas: 12, 45, 60 (Explorador), 80 (Guardián dorado), 100 y 150. Ningún traje exige fragmentos, cristales o colección completa. `CollectionProgress.is_unlocked()` conserva `_golden` solo como compatibilidad con premios anteriores; el esquema y los IDs permanecen estables. El vestuario presenta el progreso de hojas y celebra todos los trajes desbloqueados aunque la colección del bosque siga incompleta.

Los estilos 5 y 6 del shader `wardrobe.gdshader` superponen lunares oscuros y un bordado opcional sobre las máscaras de tela de los atlas actuales. No cambian silueta, identidad, animaciones, física, colisiones ni progreso por partida. Se conservan los IDs, guardados y sistemas anteriores. `test_collection_rewards.gd`, `test_reward_presentation.gd` y `capture_collection.gd` cubren nuevos desbloqueos y apariencias; la revisión de capturas y las pruebas en dispositivos físicos permanecen pendientes.

## Decisión técnica

La entrada 0.11.0 compone un atlas propio de ocho escenarios laterales, una carrera raster de ocho poses y actores decorativos `EnemyVisual`. El mapa conserva su recurso y navegación independientes. `AdventureIntro` comparte reloj y distancia para seleccionar apoyos y acciones; las parábolas y la frenada analítica no dependen de temporizadores encadenados. El modo reducido congela el montaje y oculta enemigos, cuerda y objetos. No se modifican física, progreso ni colisiones del bosque. [Detalles](ENTRADA_Y_MUNDOS.md).

| Área | Decisión | Motivo |
| --- | --- | --- |
| Motor | Godot 4.7.2 estándar | Herramientas 2D y exportación nativa a las dos plataformas |
| Lenguaje | GDScript tipado | Integración directa con escenas, señales y recursos |
| Renderizado | Compatibility en escritorio y móvil | Base adecuada para 2D y una gama amplia de dispositivos |
| Composición | Escenas pequeñas con componentes | Reutilizar comportamientos sin una jerarquía de herencia extensa |
| Organización | Funcionalidades separadas y un núcleo reducido | Mantener juntas las escenas, scripts y recursos de cada mecánica |
| Datos futuros | Recursos Godot `.tres` con identificadores estables | Separar definiciones editables del progreso del jugador |
| Persistencia futura | JSON versionado bajo `user://` | Guardado local independiente de los recursos del juego |
| Servicios externos | Ninguno | La base se ejecuta sin servidor, cuentas ni dependencias adicionales |

La versión del motor se fija en `.godot-version`. Editor, plantillas de exportación y CI deben usar la misma versión. Una actualización debe comprobar importación, arranque y exportaciones antes de sustituir la versión fijada y los checksums del editor y de las plantillas de exportación.

## Módulos y responsabilidades

| Directorio | Responsabilidad futura |
| --- | --- |
| `game/boot/` | Crear los servicios de aplicación e iniciar el flujo del juego |
| `game/core/contracts/` | Recursos y contratos compartidos sin referencias a la interfaz |
| `game/core/components/` | Componentes reutilizables de las entidades |
| `game/core/services/` | Guardado, ajustes, reproducción musical y navegación entre escenas |
| `game/features/player/` | Movimiento, salto y estado del jugador |
| `game/features/enemies/` | Enemigos normales y detección de pisotón |
| `game/features/bosses/` | Fases de jefes y respuesta a impactos |
| `game/features/objects/` | Objetos que se pueden recoger y lanzar |
| `game/features/levels/` | Carga del nivel, puntos de control y finalización |
| `game/features/world_map/` | Selección de mundos y acceso a niveles desbloqueados |
| `game/ui/menus/` | Inicio, pausa, opciones y selección |
| `game/ui/hud/` | Información de la partida |
| `game/ui/touch_controls/` | Gestos táctiles por zonas, multitoque y adaptación a la zona segura |
| `game/data/worlds/world_01/` a `world_08/` | Definiciones futuras de los ocho mundos |
| `game/assets/textures/`, `audio/`, `fonts/` | Recursos audiovisuales |
| `game/localization/` | Traducciones |

### Reglas de dependencia

1. `core/contracts` no depende de `features`, `ui` ni `boot`.
2. Las funcionalidades usan los contratos y componentes compartidos. No buscan nodos de otras funcionalidades mediante rutas absolutas.
3. La UI emite intenciones y presenta datos; las reglas de combate y desbloqueo pertenecen a las funcionalidades.
4. `boot` compone los módulos y proporciona referencias explícitas a los servicios.
5. Las señales notifican hechos, como `level_completed`, y las llamadas explícitas solicitan acciones. Evitar un bus global para todos los eventos.
6. No añadir autoloads hasta que un servicio necesite persistir entre escenas. No hay autoloads registrados en esta base.

## Plataformas atravesables y restauración consolidada · 0.7.5

La consulta de postura inspecciona cada forma encontrada y respeta su colisión unilateral. Una repisa atravesable desde abajo no bloquea ponerse en pie; un techo sólido sigue exigiendo salir agachado. El cambio conserva la altura de los pies y el salto para aterrizar encima. Deslizar arriba después de agacharse libera la postura con el mismo contacto, sin convertirlo en salto ni lanzamiento.

El farol consolida las activaciones anteriores en una copia independiente. Al reaparecer se reconstruyen explícitamente el suelo de los puentes, las marcas y colisiones de los portones y el estado de sus dianas; omitir el reinicio de un nodo ya no se considera suficiente. Las aperturas posteriores se rearman completas. Resolver algo al volver atrás actualiza la copia anterior. Un nuevo farol consolida únicamente los puzzles que quedan antes de su punto de reaparición.

`test_real_recovery.gd` comprueba la primera plataforma real y los nueve portones con farol posterior, avanzando, muriendo, reanudando desde el menú y retrocediendo físicamente. Incluye una inyección explícita de pérdida de estado transitorio para verificar que la copia del farol restaura el paso. El APK Android comprueba con gestos reales que se agacha y vuelve a estar de pie bajo esa plataforma, con los pies a la misma altura y sin teletransporte. [Evidencia y límites](pruebas/recuperacion-0.7.5.md).

## Recuperación por farol y salida agachado · 0.7.4

`DiegoPlayer` conserva la cápsula baja cuando no cabe de pie, pero permite moverse a 90 px/s en ambas direcciones. `HeroTouchControls` deja deslizar abajo y arrastrar con el mismo dedo; solo reclama el eje al empezar el desplazamiento horizontal, para conservar también el uso de dos dedos. Salir del techo permite levantarse al soltar abajo. Se reutiliza la animación baja existente y se mantienen el descarte de saltos pendientes, el daño y la limpieza de entradas en pausa y reaparición.

`ForestStage.respawn_player()` usa el punto de reaparición como frontera espacial, independientemente del lugar de muerte o del orden temporal de las acciones. Conserva puentes, portones, dianas, activaciones y derrotas anteriores; reconstruye únicamente el tramo posterior. El extremo del puente y la barrera determinan a qué tramo pertenece un puzzle completo: una diana y su piña se rearman juntas aunque la estación quede antes del farol y accione algo posterior. Troncos, ascensor secreto, lianas y objetos generales siguen la misma regla según su recorrido o puesto de origen. Sin farol se reinicia todo desde el comienzo. Las llaves, hojas, cristales y el corazón secreto mantienen la persistencia del intento.

Los índices de enemigos derrotados se consolidan según su origen al avanzar el farol. Un enemigo posterior eliminado antes de activar el farol todavía debe reaparecer; un enemigo anterior eliminado al retroceder permanece derrotado. Solo las patrullas vivas posteriores vuelven a su puesto. La recuperación no crea objetos adicionales ni acumula derrotas repetidas. Cerrar o rejugar sigue creando un intento nuevo.

`test_player.gd` cubre el techo físico, salida y marcha atrás con teclado y contactos táctiles, uno o dos dedos y carrera automática. `test_checkpoint_recovery.gd` recorre faroles situados antes, después y dentro de un puzzle, muertes consecutivas, enemigos ya liberados, herramientas, ciclos y retorno a faroles anteriores. [Registro de validación](pruebas/recuperacion-0.7.4.md).

## Doble salto y agarre visible de Diego · 0.7.3

`PlayerInputSource.request_tap_jump()` conserva hasta dos pulsaciones táctiles pendientes, sin mantener `Input` global ni esperar a detectar un doble clic. `HeroTouchControls` asigna por defecto la izquierda a salto inmediato y la derecha a arrastre horizontal, agacharse y toque corto de recoger/lanzar. El modo de cada contacto se conserva al cruzar el centro; el primer arrastre horizontal se adueña del eje y los otros dedos pueden actuar. Los lados siguen siendo intercambiables y Pausa recibe los contactos antes que el juego. Un arrastre no genera saltos ni lanzamientos. La pausa, el foco y la reaparición limpian las órdenes.

`DiegoPlayer.jumps_used` limita a dos impulsos entre apoyos: 680 px/s desde suelo y 590 px/s para la corrección aérea, incluso durante el descenso. El toque táctil siempre da altura completa; teclado/mando conservan altura variable y su ajuste accesible. La tolerancia de borde y la anticipación siguen disponibles. Caer andando reserva un único salto aéreo; aterrizar o agarrarse renueva la reserva. El pisotón deja un salto después del rebote. Soltar la liana consume el impulso inicial, conserva velocidad horizontal durante 0,85 s y deja una corrección aérea. Actualizar contactos con `move_and_slide()` al soltar evita heredar un antiguo estado de suelo. Agacharse y las acciones no ejecutables descartan órdenes de salto.

El PNG nuevo `vine_hang_v001.png` conserva la identidad y vestuario de Diego. Se registra una pose de manos cerradas arriba, brazos elevados y piernas suspendidas. El recurso directo mide 1254 × 1254; el pivote [697, 1137], agarre [697, 149] y escala 0,12 sitúan las manos a −118,56 px del cuerpo. `Facing` gira alrededor de este agarre y compensa la aproximación física; no rota alrededor de los pies. Las manos permanecen en el nudo desde el primer fotograma, incluso con espejo. `double_jump` reinicia las dos poses existentes de ascenso durante 0,18 s; `vine_hang` es una pose única con balanceo del conjunto. Las velocidades de reproducción de caminar/correr/transportar acompañan la velocidad real. Colisiones y sensores siguen independientes del dibujo.

`test_player.gd` cubre 91 casos, incluidos contactos táctiles que llegan a la física. `test_player_movement.gd` añade 30 casos de límite de impulsos, caída, recuperación, daño y manos ancladas durante 480 pasos y dos orientaciones. `test_lianas_dianas.gd`, `test_forest_route.gd`, secreto, objetos y combate contrastan las transiciones. La CI ejecuta también capturas reales Compatibility en móvil/tablet y dos toques en el APK Android. Ninguna prueba automatizada acredita tacto o rendimiento en los dispositivos físicos del usuario. [Controles](CONTROLES_TACTILES.md) · [Protagonista](PROTAGONISTA.md).

## Tótem y recorrido bajo el bosque · 0.7.2

`ForestLevelDefinition.secret_grove` conserva la entrada en (11610, 600). `ForestStage._add_ground_with_tunnel` divide el terreno que coincide con la gruta: conserva el suelo profundo fuera y una cubierta de 64 px atravesable desde abajo dentro. Así existe un pasillo físico de **1890 px** entre x=10110 y x=12000, con suelo en y=1080 y extremos cerrados; no es una cueva superpuesta sobre tierra todavía sólida. Caminar por arriba mantiene la ruta anterior y agacharse sobre las hojas abre la trampilla.

El rastro opcional lleva a la izquierda hasta el brote en (10880, 1020) y el ascensor en x=10340. `ForestSecretGrove` usa `ForestMovingPlatform` con paradas amplias y colisión unilateral para regresar a la superficie por otro punto, sin saltarse los portones de la ruta principal. La cámara acompaña el trayecto y el límite de caída ampliado solo se aplica dentro del secreto. El premio aumenta de tres a cuatro corazones una sola vez por intento y se conserva al volver al farol; cerrar o rejugar lo reinicia. Ninguna llave está bajo tierra.

El tótem utiliza `secret_totem_v001.png`: corteza, musgo, helechos, talla y luz lateral coherentes con el bosque. No tiene colisiones, botones ni rótulos. El interior reutiliza la vegetación y la roca raster del atlas, con iluminación atenuada. El ascensor se dibuja por delante del fondo subterráneo. Las lianas usan `swinging_vine_v001.png` y la rama de raíces existente, con un lazo orgánico que identifica el agarre. Prompts exactos en `art/levels/bosque_esmeralda/prompts-pulido-2026-10-17.md`.

El agarre reduce el radio de 148 a 70 px, añade barrido relativo entre mano y nudo y aproxima el cuerpo durante varios pasos físicos. El arrastre aporta impulso a un resorte amortiguado; al saltar se transmite la velocidad horizontal real de la cuerda y se conserva el impulso durante 0,85 segundos con dirección aérea disponible. Caída, muerte y reaparición limpian el agarre y el impulso. `test_forest_route.gd` cruza las cinco lianas con entradas reales.

La marcha de enemigos avanza según distancia recorrida, con zancadas de 96 px para Terrón y 70 px para los otros perfiles terrestres. Pie plano durante el apoyo, arco durante el balanceo, muñecas con recorrido corto y respiración secundaria suave. El shader rota en píxeles del recorte para respetar la proporción del raster. El controlador acelera y frena, mientras el dibujo mezcla velocidad, alerta y caída. Las colisiones y los sensores mantienen su contrato. [Animaciones](ANIMACION_ENEMIGOS.md).

[Dinámica del secreto](dinamicas/gruta_hojas_vida.json) · [Lianas](dinamicas/lianas_dianas_barranco.json) · [Pruebas de recorrido](../tools/tests/test_secret_grove.gd). Android y Windows físicos pendientes.

## Contratos para las mecánicas

| Sistema | Contrato previsto |
| --- | --- |
| Entrada | El juego consulta acciones de `InputMap`, sin comprobar teclas concretas dentro del jugador |
| Jugador | Una escena `CharacterBody2D` con componentes y estados locales de movimiento |
| Pisotón | Un sensor superior y una comprobación de descenso/posición distinguen el pisotón del contacto lateral |
| Objetos lanzables | Estados libre, recogido y lanzado; los impactos solo se aceptan mientras el objeto sea válido para causar daño |
| Jefes | Cada jefe define su vulnerabilidad y fases; recibe impactos mediante un contrato común con los objetos lanzables |
| Nivel | Emite su finalización con un identificador estable; no decide por sí mismo el desbloqueo de otros niveles |
| Progreso | Un servicio conserva desbloqueos y mejores resultados por identificador de nivel |

El protagonista implementa entrada y movimiento; `StompTarget` valida descenso desde arriba y `ThrowableObject` distingue libre, recogido y lanzado. Las dianas responden mediante referencias y señales explícitas. Las opciones se guardan en `user://controls.cfg`, separadas del futuro progreso. Energía, velocidades y tiempos del prototipo son editables; no fijan dificultad definitiva ni patrones de jefes. [Detalles](PROTAGONISTA.md).

## Objetos arrojadizos integrados

El [catálogo de objetos](OBJETOS_ARROJADIZOS.md) incorpora seis recursos `ThrowableDefinition` bajo `game/features/objects/definitions/`. `ThrowableCatalog` conserva su orden e identificadores. `ThrowableObject` combina esos datos con una textura raster, una colisión independiente y los estados libre, sostenido, lanzado y roto. La suelta sigue usando el marcador de la animación de Diego.

Los barridos `move_and_collide` conservan el remanente de movimiento al rodar, deslizar o rebotar. `can_cause_thrown_damage()` exige lanzamiento activo, tiempo válido y velocidad suficiente; el receptor decide su vulnerabilidad mediante `receive_thrown_hit`. El primer receptor consume el lanzamiento. Las dianas y Nudor usan este contrato; las resistencias elementales siguen pendientes.

El entrenamiento ofrece los seis objetos en el primer tramo y activa una reposición a los tres segundos de agotarse o romperse; recogerlos cancela ese temporizador. Salir de su área los devuelve al puesto original. La reposición periódica y el área de recuperación están desactivadas por defecto en la escena reutilizable. El entrenamiento asigna su propio rectángulo; los niveles futuros definirán sus límites sin coordenadas fijas en la entidad.

Las imágenes finales están en `game/assets/textures/objects/<id>/idle_v001.png`. Godot limita su importación a 256 × 256, sin mipmaps, y aplica el mismo recorte suave de alfa del protagonista. Las regiones normalizadas mantienen el encuadre al cambiar el tamaño de importación. Fichas, prompts, metadatos y evidencias están en `art/objects/`, fuera del APK. Nombres y balance son propuestas; no se asignan temáticas a los ocho mundos.

## Llaves y puertas de salida

Cada intento exige tres llaves diferentes. `LevelKeyDefinition`, bajo `game/features/levels/keys/`, separa las texturas y regiones normalizadas de la recogida `LevelKey`. `ForestStage` registra las ranuras obtenidas, emite `keys_changed` y valida las tres antes de emitir `level_completed`. `KeyExitDoor` muestra las ranuras, bloquea físicamente el paso y se abre al recibir las tres; su sensor también comprueba al jugador que ya estaba delante al abrirse.

`ForestLevelDefinition` añade `key_definition` y tres `key_positions`. El HUD presenta contador, iconos, números y marcas. Las llaves se conservan al volver al farol; reiniciar crea un intento nuevo. Los resultados añaden `keys` y el guardado `best_keys`, con lectura compatible del esquema 1. El bosque integra tres variantes de ramas; otros siete recursos de ambiente son propuestas sin asignación a los mundos pendientes. [Catálogo visual y reglas](LLAVES_Y_PUERTAS.md).

## Ocho mundos y niveles rejugables

Los identificadores de mundo serán `world_01` a `world_08`. Cada nivel recibirá un identificador único independiente del nombre visible y de su ruta de archivo.

Las futuras definiciones de mundo enumerarán sus niveles, sus dependencias de desbloqueo y la referencia al jefe. El primer nivel es `world_01_level_01`, definido por `game/data/worlds/world_01/level_01.tres`; 1-2, 1-3 y el encuentro de Nudor se incorporan mediante recursos independientes; los demás mundos siguen pendientes.

El guardado distinguirá `unlocked`, `completed` y los mejores resultados. Completar un nivel no lo bloqueará: el mapa permitirá volver a cualquier nivel desbloqueado. Rejugarlo conservará los desbloqueos y solo sustituirá un mejor resultado cuando corresponda.

El progreso se guardará bajo `user://` con una versión de esquema, escritura a un archivo temporal antes de reemplazar el principal y tratamiento de archivos ausentes o inválidos. Los ajustes de accesibilidad y controles se almacenarán separados del progreso. No guardar partidas dentro de `res://`.

## Presentación y rendimiento

- Vista lateral y física 2D. Usar nodos `Node2D`, `CharacterBody2D`, `Area2D`, `TileMapLayer`, `Camera2D` y `Control` según la responsabilidad.
- Resolución lógica inicial de 1280 × 720, escalado `canvas_items` y aspecto `expand`. La cámara, límites y UI deberán adaptarse al área visible adicional en otras proporciones.
- Orientación horizontal en móvil. Los futuros controles táctiles respetarán los recortes y la zona segura del dispositivo.
- Objetivo de 60 FPS a validar en dispositivos reales; física configurada a 60 pasos por segundo. Es un objetivo, no una medición del entrenamiento en un móvil.
- Texturas con filtrado lineal como base para recursos 2D de alta resolución. La selección final de compresión, atlas y tamaños se medirá al incorporar arte.

## Plataformas de raíces móviles

La segunda dinámica del bosque compone `MovingPlatformDefinition` y `ForestMovingPlatform` en `game/features/levels/mechanisms/`. El recurso define extremos, ancho y tiempos; el cuerpo `AnimatableBody2D` actualiza su posición en física y transporta a Diego mediante su `CharacterBody2D` existente, sin reparentarlo ni modificar su controlador. La colisión de entorno es atravesable desde abajo. `ForestStage` proporciona datos, pistas y reinicio del ciclo después de trasladar al jugador al farol. El suelo inferior y el retorno de los ciclos evitan perder acceso a la tercera llave.

El ensayo horizontal y el ascensor de la llave son dos usos de una misma dinámica. Se reutiliza el PNG de raíces del puente. [Ficha y límites de validación](dinamicas/troncos_viajeros.md).

## Skill de creación de personajes

Utilizar el skill del repositorio [`generar-personajes-salto-heroes`](../.agents/skills/generar-personajes-salto-heroes/SKILL.md) para los futuros protagonistas, enemigos y jefes. Invocarlo como `$generar-personajes-salto-heroes`; `AGENTS.md` también dirige las tareas de personajes a este flujo.

| Elemento | Configuración |
| --- | --- |
| Ubicación | `.agents/skills/generar-personajes-salto-heroes/` |
| Base | Flujo `imagegen` de OpenAI; procedencia y referencia de versión en `references/fuentes.md` |
| Requisitos | Matriz de requisitos confirmados, criterios derivados y decisiones pendientes en `references/requisitos.md` |
| Generación | Herramienta integrada `image_gen`, referencias visuales coherentes y transparencia real para sprites |
| Entrega | PNG RGBA, acciones por rol, ficha de identidad, prompts y metadatos; contrato en `references/produccion-godot.md` |
| Verificación | Comprobador de PNG de solo lectura y revisión visual de continuidad, raíz y legibilidad |
| Dependencias de autoría | Herramienta de imágenes disponible; Python y Pillow para el comprobador local |
| Dependencias del juego | Ninguna añadida por el skill |

El skill conserva los requisitos de escenas 2D, acabado pulido sin apariencia de dibujo plano, Android y Windows, ocho mundos y niveles rejugables. Incluye poses para el pisotón de enemigos y para recoger/lanzar objetos contra jefes. La descripción exacta de la «opción A» sigue pendiente de incorporar; las decisiones nuevas se registrarán como propuestas.

Separar el material de autoría futuro bajo `art/characters/`, con `art/.gdignore`, de los PNG finales bajo `game/assets/textures/characters/`. Los perfiles de exportación excluyen `art/`, `.agents/` y `AGENTS.md`. El skill es una herramienta de producción fuera de la ejecución del juego; no genera personajes en tiempo de juego.

El [catálogo de personajes](PERSONAJES.md) registra siete enemigos normales: **Terrón, Moflete, Goterón, Vainete, Plumín, Remiendo y Nóctilo**. Cada uno tiene ficha, concepto raster 2D propuesto, PNG transparente con revisión registrada, encargo, prompts, metadatos y revisión en `art/characters/<character_id>/`. El skill exige mantener este registro y comprobar la subida a Git cuando se solicite.

El protagonista [Diego](../art/characters/diego/ficha.md) añade once hojas PNG de ejecución, 48 poses y 14 estados de `SpriteFrames`, con regiones explícitas y pivote de apoyo. Referencia, prompts, metadatos y revisión están bajo `art/characters/diego/`. Terrón y Moflete tienen integración jugable y desde 0.5.3 animan miembros mediante `EnemyVisual` y malla raster 2D; las hojas de fotogramas de enemigos siguen pendientes y los otros cinco conservan su estado de concepto. Nóctilo tiene aleteo visual armónico en el visor desde 0.5.3; su IA y combate de vuelo siguen pendientes. El entrenamiento no asigna contenido a los ocho mundos.

## Capas de colisión reservadas

| Capa | Nombre | Uso futuro |
| --- | --- | --- |
| 1 | `environment` | Suelo, paredes y plataformas |
| 2 | `player` | Cuerpo del jugador |
| 3 | `enemies` | Enemigos y jefes |
| 4 | `throwable_objects` | Objetos recogibles y lanzables |
| 5 | `hazards` | Peligros del escenario |
| 6 | `collectibles` | Coleccionables |
| 7 | `interaction_sensors` | Detección de interacción y combate |

El jugador usa capa 2 y consulta las capas 1 y 3; los objetos usan capa 4 y los sensores capa 7. Las plataformas y dianas declaran sus capas explícitamente. Las escenas futuras conservarán estas responsabilidades.

## Accesibilidad prevista

Las acciones iniciales incluyen teclado y mando. Al crear la interfaz se añadirán navegación con foco visible, textos escalables y legibles, controles reasignables y gestos táctiles ajustables. Las señales relevantes combinarán forma, texto o sonido para evitar depender únicamente del color. Se preverán opciones para reducir sacudidas y destellos, además de pausa accesible y volúmenes separados.

Ya están implementados contactos simultáneos, gestos sin botones fijos, recorrido y lados ajustables, carrera automática opcional, salto completo con pulsación, teclado reasignable, foco visible y pausa al perder el foco. La protección de daño no parpadea y la cámara no aplica sacudidas. La música tiene volumen independiente y silencio. Escalado avanzado de textos, lectores de pantalla y pruebas físicas quedan pendientes.

## Compilación continua para Android

El workflow `.github/workflows/validate.yml` valida el proyecto y genera automáticamente un APK de pruebas firmado para Android ARM64 en cada envío y pull request. Usa la versión fijada del editor y sus plantillas oficiales, verifica ambas descargas y configura Java 17 y el SDK Android en el runner.

La exportación mantiene el perfil Android existente, sin Gradle. Antes de publicar el artefacto se verifica la firma, el identificador del paquete y la arquitectura. Los APK se conservan en Actions durante 30 días junto a su checksum y los metadatos del commit; las claves de depuración permanecen fuera de Git y se reutilizan mediante una caché temporal.

La integración anterior 0.4.2 ejecutaba 297 comprobaciones: 88 del protagonista y controles, 63 de objetos arrojadizos, 61 del nivel y llaves, 55 de dianas y puentes, 27 de plataformas móviles y tres de los datos binarios extraídos del APK. Genera capturas Compatibility de móvil y tablet e instala el APK ARM64 real en emulador Android API 35 para comprobar las nueve patrullas y revisar su visibilidad. La evidencia y los límites de esta prueba están en [el diagnóstico de enemigos](pruebas/apk-enemigos-0.4.2.md). La firma estable de distribución y las pruebas en dispositivos reales se configurarán al preparar una versión para usuarios. Las instrucciones de descarga, instalación y cambio de firma están en [Desarrollo y exportación](DESARROLLO.md#integración-continua).

## Referencias técnicas

- [Godot 4.7.2 estándar](https://godotengine.org/download/archive/4.7.2-stable/).
- [Comparación oficial de renderizadores](https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html).
- [Exportar a Android](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html).
- [Exportar a Windows](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_windows.html).


## Bosque Esmeralda 1-1 · 0.3.0

`ForestLevelDefinition` separa los datos editables del nivel de `ForestStage`, que crea suelo, plataformas de una dirección, coleccionables, marcadores y patrullas. El nivel emite `level_completed`, `checkpoint_reached`, `counts_changed` e `hint_requested`; `boot/main.gd` recibe esas señales y compone cámara, HUD y pausa mediante la base de entrenamiento `boot/practice.gd`.

`ForestEnemy` reutiliza `StompTarget` y `receive_thrown_hit`. `DiegoPlayer.fall_limit_y` permite al nivel decidir su límite de caída, manteniendo el valor anterior como predeterminado del entrenamiento. `LevelProgress` guarda JSON de esquema 1 mediante un temporal y renombrado, mantiene el nivel desbloqueado y conserva máximos de coleccionables y mínimo de tiempo al rejugar. Los ajustes siguen separados del progreso.

Los PNG HD de fondo, terreno y cuatro elementos de escenario están en `game/assets/textures/environments/bosque_esmeralda/`; los recortes se hacen con `AtlasTexture` o regiones de dibujo. La colisión nunca se infiere del píxel. Fondo a velocidad 0,17 respecto a la cámara, árboles en plano intermedio y helechos en primer plano componen la profundidad, íntegramente 2D. Prompts y revisión en `art/levels/bosque_esmeralda/`. [Diseño y controles del nivel](BOSQUE_ESMERALDA.md).



## Agacharse

La acción `crouch` se integra en InputMap, los gestos, la reasignación y el bloqueo de teclas al reanudar. `DiegoPlayer` intercambia cápsulas propias de 98 y 58 px, conserva la base y comprueba la forma erguida contra las capas del cuerpo antes de levantarse. La consulta se separa del suelo por el margen de seguridad. `PlayerTuning.crouch_height` permite ajustar la altura. El estado limita el avance a `PlayerTuning.crouch_speed` (90 px/s), permite invertir dirección bajo techo, mantiene el objeto a menor altura y conserva daño y sensores. La postura baja permanece hasta poder levantarse; el arrastre funciona con el mismo contacto que mantiene abajo o con otro dedo. [Reglas y controles](PROTAGONISTA.md).

## Skill de dinámicas y progresión prevista

Usar [`crear-dinamicas-salto-heroes`](../.agents/skills/crear-dinamicas-salto-heroes/SKILL.md) al diseñar o revisar mecánicas y recorridos. `AGENTS.md` dirige estos encargos a su inventario, catálogo, reglas, plantillas JSON y comprobador de consistencia. [Criterios y progresión](DINAMICAS.md).

El plan establece tres aventuras antes del jefe de cada uno de los ocho mundos. Cada aventura conserva tres llaves y debe dimensionarse para al menos 15 minutos de ruta principal en primera partida normal, con objetivo inicial estimado de 18–22 minutos. Los secretos y repeticiones no cuentan; la duración se verificará jugando. El encuentro con el jefe mantiene la condición de combate mediante objetos lanzados y no hereda automáticamente el mínimo de las aventuras.

Las fichas futuras se guardarán en `docs/dinamicas/` y `docs/niveles/`; constituyen material de autoría y no sustituyen los recursos `.tres`, señales ni reglas de las funcionalidades. El skill y su comprobador no añaden dependencias al juego. Mantenerlos fuera de la exportación como el resto de `.agents/`.

El avance agachado está integrado desde 0.7.4. Setas de rebote, placas de peso y guardado de intentos siguen pendientes. Las plataformas móviles ya están integradas. La integración 0.3.0 añade dianas conectadas a dos puentes y tres faroles al bosque actual.

### Dianas y puentes integrados

`RootBridgeDefinition` separa los datos de estación; `ForestThrowTarget` valida impactos y emite una activación única; `RootBridge` despliega la imagen durante 0,6 segundos y después habilita suelo estático. `ForestStage` compone referencias y conserva `activated_mechanisms` durante el intento. Al reaparecer (desde 0.7.4) conserva los puentes y barreras anteriores al farol junto con sus activaciones y dianas. Solo cierra y rearma los posteriores, recuperando las piñas del mismo puzzle; no guarda el intento en disco. Las dianas usan la capa 7 de interacción y los arrojadizos la incluyen en sus barridos; Diego no colisiona con ellas. El puente usa la capa de entorno.

Los datos incluyen dos estaciones, recuperación inferior, posición nueva de la segunda llave y tres faroles. La reaparición solo avanza a índices de farol posteriores. La cámara aumenta suavemente la anticipación en las estaciones y sigue la recuperación inferior. Las texturas raster tienen límites de importación de 1024 y 256 píxeles. [Diseño, evidencia y pendientes](dinamicas/puente_diana.md).



## Ampliación del bosque · 0.5.0

`ForestLevelDefinition` añade pasos `ForestRootGateDefinition` y nombres/inicios de tramo. `ForestRootGate` mantiene internamente sus dos activaciones y retira la colisión del paso al completarlas; desde 0.6.1 no muestra marcas ni iconos. Reutiliza `RootBridgeDefinition` para los puestos y `ForestThrowTarget` para impactos, sin crear una segunda forma de recoger o lanzar. Los pasos nunca se vuelven a cerrar durante el intento.

`ForestEnemy` distingue patrulla, aviso, persecución y retorno. La visión consulta la capa de entorno; el nivel deduce los límites de suelo o plataforma de los rectángulos de datos. Un sondeo adelantado y límites de cuerpo impiden abandonar bordes. La simulación de enemigos lejanos se omite y solo se animan/detectan coleccionables cercanos. Desde 0.11.2 activar un farol conserva la salud actual sin llamar a `DiegoPlayer.recover_energy`. La cámara sigue alturas sin coordenadas exclusivas del antiguo ascensor.

`boot/main.gd` acepta un recurso de nivel configurable antes de entrar en el árbol. El juego usa el bosque completo; las suites antiguas de mecanismos inyectan un fixture estable para mantener sus pruebas físicas. Las suites nuevas prueban el recurso completo, IA y ruta geométrica continua. `tools/authoring/build_forest_level.py` recompone el `.tres` de autoría; no se ejecuta ni se exporta dentro del juego. Los JSON de diseño permanecen separados.

La CI suma 474 comprobaciones, exige las suites nuevas y verifica 81 enemigos con arte en el APK instalado, además de conservar los contratos anteriores. La ruta automatizada de geometría excluye el combate y no acredita duración del público objetivo. Consultar [el recorrido](BOSQUE_ESMERALDA.md) para los límites de validación y el presupuesto estimado.



## Ajuste 0.5.2 · Persecución desde plataformas y presentación

La petición posterior permite a todos los enemigos perseguir y bajar de estructuras. Sustituye la restricción anterior de los guardianes de plataforma durante la persecución; la patrulla tranquila sigue respetando los bordes. El HUD usa iconos con cantidades, el salto tiene un impulso de 680 px/s y la cámara acompaña la caída sin limitarse a 260 px/s. El componente `game/ui/hud/hud_counter.gd` reúne presentación y descripciones accesibles; las reglas de combate y recogida siguen en sus funcionalidades. [Detalles y pruebas](PULIDO_0.5.2.md).


## Animación de enemigos · 0.5.3

`EnemyMotionProfiles` fija pivotes, zonas elípticas, amplitudes y fases por anatomía. `EnemyVisual` comparte geometría inmutable entre instancias y mantiene materiales independientes; el shader Compatibility deforma una malla raster de 40 × 40 celdas sin cambiar los PNG ni los cuerpos físicos. `ForestEnemy` avanza el ciclo con `delta` y velocidad real, y conserva pausa, suspensión lejana y derrota. El visor permite revisar los siete diseños, pausar y reducir movimiento. Las cinco integraciones visuales nuevas no incorporan IA ni contenido a los niveles. [Contrato, evidencias y límites](ANIMACION_ENEMIGOS.md).



## Música por nivel, reaparición y señales visuales · 0.6.0

### Música del Bosque Esmeralda

`ForestLevelDefinition.music_stream` es una referencia editable `AudioStream`. El recurso real de `world_01_level_01` asigna `game/assets/audio/music/bosque_esmeralda.ogg`; un nivel sin pista permanece en silencio. Los futuros niveles deben seleccionar una composición coherente con su ambiente en sus propios datos, sin deducir música por nombre ni copiar automáticamente la del bosque.

`boot/main.gd` compone una única instancia de `LevelMusic` (`AudioStreamPlayer`) bajo la escena y entrega el recurso. No hay autoload, descargas ni síntesis durante la partida. El reproductor usa `PROCESS_MODE_PAUSABLE`: pausa, derrota y pérdida de foco suspenden el audio junto al juego; continuar o reaparecer retoma la misma voz. Reiniciar o cambiar de escena libera el reproductor anterior. El bus `Music`, en `game/assets/audio/default_bus_layout.tres`, reserva mezcla separada respecto a futuros efectos.

Desde 0.6.1 la composición original **Esmeralda en marcha** sustituye a Senderos de Esmeralda. Usa batería con bombo, caja y charles, bajo FM sincopado, acordes estéreo con séptimas y novenas, arpegios, melodía de sintetizador y transiciones. Es una dirección de plataformas electrónica y más enérgica, sin flauta ni emulación de chips de 8 bits. Son 48 compases de 4/4 a 128 BPM, 90 segundos, con dos secciones melódicas, variaciones de instrumentación y colas circulares para enlazar el bucle. Se distribuye como Ogg Vorbis estéreo a 44,1 kHz; la importación fija `loop=true`, 192 pulsos y cuatro pulsos por compás. `tools/authoring/compose_forest_music.py` conserva partitura, síntesis determinista y procedencia sin samples de terceros. Requiere NumPy, SciPy y FFmpeg solo en autoría; el juego reproduce el archivo ya preparado. Esta pieza se puede usar y modificar como parte del proyecto.

`ControlSettings` añade `audio/music_volume` a `user://controls.cfg` sin borrar teclas ni controles anteriores. El valor inicial es 0,6; el menú de pausa ofrece un deslizador de 0 a 100, con foco de teclado y nombre accesible. Cero silencia. El bus añade −6 dB de margen. Los efectos y las músicas de otros niveles siguen pendientes; no existe aún ajuste de volumen de efectos.

### Enemigos y faroles

Cada `ForestEnemy.spawn_index` identifica su entrada en `enemy_spawns`. `ForestStage` registra los índices derrotados desde el último farol, incluso después de que sus nodos desaparezcan. Antes del primer farol el registro empieza en el inicio del nivel. Activar un farol posterior consolida las derrotas cuyo origen queda antes y mantiene pendientes las posteriores; revisitar uno anterior no cambia ese estado.

Al reaparecer, el nivel reconstruye exactamente las patrullas registradas desde sus datos originales: posición, tipo, límites, sensores, salud activa, animación y persecución. Si una animación de derrota aún existe, primero retira esa instancia. Los enemigos activos posteriores al farol vuelven a su patrulla inicial. Las derrotas consolidadas permanecen eliminadas durante el intento. El contador descuenta los enemigos restaurados para impedir sumar varias veces el mismo combate. Desde 0.7.4 la regla es espacial: una derrota anterior al punto de reaparición se conserva también si se produjo al retroceder.

Llaves, hojas y cristales se conservan. Desde 0.7.4 solo se rearman los mecanismos posteriores al farol, junto con sus piñas y troncos. Reiniciar voluntariamente crea un intento completo con todos los enemigos. No se guarda el intento a mitad del nivel en disco.

### Escenario sin rótulos ni iconos · 0.6.1

Se retiran las insignias y flechas flotantes de dianas, enemigos, faroles, troncos y salida, así como las dos marcas gráficas de las raíces y las guías superpuestas de gestos. Se elimina `WorldCue`. Las instrucciones y los ajustes permanecen en pausa; las llaves y la apertura física de los pasos comunican el progreso. El HUD conserva los contadores de vida, llaves, hojas y cristales con sus cantidades y las descripciones accesibles anteriores. Esta retirada afecta a las ayudas flotantes del escenario, no a los indicadores de recursos que el usuario pidió anteriormente.

### Rotura y reconstrucción de dianas · 0.6.1

`ForestThrowTarget.receive_thrown_hit` exige un arrojadizo lanzado válido. El primer impacto desactiva el sensor y oculta el disco entero. `break_apart` reparte la misma textura en ocho sectores `Polygon2D`, con UV originales, desplazamiento, giro y desvanecimiento durante 0,65 segundos. Los fragmentos no tienen colisión y su tween hereda la pausa. No hay insignia de confirmación, destello ni sacudida; el objeto roto y la apertura real del paso son la respuesta visual.

Al reaparecer, `ForestStage` llama a `reset_to_intact` para **todas** las dianas del nivel, incluidas las situadas antes del farol. Se cancela cualquier rotura en curso, se retiran los fragmentos, vuelve el disco entero y se reactiva la capa 7 para poder romperlas de nuevo. Desde 0.6.3 los mecanismos se rearman mientras las llaves del intento se conservan. Una diana reparada puede emitir otro impacto, pero `activated_mechanisms` evita repetir activaciones y duplicar el progreso de puentes o raíces. Reiniciar crea el nivel completo nuevo.

`tools/tests/test_breakable_targets.gd` verifica objetos libres/sostenidos, impacto válido, ocho fragmentos, pausa, limpieza, reparación durante la rotura, dianas anteriores al farol, impactos repetidos tras reparar, ausencia de iconos y conservación del progreso. Las suites de puentes, IA y audio actualizan las expectativas sustituidas por esta petición. La música conserva volumen, silencio, pausa y un único reproductor por escena. El entrenamiento retira también sus insignias.


### Cristales irregulares, reinicio de puentes y pisada de Moflete · 0.6.3

`ForestThrowTarget` genera 19 celdas de Voronoi de distinto tamaño sobre la textura de la diana, con UV correctos, aristas brillantes y un destello corto. Los fragmentos salen despedidos, giran, caen acelerando y se desvanecen en 0,72 segundos. No tienen colisión, comparten material raster y respetan la pausa. La semilla aleatoria local permite repetir pruebas sin alterar el RNG del juego.

**Comportamiento histórico 0.6.3, sustituido por la recuperación por farol de 0.7.4:** `ForestStage.respawn_player()` rearmaba TODOS los puentes, incluso si se estaban desplegando, y las barreras de dos dianas; estas cancelan sus tweens y recuperan la colisión. Vacía `activated_mechanisms` y devuelve intactas todas las dianas, de forma que deben activarse de nuevo. Permanecen llaves, hojas, cristales, faroles y las reglas existentes de enemigos derrotados desde el último farol.

`EnemyVisual` introduce el modo `foot` en el perfil de Moflete: ambos pies se elevan y apoyan por turnos, se desplazan longitudinalmente con la velocidad y reducen su recorrido al frenar o caer. El movimiento no afecta al cuerpo físico ni a los sensores. La regresión prueba fases opuestas, desplazamiento y apoyo, geometría irregular, pausas y reactivación.


## Nivel compacto y liana con dianas · 0.7.0

`ForestLevelDefinition.vine_crossings` declara los orígenes del obstáculo; `ForestStage` instancia `ForestVineCrossing` y conserva su registro para restaurarlo al reaparecer. `DiegoPlayer.vine_climb_zone` habilita ascender manteniendo la acción `jump` que ya controla el deslizamiento ascendente en Android/Windows. Soltar la liana aplica un impulso hacia la primera diana; `ForestVineTarget` define un cuerpo unilateral, rebote y rotura con recuperación automática sin recompilar texturas ni imponer iconos flotantes. Un sensor de vacío penaliza con energía y devuelve al inicio del barranco cuando quedan vidas. El acortamiento usa diez tramos, tres llaves distribuidas y salida sin temporizador. `tools/authoring/build_forest_level.py` es la fuente reproducible de `level_01.tres` y la ficha de duración incluye la excepción explícita solicitada por el usuario (9,2–10,94 min *estimados*). El comprobador de dinámicas exige justificarla con solicitud y fecha; futuras aventuras conservan el mínimo de 15 min por defecto. La CI incorpora `test_lianas_dianas.gd` y verifica `vine_crossings` en el recurso exportado del APK. Las pruebas automatizadas no sustituyen jugabilidad y duración observadas en dispositivos reales.


## Cambio de mecánica: balanceo y transferencia entre lianas · 0.7.2

El sistema anterior de trepa automática de `DiegoPlayer.vine_climb_zone` se ha retirado. `ForestSwingingVine` es un nodo 2D que calcula el nudo de agarre y la velocidad tangencial del péndulo; cinco instancias bajo `ForestVineCrossing` tienen fases independientes y siguen moviéndose aunque Diego no esté sujeto. `DiegoPlayer` mantiene referencias a lianas cercanas, se agarra automáticamente cuando alcanza un nudo en el aire, sigue el movimiento mientras está colgado y responde a un nuevo `jump` desprendiéndose con impulso direccional. El bloqueo temporal impide reenganche accidental inmediato al mismo nudo y se limpia en muerte, caída, celebración y reaparición. La colisión de terreno no se modifica y la transición no requiere nuevos botones, textos flotantes ni consumo de lanzables. La prueba de ruta y la suite de interacción cubren salto/agarrar/balancear/soltar y recuperación; el comportamiento táctil debe revisarse en dispositivos físicos.


## Señalización diegética de secretos · Tótem del bosque

`ForestSecretTotem` es un `Node2D` independiente, sin `CollisionObject2D`, que dibuja un tótem original de madera, raíces, cara tallada y hojas. Su representación usa `_draw()` y anima únicamente con `_process()` dentro de un radio de 390 px respecto a `DiegoPlayer`: hojas oscilantes, tres hojas flotantes y luz suave. La pausa del árbol de escena interrumpe el ciclo. Evita textos, carteles, controles nuevos y materiales compartidos.

`ForestStage._build_secret()` lo instancia una sola vez a 180 px a la izquierda del centro de la trampilla definido en `ForestLevelDefinition.secret_grove`; `start()` inyecta la referencia del jugador para la proximidad. La señalización no modifica el acceso (agacharse), la geometría, la recompensa ni el retorno en ascensor. `test_secret_grove.gd` cubre ubicación, ausencia de colisión y animación en proximidad, y `capture_forest.gd` guarda `preview_secret_totem.png` durante la CI. El dibujo requiere revisión visual del PNG producido por Godot.




## Entrada y mapa · 0.9.0

`WorldCatalog` ofrece ocho identificadores estables, etiquetas editables y una única ruta jugable. `AdventureWorldMap` presenta la ilustración raster, botones numerados, candados y estado textual. `AdventureIntro` reutiliza SpriteFrames y escalas de Diego en ocho viñetas decorativas de 3,2 segundos, sin cuerpo físico. El botón Jugar ahora está disponible desde el primer instante. El ajuste de movimiento reducido persiste en controls.cfg y detiene el montaje y el pulso del mapa.

Volver al mapa desde pausa libera entradas, audio y escena del intento; la colección y mejores resultados conservan sus servicios. La vuelta inyecta initial_page en la nueva escena, sin autoload ni metadatos globales. No se desbloquean otros mundos al completar el bosque. Los siete ambientes pendientes del catálogo se usan como propuestas de ilustración y nombres editables, sin añadir niveles.

### Fluidez e identidad del inicio · 0.9.1

`AdventureIntro.sample_action()` encadena los SpriteFrames existentes con un reloj local por acción: carrera, salto, caída, apoyo, lanzamiento y celebración. El actor avanza continuamente, funde fotogramas y oculta su recolocación en los límites de las viñetas. El fondo se disuelve entre mundos; la vasija continúa desde la mano con una trayectoria independiente. `intro_actor.gdshader` conserva la opacidad sin modificar el material del jugador físico.

`SuperheroTitle` mantiene el título accesible con letras vectoriales inclinadas, relieve coral, contorno azul y dorado, usando la fuente integrada. Entrada, repetición y movimiento reducido coordinan sus relojes. El mapa conserva un título de texto sencillo. [Contrato visual, tiempos y validación](pruebas/entrada-0.9.1.md).



## Lanzamiento aéreo y trepa manual · 0.12.0

`DiegoPlayer` permite mover y orientar el cuerpo durante `throw` en el aire, sin cancelar el segundo salto ni el marcador único de suelta. El reloj de la acción avanza aunque haya control aéreo; daño, recogida y lanzamiento en suelo mantienen sus reglas. `PlayerTuning.vine_climb_speed` configura la subida a 160 px/s.

La acción independiente `climb_up` enlaza el arrastre ascendente de la zona de movimiento, W / ↑ reasignables y arriba en mando. `HeroTouchControls` combina subida y eje horizontal con el mismo contacto, libera al soltar/cancelar y conserva mitades intercambiables. `ControlSettings`, el bloqueo físico al reanudar y las instrucciones accesibles de pausa incorporan la acción. No se convierte el gesto de subida en salto.

El jugador conserva una distancia de trepa desde el nudo inferior. `ForestSwingingVine.grip_global_position(distance)` y `velocity_at(distance)` calculan agarre y velocidad tangencial a esa altura; las llamadas sin distancia conservan el contrato anterior. Un margen superior de 48 px y `test_move` impiden ascender a través de techos sólidos, respetando superficies unilaterales. Soltar arriba conserva altura y balanceo; saltar, daño y reaparición limpian el estado correspondiente. El recurso del nivel, sus tres puntos y los IDs de colección se conservan.

Las regresiones se integran en `test_player.gd` y `test_player_movement.gd`, ya ejecutadas por CI. Cubren tacto, cancelación, lados, pausa, lanzamiento en ascenso/descenso, doble salto, manos, altura máxima y techos. Las capturas Compatibility amplían `capture_player_movement.gd` con trepa y lanzamiento aéreo.


## Enemigos finales · ubicación y estado

- Diseños de combate: `docs/jefes/<boss_id>.md`; [Nudor, el Roble Furioso](jefes/nudor.md).
- Arte, fichas, prompts y revisión: `art/characters/<boss_id>/`. Primer concepto: `art/characters/nudor/concept_v001.svg`, contenedor del PNG raster original incrustado sin redibujado. [Ficha de Nudor](../art/characters/nudor/ficha.md).
- Código de combate: `game/features/bosses/`. Texturas finales futuras: `game/assets/textures/characters/<boss_id>/`. Mantener autoría fuera de las exportaciones mediante `art/.gdignore`.
- Jefes dañados exclusivamente mediante objetos lanzados durante la vulnerabilidad; nunca por pisotón, contacto u objeto sostenido.
- Desde 0.15.0, Nudor tiene combate integrado en `game/features/bosses/` y escena `game/boot/forest_boss.tscn`, accesible tras Bosque 1-1, 1-2 y 1-3. Dos poses raster finales en `game/assets/textures/characters/nudor/poses_v001.png`, con malla de brazos y manos, avisos, apertura y derrota. Véanse `docs/jefes/nudor.md` y `docs/pruebas/bosque-1-3-nudor.md` para pruebas y límites (revisión gráfica/dispositivos pendientes).

### Señales de ruta por bioma

Los sensores de reaparición de cada aventura instancian un farol con
arte propio. Solo el último farol activado se acentúa. Los tótems tienen
una silueta y un emblema distintos de los faroles; señalan accesos
opcionales y no parecen pedir una llave. No cambian colisiones ni el
secreto al que apuntan.

Los atlas raster de `game/assets/textures/environments/campaign/markers/`
tienen ocho celdas, en orden de campaña de izquierda a derecha y de arriba
abajo. Bosque usa hoja y talla; Coral, concha y arenisca; Ruinas, disco
solar de piedra; Hielo, copo, escarcha y acero sin vegetación; Cristal,
geoda; Pantano, raíces y gota; Cielo, pluma y veleta; Volcán, obsidiana y
brasas. `test_biome_route_markers.gd` verifica los recursos, su colocación,
activación y los tótems que instancia cada aventura real.

## Pantano de Raíces · composición y mecanismos de navegación

Las tres aventuras reales cargan `world_06/swamp_level.gd` y
`swamp_journey_stage.gd`. La composición abre el canal de amarre en el
itinerario compactado de 6-1 sin tocar los datos/IDs de autoría. El resto de
las escenas de campaña conserva sus clases anteriores; Manglón no adopta la
cámara ni el tratamiento de aventura del Pantano. `RootSwamp` gobierna el
mismo cuerpo animable por el contacto de pie, peso e inercia. El amarre añade
raíces inferiores físicas de socorro; la rama del raudal es un sólido real y
la orden de contrapeso se aplaza mientras el cuerpo atraviesa el paso.
`SwampTideCrossing` posee un embarcadero y un tronco animable del ciclo de marea;
el vado conservado mientras está ocupado no se retira bajo los pies. Los
mecanismos se actualizan por física y se rearman por la señal espacial
`biome_respawned`, no mediante nuevos datos de partida. La escena no reparenta
ni mueve manualmente a Diego para dar por completada la maniobra.

`SwampFaunaPlan` conserva el inventario de especies/plazas, recoloca las que
perdieron tierra al abrir un canal y reserva una criatura existente al vado.
`SwampEnemy` usa estados y barridos avisados; el cuerpo escondido no daña
ni bloquea al emerger. `swamp_camera_preview.gd` consulta agua, geometría,
apoyos y cubierta al encuadrar, sin zoom dinámico ni cambiar amortiguación
horizontal global. El raster de remasterización existente se reutiliza con
material de agua, raíces y profundidad de escena propio, sin convertir el
arte en colisión. [Registro y pruebas](pruebas/pantano/README.md).

## Ruinas del Sol · reflejos con oclusión, arena y contrapeso

Las tres aventuras reales mantienen `world_03/solar_pyramid_level.gd` y
`solar_pyramid_stage.gd`. `SolarPyramid` instala las cámaras sobre el
itinerario compacto existente; los recursos de autoría y manifiestos de
IDs no se reescriben. `SunRuinsStation` en 3-1 enseña el primer giro y la
apertura física. `solar_optics.gd` calcula la reflexión a partir de la
normal del espejo y comprueba la intersección óptica con receptores,
polígonos de arena y el entorno de física capa 1. La posición prevista
se representa separada del haz activo y nunca concede progreso. Las cuatro
galerías de 3-1 mantienen sus relés de una pulsación y apertura alta/baja,
pero ahora la iluminación real gobierna cada apoyo y el paso elegido.

`solar_optical_room.gd` sustituye la segunda sala de arena de 3-2 y la última
sala de contrapeso de 3-3. En 3-2 el reloj físico anuncia los derrames, el
contorno del montón corta el rayo y la piedra solo abre tras luz estable.
En 3-3 una losa física sostiene la lente en la cota determinada por el
peso real; al soltar antes de enclavar puede bajar. Dos haces independientes
han de iluminar a la vez a la altura correcta antes de fijar la galería.
Las puertas conservan su paso una vez abierto, retiran gradualmente la
colisión con la hoja y se restauran por `biome_respawned` si procede.

La presentación óptica y la arena comparten sus cotas con el mecanismo,
pero no controlan la decisión jugable. `solar_ruins_art.gd` utiliza
bronce, piedra, arena y frescos raster de la remasterización, con relojes
de escena pausables y modo reducido. La fauna de Ruinas adapta una plaza
histórica al escarabajo de la galería, con aviso antes del ataque y
lectura de cámara; Escaral conserva arena y repertorio. [Registro y pruebas](pruebas/ruinas/README.md).

### Costa de Coral V9: superficies jugables y ensenadas

`coral_surface_layout.gd` define en coordenadas de autoría los sectores profundos, perfiles de costa y pozas saltables; `CoralStage` los compacta una sola vez y materializa sus colisiones y arte concordantes. Los tramos secos protegidos (incluidos los claros de farol y secretos) conservan una recepción física. `coral_surface_dynamics.gd` aplica rompiente e impulso de agua acotados, y `coral_surface_transport.gd` adapta el soporte móvil, arte y reacción al contacto sólo en el opt-in V9. La cota del mar es fija; las nuevas pozas dejan espacio real de rescate, y los materiales pintados no añaden colisión falsa. `coral_v9_fauna_sites.gd` selecciona hábitats según obstáculos, agua real y apoyos, evitando concentración y penetración. La presentación de `coral_level.gd` anticipa la recepción junto al agua sin modificar movimiento ni horizonte y conserva el encuadre del nado. `CoralBossStage`/ `CorazanBoss` y la bomba del faro conectan interacción sumergida, flujo, regreso a seco y ventana de lanzamiento. Los controladores y escenas de otros mundos no reciben el opt-in. Véase [V9](specs/gameplay/02-coral-aventura-olas-v9.md).

## Guardianes por objetivos · diciembre de 2026

Esta revisión reemplaza las aperturas automáticas y la victoria por agotamiento de salud descritas en el historial. La arena decide el objetivo. BossRhythm rechaza lanzamientos anteriores a la apertura y cierra el paso a impactos duplicados. Un tiro válido libera el cierre intermedio. El desenlace se activa con el escenario y conserva la señal de victoria, los identificadores y el progreso. Coral V9 alterna plataformas y agua. GuardianActor presenta las poses y GuardianHUD muestra una instrucción y la fase accesible. Ver [pruebas y estado](REMASTER_JEFES_PROGRESS.md).

## Guardianes V3 · arena exterior, ayuda y refuerzos

En las escenas de jefe, `guardian_arena_v3.gd` coordina la caída **después** de la física del jugador, sin limitar su X. El labio y la repisa se materializan en cuerpos de terreno, con arte por bioma; por debajo del volumen de pérdida se resuelve un único corazón, incluyendo el mismo incidente de retroceso y magma de Calderón. Una reaparición parcial conserva los segmentos del rival, repone los arrojadizos en sus puestos y reinicia el aviso; una derrota completa conserva el grado y reintenta localmente. La cámara encuadra los dos bordes y los apoyos inferiores con escala fija por resolución. Las escenas de campaña no instalan este controlador.

`guardian_reforcements.gd` arbitra por señal de impacto válido los refuerzos de cada mundo; reserva munición, suelo, columna de salto, aterrizaje y ancla de rescate. La transición de recuperación del guardián se aplaza, no se suspende la física del escenario. `guardian_minion.gd` y `guardian_minion_stomp.gd` usan un cuerpo con apoyo terrestre y un dorso medido por fotograma del raster; el contacto descendente real desencadena un solo rebote. Cada criatura tiene seis poses, llamada y retirada específicas, y no altera vida del guardián, colección ni premios. Sólo se carga el atlas del mundo activo al convocarlo.

Corazán V3 deja de construir agua jugable en la arena; las patas recorren tierra firme y la pinza choca con norayes sólidos. La onda es de arena/conchillas, y tanto pisotón como lanzamiento son válidos en la apertura. La costa mixta V9, el impulso de nado y sus tres aventuras mantienen sus propios contratos. [Spec V3](specs/gameplay/jefes-infantiles-v3-reto-arenas.md) · [Pruebas](pruebas/jefes-infantiles-v3/RESULTADOS.md).

## Prólogo actualizado · continuidad 0.46.3

La captura narrativa de Mundo 0 reutiliza `GuardianActor` y los atlas `acting_v002` de los ocho encuentros, no las ilustraciones de piezas antiguas. Los seis guardianes terrestres se apoyan sobre el perfil de la ruta y los dos alados están en vuelo; las cuerdas acaban en puntos deformados de la malla de cada pose. La escena no instala controladores de combate y se instancia al empezar la captura. La presentación abreviada del Bosque también usa a Calderón actual. Se mantiene la cámara del recorrido y se anticipa la escolta en 4:3.

Diego llama a Tuti por su nombre en las tres intervenciones, con las voces locales de siempre (mismos IDs y duraciones). El OGV de carga se regenera desde las poses del motor y el doblaje corregido. El nombre narrativo «abuela Tuti» se conserva. Ver [spec](specs/gameplay/prologo-tuti-guardianes-v3.md) y [resultado](pruebas/prologo-v3/RESULTADOS.md).

## Prólogo y portada · continuidad 0.46.4

La [spec V4](specs/gameplay/prologo-y-portada-faroles-tuti-v4.md) aprobada sustituye la excepción de nombres de 0.46.3. El manifiesto de copia `game/features/story/tuti_copy.json` se incluye en ambos exportadores y es consumido por presentación y autoría; la voz conserva sus IDs y el marcador narrativo sigue separado del perfil. El doble título se restaura con la portada y no crea otra acción ni cambia paquetes. Las interacciones con faroles producen estados visuales y eventos únicos, con ayuda local y continuidad de la cinta de Tuti entre captura y Bosque; las 24 aventuras y ocho guardianes conservan su física y sus reglas. [Verificación](pruebas/prologo-faroles-v4/RESULTADOS.md).
