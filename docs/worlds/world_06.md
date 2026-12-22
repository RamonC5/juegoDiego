# Pantano de Raíces

## Revisión actual de la navegación (0.45)

La campaña actual permite elegir las 24 aventuras y los ocho guardianes desde una partida nueva. Los secretos de Pantano continúan aprobados (sin alterar su ubicación ni actividad) y las nueve llaves conservan sus posiciones. Cada aventura tiene dos faroles jugables no curativos y tres claros físicos de autoría. La revisión de 6-1/2/3 añade un amarre de raíz antes de la llave, una marea autónoma con elección raíz/balsa, y un contrapeso del raudal con rama sólida baja y remanso alto. [Pruebas, detalles y alcance de esta revisión](../pruebas/pantano/README.md).

## Antecedentes de campaña (descripción histórica)

Tres rutas principales construidas con la física y los controles existentes. La entrada normal a 6-1 depende de vencer al jefe del mundo 5. Cada victoria abre la aventura siguiente. Los tres secretos y el jefe Manglón fueron aprobados por Ramón el 12 de diciembre de 2026 y tienen datos propios. Los secretos no son requisito de las llaves.

| Aventura | Recorrido principal | Secreto opcional aprobado |
| --- | --- | --- |
| [6-1 · El primer manglar](../niveles/world_06_level_01.json) | Ensayo de agarre, trepa manual y suelta sobre tierra firme. Después, colgarse para cruzar un barranco corto, viajar en tronco, lanzar a una diana y recuperar el puente. Cristales iniciales junto a rutas de bajada. | Al lado del primer farol, un tótem de madera arrastrada tallada marca un arco bajo la primera raíz de mangle. Diego pasa agachado y recoge hojas junto al agua. Retorno por tres peldaños anchos de raíz. |
| [6-2 · El muelle sumergido](../niveles/world_06_level_02.json) | Pilotes, dos barrancos de lianas, canal con tronco y portones de raíz sobre terreno recuperable. Cristales intermedios encima de las plataformas principales. | En el muelle viejo al pasar el segundo farol, un tótem de raíces en la orilla izquierda marca una liana suave. Diego trepa hasta un cristal intermedio en la repisa seca y baja al tronco flotante para volver. |
| [6-3 · El corazón del pantano](../niveles/world_06_level_03.json) | Puentes que se abren al lanzar, plataformas de raíles sobre agua, tres cruces de lianas y una última orilla visible. Cristales máximos en repisas opcionales de dos alturas. | Junto al tercer farol, detrás de dos raíces grandes, un tótem de raíz bifurcada señala el descenso. Diego utiliza dos lianas para alcanzar un cristal máximo en una repisa alta y sale por una rampa ancha. |

Cada aventura reparte tres llaves de raíces en terrazas con dos accesos posibles y tres faroles en suelo seguro sin curación. Los canales se atraviesan en el tronco en ambos sentidos; los puentes quedan abiertos después de alcanzar la diana y tienen raíces laterales de recuperación. Las lianas oscilan con fases distintas y permiten volver hacia la orilla anterior sin un portón a contramano. Los cristales no bloquean la ruta. Los antiguos guardados y acciones se conservan.

Cada ruta contiene doce tramos de diseño. El presupuesto, no medido en primeras partidas, está dentro de 18 a 22 minutos según la ficha. No cuenta el tiempo empleado en secretos, pausa, entradas ni repeticiones. Reutiliza el acabado 2D y la implementación de mecanismos existentes; la pista del Pantano la carga la escena compartida de campaña. Los arcos, repisas y lianas opcionales se construyen mediante las piezas compartidas. [Manglón](../jefes/manglon.md) tiene un atlas raster propio.

Los datos de secretos fijan las entradas en x=7780, x=20540 y x=30950, respectivamente. Son ramales bajo el terreno existente: no trasladan llaves ni faroles. El expediente de cada nivel recoge la ubicación, actividad y aprobación.

## Verificación

`tools/tests/test_world_06_routes.gd` abrió las tres escenas reales de campaña con Godot 4.7.2. **47 comprobaciones, 0 fallos.** Con controles de juego reales se comprobó la trepa manual sobre tierra firme, un cruce de cinco lianas, un tronco flotante, un puente abierto por lanzamiento, las nueve llaves y faroles, las tres victorias y su guardado. Para aislar los retos se reposicionó al héroe entre algunos segmentos y se desactivó la colisión enemiga. No se afirma una partida continua sin ayuda, una duración observada ni una prueba física en Android o Windows.

Generación reproducible: `python3 tools/authoring/build_world_06.py`. Validación documental: `python3 .agents/skills/crear-dinamicas-salto-heroes/scripts/validar_dinamicas.py --actual docs/niveles/world_06_level_0{1,2,3}.json`.
