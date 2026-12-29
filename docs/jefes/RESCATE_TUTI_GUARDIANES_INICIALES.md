> Histórico. Las reglas de apertura y victoria se han sustituido por [objetivos de fase](../REMASTER_JEFES_PROGRESS.md).

# Guardianes del rescate de Tuti · mundos 1–4

El objetivo narrativo es abrir el camino hacia Tuti. Estas arenas conservan
los IDs, nombres, tres aventuras previas y la victoria en el perfil existente.
No añaden faroles, no requieren secretos ni coleccionables, y ningún guardián
recibe daño por pisotón o contacto: se puede ganar con los arrojadizos básicos
renovables. Reintentar reconstruye solo el encuentro. Los dos tiros distintos
de una misma apertura siguen disponibles salvo al cerrar una fase.

| Guardián | Aviso, decisión y ventana |
| --- | --- |
| **Nudor, Bosque** | Levanta el brazo y se marcan flechas antes del barrido bajo; Diego salta. La grieta fija el lugar de la raíz, que asoma progresivamente durante el ataque. Diego sale del ancho marcado. Al quedar atascada se apaga su daño, el pecho se abre y queda la bellota expuesta. En la segunda fase alguna cadena arranca con una raíz adicional, sin superponer golpes. |
| **Corazán, Costa** | Sigue íntegramente bajo el agua. Cambiar de profundidad evita la pinza; la campana avisa de una onda con dirección fija. Dos rompientes físicas ofrecen remansos para la onda profunda por el lado protegido, con una marca de agua legible sin sonido. En la segunda fase, la onda ocupa una de dos alturas fijas y puede venir del lado opuesto. La línea de lanzar a la perla no atraviesa ninguna roca. |
| **Escaral, Ruinas** | Primero marca el haz. Se puede salir del ancho señalado o aterrizar sobre uno de los dos pedales al principio del aviso: el propio Diego gira el reflector, la marca cambia una sola vez y el caparazón queda más tiempo abierto. La ráfaga baja posterior se salta o se evita desde la repisa, sin exigir el pedal para ganar. |
| **Ventisquín, Cumbres** | Impulso del propio hielo en el centro del claro, con nieve de tracción a los lados y repisas. Anticipar el deslizamiento con marcas de dirección y decidir el salto antes de entrar al hielo. Si sale mal, la nieve recupera el frenado. El personaje no se agacha sin indicación. Ráfagas y deslizamientos no se solapan; rodar por el hielo no sustituye al tiro durante la apertura. |

## Evidencia local y límites

- test_nudor.gd: barrido y raíz anunciados, raíz detenida sin daño al abrir,
  pausa, evasiones físicas, reintento, dos impactos en una apertura y victoria.
- test_corazan.gd: evasión nadando a dos alturas, reintento, lanzamiento táctil,
  doble tiro en una sola abertura y victoria.
- test_early_guardian_roles.gd: rompiente protege de la onda física, salto y
  aterrizaje real desvían el haz y reintentar restituye el reflector; aceleración
  y frenado del hielo en el jugador real.
- test_campaign_guardians.gd: victoria con arrojadizos básicos, dos etapas
  de los guardianes de Ruinas y Cumbres, guardado y siguiente destino.
- Godot 4.7.2; simulación y capturas Compatibility. Sin móvil físico.
