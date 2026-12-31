# Portada V4 · dos títulos, misma aventura

**Referencia:** candidata #502, ebd92624a1a832280e82ddbefe2580f8c6ae7179 (0.46.3). Implementación de la sección Portada de [prólogo y portada V4](../../../specs/gameplay/prologo-y-portada-faroles-tuti-v4.md), tras aprobación del usuario. Godot 4.7.2, GL Compatibility Mesa llvmpipe 25.0.7, Xvfb protegido, perfil independiente. Pruebas y captura de la entrada real del juego; no maquetas.

## Resultado

![Comparación móvil en la misma fase del salto](comparativa-movil.webp)

![Comparación de escritorio](comparativa-escritorio.webp)

La marca multicolor que ya estaba aprobada conserva trazos, proporciones, volumen y paleta; ahora el conjunto centrado añade «y los faroles de Tuti» con un canto cálido fino y cuerpo opaco petróleo. Ambos textos proceden de `game/features/story/tuti_copy.json`. El título completo se anuncia como una sola unidad (sin nodo de etiqueta duplicado ni foco táctil nuevo), se muestra desde el primer cuadro interactivo, se retira al abrir Historia/Ajustes/Mapa y se restaura al volver. El subtítulo queda visible en modo de movimiento reducido. Los mismos actores, ocho biomas, farol, poses, sombras y tres acciones; no otra pantalla ni nuevas texturas. La animación queda suspendida si la aplicación pierde foco, se reanuda si lo recupera y sigue respetando modalidad, visibilidad y reducción de movimiento.

## Geometría y lectura

![Contraste en captura nativa de 640×360](lectura-movil-gris.webp)

![Seis dimensiones reales](formatos-normal.webp)

![Insets sintéticos desiguales (izquierda 24, derecha 12, arriba y abajo 8)](formatos-inset.webp)

![Cuatro momentos del bucle en móvil](poses-movil.webp)

![Ajustes, movimiento reducido, mapa y regreso](ciclo-menu.webp)

Se conserva la disposición del estudio con el bloque inmóvil centrado y fondo de cabecera entre 33,2% del alto a 16:9/4:3 y 28,9% a 20:9. Se verifica la versión **implementada**, no la caja hipotética: cada uno de 961 instantes del ciclo en seis resoluciones y dos áreas seguras (11.532 comprobaciones geométricas compuestas por cadencia) conserva una cartela con ≥4,66 px de separación de las tres siluetas y acciones, sin invadir el logo. La prueba incluye métricas reales de fuente, 16–30 px lógicos, padding y centro seguro; el estilo se dibuja completamente **dentro** de esa caja y sin sombra que sobresalga.

Render real: 52 fotogramas de referencia y 52 de la candidata, correspondientes a seis vistas (1280×720, 640×360, 1440×648, 1024×768, 800×360, 640×480), con y sin los insets sintéticos, cuatro instantes y cuatro estados de menú. Los 50 cuadros de V4 donde aparece el título tienen OCR exacto «y los faroles de Tuti» **50/50** (Tesseract local, ampliación uniforme 4× del recorte, sin sustituir el texto ni consultar el manifiesto como corrección). En los píxeles de texto y fondo se midió una relación WCAG de **11,247:1** en color y **11,555:1** después de convertir la misma captura a gris, superior a 4,5:1. El texto y el fondo de JUGAR en 640×360 conservan 9,03:1. El borde de los botones y pictogramas quedan igual que en #502.

Comparativa a igualdad de pose, formato e insets: en los 48 pares de fotogramas, **cero píxeles distintos por más de 2 niveles en cualquier canal por debajo del 37,5% superior**: el terreno, actores en su espacio de juego visual y acciones no se han desplazado. Las diferencias del encabezado se verifican en color, gris y capturas animadas; se mantiene visible el rostro de Tuti y la mano que sostiene el farol. [JSON de lectura/contraste](contraste-ocr.json) y [JSON de diferencias de píxeles](comparativa-pixeles.json). Insets son casos simulados en GL, no notch físico medido.

## Contratos de uso y regresiones

