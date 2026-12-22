# Ramón: sombra en la superficie física

Solicitud del 22 de diciembre de 2026: la montura llevaba una sombra pegada a los pies aún en el aire. Base `8e832a1782dd2e084fdadcb08576d477c516eeb0` (PR #13). El PNG original de Ramón no trae suelo ni sombra exterior. El defecto venía de dos discos elípticos que `ForestRideMount._draw()` dibujaba a `y=-2` con la transformación del cuerpo.

La única sombra se conserva como efecto 2D separado del rig. Tras actualizar el cuerpo y el apoyo, proyecta los pies sobre la capa física de entorno; no consulta decorado/peligros/enemigos/áreas ni cambia la posición, velocidad, colisión, alimentación o entrada del personaje. Elige la superficie superior disponible bajo los pies, recorta en la orilla, atenúa y reduce la huella entre 18 y 260 px de altura y deja de dibujar si no hay apoyo. En la marcha llana usa tres rayos y conserva los polígonos mientras no cambie la forma; solo hace consultas extra junto a cortes o distintos apoyos. Conserva pausa, montura, remanso de reaparición y los dos modos clásicos de los controles. No modifica ninguna escena fuera de Bosque 1-2.

## Resultado reproducible

Godot 4.7.2 Compatibility Linux, misma escena real y mismos datos. La prueba abre el selector con toque, camina mediante arrastre clásico, monta y salta mediante botones táctiles. Usa posiciones dirigidas cerca de plataforma, tronco viajero y barranco; aísla enemigos y, solo en el caso geométrico del barranco, el sensor automático de agarre de lianas para no desmontar antes de medir. No altera terreno, colisión, gravedad ni animación. El gesto clásico espejado abajo+Acción desmonta de verdad y la reaparición restaura el apoyo. El resto de pruebas de la montura cubre las lianas reales.

```sh
godot --headless --path . --fixed-fps 30 --script tools/tests/test_forest_mount_shadow.gd
godot --headless --path . --fixed-fps 60 --script tools/tests/test_forest_mount_shadow.gd
```

| Comprobación | Base PR #13 | Corrección |
| --- | ---: | ---: |
| Suite 30/60 FPS (física 60 ticks/s) | 16/23 y 16/23 | 23/23 y 23/23 |
| Pico del salto normal | 130,34 px | 130,34 px |
| Muestras en vuelo | 54 | 54 |
| Error máximo respecto a la superficie y=600 | 132,34 px | 2,07 px (incluye 2 px de offset visual) |
| Intensidad mínima en altura | 1,000 | 0,553 |
| Apoyo durante caída con aleteo | 20 ticks | 20 ticks |
| Tronco viajero | 35 comprobaciones / 89,3 px físicos | 35/35 / 89,3 px físicos |
| Huella en vacío, fuera de arista | Incorrecta | Oculta |

Prueba renderizada a 1280×720 con el mismo guion y `SUPER_DIEGO_MOUNT_SHADOW_CAPTURE` apuntando a una carpeta. GPU software llvmpipe Compatibility; 23/23 frente a 16/23 de la base. Se capturaron 7 fotogramas de cada versión (suelo, ascenso, ápice, recepción, repisa, orilla, vacío). Por cada par, la diferencia RGB >8 se limita exclusivamente a la zona de la sombra previa/proyectada; no cambia el fondo, posición o pose de Diego y Ramón. El mayor rectángulo de diferencias de los 7 pares (ascenso) fue x241–323 y y588–701, con 1.939 píxeles sobre el umbral. La imagen siguiente reúne recortes 1:1 de cuatro pares, sin retoque de los píxeles del juego.

![Comparación real de sombra durante ascenso, repisa, orilla y vacío](comparativa.webp)

Pendiente probar APK en un teléfono físico y Windows nativo. Estas pruebas visuales no certifican el rendimiento de todos los dispositivos.
