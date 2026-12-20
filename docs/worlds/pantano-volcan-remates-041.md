# Pantano y Volcán: cambios de recorrido por aventura

Estos cambios no añaden secretos, coleccionables ni bloqueos de campaña. Se conservan las tres
llaves, los dos faroles, los IDs de colección y el orden del guardián y el rescate.
Las rutas físicas alternativas vuelven a la misma orilla.

| Aventura | Decisión jugable | Recuperación |
| --- | --- | --- |
| 6-1 · El primer manglar | Tomar el remanso y saltar a una raíz ancha para mirar la siguiente orilla. | Agacharse en la raíz atrae el tronco hasta debajo de los pies; también se puede seguir en él sin parar. |
| 6-2 · El muelle sumergido | Drenar desde cualquiera de las orillas desplaza y encalla dos tramos del muelle. Los tablones inclinados conectan la orilla con el vado. | Con pleamar sigue la ruta por las raíces altas. El barro admite ida y vuelta sin repetir la fase. |
| 6-3 · El corazón del pantano | Cargar la punta para tomar el raudal y aprovechar su velocidad en un salto a la raíz del extremo del canal. | El tronco llega al amarre si no se salta y sigue siendo recuperable desde tierra. El impulso se da una vez, solo al saltar a favor y con el tronco rápido. |
| 8-1 | La última cámara refrigera una loma escalonada real, con un descansillo central ancho y dos orillas reversibles. | La válvula puede abrir la misma formación desde ambos bancos. |
| 8-2 | El circuito alto de la última fragua tiene una bandeja de vapor a cada lado de la pasarela alta; subir exige aterrizar físicamente en la bandeja. | Sigue existiendo el circuito bajo refrigerado. |
| 8-3 | La rueda destapa un cauce de basalto profundo; la palanca activa una chimenea en la ruta alta. | Dos circuitos y válvulas de retorno. La aventura termina antes de Calderón, sin adelantar la escena de Tuti. |

Dos faroles, guardado, música, controles base y posiciones de llaves no cambian.
Cada añadido de recuperación se dibuja y colisiona donde se ve. No se crean
partículas ni tareas globales. Pruebas mediante Godot 4.7.2 con las escenas
reales y controles clásicos: `test_act_finales_swamp_volcano.gd`,
`test_swamp_navigation.gd`, `test_world_06_routes.gd`,
`test_world_08.gd` y `test_campaign_dynamics_contract.gd`.
No es una evaluación de dificultad o aspecto en un teléfono físico.
