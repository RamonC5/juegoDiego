# Enemigos en la ruta del rescate de Tuti

Integración sobre 0.35.0 (`49f3af7`). Se usan los 40 diseños existentes:
cinco exclusivos por mundo, con tres en la primera aventura y uno más en
cada una de las otras dos. Ya no se busca llenar pasillos: dos encuentros
de cada fase destacan por enseñar una lectura de combate y aplicarla
cerca de la dinámica que marca el camino.

| Mundo | Qué aprende Diego | Qué decide en la ruta |
| --- | --- | --- |
| Bosque Esmeralda | La papada y la lengua baja de Lengüín se anuncian antes de golpear. | En el suelo se cruza por encima de la lengua; en la rama se puede dejar caer el plátano o aprovechar el descanso y pisar a Bananeco desde arriba. |
| Costa de Coral | Pinzamarea abre su pinza; la balsa abierta muestra las burbujas de Brincamar antes del salto. | Avanzar por el lado libre en la balsa y usar la profundidad en el arrecife, sin subir y bajar del agua para luchar. |
| Ruinas del Sol | Arcilón marca su carga antes de atravesar el suelo; el ataque lateral fija la dirección. | Elegir el apoyo alto o seguir bajo el haz aprovechando la apertura entre espejos. |
| Cumbres de Hielo | El aviso de Patifilo deja momento para saltar antes de rozarlo. | Subirse al peralte o continuar por la pista baja sin pedirle a Diego que frene en hielo. |
| Cuevas de Cristal | Geodín anuncia la embestida; las zonas circulares obligan a cambiar la altura. | Cruzar fuera del pulso o usar la alineación de las cubiertas; la cueva sigue pasando si no se pisa al malvado. |
| Pantano de Raíces | Lodolapo se hincha antes de la lengua; Nenúflig fija su ráfaga. | Elegir el lado libre del balancín o mantenerse en el sendero inferior hasta que pase el ataque. |
| Islas del Cielo | Nubalto muestra el rumbo antes de moverse; las aves señalan la diagonal. | Ganar altura con la corriente o ceder paso a la ráfaga antes del siguiente salto. |
| Volcán de Obsidiana | Carbonujo compromete el salto; el guardián de vapor telegrafía qué parte queda libre. | Elegir refugio y momento para pasar cerca de los pistones sin acumular calor, proyectil y cuerpo activo encima. |

El plan elige cuerpos que ya están presentes en cada escena. En suelo seco
puede acercar una patrulla al punto de decisión hasta 125 píxeles
lógicos, siempre sobre buena bancada, sin cambiar un vuelo, un puesto
histórico, el orden de llegada de especies o la zona neutra de un farol.
Conserva las tres llaves, dos guardados, secretos y 74/80/86
coleccionables por fase. El paso no exige derrotar a todos.

Los avisos no dañan y no persiguen a Diego. La lengua y los otros golpes
laterales anuncian la misma línea que usan al golpear; el arco de Bananeco
se calcula con la velocidad de su plátano y se corta ante una rama. La
balsa marca la superficie real de salida con ondas y burbujas
contrastadas. Se conserva la animación articulada original de mano,
papada y aletas. Las oportunidades de práctica dan un poco más de tiempo
antes del golpe y después; los vecinos se ceden turno, también si el tiro
anterior sigue cerca del aterrizaje.

Pruebas: `test_journey_encounters.gd` examina las 24 escenas y ejecuta
una esquiva y un pisotón reales en el encuentro de Lengüín.
`test_biome_fauna.gd`, `test_enemy_encounters.gd`, `test_fauna_combat.gd`,
`test_forest_spring_route.gd` y `test_coral_ferry_fauna.gd` conservan la
geometría, los repertorios y los contratos anteriores. Los tiempos se
probaron con física de Godot 4.7.2, no en un Android físico.
