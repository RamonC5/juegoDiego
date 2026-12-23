# Lengüín · comprobación de anatomía y arte de ataque

Implementación probada: `b21b8092cdcef9febe60a2d8f7027c0e10663775`. Referencia de arte y dibujo: main `74d5c7bd60ec57345044012be9d9acd6fbb8deb7`.

## Medición sobre los originales

No se repinta ni escala el cuerpo de Lengüín para hacer la lengua. Se conservan las ilustraciones pintadas de la remasterización 0.45:

| Pose | Raster y medida | Socket medido desde el recorte, sin espejo |
|---|---|---|
| Reposo, inicio de apertura | `idle_v002.webp` 177 × 102 | (151,5; 55,5), comisura oscura |
| Mandíbula abierta, extensión y recogida | `tell01_02.webp`, celda 1, recorte global (199, 77; 178 × 109) | (147,5; 73,5), nacimiento rosa de la lengua |

Ambos puntos se evalúan en los tres vértices reales de la cuadrícula que deforman esa zona. Se interpola igual que el GPU y se aplica la transformación global final de la malla (orientación, compresión de giro, aliento, escala, inclinación). El material de la lengua procede de la muestra opaca original (338,5–345,5; 149,5–152,5 en el atlas) y conserva su luz, contorno y sombra de raíz. Se modela una sección orgánica menor hacia la punta redondeada; no existe círculo separado ni prolongación invisible al final. El aviso es discontinuo, contrastado y abierto en el extremo. El helper recibe la misma geometría del controlador de combate y no inventa otra curva decorativa.

La ficha `art/characters/lenguin/character.json` contiene estos datos. Los WebP existentes se pasaron sin modificación de píxeles a PNG temporales **solo** para usar el validador real del repositorio (admite únicamente PNG): alfa RGBA y margen de 7px en Lengüín, y margen ≥4px en las diez celdas del atlas 01_02. No hay texturas adicionales ni sustituciones provisionales. Bananeco y Avellanín cuentan además con centros de fruta medidos en los dos recortes de su postura; `throw_socket_world()` utiliza este mismo sistema. No se cambia su dibujo base ni se añade dicho socket a otras especies.

## Pruebas reproducibles

Godot v4.7.2 oficial Linux, tanto headless como OpenGL Compatibility/llvmpipe con pantalla Xvfb a 1280×720. Las ventanas de la prueba de arte son 1280×720 y 640×360. La prueba independiente compara posición con los índices/UV de la malla real y los parámetros publicados por el shader, no con las variables privadas cacheadas por el socket.

| Cadencia de muestras | Comprobaciones | Boca | Fruta | Error máximo de boca | Error máximo de punta | Error máximo de fruta | Distancia de antiguo origen fijo a boca |
|---|---:|---:|---:|---:|---:|---:|---:|
| 30 Hz | 3909/3909 | 960 | 360 | 0,000043 px | 0,000000 px | 0,000043 px | 25,459–38,118 px |
| 60 Hz | 3909/3909 | 960 | 360 | 0,000043 px | 0,000000 px | 0,000043 px | 25,378–38,271 px |

12 muestras por pose × talla × lado × modo × ventana, más giro interpolado hacia ambos lados, inclinación, respiración y reducción. La malla de lengua mantiene la raíz, el centro, la sección calculada y la punta; no se usa un segundo origen para su representación. Fruta muestreada en la preparación y en todo el gesto de salida, con diferencia anatómica máxima de 17,77 px (Bananeco) y 14,34 px (Avellanín) entre carga y golpe completo: el origen ha de acompañar la mano mientras el objetivo de lanzamiento permanece comprometido. Control de pausa de la pose sin avance; el escenario/combate en pausa y el impacto físico corresponden a sus pruebas de integración.

Adicionalmente, `test_fauna_acting.gd` (621/621), `test_fauna_raster_finish.gd` (127/127) y `test_fauna_visual_budget.gd` (19/19) pasan en la referencia con este cambio de arte, sin tocar las otras 35 especies, los guardianes o Ramón.

Comandos desde la raíz del proyecto (Godot oficial):

```sh
 godot --headless --path . --fixed-fps 30 -s res://tools/tests/test_forest_tongue_art.gd -- 30
 godot --headless --path . --fixed-fps 60 -s res://tools/tests/test_forest_tongue_art.gd -- 60
 godot --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 30 --path . -s res://tools/tests/capture_forest_tongue_art.gd -- /tmp/lenguin-capturas
```

## Inspección gráfica

24 capturas por cadencia (48 en total, 30/60, sin errores). Se abre el nivel real 1-1 por catálogo, se seleccionan las plazas 1-1 x=1010 (39px) y x=8640 (50px), cámara habitual, y se congela la posición/gesto para comparar solo el dibujo. A la izquierda está la reconstrucción exacta del trazo/luz/bola de la referencia y su origen genérico. Al centro está el dibujo con el nuevo socket y la sección variable; a la derecha la señal sin daño. La muestra grande y pequeña se repiten a ambos lados. En 640×360 se usa movimiento reducido, y el detalle se amplía x2 por vecino más próximo **solo para inspeccionar** la imagen capturada. Los mosaicos grises convierten offline la misma captura a luminancia, para revisar separadamente la legibilidad por forma. Los archivos de escena tienen la resolución efectiva indicada.

- [1280×720 · mosaico en color](lenguin-1280-color.webp) · [gris](lenguin-1280-gris.webp)
- [640×360 · mosaico en color](lenguin-640-color.webp) · [gris](lenguin-640-gris.webp)
- [Escena completa normal](lenguin-escena-1280.webp) · [escena completa compacta](lenguin-escena-640.webp)

Revisión: el antiguo origen fijo deja la barra por encima de la boca y a veces flotando; ahora el trazo nace del interior de la mandíbula, se afina hacia una punta redondeada y mantiene esa salida girando o cambiando de talla. La raíz queda ocluida por el propio raster, en vez de cubrir el ojo o los dientes. En gris se distinguen la forma sólida afilada y el preaviso segmentado. El personaje conserva patas, cola, ojos y apoyo original.

**Límite:** estas imágenes son un banco de arte con una trayectoria de muestra, no combates simulados ni pruebas de recorte/daño. No muestran que un ataque atraviese o no una roca; ese contrato se comprueba por la IA, su barrido y la partida real. No se ha realizado una prueba humana en teléfono, ni se afirma medir FPS reales con `--fixed-fps`.
