# Encuadre de aterrizajes · Cielo 7-1/2/3

Base de comparación: `deaf71d78e0ef5726d43fc5181e071b7a03fdb7b` (main, PR #13 fusionada). Se conserva la cámara compartida con amortiguación del giro: no se toca la integración horizontal de `main._update_look`, las colisiones, el control ni ninguna velocidad de Diego.

## Decisión de diseño

La cámara anterior colocaba los pies de Diego a 240 px por debajo del centro. A 1200×540 lógicos eso deja solo 30 px debajo del jugador. Desde y≈297 todavía faltan 303 px para llegar a la isla de y=600: el destino desaparece aunque el jugador esté a segundos de tocarlo. La misma posición inicial en una vista 640×360 dejaba el cuerpo parcialmente fuera de pantalla.

- `sky_camera_preview.gd` consulta las superficies reales creadas por la escena (incluidos puertos de recuperación y velas en su posición actual). Excluye paredes de límite y mecanismos desactivados; no propone aterrizar en una isla pintada del fondo. Una vela especial puede ofrecer `camera_landing_rect()` en coordenadas del escenario.
- La anticipación horizontal se integra en el mismo resorte de giro de la cámara original. El rumbo procede de la velocidad física mientras Diego está frenando. Nunca fija el centro en una vela ni desplaza a Diego. La anticipación tiene margen de vista de la cubierta y se limita a superficies próximas, no al otro extremo de una travesía enorme.
- El encuadre vertical sube ligeramente al ascender y acompaña el descenso hacia una superficie visible. Tiene un límite de cambio de offset de 640 px/s (420 con movimiento reducido). La posición de Diego se sigue sin retraso adicional, como antes. Reaparición y cambio de lienzo reinician el encuadre; la pausa lo congela.
- En lienzos bajos el campo es 660 px verticales nominales, con escala mínima 0,82. Es **una escala fija por lienzo**, no acercamientos al correr, saltar, girar ni volar. A 1280×720 continúa a 1:1; a 1200×540, 0,82. Reservamos espacio al HUD y calculamos la altura del arco del parapente respecto a los agarres reales del rig. Si el lienzo extremo no deja hueco a ala y destino simultáneamente, el descenso plegado conserva prioridad al cuerpo y al apoyo.
- Islas del Cielo se incorpora al mismo acabado compacto de HUD de Bosque, Cumbres y Volcán; se evita superponer el aviso inicial de colección a la señal de Tuti. No se cambian botones ni la historia.

## Comandos y alcance

Con Godot **4.7.2 stable official** y `--audio-driver Dummy` desde la raíz:

```sh
godot --headless --audio-driver Dummy --path . --fixed-fps 30 --script tools/tests/test_sky_camera_preview.gd
godot --headless --audio-driver Dummy --path . --fixed-fps 60 --script tools/tests/test_sky_camera_preview.gd
godot --headless --audio-driver Dummy --path . --fixed-fps 30 --script tools/tests/test_camera_reversal.gd
godot --headless --audio-driver Dummy --path . --fixed-fps 60 --script tools/tests/test_camera_reversal.gd
```

La prueba focal abre las tres escenas reales, coloca a Diego inicialmente a distancia del extremo para aislar la aproximación y usa `InputEventScreenTouch`/`InputEventScreenDrag` reales (clásico normal y espejo con movimiento reducido). Nunca impone desplazamiento después de iniciar el caso, conserva viento/colisión y aísla fauna para no atribuir un golpe a la cámara. Comprueba los dos sentidos, cuerpo y ala dentro del lienzo, centro de dibujo/fondo, zoom fijo, trayectoria de la cámara durante el vuelo, pausa, farol, vela móvil, cubierta inferior después de plegar y vista extrema 640×360. La suite global vuelve a abrir los ocho mundos y comprueba el giro, cambio de mano, salto, nado, hielo y frente aéreo.

### Resultado aislado sobre la base de juego

| Prueba | 30 FPS | 60 FPS |
|---|---:|---:|
| Vista de aterrizajes, base sin corrección | 58/67 | 58/67 |
| Vista de aterrizajes, propuesta cámara/HUD | 67/67 | 67/67 |
| Regresión de giro compartido | 134/134 | 134/134 |

En las seis aproximaciones, la base no muestra la superficie 120 px por debajo mientras aún faltan más de 155 px al destino. La propuesta permite verla antes, durante aproximadamente 1,65–1,92 s y a 905–993 px de distancia a 60 FPS; el mayor margen corporal no depende de cambiar el control. La cubierta inferior se ve durante 0,53 s tras perder sustentación y se aterriza realmente. La cámara efectiva, el lienzo y el centro comunicado al fondo han coincidido con error inferior a 0,75 px. La captura de comparación, si está incluida, procede del mismo Godot Compatibility y del mismo punto de aproximación física, no del visor ni de una recreación.

Estas comprobaciones son específicas de presentación; no certifican el recorrido completo, tiempo de una primera partida, legibilidad bajo todos los mensajes del HUD, Android/Windows ni rendimiento o tacto en teléfono físico. La integración con los nuevos cruces, fauna y mecánicas se valida aparte sobre la rama combinada.

### Integración con las intervenciones nuevas

Sobre la composición de niveles/física/fauna/arte de `9e1a730` y esta corrección, la misma suite más 19 comprobaciones de los apoyos creados para la spec alcanza **86/86 a 30 y 60 FPS**. El balcón alto de 7-1 permanece visible durante todo el ascenso de prueba (0,47 s a 60 FPS; el objetivo físico coincide con su colisión, incluso al dibujarse en otro nodo) y Diego aterriza realmente con el toque de movimiento y la suelta del salto. Las tres lonas de rescate de 7-2 y las cinco de 7-3 se reconocen y se ven antes de contacto (0,22 y 0,35 s respectivamente a 60 FPS en el caso focalizado), con aterrizaje real y ala plegada. No se inventan plataformas de previsualización ni destinos en el decorado. El encuadre conserva las seis aproximaciones, la vela móvil y la antigua cubierta de recuperación ya verificadas.

[Captura real de la preparación de aterrizaje en 1200×540](aterrizaje-compacto.webp). Godot GL Compatibility/llvmpipe, rama integrada, sin superponer rótulos ni componer la escena. El jugador ha leído la señal inicial antes de capturar; ambos extremos siguen siendo geometría de colisión. Instante: Diego `(1908.972, 297.383)`, objetivo de la isla izquierda `(1064, 600)`, centro de cámara `(1531.756, 306.098)`. Se ve el borde físico de la isla a 845 px horizontales y 303 px por debajo, con el arco del parapente y Diego completos debajo del HUD. El zoom fijo del lienzo es 0,82. Esto documenta el encuadre, no una partida de una persona.

[Comparación aislada con el encuadre anterior](aterrizaje-compacto-antes.webp): misma geometría, arte, HUD, controles y coordenadas del personaje, desactivando únicamente el adaptador de cámara de la escena. El centro anterior era `(1738.972, 57.383)`; la isla de colisión queda por completo fuera del lienzo. En la nueva captura el propio Diego conserva `(1908.972, 297.383)` en el mismo instante, sin que la cámara cambie su movimiento. Las dos imágenes son capturas de la ventana completa 1200×540 del juego; la panorámica de fondo no constituye una plataforma. La suite ampliada de 86 comprobaciones también se ejecutó en este Godot GL Compatibility/llvmpipe con **86/86** (escala estable y mismo lienzo real), no solo en modo headless.
