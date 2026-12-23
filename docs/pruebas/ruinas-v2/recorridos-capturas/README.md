# Ruinas del Sol · las rutas se juegan, no se colocan

Producción congelada `b716773` (mismo árbol de `game/` del candidato final). Las imágenes son el framebuffer auténtico de Godot 4.7.2 Compatibility en Linux, 1200×540. Diego comienza en el *spawn* de cada aventura, usa el HUD táctil clásico normal a 60 o en espejo a 30 imágenes/s simuladas, recoge llaves y premios por contacto, visita los faroles y termina la fase. No se asigna su posición en los apoyos, no se anula la fauna, no se prolonga inmunidad y no se simula la derrota de Escaral.

La pasada principal completó **161/161** y la alternativa **165/165** comprobaciones, incluyendo los estados de captura y la recarga de las tres victorias. Salud final de ambas recorridos: 3/3, 3/3, 2/3 (un golpe natural en 3-3). Cada panel enfrenta dos decisiones de la **versión revisada**, no un antes/después gráfico. Los rótulos, posiciones de los pies y corazones proceden del registro de prueba y están fuera de la imagen del juego; ambos cuadros mantienen su tamaño completo, HUD y encuadre. Para esta galería de evidencia se omitieron solamente los renders intermedios que no se guardan, no los ticks, cámara, daño, colisiones ni órdenes de juego. El arnés permite también renderizar todos los cuadros intermedios (`RUINAS_CAPTURE_FULL_RENDER=1`).

| Tramo | Dos decisiones verificadas |
| --- | --- |
| [01 · Pórtico del vigía](01-vigia.webp) | Corona y paso agachado por debajo de un mismo dintel. |
| [02 · Patio hundido](02-patio.webp) | Cornisa superior y suelo inferior recuperable, con los peldaños visibles. |
| [03 · Cantera a dos alturas](03-cantera.webp) | Saltos sobre las repisas o viaje real en la losa. |
| [04 · Contrafuerte y pesa](04-contrafuerte.webp) | Esperar el aviso desde borde seguro de repisa o pasar a nivel inferior; la pesa no condiciona llave. |
| [05 · Gradas del templo](05-gradas.webp) | Cima del tercer pilar y recuperación de un descenso sobre el peldaño físicamente situado entre pilares. |
| [06 · Losa ascendente](06-losa.webp) | Percha alta opcional tras doble salto y frenada de la losa por apoyo y agachado. |

Dos fotogramas adicionales: [cristal recogido por salto voluntario después de la pesa](3-2-cristal-recogido.webp) y [pie sobre el transporte diagonal mientras asciende](3-3-losa-viaje-fisico.webp).

Estos cuadros no acreditan una partida humana, la tasa de refresco efectiva de un teléfono ni su rendimiento. El límite `--fixed-fps` es de simulación para reproducir acciones, no un benchmark de Android.

```bash
# En ventana Compatibility (o pantalla gráfica aislada), no --headless.
RUINAS_CAPTURE_FULL=1 RUINAS_CAUTIOUS=1 godot --rendering-method gl_compatibility --resolution 1200x540 --path . --fixed-fps 60 --script tools/tests/capture_ruins_v2_route_variation.gd -- /tmp/ruinas-principal
RUINAS_CAPTURE_FULL=1 RUINAS_CAUTIOUS=1 RUINAS_ALTERNATE=1 RUINAS_TOUCH_MIRROR=1 godot --rendering-method gl_compatibility --resolution 1200x540 --path . --fixed-fps 30 --script tools/tests/capture_ruins_v2_route_variation.gd -- /tmp/ruinas-alternativa
```
