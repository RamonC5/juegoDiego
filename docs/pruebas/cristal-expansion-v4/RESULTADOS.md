# Cuevas de Cristal V4 · prueba y calibración

Estudio previo iniciado con el encargo de las 17:55 CET. Especificación, referencias primarias y sondeo físico completados antes de autorizar implementación a las 18:25 CET. Base de comparación `eab2f94`; candidato en integración de campaña. Mismo Godot 4.7.2, audio silenciado, controles clásicos y sin alterar su física.

## Duración adicional

Prueba histórica y candidata de la ruta principal, desde selector, pulsaciones/arrastres de pantalla, compacto 640×360 en espejo, 60 FPS fijos. Fauna aislada **para medir la geometría**, sin saltar mecanismos ni recolocar a Diego durante el recorrido (salvo las reapariciones del farol que la prueba histórica ya comprobaba). No representa el tiempo de una persona. El tramo nuevo medido empieza a la altura de la antigua pared terminal y termina en el banco antes de cruzar el portón real.

| Fase | Base completa | Candidata completa | Diferencia | Capítulo añadido | Longitud añadida |
| --- | ---: | ---: | ---: | ---: | ---: |
| 5-1 | 177,9 s | 307,7 s | +129,8 s | 128,7 s | 21.050 px |
| 5-2 | 221,7 s | 355,3 s | +133,6 s | 124,9 s | 19.100 px |
| 5-3 | 284,9 s | 410,2 s | +125,3 s | 122,6 s | 18.600 px |

**291/291 comprobaciones**, frente a las 150/150 de ruta histórica, incluidas las tres victorias persistidas tras recarga y acceso a la arena real de Amatista sin fingir victoria de jefe. Cada fase llega con 3 corazones, tres llaves históricas y final real; los dos slots de faroles se conservan y el segundo se activa de forma física en la ampliación; la prueba verifica que la nueva reacción se congela bajo pausa y que todas las losas pisadas ceden/restablecen su colisión. El actor cambia de dirección y salta mediante la interfaz táctil existente; se verificaron normales de contacto con las superficies de banco y transporte real de las geodas.

```sh
CRISTAL_TOUCH_COMPACT=1 CRISTAL_TOUCH_MIRROR=1 CRISTAL_TOUCH_ISOLATE=1 \
  godot --headless --audio-driver Dummy --path . --fixed-fps 60 \
  --script res://tools/tests/test_crystal_touch_routes.gd
```

La estimación del estudio (25,5/26,7/26,1 kpx) sobreestimó el recorrido útil porque no disponía aún de las acciones reales del conductor. La primera pasada detectó también una aproximación excesiva al banco, y una cornisa opcional situada sobre el punto de aterrizaje. Se acortaron repeticiones de cámaras, manteniendo 6/7/7 escenas distintas, se acercó la entrada de salto a la orilla estable y se llevó el premio opcional al banco de salida. No se aceleró a Diego ni se añadió tiempo de espera artificial.

## Fauna viva y variantes

- 5-1 compacto táctil espejo, 60 pasos físicos reales y 60 FPS fijos (candidato final): **53/53**, 130,9 s desde claro anterior a la nueva meta. Fauna, daño, máscaras y controles originales; 0 golpes, 0 curas, 0 inmunidad adicional. La colocación de partida en el claro es la única reubicación de la prueba focal; el resto son gestos reales. Una evasión legítima puede terminar sobre una repisa de premio y se baja caminando, sin recolocar a Diego.
- 5-2 compacto táctil espejo, 60 FPS fijos: **49/49**, 124,9 s con fauna aislada en prueba focal anterior a las comprobaciones adicionales de pausa/colapso. 5-3 normal, 30 FPS fijos: **50/50**, 129,8 s (misma advertencia). La ruta completa posterior valida las comprobaciones adicionales a 60 FPS; no confundir el FPS fijo del conductor con medida de rendimiento o tasa física hardware.
- En el candidato final, 5-2/5-3 vivos, controles táctiles normales a **30 pasos físicos reales** y 30 FPS fijos: **53/53** y **54/54**, 127,2 y 128,7 s; 0 y 2 golpes respectivamente, sin curas ni cambios de máscaras, máxima inmunidad 0/1,2 s (propia de Diego), y ambos alcanzan el claro final. Los 3 ensayos vivos suman **160/160**. La primera pasada había descubierto dos voladores que competían por la misma garganta en 5-2: se dejó un único volador en esas habitaciones, manteniendo las otras formas de combate y sin modificar la IA.
- Las especies habilitadas siguen siendo 3/4/5. Las plazas de la ampliación llevan índice único después de las históricas y de sus galerías V3, usando la misma clase nativa. Se actualizó `test_crystal_fauna_safety.gd` sólo para comprobar ambas procedencias, sin quitar las sondas de colisión, apoyo y vuelo. Se corrigieron cinco órbitas de Pulsarra inicialmente colocadas a nivel del suelo, elevándolas a una cota alcanzable mediante salto y usando una patrulla despejada. Suite histórica de fauna final: 201/203 comprobaciones, frente a 149/151 en cc2ffd2. Los dos fallos preexistentes de la onda de Pulsarra (evasión/impacto directo) permanecen idénticos; las 52 comprobaciones adicionales y las órbitas nuevas pasan sin relajar sus aserciones.

