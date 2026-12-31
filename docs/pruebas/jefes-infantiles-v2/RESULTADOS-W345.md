# Guardianes de Ruinas, Cumbres y Cristal · segunda versión infantil

**Base:** `260b028a5e0498e49d005e308623c0bd73dab310`, rama `codex/jefes-infantiles-v2`. Ver [auditoría previa de las tres arenas](auditoria-345.md) y [especificación](../../specs/gameplay/jefes-infantiles-v2.md).

## Qué se juega

- **Escaral:** el escarabeo mira la duna, un espejo enfoca la arena y una joroba se mueve bajo el suelo. La salida queda fijada antes de que Diego se aparte. Las rondas superiores encadenan salidas por distintas dunas, siempre con un aviso completo entre ellas. Termina con las patas enterradas y el caparazón accesible. Las columnas, lentes y el relieve del patio son los de Ruinas: ningún pedal es obligatorio.
- **Ventisquín:** las marcas de patín y la inclinación anuncian el sentido. El patinador atraviesa de verdad la cubeta de hielo; Diego puede saltarle, subir a la repisa o esperar fuera de su línea. Antes de invertir el sentido se detiene, se gira y da otro aviso entero, nunca gira instantáneamente atacando. En la última pasada queda atascado en la nieve. Los dos bancos están en los lugares donde choca, los controles de Diego conservan la inercia del hielo y la frenada de la nieve.
- **Amatista:** la gema sale de su mano, bota sobre el relieve y la gran geoda la devuelve. Diego también puede interceptarla con los pies: rebota y obtiene una oportunidad antes. La gema de vuelta no hace daño a Diego. La guardiana baja a tierra; en las rondas altas cambia el lado desde el que lanza. No hay secuencia de losas que recordar ni señal exclusivamente sonora.

El primer aviso no encadena ataques. Una miniatura del salto de Diego termina en la coronilla pisable durante la primera vulnerabilidad; desaparece tras aprenderlo y se mantiene estática en movimiento reducido. Se puede pisar la coronilla o usar el objeto arrojable de campaña. Cada apertura permite **un solo** impacto real. No hacer nada abre ocasiones, pero nunca resta vida. Fallar una ventana no agrega una pasada; en intentos difíciles hay menos encadenamientos, el rival va más despacio y los avisos duran más. Permanecen la geometría, los identificadores, las recompensas y las partidas del juego principal.

## Resultado medido

| Guardián | Aventura 1, 30 / 60 Hz | Aventura 2, 30 / 60 Hz | Aventura 3, 30 / 60 Hz |
|---|---:|---:|---:|
| Escaral | 31,77 / 30,35 s | 47,67 / 45,55 s | 61,77 / 58,73 s |
| Ventisquín | 34,57 / 34,63 s | 47,77 / 47,88 s | 59,87 / 59,82 s |
| Amatista | 34,50 / 34,55 s | 49,60 / 49,55 s | 63,53 / 63,28 s |

- **144/144 comprobaciones a 30 Hz y 144/144 a 60 Hz.** Nueve victorias táctiles por frecuencia, todas con tres corazones. Incluyen 36 pisotones por frecuencia; se comprueba la pérdida exacta de un segmento del HUD tras cada impacto. Las pruebas adversas adicionales dejan que el ataque *real* de cada jefe agote la salud de Diego y comprueban reinicio, aviso ampliado, pausa sin caducidad y reiteración sin un golpe gratis. Se guardó la victoria y se ofreció el mundo siguiente en las 18 partidas.
- **19/19 de geometría a cada frecuencia**: intersecciones de rayos con el relieve en los tres mundos, reflexión del disco, cápsula de pie/agachada, pendientes y devolución voluntaria del eco con los pies reales de Diego antes de tocar la geoda. El eco reflejado es inocuo hasta bajar a Amatista.
- **10/10** en la prueba transversal de enseñanza de Coral/Ruinas/Hielo (tracción y frenada reales) y **28/28** en las tácticas de los ocho guardianes. Sin errores de script en estas ejecuciones.
- Se mantuvo la ruta opcional de tiro. Los nueve recorridos que medimos aquí eligieron el pisotón; no equivalen a 18 partidas de lanzamiento. El rango de duración es orientativo: el bot más eficaz llega a terminar Escaral A3 en 58,73 s.

## Cómo repetir

Desde el proyecto importado con Godot 4.7.2:

```sh
godot --headless --path . --fixed-fps 60 --script res://tools/tests/test_infantil_345.gd
godot --headless --path . --fixed-fps 30 --script res://tools/tests/test_infantil_345.gd -- --physics30 --mirror --compact
godot --headless --path . --fixed-fps 60 --script res://tools/tests/test_early_guardian_revision.gd
godot --headless --path . --fixed-fps 30 --script res://tools/tests/test_early_guardian_revision.gd -- --physics30 --mirror --compact
```

`--world=3|4|5` y `--tier=1|2|3` aíslan una combinación. Por defecto se utiliza la cruceta y Salto en pantalla; `--keys` usa eventos de teclado. No se reposiciona a Diego ni se llama directamente al método de daño. El ensayo adverso deja que el enemigo golpee, que caduque la oportunidad y que se agoten los corazones; continúa mediante la misma devolución de llamada que en el menú de derrota. La prueba de geometría conserva los rayos sobre el suelo, la reflexión de las lentes, la diferencia de cápsula al agacharse y exige un rebote voluntario de la gema. Las antiguas condiciones «un tiro, memoriza dos notas y salta desde el banco concreto» son incompatibles con la nueva especificación y se sustituyen por sus interacciones actuales, no por una ruta simulada.

## Capturas

[Fotogramas de las escenas de juego](capturas-w345/): aviso, ataque, oportunidad, golpe y victoria, 1280×720 y 640×360, **30 imágenes en total**. Se midieron las dimensiones de los 30 WebP y se verificó que cada fotograma tiene contenido. Dos ejecuciones GL con el último HUD finalizaron con **51/51 comprobaciones a cada resolución** (15 capturas y tres victorias por pasada; Mesa llvmpipe). Se inspeccionaron visualmente el relieve, la marca de salida, la orilla de nieve, la gema y el encuadre del indicador. Para regenerarlos, usar un servidor gráfico real y el renderizador GL Compatibility, no `--headless`:

```sh
godot --path . --rendering-method gl_compatibility --resolution 1280x720 --audio-driver Dummy --fixed-fps 30 --script res://tools/tests/test_infantil_345.gd -- --physics30 --capture --tier=1
godot --path . --rendering-method gl_compatibility --resolution 640x360 --audio-driver Dummy --fixed-fps 30 --script res://tools/tests/test_infantil_345.gd -- --physics30 --compact --mirror --capture --tier=1
```

**Límite:** los tiempos miden un recorrido automatizado que aprovecha la primera apertura y no equivalen a los de un niño. La comprensión espontánea, la diversión y la frecuencia de imagen en un teléfono físico requieren la prueba de Ramón y de jugadores reales. La cadencia física controlada de esta suite no es una medición de GPU móvil.
