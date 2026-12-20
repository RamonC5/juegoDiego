# Tácticas de los ocho guardianes

Dos formas de jugar: evita las amenazas y aprovecha la abertura normal, o usa
el terreno para prolongarla. El premio de la táctica es tiempo y posición, no
daño. Siguen siendo necesarios los lanzamientos al punto débil y no sube la
resistencia de ningún jefe. No se piden botones nuevos, colecciones ni aliados.
Se conservan los objetos básicos renovables, ambos controles clásicos, pausas
y reintento local.

| Guardián | Táctica con escenario | Alternativa |
| --- | --- | --- |
| Nudor | Llamar la raíz sobre el empalme visible y apartarse antes de que salga: se engancha y tarda más en soltarse. | Saltar el barrido; escapar de la grieta donde ha fijado la raíz. |
| Corazán | Después de esquivar la pinza, nadar hacia la derecha por las marcas de estela fuera de la zona de daño. El flanco amplía la abertura tras la onda. | Cambiar de profundidad y usar, cuando convenga, el remanso de la rompiente. |
| Escaral | Llegar a un pedal temprano y girar el reflector. En la cadena de doble haz hay margen para usar ambos y encadenar la abertura más larga. | Esquivar el haz y saltar la onda sin desviar el reflector. |
| Ventisquín | Estar en la curva de la pista al empezar el aviso fija allí el final de la carga. Apartarse sin recibir el golpe deja al guardián sin apoyo y alarga su abertura. | Saltar desde nieve o refugiarse en una repisa. |
| Amatista | Presionar la geoda baja al principio del aviso de resonancia. La geoda recoge el eco residual; los pulsos anunciados siguen llegando. | Leer el orden de los pulsos para moverse por los huecos. |
| Manglón | Cargar un extremo del tronco. Mantener el equilibrio inclinado al paso de la cresta añade margen al lanzamiento. | Esquivar las crestas y lanzar desde los apoyos habituales. |
| Alisol | Saltar desde la mitad baja de una corriente y ganar altura para alcanzar su flanco. | Refugiarse tras las rocas mientras pasa la ráfaga. |
| Calderón | Pasar agachado bajo la franja alta, o cerrar uno de los respiraderos usando su válvula. No se suman los dos márgenes. | Buscar los huecos y las cotas anunciadas sin tocar un regulador. |

Las zonas no reemplazan las marcas de impacto ni redefinen su altura a mitad
del ataque. El indicador de Corazán se activa a medida que deja agua libre a
su espalda. Las señales nuevas siguen visibles con sonido apagado y movimiento
reducido. Las ventajas se borran entre cadenas y en el reintento.

Pruebas: `test_guardian_tactics.gd` activa las tácticas con físicas en las arenas
reales y comprueba que no restan salud automáticamente. Complementar con
`test_nudor.gd`, `test_corazan.gd`, `test_early_guardian_roles.gd`,
`test_late_guardian_arenas.gd`, `test_campaign_guardians.gd` y
`test_boss_arsenal.gd` para tiros y victorias. La comodidad y la dificultad no
se deducen de estas pruebas; se necesita una partida en teléfono.
