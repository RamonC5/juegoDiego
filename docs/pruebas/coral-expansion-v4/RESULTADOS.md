# Costa de Coral · Ampliación V4 de tres aventuras

Base de estudio `eab2f94`, especificaciones publicadas primero en `58e3b5a`. [Spec W2 y calibración](../../specs/gameplay/02-coral-expansion-v4.md) · [Ficha de dinámica V2](../../dinamicas/coral_expansion_v4.json). Estudio previo de 30 minutos, fuentes Nintendo oficiales, cuatro configuraciones de ruta anterior, geometría, fauna, controles, intentos y captura GL del terminal. Implementación posterior: seis situaciones propias por aventura, sin reemplazar las bifurcaciones V2/V3, sin tocar Corazán ni la física/mandos de Diego.

## Travesía física, 60 Hz normal (1280×720)

Entrada por selector público → movimiento, salto y nado reales con fauna/daño habilitados → 3 llaves → ambos faroles → recorrido de los 6 capítulos nuevos → inserción real de las 3 llaves → cruce y guardado. La duración activa descarta repeticiones por derrota, no cambia el clasificador V9 de superficie/nado, y no incluye pausas/cargas. No se asigna posición, llaves o salud durante la ruta. Los recorridos comparados son de referencia automatizados; no son tiempos universales ni equivalen a una prueba humana.

| Aventura | Longitud adicional real px | Base 60 Hz | Candidata total | Delta total | Tramo adicional medido | Superficie / nado total | Cápsulas sin penetración | Muertes |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| 2-1 | 30.600 | 250,62 s | 372,82 s | +122,20 s | 117,75 s | 60,01 / 39,99% | 22.369 | 1 anterior al añadido |
| 2-2 | 29.350 | 245,13 s | 364,85 s | +119,72 s | 118,52 s | 57,40 / 42,60% | 21.891 | 0 |
| 2-3 | 27.100 | 218,37 s | 350,20 s | +131,83 s | 112,08 s | 62,82 / 37,18% | 21.012 | 0 |

**79/79** aserciones, incluido el último ensayo 2-1 con farol x23.300; 65.272 muestras de cápsula, cero penetraciones en sólidos y cero nado seco. En 2-3, el delta total incluye el carril histórico más seguro de la bahía/pecio/ascensor elegido mediante mandos, distinto del ensayo base: se informa también el tiempo del añadido por separado. El problema observado con farol demasiado tardío se resolvió moviendo el primero a x20.210 sobre banco y600 real; mantiene exactamente dos faroles, sin recargar vidas, y los tres claros históricos. La ruta final atravesó los tres elevadores históricos y el portón con un corazón restante, sin muerte.

| Fase | Tiempos de los 6 capítulos nuevos, en orden (s) | Superficie / nado adicional |
|---|---|---:|
| 2-1 | 13,85 · 15,97 · 29,77 · 15,77 · 27,43 · 14,97 | 57,07 / 42,93% |
| 2-2 | 14,72 · 16,07 · 25,83 · 20,70 · 27,58 · 13,62 | 60,53 / 39,47% |
| 2-3 | 14,50 · 27,53 · 14,57 · 17,50 · 23,95 · 14,03 | 59,87 / 40,13% |

Calibración real: el primer intento 2-1 de 100,60 s quedó por debajo del criterio de 105–135 s; se añadieron dos pasos de arrecife y terraza física, no espera. La primera 2-2 medía 105,97 s; se complementó con una segunda dársena y polipasto, además de otra abertura de corriente. 2-3 conservó la longitud inicial. No se oculta la iteración anterior que falló.

[Registro de ruta normal](logs/ruta-60.txt).

## Travesía física, 30 Hz compacto (640×360, espejo)

