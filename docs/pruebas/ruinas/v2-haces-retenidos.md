# Ruinas del Sol · geometría óptica retenida y consulta en reposo

## Defecto reproducido

En la segunda revisión, las firmas de dibujo de `SunRuinsStation`, `SolarPyramidRoom` y `SolarOpticalRoom` tenían los ángulos, flags de previsión y resultado del receptor, pero no los extremos medidos de `beam_paths`. En movimiento reducido el reloj ornamental está congelado de propósito; una piedra que cambia de posición manteniendo el receptor apagado no provocaba otra señal `draw`. Los segmentos de información física se actualizaban pero los comandos del dibujo seguían con la traza anterior.

Sonda sobre `c3d0104495d558ed070ba727cb201c64b91e604a` (sólo instrumentado el contador de evaluaciones para medir), escenas de catálogo, un cuerpo animable con rectángulo real de capa 1 en dos posiciones entre fuente y espejo, receptor en el mismo estado apagado. El rayo se comprueba por consulta directa e independiente. La señal `draw` registra el segmento que se entrega al dibujado en modo reducido.

| Sitio | Extremos locales del corte inicial → desplazado | Señales draw al desplazar la piedra, antes → después |
|---|---|---:|
| Entrada 3-1 | (−250,35;420,75) → (−214,63;495,48) | 0 → 1 |
| Galería 3-1 | (66,84;304,25) → (87,52;428,80) | 0 → 1 |
| Entrada 3-2 | (−689,12;463,50) → (−660,92;511,44) | 0 → 1 |
| Arena óptica 3-2 | (280;129,25) → (280;178,60) | 0 → 1 |
| Entrada 3-3 | (−549,12;463,50) → (−520,92;511,44) | 0 → 1 |
| Peso óptico 3-3 | (75,25;355) → (117,09;452,76) | 0 → 1 |

En cada caso, la consulta física confirma ambos cortes y el estado del receptor no cambia. Ahora la firma de presentación incorpora origen y extremo a cuartos de píxel (para no invalidar por ruido inferior a un píxel), clase del corte, acierto y flag de previsión. No modifica la dirección, tolerancia, posición calculada ni las condiciones de apertura. Una nueva traza verifica la piedra en los mismos cuerpos que Diego. El movimiento reducido no anima motas para compensar el defecto: se invalida por cambio geométrico real.

## Cadencia de la entrada, sin congelar el mecanismo

Antes, las entradas seguían evaluando todos los rayos por tick aun resueltas y fuera de cámara, además de invalidar la escena por el reloj de motas a ~18 Hz objetivo (en la sonda, 45 señales draw cada 3 s a 60 FPS). Sólo se limita `SunRuinsStation`: 100 ms entre evaluaciones cuando está visible, quieta, sin mando/giro, carga o posibilidad geométrica de recibir luz, y no hay corte de piedra ni cuerpo móvil aproximándose. Se reusa la firma y se conserva el dibujo reducido estático entre evaluaciones. Fuera de cámara no se evalúa ni se avanza el reloj decorativo cuando el estado está en reposo: el primer frame visible vuelve a consultar. No se toca el reloj de los puzles internos de arena/contrapeso o de las galerías.

Mientras hay giro, presión, receptor potencialmente alcanzable, relé pendiente, apertura en progreso, piedra visible o transporte aproximándose al segmento, se evalúa **cada tick físico**. La posibilidad de recibir luz se obtiene por la recta reflejada y el radio físico óptico, no por el índice del espejo. Sólo se acumula `STABLE_LIGHT` tras una consulta física del tick; el acumulador no aumenta a partir de un resultado cacheado. En el ensayo se introduce una piedra real a 0,23 s de recepción y se mantiene 0,60 s: la carga se reinicia a 0, el receptor se apaga, la puerta sigue con colisión; tras quitar la piedra sólo abre al completar un nuevo intervalo estable. Los relés se activan con sus mandos reales, no por asignación de flags.

| Entrada 3-1 resuelta | 3 s a 60 FPS, evaluaciones/draw antes → después |
|---|---:|
| Visible normal | 181/45 → 30/30 |
| Visible reducido | 180/0 → 30/0 |
| Fuera de cámara dentro del alcance antiguo | 180/45 → 0/0 |

Estos son contadores de evaluaciones completas de entrada y señales `draw`, no una afirmación de FPS o consumo en teléfono.

## Transporte real que cruza la luz

En 3-2 la losa `ruinas_02_00_1` de campaña (x2233, ancho225, cota586→249) atraviesa el tramo fuente-espejo del primer relé aunque la puerta ya esté resuelta. No se mueve ni altera su ruta, anclaje ni colisión. Se filtran al montar la escena sólo los transportes cuyo volumen físico barrido intersecta el recinto óptico. Cuando uno avanza y su rectángulo de contacto actual ampliado por un pequeño margen de un incremento físico se aproxima a cualquiera de los segmentos, se activa la evaluación por tick **antes** de la entrada; una piedra detectada mantiene esta evaluación hasta que se despeja. Es una comparación de formas/segmentos en CPU, sin nueva consulta espacial ni nuevos cuerpos. La puerta enclavada no se cierra porque un transporte oculte temporalmente un receptor.

A 60 FPS normal y espejo, durante 3 s visibles con movimiento reducido y relés enclavados se observan 2,333 s de reposo (23 evaluaciones, 0 señales draw) y 0,667 s de losa aproximándose/cortando (40 evaluaciones, exactamente 60/s, 29 señales draw por geometría). Se comprobaron 34 contactos con el rectángulo **visible** de la CollisionShape real, error máximo 0,000 px y cero penetraciones de los segmentos contra las losas examinadas antes y durante el corte. La consulta del servidor efectuada después del frame puede adelantarse un tick en un AnimatableBody2D sincronizado (se midieron hasta 3,598 px); en ese caso el extremo del haz coincide exactamente con la forma visible de esa imagen, y la siguiente traza sigue la siguiente pose. A 30 FPS la ventana elegida no coincide con la entrada de la losa: 31 consultas en 3,033 s, 0 señales draw. Los seis casos de piedra móvil independientes prueban el corte igualmente a ambas frecuencias. Relés de 3-3 quietos: 30/0. Entradas 3-2/3-3 resueltas e invisibles: 0/0.

## Evidencia reproducible

Godot 4.7.2 oficial, escenas reales, gestos normal/espejo, fauna aislada para medir sólo mecanismos. `test_ruins_optical_retention.gd`: base 26/35 (nueve fallos de geometría/cadencia esperados); protocolo ampliado final **56/56** a 30 y 60 FPS, 1200×540 normal y 640×360 espejo (cuatro combinaciones, sin errores). El protocolo final incluye las piedras de prueba estables, desplazamiento repetido, interrupción de recepción activa, volver a campo visible, relés enclavados con losa real, reposo sin invalidación y ausencia de trabajo visual fuera de cámara.

```bash
godot --headless --audio-driver Dummy --path . --script res://tools/tests/test_ruins_optical_retention.gd --fixed-fps 30
RUINAS_OPTICS_COMPACT=1 godot --headless --audio-driver Dummy --path . --script res://tools/tests/test_ruins_optical_retention.gd --fixed-fps 60
```