```sh
CRISTAL_TICKS=60 CRISTAL_PHASE=1 CRISTAL_LIVE=1 CRISTAL_TOUCH_COMPACT=1 CRISTAL_TOUCH_MIRROR=1 \
  godot --headless --audio-driver Dummy --path . --fixed-fps 60 \
  --script res://tools/tests/test_crystal_expansion_v4.gd
# Repetir con CRISTAL_TICKS=30 CRISTAL_PHASE=2/3 CRISTAL_LIVE=1 y --fixed-fps 30,
# sin las dos variables COMPACT/MIRROR.
```

## Estética / límites

Render de Godot Compatibility mediante OpenGL Mesa llvmpipe y Xvfb; no son capturas de dispositivo físico. Se usan el atlas propio de Cristal, materiales de remaster, marcas por forma, y cuerpos visibles asociados a sus colisiones. Inspección inicial detectó que el racimo debía tener un engaste visible y que la compuerta necesitaba más relieve y guías ancladas: se incorporaron tallas y juntas de la misma familia gráfica que `crystal_gate.gd`, con guía de veta al fondo. La resolución sin audio se acredita por todas las pruebas anteriores silenciadas, no por una escucha o prueba humana. No se afirma 60 FPS medidos en móvil ni que un niño haya jugado el candidato. La campaña viva completa y el teléfono real se consideran pendientes mientras no se midan expresamente.

### Prueba adversarial a tasa física real de 30 Hz

**21/21** en tres niveles y compacto espejo: situar a Diego ante la compuerta cerrada en un montaje focal (sin tocar el racimo), caminar y comprobar bloqueo por su collider; situar al inicio de una fisura, saltar a una losa por tacto, dejar que se rompa bajo el personaje, caer a un apoyo inferior físico (suelo y≈820 o repisa y≈655), subir de vuelta a su banco inicial mediante Salto, verificar que recupera el sólido sin invadir el cuerpo, mantener tres corazones y llamar a la reaparición canónica para comprobar reinicio. Las recolocaciones son sólo montajes de bancos de prueba, no parte del tiempo ni forma de cruzar el recorrido.

```sh
CRISTAL_TICKS=30 CRISTAL_ADVERSARIAL=1 CRISTAL_TOUCH_COMPACT=1 CRISTAL_TOUCH_MIRROR=1 \
  godot --headless --audio-driver Dummy --path . --fixed-fps 30 \
  --script res://tools/tests/test_crystal_expansion_v4.gd
```

### Capturas

Ver `capturas/` (8 imágenes, dos resoluciones, movimiento reducido). Las capturas son localizaciones focales para inspección gráfica; la posición y los mensajes de colección del HUD en este montaje no representan una secuencia ganada. Las versiones reducidas a gris para inspección mostraron legibles la talla triangular, el rombo y las dos grietas descendentes de la losa. En compacto el personaje y los bordes físicos permanecen visibles. En las capturas del banco, los soportes antes de activarse aparecen abajo, como indica su posición real, no como una colisión invisible. La compuerta es una hoja facetada con guías de cuarzo de fondo y pie, el racimo tiene engaste y veta de origen. Se conserva el fondo, terreno y estilo del mundo original.

### Las dos alternativas históricas siguen enteras

Repetición completa final por la opción alta: **312/312**, con el mismo conductor táctil compacto espejo, audio silenciado, fauna aislada y 60 FPS fijos. 313,0/375,3/435,5 s totales; **128,7/124,9/122,6 s** del tramo nuevo, tres corazones, tres llaves, premios históricos por contacto en las bifurcaciones, verificación de las tres victorias tras recarga y acceso a Amatista. No comparar esos totales con el baseline alto de mando virtual como si fueran exactamente el mismo conductor; la diferencia de la ruta principal sí tiene base compacta espejo idéntica. Ambas variantes prueban que la ampliación no elimina las bifurcaciones anteriores ni sus recompensas.

```sh
CRISTAL_ALTERNATE=1 CRISTAL_TOUCH_COMPACT=1 CRISTAL_TOUCH_MIRROR=1 CRISTAL_TOUCH_ISOLATE=1 \
  godot --headless --audio-driver Dummy --path . --fixed-fps 60 \
  --script res://tools/tests/test_crystal_touch_routes.gd
```
