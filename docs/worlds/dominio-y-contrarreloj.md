# Dominio y contrarreloj

Dominar un tramo enseña algo distinto de llegar a la meta. Cada aventura de los
ocho mundos propone una medalla opcional, visible en pausa y en el selector al
conseguirla. El primer nivel de cada mundo pide dos tramos distintos; los
siguientes, tres. No se reparten objetos nuevos, no hay monedas ni se cambian
los requisitos de salida.

| Mundo | Qué cuenta |
|---|---|
| Bosque | Rebotar en una rama en el momento de máxima carga. |
| Coral | Dar una brazada a favor de una corriente y avanzar de verdad. |
| Ruinas | Cruzar una galería por una abertura que se ha activado. |
| Cumbres | Saltar en el labio de una curva con el impulso del hielo. |
| Cristal | Recorrer apoyos durante una onda viva de un puente. |
| Pantano | Navegar en el tronco hasta la otra orilla, no llamarlo vacío. |
| Cielo | Avanzar con el parapente abierto en una térmica. |
| Volcán | Activar un circuito y cruzar el cauce que abre. |

Los nuevos mecanismos pueden llamar a `mark_segment(id)` en el nodo
`Dominio` de la etapa. Una misma posición o clave no puntúa dos veces. El
guardado de la medalla se consolida al terminar la aventura; después de caer
se conservan los tramos ya completados, no la carga parcial de la maniobra.

**Contrarreloj.** El selector ofrece una acción separada en cada fase superada.
No aparece en Mundo 0 ni en las arenas. El reloj corre en tiempo de juego;
la pausa lo congela, el farol no lo mueve y una caída anula la marca. Se puede
terminar igualmente para dominar un tramo o iniciar de nuevo un intento
cronometrado. No hay un límite de tiempo para la campaña ni clasificación en
internet. Los récords no se importan de los resultados normales ni los
sobrescriben; ambos datos nuevos se guardan en `user://replay.json`.

Verificación local:
`godot --headless --fixed-fps 60 --path . --script tools/tests/test_campaign_replay.gd`.
Cubre las 24 escenas, acceso desde el selector, un salto clásico real en rama,
dos faroles intactos en las comprobaciones de campaña, pausa, muerte y
reanudación, deduplicación, persistencia y resultado. No mide ni promete la
dificultad del público objetivo ni sustituye una partida física en Android.
