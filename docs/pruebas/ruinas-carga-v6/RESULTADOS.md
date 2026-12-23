# Ruinas del Sol · preparación V6

Base exacta `138ee908ee65ed58661276640d34cc982eee27a9`. Godot 4.7.2 Linux, escena real, aislando las demás criaturas para medir el primer TELL→STRIKE. No se toca reloj, destino, colisiones ni el ataque de la criatura. Se respawnea Diego en cada plaza y se mide desde inicio efectivo del gesto, no desde detección. La muestra histórica a 60 no incluía la plaza gigante. La referencia de 30 es normal; candidata 30 compacta 640×360. La candidata 60 es normal 1280×720.

| Plaza | Perfil | Base 30 s | V6 30 s | Base 60 s | V6 60 s |
|---|---|---:|---:|---:|---:|
| 1:2 | Arcilón práctica | 1,167 | 0,767 | 1,150 | 0,767 |
| 1:3 | Arcilón raso | 1,133 | 0,767 | 1,133 | 0,750 |
| 1:6 | Dunizco | 1,000 | 0,667 | 0,983 | 0,650 |
| 1:9 | Tablizo | 0,933 | 0,633 | 0,933 | 0,617 |
| 2:3 | Pilastrón gigante | 1,067 | 0,767 | — | 0,767 |
| 2:11 | Pilastrón mediano | 1,267 | 0,833 | 1,267 | 0,833 |
| 2:5 | Escarabajo | 1,267 | 0,833 | 1,250 | 0,833 |
| 2:6 | Tablizo | 0,933 | 0,633 | 0,933 | 0,617 |
| 2:4 | Tablizo guardia | 1,167 | 0,767 | 1,150 | 0,767 |
| 3:11 | Solrueda mediano | 1,167 | 0,767 | 1,150 | — |

En las 19 muestras candidatas realizadas, la primera emisión conserva los tres corazones. La ejecución candidata a 60 normal fue terminada por el sistema antes de la última plaza, por concurrencia/recursos; no equivale a una ejecución completa. No es una prueba de una partida íntegra ni de teléfono físico. El retorno especial de Solrueda pasa también por el factor común antes de comenzar la segunda preparación.

Reproducción candidata: `godot --headless --path . --script tools/tests/test_ruins_shortened_windup.gd -- --ticks=30` (o 60, `COMPACT=1` para 640×360). Las aserciones heredadas que exigían el tiempo anterior ahora comparan con el contrato nuevo; se mantienen alcance, colisión, evasión y daño.

Las suites históricas `test_ruins_sustained_pursuit` y `test_ruins_tactical_routes` fueron terminadas por el sistema durante la ejecución concurrente, sin fallos observados antes de esa interrupción. En persecución, Dunizco avanzó 49,6 px hacia izquierda durante la preparación tras invertir dirección, con tres corazones; seguimiento largo 833,7 px desde origen y 2,85 s de visión continua mientras Diego recorrió 589,2 px. La táctica verificó los dos soplos (impacto real de un corazón, esquiva de tres corazones y trayectoria física), pausa y onda frontal mediana (un corazón y frente real). La ejecución completa de estas suites y la aceptación en un móvil físico permanecen pendientes.
