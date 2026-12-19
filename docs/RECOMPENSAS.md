# Colección, vestuario y Luci · Super Diego 0.11.1

Las hojas ahora desbloquean prendas permanentes sin gastarse. Los cristales forman parte de la colección del bosque y tres fragmentos opcionales despiertan a Luci, una luciérnaga acompañante. La salida sigue requiriendo únicamente las tres llaves del intento.

| Hito | Recompensa | Apariencia |
| --- | --- | --- |
| Inicio | Aventurero | Vestuario original de Diego |
| 12 hojas | Pañuelo de otoño | Pañuelo coral intenso |
| 45 hojas | Chaleco de hojas | Chaleco esmeralda con trama textil y pañuelo lima |
| 60 hojas | Explorador del bosque | Chaleco azul glaciar, pañuelo turquesa y pantalón azul noche |
| 80 hojas | Guardián dorado | Equipo dorado y pañuelo marfil |
| 100 hojas | Traje Ladybug · épico | Tejidos rojos con lunares negros, visibles al caminar, saltar y agarrarse a lianas |
| 150 hojas | Ladybug estelar · legendario | Rojo escarlata y negro con bordados dorados |
| Tres fragmentos de luz | Luci | Ayudante opcional permanente |

Las hojas se acumulan entre partidas y no se gastan. Ningún traje exige recogerlo todo, encontrar cristales ni entrar en secretos. Luci conserva su desbloqueo opcional con tres fragmentos. El bosque ofrece más de 300 hojas; las 150 de la última prenda permiten omitir más de la mitad. Estos hitos reducen la exigencia para un niño de 10 años; los tiempos hasta cada recompensa requieren observación jugando. La duración y el recorrido principal del bosque permanecen en su presupuesto anterior de 9,2–10,94 minutos estimados. Los objetos arrojadizos siguen resolviendo dianas y combates; la ropa no consume sus herramientas ni altera velocidad, colisión, saltos o agarres.

## Arsenal de jefes por hojas de etapa

El arsenal se obtiene con hojas **de cada aventura**, no con el contador
general: 12 hojas en la primera, 24 en la segunda y 36 en la tercera de cada
mundo. Las hojas únicas ya recogidas cuentan, aunque sean de una partida
anterior. No se gastan: los trajes, la colección y Luci no cambian. Las hojas
sobrantes de una etapa no sustituyen las que faltan en otra.

| Mundo | Etapa 1 · 12 | Etapa 2 · 24 | Etapa 3 · 36 |
| --- | --- | --- | --- |
| Bosque Esmeralda | Piña del bosque | Barril de raíces | Vaina resorte |
| Costa de Coral | Vasija de barro | Bloque de hielo | Canto de río |
| Ruinas del Sol | Vasija de barro | Barril de raíces | Vaina resorte |
| Cumbres de Hielo | Piña del bosque | Bloque de hielo | Canto de río |
| Cuevas de Cristal | Vasija de barro | Bloque de hielo | Vaina resorte |
| Pantano de Raíces | Piña del bosque | Barril de raíces | Canto de río |
| Islas del Cielo | Vasija de barro | Barril de raíces | Vaina resorte |
| Volcán de Obsidiana | Vasija de barro | Bloque de hielo | Vaina resorte |

La pantalla de fin de etapa indica el objeto con su imagen y las hojas que
faltan. Los objetos desbloqueados aparecen en puestos de la arena del jefe de
ese mundo y se recogen y lanzan con el gesto habitual. Se reutilizan las
trayectorias existentes: un barril rueda, el hielo se desliza y una vaina
permite un arco alto, por ejemplo. No hacen falta hojas para entrar ni para
vencer: todas las arenas conservan las piñas básicas renovables y añaden un
tercer puesto básico cercano para encadenar dos tiros. Las recompensas de
piña añaden otra fuente del proyectil rápido, no un multiplicador de daño.

Un fallo de tiro o un objeto roto no agota el arsenal. Los proyectiles
regresan a sus puestos; todos los puestos se restauran al reintentar sin
volver a las aventuras. No hay un inventario consumible ni un nuevo campo en
el esquema 1 del guardado: `BossArsenal` consulta las hojas por ID de aventura
e inyecta sus definiciones de `ThrowableCatalog`. Se mantienen los requisitos
existentes de progreso, llaves y faroles.

Pruebas: `tools/tests/test_boss_arsenal.gd` comprueba las metas con hojas de
escenas reales, el resultado de fin de etapa, el guardado recargado, la
munición base sin hojas y la recogida, lanzamiento y reposición en las ocho
arenas. No sustituye una partida física en Android o Windows.