| Aventura | Base 30 Hz | Total | Delta | Tramo adicional medido | Superficie / nado total | Cápsulas sin penetración | Muertes |
|---|---:|---:|---:|---:|---:|---:|---:|
| 2-1 | 250,93 | 370,03 | +119,10 | 118,47 | 61,25 / 38,75% | 11.101 | 1 en recorrido antiguo |
| 2-2 | 243,73 | 364,43 | +120,70 | 119,53 | 58,21 / 41,79% | 10.933 | 0 |
| 2-3 | 227,07 | 337,83 | +110,77 | 110,63 | 62,93 / 37,07% | 10.135 | 0 |

Las tres rutas compactas pasan sus aserciones de avance, llaves, faroles, duración, cápsula, fauna viva, pausa, persistencia y controles táctiles. La primera iteración conjunta compacta falló 9 aserciones exclusivamente de 2-1 (farol antes demasiado tardío). Con el farol inicial en x23.300, la repetición final de 2-1 da 35/35, conserva dos faroles y termina con dos corazones. 2-2 y 2-3 terminan con tres corazones. No se ocultó ni se contabilizó como aprobado el primer ensayo fallido. No se cambiaron hitbox, salud, controles ni fauna histórica.

[Registro de ruta compacta, con iteración descartada](logs/ruta-30-compacto.txt).

## Mecánicas y fauna

Focales finales 39/39 a 60 Hz normal y 39/39 a 30 Hz compacto, 826/826 censo/hábitat a 60 y 157/157 geometría física. [Mecánicas normal](logs/mecanicas-60.txt) · [mecánicas compacto](logs/mecanicas-30-compacto.txt) · [censo](logs/fauna-60.txt) · [geometría](logs/geometria-60.txt). No se emplearon recargas de vida, máscaras deshabilitadas ni posiciones fijadas durante el movimiento de los mecanismos. Sus diagnósticos focales parten del apoyo/agua físico; la ruta completa anterior parte del selector.

- Boya amarrada 2-1 y 2-3: contacto de planta real desplaza aproximadamente 12 px; el casco no vuela ni empuja fuera de y618; Diego se transporta por la colisión, libera la cubierta con salto. El modo reducido no elimina la física.
- Balanzas 2-2: carga a través del cuerpo físico y desplazamiento real de **+55 / −55 px** entre cestas; la suma se conserva, retorno tras saltar, cable de unión y anclaje en profundidad. Pausa congela el apoyo.
- Polipasto nuevo 2-2: traslada al pasajero **95 px** reales a ambos ritmos. Cresta 2-1: empuja por contacto una vez. Surgencia 2-3: acelera ascenso real, fuerza medida −86 px/s en ambos ritmos.
- Corriente de marea pulsada: campo físico observado −23..61, −22..84 y −86..42 px/s por fase; velocidad del nadador cambia sin mover sus coordenadas artificialmente. Funciona con Colisión, agua y controles existentes.
- Se preservan las **53/46/43 plazas normales anteriores**. Se añaden **8/10/10**: P3/B3/R2; P2/B2/R2/E4; P1/B1/R2/E2/T4 (P Pinzamarea, B Brincamar, R Rayaleta, E Erifaro, T Tintapop). Los repertorios siguen siendo 3/4/5. Los guardias de V2 conservan su comportamiento, se completa su metadata de hábitat real. Se añade sólo una medusa en 2-2 y un tiburón en 2-3, especies especiales ya presentes: depredadores 8/13/10. El Tintapop vuelve a dominar en 2-3 (16 frente a 14 Erifaro).
- IDs/colección preservados (74/80/86 piezas), llaves, secretos, puertas de los otros mundos y arena histórica conservados. No se añadieron especies ajenas a Costa ni monedas/llaves obligatorias nuevas.

## Evidencia visual en escena GL real

Captura editorial 24/24 (12 por resolución); no se confunde la posición inicial controlada de estas capturas con la prueba de travesía anterior. Cada imagen de terminal compara antes (arriba) y después (abajo) con las mismas coordenadas. Las láminas de mecanismos muestran apoyo físico cargado y galería real con fauna. Los portones permanecen con su material y condición histórica, trasladados al nuevo final. Se reutilizan raster, materiales, rocas, tablas y fauna originales; no se copiaron recursos Nintendo.

