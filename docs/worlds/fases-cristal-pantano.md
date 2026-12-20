# Cuevas de Cristal y Pantano de Raíces · decisiones por fase

Revisión de la campaña 0.39. Conserva los recorridos compactados, las tres
llaves y sus IDs, los dos faroles sin curación y los secretos ya aprobados.
No se añaden mandos ni recursos gráficos externos. Las cargas, pausas, secretos
y derrotas no se cuentan como tiempo de recorrido.

| Fase | Acción que distingue la fase | Qué cambia en el camino |
| --- | --- | --- |
| 5-1 · La galería de los ecos | **Seguir.** Leer las notas y caminar detrás del pulso. | Conserva la pasarela recta y sus cinco facetas de aprendizaje. |
| 5-2 · Los ascensores violetas | **Enlazar.** Leer la altura de una cresta y saltar a otra. | Las dos pasarelas existentes se convierten en cornisas físicas que se levantan a dos cotas. El recorrido sigue dentro del mismo foso; la duración del eco deja tiempo para saltar con un toque por apoyo. |
| 5-3 · El corazón de la geoda | **Elegir.** Seguir de pie por la garganta corta o agacharse para encender el arco alto, más duradero. | Las mismas cinco facetas reciben dos alturas físicas. Se muestra el ramal antes de saltar. Una vez en el foso no cambia debajo de Diego. |
| 6-1 · El primer manglar | **Gobernar.** Avanzar al extremo del tronco, centrar el peso para frenar y dar la vuelta. | Se conserva el aprendizaje del tronco, sin una orden de desagüe. |
| 6-2 · El muelle sumergido | **Drenar.** Cruzar por las raíces altas o abrir el desagüe desde la orilla para avanzar por barro y salir de un salto. | Sustituye el tronco repetido de los islotes. Baja el agua y aparecen apoyos reales, no una sombra superpuesta. No requiere esperar un reloj: el desagüe baja mientras Diego se acerca. |
| 6-3 · El corazón del pantano | **Desviar.** Agarrar la liana desde un lado y embarcar después para usar otro cauce. | Cada barranco largo conserva el control por peso y adquiere un canal más profundo y veloz. Sin tirar de la liana sigue abierto el remanso. |

## Lectura y recuperación

- El brillo de los apoyos y las vetas basta sin audio; el arco y la garganta
  se distinguen por su forma. Cualquiera de las dos orillas rearma el eco.
  Si el eco expira, se mantienen los reintentos por el fondo a la misma orilla.
- Las raíces talladas del Muelle están en arena firme, no bajo el agua.
  Se acciona el desagüe usando el gesto clásico de agacharse. Ambas orillas
  pueden inundar o drenar el paso; la madera alta sigue siendo el otro camino.
- Las lianas del Corazón usan salto y arriba para un agarre deliberado;
  otro toque de salto las suelta. Los nudos quedan fuera del trayecto recto
  de desembarco. No atascan ni arrastran al personaje por sí solos.
- Reaparecer conserva las aperturas ya resueltas antes del farol y no añade
  estados al archivo de progreso. La bajamar y el desvío se rearman si el
  farol quedó antes. Las olas de cristal se vuelven a lanzar desde una
  orilla cada vez; lo que se conserva es la apertura de las losas.

## Tres lecturas distintas del mismo cristal

En **5-1**, un destello de iniciación sale de la placa al primer apoyo: se
aprende dónde empieza la onda sin introducir un temporizador adicional.
En **5-2**, las dos cornisas intermedias alternan altura en oposición; desde
la otra orilla, la secuencia se refleja. Las vetas anticipan el orden y
los bordes de las dos orillas permanecen enrasados.
En **5-3**, la primera placa activa la garganta; agacharse en la orilla enlaza
una segunda placa tallada, que abre el arco y alimenta los últimos apoyos.
El enlace se puede iniciar en ambos sentidos, no cambia al soltar durante
el vuelo y se rearma al fallar, sin afectar a llaves o guardados históricos.

## Evidencia y límites

Las verificaciones de Godot 4.7.2 usan las escenas de campaña reales:
`test_world_05_routes.gd`, `test_world_06_routes.gd`,
`test_crystal_echo_waves.gd` y `test_swamp_navigation.gd`. Aíslan la ruta
del combate; cubren los mandos clásicos, la colisión, las dos direcciones,
la pausa y la reaparición. El mando en un teléfono físico y los tiempos
humanos de primera partida no forman parte de estas verificaciones.