## Cómo se usa

El icono de camiseta del HUD muestra cuántas equipaciones tienes (por ejemplo, 2/7); su detalle indica la prenda equipada y la próxima meta. Se puede abrir también **Pausa → Colección**. El vestuario pausa la partida, presenta a Diego con la prenda seleccionada, permite probar visualmente incluso las pendientes y ofrece **Equipar** al desbloquearlas. Los botones distinguen bloqueado, disponible y equipado mediante texto y estado, además de color. Volver permanece en la cabecera y regresa a pausa. Seguir jugando cierra directamente el vestuario y limpia los gestos; en derrota permite volver al farol y al completar el nivel queda desactivado. Escape/Start y Atrás de Android vuelven primero a pausa. El catálogo se desplaza de forma independiente, sin empujar la salida fuera de pantalla.

La primera prenda y los siguientes desbloqueos muestran una confirmación breve con acceso al vestuario; abrirlo siempre es voluntario. Las recompensas no se equipan automáticamente ni se gastan las hojas. El menú permite dejar descansar al ayudante, con preferencia guardada.

## Fragmentos y ayudante

| ID estable | Lugar | Posición |
| --- | --- | --- |
| `clear` | Repisa del primer claro | (1175, 390) |
| `grove` | Interior de la gruta bajo las hojas | (11025, 1026) |
| `vines` | Barranco de las lianas | (26680, 470) |

Luci duerme en una planta del primer claro, en (480, 565). Al reunir los tres fragmentos aparece junto a Diego. Acompaña su marcha, celebra llaves y dobles saltos, y se coloca fuera de su cuerpo y del área de aterrizaje. Sus alas usan cuatro poses de un raster original; no se simulan moviendo solo la imagen completa.

Al acercarse a la trampilla secreta, se aproxima suavemente hacia ella y muestra un resplandor lento. Reconoce la visita al subsuelo durante el intento y deja de señalar esa entrada. Recoge únicamente hojas a un máximo de 68 px del centro del cuerpo, una por comprobación cada 0,25 s, con un rayo contra el entorno para impedir recogidas a través de paredes. No recoge fragmentos, cristales ni llaves a distancia. El ciclo se detiene en pausa y derrota; al reaparecer vuelve junto al jugador.

## Guardado y recuperación

`CollectionProgress` guarda inmediatamente cada recogida aceptada en `user://collection.json`, esquema 1, usando un temporal, comprobación de escritura y renombrado. Conserva una copia `.bak` del último archivo válido. La carga valida la estructura, usa la copia ante corrupción y acepta una instalación sin archivo. Un fallo de escritura revierte la operación, mantiene el objeto disponible y presenta un aviso; no concede una recompensa sin guardar.

Cada hoja y cristal tiene un ID de nivel, tipo y coordenadas de autoría. Los fragmentos tienen ID propio independiente de su posición. El manifiesto del nivel valida el ID y tipo antes de aceptar la recogida. No se crean hojas ni fragmentos adicionales al morir, reiniciar o cerrar. Al rejugar se muestran solo los coleccionables todavía pendientes y los contadores reflejan la colección permanente.

El perfil es independiente de `progress.json` (mejores resultados), `controls.cfg` y del estado espacial del farol. Morir conserva la colección mientras el tramo posterior del nivel se rearma. Cerrar o reiniciar conserva ropa, colección y ayudante; las llaves y mecanismos vuelven a su estado inicial del intento. No se ha añadido guardado de posición o de un intento a mitad del nivel. Los resultados antiguos se conservan y no se convierten en hojas, porque no identifican cuáles se recogieron.

## Implementación y evidencia

- Núcleo: `CollectionRewards` y `CollectionProgress`, compuestos por `boot/main.gd` e inyectados explícitamente en `ForestStage`, sin autoload.
- Datos: posiciones e IDs opcionales en `ForestLevelDefinition` y el generador reproducible del bosque.
- Dibujo: `PlayerWardrobe` aplica material propio por instancia sobre todas las animaciones de Diego. Las paletas del catálogo se comparten con miniaturas y vista previa, y las máscaras abarcan luces y sombras. No sustituye poses ni sensores.
- UI: `CollectionMenu`, scroll con seguimiento de foco, estados escritos, acciones de al menos 48 px, tema con foco y adaptación a zona segura.
- Regresión: `tools/tests/test_collection_rewards.gd`; capturas Compatibility: `tools/tests/capture_collection.gd`.
- [Ficha de la dinámica](dinamicas/coleccion_bosque.json) · [Personaje y recursos](../art/characters/luci/ficha.md).

