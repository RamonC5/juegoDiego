# Ruinas · Cámara y mandos en lienzos compactos

Base observada: `37de1a9b0786ac1c31ff861bfd52c5fd540f4552`. Implementación
incluida en `66b77b57432207645a7f5264096ab7ee03b9717f`, con el render agrupado
de `be3a694addb24d27a8000b43ed0c3e89ce457164` (árbol de juego congelado). Godot 4.7.2 Compatibility.

## Antes y decisión

Medimos la escena real al comienzo y al aproximarnos a las galerías:
en 1200×540 la antigua cámara fija de y329 dejaba los pies de Diego
en y541; en 640×360 los pies estaban en y420 al aparecer y en y451
dentro de la sala. El panel del HUD requería 702px de ancho y la puerta
superior podía quedar en x732 fuera de un lienzo de 640px.

Ahora el encuadre consulta los puntos **del mecanismo**, no imágenes
ni extremos de rayos que han fallado: emisor, espejo, receptor, pedal,
nichos y apoyos. Se priorizan cabeza y pies; desde el suelo se anticipan
reflectores y desde el nicho se conserva el techo que anuncia el derrame.
Los centros de los símbolos se leen al aterrizar y la placa completa
termina de entrar suavemente en un máximo comprobado de 0.033s
(límite de aceptación: 0.15s). Las dos fuentes de
la cámara del contrapeso caben junto con el jugador y la salida.

La escala se fija al abrir/redimensionar: 1.0 en 1280×720, 0.88 en
1200×540 y 0.52 en 640×360 **lógicos**. Una silueta de 104px mide
104, 91.5 y 54.1px respectivamente. No cambia al girar, agacharse,
resolver, saltar ni retroceder. Se conserva el amortiguador X y el
límite originales del juego; el fondo sigue el centro efectivo.
No se cambian físicas ni mandos. Los botones siguen siendo de al menos
48px; el modo clásico moderno separa Salto/Acción del gesto de
movimiento y se prueba normal, espejo y teclado. En el lienzo muy
bajo los contadores se compactan sin suprimir valores, y el menú
de pausa permite desplazarse hasta Intercambiar manos y volver a
Continuar. Los avisos temporales de historia/colección ocupan carriles
laterales cuando podrían tapar un foco óptico; los premios concurrentes
esperan a que termine la señal de Tuti, sin borrar el texto.

## Evidencia reproducible

`test_ruins_camera_controls.gd` abre las tres escenas reales desde el
catálogo. Se inicia el ensayo focal en la aproximación y desde ahí usa
eventos públicos de toque/arrastre o teclado. Comprueba giro erróneo y
correcto, sombra del derrame desde nicho, contrapeso soltado antes de
tiempo, doble luz enclavada, vuelta sin aplastar, y las llaves reales de
las galerías. El último relevo de 3-1 usa sus tres pedales y fuentes a
distinta altura, también durante el aviso temporal. Para medir cámara
y controles se aísla el combate; no se presenta como partida humana.

Durante la solicitud de pausa, el amortiguador horizontal compartido
puede completar su último cuadro antes de que `paused` se confirme
(observado un desplazamiento de 1.2–2.4px); Diego y el estado físico no
avanzan. Desde la confirmación, en los 14 ticks comprobados se conservan
**exactamente** la posición Camera2D, centro efectivo, zoom, centro de
fondo, Diego, mecanismos y reloj de avisos. La reanudación conserva
los controles y la salida libera las escenas.

| Suite | 30 imágenes/s | 60 imágenes/s |
| --- | ---: | ---: |
| Mandos/luz 1280×720 y 1200×540 | 263/263 | 263/263 |
| Mandos/luz 640×360 | 188/188 | 188/188 |
| Resize 1280→640→1200→1280, clic/scroll/pausa | 36/36 | 36/36 |
| Alcance (32 escenas, geometría ajena y guardado v1) | 407/407 | 407/407 |
| Contrato de dinámicas | 173/173 | 173/173 |

Las cuatro ejecuciones de la matriz de cámara acabaron con 0→0 nodos
huérfanos. Sobre la misma lógica de cámara en `66b77b5`, las suites
históricas de giro y cambio de fase dieron 134/134 y 169/169 a 60,
con 0 huérfanos en el cambio de fase. El fixture de alcance abre las
24 aventuras y 8 jefes desde el catálogo real, compara geometría
estática y scripts de las 21 otras aventuras, ocho arenas, plazas de
fauna y IDs, y recarga un guardado v1 histórico de las tres Ruinas.

Comandos (repetir con `--fixed-fps 30` y `60`):

```sh
godot --headless --audio-driver Dummy --path . --fixed-fps 60 --script tools/tests/test_ruins_camera_controls.gd
RUINS_CAMERA_TINY=1 godot --headless --audio-driver Dummy --path . --fixed-fps 60 --script tools/tests/test_ruins_camera_controls.gd
godot --headless --audio-driver Dummy --path . --fixed-fps 60 --script tools/tests/test_ruins_resize_compact.gd
godot --headless --audio-driver Dummy --path . --fixed-fps 60 --script tools/tests/test_ruins_revision_scope.gd
```

Las capturas se producen en el renderizador Compatibility real por
`--capturas=<directorio>`, no mediante Godot sin ventana. Resolución
lógica; no son mediciones de FPS en un dispositivo ni pruebas en un
teléfono físico. Se documenta por separado la navegación/fauna activa
y la validación del APK.

### Tres vistas compactas del árbol `be3a694`

![Contrapeso en ascenso, 1200×540](camara/1200x540-fuente-alta.webp)

Las placas de ambas alturas, la señal de luz, Diego y la salida se ven
junto con el aviso lateral de colección sin una banda sobre el foco superior.

![Nicho con aviso de arena, 640×360 lógico](camara/640x360-nicho-aviso.webp)

La fuente y su selector son visibles sobre las dos rutas; desde el nicho
se aprecia qué reflector queda cubierto y la amenaza del próximo derrame.

![Pausa en ventana lógica 640×360](camara/640x360-pausa.webp)

Continuar, Colección, Reiniciar, Entrenamiento y Mapa tienen su tamaño
de toque habitual; los ajustes están en el scroll vertical real.
