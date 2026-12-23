# Ruinas del Sol · cota física V7

Base de comparación: main `dc6fe60` (checkout de trabajo `72378f0`). Tablizo y Briznón son las dos clases aéreas reales; los demás saltos y proyectiles no se alteran. El seguimiento lateral, física, zonas y la preparación V6 permanecen independientes del techo de vuelo.

Auditoría del problema: el objetivo Y de Tablizo era `ruins_last_feet.y - 135`, limitado únicamente por la cota nominal de patrulla; en Briznón era `ruins_last_feet.y - 60`. Un salto del héroe podía desplazar el objetivo por encima de la posición actual. Además la curva de la galería restaba `23*sin(PI*u)` a Y y por tanto podía subir antes del descenso. La V7 fija el techo físico al primer avistamiento y limita el movimiento efectivo, no sólo el objetivo; la curva comprometida de Briznón ahora desciende físicamente o permanece rasante. Solo su recuperación permite restaurar esa cota inicial.

Prueba focal: `godot --headless --path . --script tools/tests/test_ruins_air_ceiling.gd -- --ticks=60` (o 30 y `SUPER_DIEGO_RUINS_AIR_COMPACT=1`); reproduce plazas reales de las 3 aventuras, entradas de salto normales y mide cota, movimiento horizontal y descenso/recuperación del escarabajo. Sin editar posiciones o relojes del enemigo. Las restantes criaturas se aíslan en los bancos focales; esto no sustituye una ruta completa con el censo activo. Godot 4.7.2 Linux, ejecuciones secuenciales completas. Se conserva pendiente una ejecución A/B sobre el checkout base; la causa histórica se comprobó directamente en código. Sin prueba de teléfono físico.

## Resultados iniciales de la cota, antes del ajuste de alcance de Tablizo

| Plaza | Salto Diego 60/30 (px) | Ascenso enemigo 60/30 (px) | Avance lateral 60/30 (px) | Cota inicial Y 60/30 | Y mínima observada 60/30 |
|---|---:|---:|---:|---:|---:|
| 3-1 #9 Tablizo | 118,47 / 113,74 | 0 / 0 | 129,24 / 107,82 | 489,98 / 492,22 | 491,94 / 495,07 |
| 3-2 #6 Tablizo | 118,50 / 113,73 | 0 / 0 | 145,16 / 155,26 | 374,80 / 374,87 | 375,16 / 376,31 |
| 3-2 #5 Briznón | 118,49 / 113,77 | 0 / 0 | 225,71 / 234,09 | 553,90 / 554,03 | 553,90 / 554,03 |
| 3-3 #12 Tablizo guardia | 118,50 / 113,76 | 0 / 0 | 148,21 / 152,77 | 382,40 / 382,39 | 382,45 / 382,43 |

La visión se mantuvo los 0,683 s (60 Hz) y 0,700 s (30 Hz) de cada ventana de salto. En todos los casos Diego inició el salto desde apoyo real con tres corazones. La prueba no fuerza inmunidad durante el salto. En la coordenada Y del juego, menor valor equivale a mayor altura.

Briznón: otro ataque desde preparación natural alcanzó `STRIKE` y `RECOVER`; 51/26 muestras físicas a 60/30 Hz, 109,74 px de recorrido horizontal en ambos modos y descenso de 38,10/37,97 px. Ascenso durante el picado 0,00 px; Y mínima 553,90/554,03, igual a la cota fijada: no supera el techo ni durante la recuperación.

- 1280×720, 60 Hz: **19/19**, 0 fallos, código de salida 0.
- 640×360, 30 Hz: **19/19**, 0 fallos, código de salida 0.

Estas primeras pruebas verificaron la cota ante salto y la conservación del movimiento físico en las plazas de Tablizo y Briznón, pero todavía no el pisotón al guardia alto de 3-3. Por eso se amplió la prueba y el diseño de descenso de Tablizo, como sigue.

## Ajuste adicional: Tablizo efectivamente alcanzable

La recepción fija de 3-3 dejaba la cabeza del guardia 282,59 px por encima de Diego, demasiado alta incluso para el doble salto de la prueba (aproximadamente 207–214 px). No bastaba impedir que ascendiera. Se permite que baje físicamente hacia una cota objetivo 90 px por encima de los pies observados, hasta 150 px bajo su plaza inicial (170 px en guardias); el guardia espera 0,35s de apoyo fijo para comenzar ese descenso, y conserva la protección de losa móvil. Al llegar a alcance deja de retroceder para que pueda cruzarse y pisarse; la colisión, tamaño y ataque se conservan.

La prueba ampliada efectúa un doble salto real, aproxima lateralmente con mandos cuando hay separación, cruza por encima de su cabeza y exige que la criatura sea derrotada físicamente mientras Diego conserva tres corazones. No modifica posición/estado del enemigo ni su inmunidad; se inicia desde el apoyo físico. Un primer driver compacto esperó demasiado para pulsar dirección en 3-1 y recibió un golpe (24/25); se corrigió únicamente el conductor, empezando la aproximación lateral durante la primera subida cuando aún hay separación, manteniendo la exigencia de derrota real sin daño.

| Plaza | Distancia vertical cabeza inicial 60/30 (px) | Distancia al iniciar doble salto 60/30 (px) | Altura doble salto real 60/30 (px) | Derrota por pisotón / vidas |
|---|---:|---:|---:|---|
| 3-1 #9 | 151,83 / 154,32 | 151,83 / 154,32 | 214,13 / 207,15 | Sí / 3 en ambos |
| 3-2 #6 | 225,24 / 220,78 | 183,40 / 175,22 | 214,16 / 207,14 | Sí / 3 en ambos |
| 3-3 #12 guardia | 282,59 / 282,59 | 183,59 / 174,53 | 214,16 / 207,18 | Sí / 3 en ambos |

Regresión de cota con el ajuste definitivo: 0,00 px de ascenso en las cuatro plazas durante el salto; desplazamiento lateral 91,40/51,17 px (3-1 Tablizo), 147,88/159,04 px (3-2 Tablizo), 225,71/234,09 px (Briznón) y 124,31/144,85 px (3-3 Tablizo), a 60/30 Hz respectivamente. El picado comprometido de Briznón mantiene 109,74 px de X y 38,10/37,97 px de descenso con cero ascenso, incluyendo recuperación dentro de la cota fijada.

**Resultado definitivo:** 25/25 en 1280×720 a 60 Hz y 25/25 en 640×360 a 30 Hz, ambas ejecuciones código 0, seis derrotas reales de Tablizo sin perder vida. Validación focal; no sustituye campaña completa o prueba humana en móvil.