Las pruebas automatizadas se registran en [la evidencia de 0.8.0](pruebas/coleccion-0.8.0.md). Android y tablet Windows físicos, tacto, descubrimiento, diversión, accesibilidad con lector y rendimiento del perfil real quedan pendientes.


## Presentación moderna y navegación · 0.10.0

Tarjetas azul noche con miniaturas reales, progreso, estados escritos y acento por recompensa. La vista de Diego indica claramente si está equipado, disponible o en prueba bloqueada. El equipo original y los IDs del guardado se conservan; las recompensas desbloqueadas se equipan voluntariamente.

La cabecera fija corrige el desbordamiento anterior: el mínimo del listado no aumenta la altura del panel. Las máscaras de ropa se amplían a tonos medios y sombras y la paleta se declara en cada recompensa, sin depender del orden del catálogo. Es una revisión de materiales sobre los sprites existentes, no una sustitución de sus siluetas.

`test_reward_presentation.gd` comprueba clics/toques reales, salida, bloqueo y equipamiento en 1280×720, 960×540 y 1024×768, además de Atrás Android, guardado y fin del nivel. `capture_collection.gd` produce capturas del original y cada prenda más los tres tamaños de vestuario; también compara una pose idéntica sobre transparencia y exige al menos 2500 píxeles de cambio visible por recompensa, evitando que el fondo o Luci falseen el resultado. El skill [crear-recompensas-super-diego](../.agents/skills/crear-recompensas-super-diego/SKILL.md) define diseño, integración, compatibilidad y verificación para futuras prendas.


## Trajes de máxima rareza · 0.11.1

Se incorporan dos equipaciones opcionales con estética de superheroína de lunares, sin sustituir el aspecto facial de Diego ni incorporar personajes nuevos: `ladybug_hero` (épica) y `ladybug_legend` (legendaria). Sus ID son estables y se guardan en el campo `equipped` ya existente de `collection.json` (esquema 1). No se introducen compras, nuevas monedas ni mejoras de velocidad, daño o salto.

- **Ladybug**: 100 hojas acumuladas. No requiere los fragmentos de Luci.
- **Ladybug estelar**: 150 hojas acumuladas. No requiere colección completa, cristales ni secretos.
- **Guardián dorado**: 80 hojas; desaparece su requisito anterior de colección completa. Conserva su ID y las equipaciones guardadas.

El vestuario muestra la rareza por escrito, las hojas actuales y la meta, junto con una barra de progreso. Volver y Seguir jugando permanecen fijos. Al desbloquear toda la ropa se muestra «¡Todos los trajes desbloqueados!» aunque queden coleccionables. Las metas aparecen en orden de dificultad: 12, 45, 60, 80, 100 y 150.

Los trajes Ladybug conservan la cara, las gafas, las proporciones y el acabado raster 2D HD de Diego. El material aplica rojo y lunares negros a su ropa, manteniendo luz, volumen y textura; la variante estelar suma bordado dorado. Son equipaciones del protagonista, con los mismos atlas y animaciones, sin personaje adicional. La previsualización y el jugador usan materiales independientes.

El esquema de guardado sigue en 1. Los perfiles antiguos que ya obtuvieron el premio por colección completa conservan ese desbloqueo. Morir, cerrar y rejugar siguen conservando hojas y equipo; no se conceden hojas duplicadas.

Las regresiones comprueban los límites de 60, 80, 100 y 150 hojas, desbloqueo sin fragmentos/cristales, persistencia, compatibilidad anterior y equipamiento con clic/toque real. Las capturas Compatibility incluyen ambos trajes. Tacto y rendimiento en Android y Windows físicos siguen pendientes.

## 0.34 · Una colección por mundo

Las hojas son la colección de Bosque. Los demás mundos ofrecen conchas
(Costa), soles de arenisca (Ruinas), copos (Cumbres), esquirlas de geoda
(Cuevas), semillas de manglar (Pantano), plumas (Islas) y brasas (Volcán).
El nombre del HUD, del resultado y del vestuario coincide con la silueta
que se recoge. No son monedas: se acumulan para equipo y munición sin
gastarse y no sustituyen a las tres llaves.

El perfil sigue contando las recogidas antiguas del mismo tipo. Si una pieza
ya no aparece en la ruta revisada, conserva su mérito en las recompensas
permanentes, pero no infla el contador de la fase actual. Las piezas que
se recolocan conservan su ID histórico. La arena sigue derivando sus
premios de 12, 24 o 36 recogidas distintas de su aventura correspondiente.
Los premios, equipaciones, ayuda y progreso guardados no se migran ni borran.