| Prueba | 30 cuadros/s | 60 cuadros/s |
|---|---:|---:|
| Portada V3 ampliada para V4 (`tools/tests/test_title_v3.gd`), incluye 12 geometrías, nombre canónico, movimiento reducido persistido, pierde/recobra foco, toques Historia/JUGAR/Ajustes y retorno, Tab/Shift+Tab y D-Pad reales por viewport y toque inerte al subtítulo | 223/223 | 223/223 |
| Portada V2 (`tools/tests/test_title_v2.gd`): se cambia solo la aserción de identidad y la presencia del nuevo subtítulo; conserva 3 acciones, foco y ciclos | 116/116 | 116/116 |
| Entrada (`tools/tests/test_entrance.gd`): catálogo, perfiles, selección, mundos abiertos, foco y UI | 3935/3935 | 3935/3935 |

La entrada se repitió después de importar los recursos de faroles de la tarea de jugabilidad concurrente; el primer pase tuvo un aviso de recurso faltante y no se toma como resultado final. El archivo de regresión histórico V1 contiene requisitos obsoletos de su antiguo ciclo de portada (por diseño, reemplazado en V2 y V3); se actualizó su literal de nombre, pero no se presenta esa suite vieja como válida para la versión vigente.

El test de arranque real `tools/tests/test_entrance_film.gd` comprueba además la marca tras omitir la película, retorno de Historia, final natural, carga temprana, ausencia de vídeo, reducción de movimiento persistida y reintentar. Pase real GL con final natural (34 s), **22/22**, sin fallos de script. Este fixture usa una ruta de preferencias inyectada para el arranque reducido; comprueba el arranque sin vídeo y la marca visible al entrar. La persistencia real y detención de planos del menú se verifican por separado en Portada V4. No se toca la reproducción por la adición de subtítulo UI. Los resultados del propio OGV y recorrido de Mundo 0 figuran en sus informes respectivos.

## Carga y rendimiento

Medición `tools/tests/measure_entry_v3.gd` en la misma implementación, 96 cuadros reales por corrida **sin --fixed-fps**, tres parejas alternadas base/candidata a 1280×720, llvmpipe limitado a dos hilos; máquina compartida con agentes compilando. [Muestras originales](rendimiento-gl.json).

| Mediana de tres corridas | #502 | V4 |
|---|---:|---:|
| Tiempo primera composición (ms) | 2526,7 | 2166,5 |
| FPS medios | 26,40 | 24,79 |
| p95 de cuadro (ms) | 50,50 | 51,42 |
| Llamadas de dibujo/cuadro | 138,20 | 140,19 |
| Bytes memoria de texturas | 294.222.007 | 294.396.769 |
| Bytes memoria estática proceso | 95.423.023 | 95.599.305 |

La cartela más texto suma aproximadamente dos llamadas, ~175 kB de texturas/fuente y ~176 kB de memoria estática en estas corridas. Se registra ligera reducción de FPS medianos en render software con hilos limitados (−6,1%) y variabilidad por carga concurrente; **no** se certifican 60 FPS ni mejora de rendimiento móvil. No se cargan nuevas imágenes de paisaje o escenas jugables por la marca. Falta prueba de teléfono físico, lector TalkBack/Narrador y valoración infantil; tampoco se presenta OCR como prueba humana.

## Reproducción

Ejecutar Godot 4.7.2 con perfiles de usuario separados en referencia y candidata:
- `--headless --fixed-fps 30/60 --script tools/tests/test_title_v3.gd` y `test_title_v2.gd`, `test_entrance.gd`.
- En render GL (pantalla ≥1440×768), `--rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 60 --script tools/tests/capture_title_v4.gd -- <directorio>`; el script también se puede pasar por ruta absoluta al checkout de #502 para reproducir los fotogramas A/B. Conserva PNG sin compresión con pérdida en la salida de pruebas; las láminas de este informe son WebP.
- `--rendering-method gl_compatibility --audio-driver Dummy --script tools/tests/test_entrance_film.gd -- --watch-end`.
- Sin forzar FPS: `LP_NUM_THREADS=2 ... --script tools/tests/measure_entry_v3.gd`; alternar ambos árboles para controlar variabilidad. La comparación de tiempo no usa las poses del barrido determinista.