| Fase | Comparativa terminal | Transporte y galería | Portón nuevo final |
|---|---|---|---|
| 2-1 | [1280](capturas/2-1-terminal-1280.webp) · [640](capturas/2-1-terminal-640.webp) | [1280](capturas/2-1-mecanismos-1280.webp) · [640](capturas/2-1-mecanismos-640.webp) | [1280](capturas/2-1-porton-1280.webp) · [640](capturas/2-1-porton-640.webp) |
| 2-2 | [1280](capturas/2-2-terminal-1280.webp) · [640](capturas/2-2-terminal-640.webp) | [1280](capturas/2-2-mecanismos-1280.webp) · [640](capturas/2-2-mecanismos-640.webp) | [1280](capturas/2-2-porton-1280.webp) · [640](capturas/2-2-porton-640.webp) |
| 2-3 | [1280](capturas/2-3-terminal-1280.webp) · [640](capturas/2-3-terminal-640.webp) | [1280](capturas/2-3-mecanismos-1280.webp) · [640](capturas/2-3-mecanismos-640.webp) | [1280](capturas/2-3-porton-1280.webp) · [640](capturas/2-3-porton-640.webp) |

Medición puntual GL (1280): llamadas del terminal histórico 75/69/73 → 63/56/60; nodos de escena 1627/1663/1654 → 1832/2018/1901. Memoria de texturas en ese terminal 272,7/285,3/274,7 MB → 272,7/285,3/274,7 MB. Galerías nuevas 171/385/176 llamadas; el pecio 2-2 tiene el pico, se mantiene como objetivo de seguimiento en hardware Android. Capturas no prueban 60 FPS ni equivalen a juego continuo. En fase 2-1 se conserva el aviso narrativo original al entrar en escena; en juego normal ya habrá desaparecido al alcanzar la ampliación.

[Registro GL 24/24](logs/capturas-gl.txt).

## Alcance de las comparaciones de base

Se registran por separado [los tiempos y resultados de las cuatro configuraciones anteriores](logs/baseline-v9.txt). Antes de ampliar: 60 normal 69/69, 30 normal 71/71, 30 compacto 91/91; 60 compacto 92/93 (2-3 tenía 65,12% superficie, ligeramente más de 65%). Geometría 86/86, cámara 18/18, expediciones largas 97/97, mecánicas V9 46/46 y movimiento fauna 143/143. También existían fallos de pruebas legadas dependientes de fixtures V9 anteriores a V2: `test_coral_combat_scope` 158/167 y `test_touch_coral_shore` 69/83. No se ejecutó ni se declara verde la suite completa manual.

## Reproducir

Motor Godot 4.7.2 oficial, Compatibility, Linux local. Ejecutar por separado:

```bash
SUPER_DIEGO_TEST_CORAL_OCEAN=1 godot --headless --path . --fixed-fps 60 --script tools/tests/test_coral_expansion_v4.gd -- --ticks=60
# Repetir SUPER_DIEGO_TEST_CORAL_OCEAN=2 y =3.
CORAL_ROUTE_COMPACT=1 godot --headless --path . --fixed-fps 30 --script tools/tests/test_coral_expansion_v4.gd -- --ticks=30
godot --headless --path . --fixed-fps 60 --script tools/tests/test_coral_expansion_v4_mechanics.gd -- --ticks=60
godot --headless --path . --fixed-fps 30 --script tools/tests/test_coral_expansion_v4_mechanics.gd -- --ticks=30 --compact
godot --headless --path . --fixed-fps 60 --script tools/tests/test_coral_v9_geometry.gd
godot --headless --path . --fixed-fps 60 --script tools/tests/test_coral_v9_fauna.gd -- --fps=60
godot --path . --rendering-method gl_compatibility --audio-driver Dummy --script tools/tests/capture_coral_expansion_v4.gd -- /carpeta/capturas
```

La exportación y prueba del APK Android corresponde al integrador. No se acredita prueba de teléfono físico ni partidas con niños, ni FPS reales a partir de `--fixed-fps`.
