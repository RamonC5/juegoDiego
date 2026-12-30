# Costa de Coral · refugios y transición del pecio

**Antes de dibujar.** Las tres aventuras de `main` `6e47095` ya tenían costa a nivel fijo, orillas físicas, nado libre y materiales submarinos diferenciados. Corazán tenía la arena mixta y la contraola V10. No hacía falta reemplazarlos. Sí quedaba un marcador provisional: en las 18 plazas de refugio, dos recortes idénticos de concha y un semicírculo de 25 burbujas dibujaban casi literalmente el área de protección. El mismo símbolo flotaba en arrecife, astillero y zona profunda. La captura del primer tercio de 2-2 reveló además una línea vertical entre dos suelos contiguos. El análisis de su geometría encontró el contacto exacto en **x=28000, y=600**: era un cambio artístico, no una caída. Por contraste, el muro alto de 2-3 x=40535 sí es físico y se mantiene.

## Qué ve quien juega

| Aventura | Identidad, soporte y lectura | Antes / después en Godot |
|---|---|---|
| 2-1 | Una concha de nácar se abre entre abanicos salmón; su pareja crece entre frondas verdes. Los tallos de amarre llegan al apoyo real. | [Caleta, normal y compacta](2-1-refugio.webp) |
| 2-2 | Los dos broches están montados en maderos de salvamento distintos, con sogas y remaches. En el camarote el herraje se asienta sobre los tablones inclinados dejando el centro de la rueda vacío. | [Rueda del pecio](2-2-refugio.webp) · [Refugio en la esclusa de la ampliación](2-2-esclusa.webp) |
| 2-3 | Dos colonias de esponja tubular, una azul y otra violácea, enmarcan la franja segura con perfiles distintos y perlas cálidas. No parecen medusas ni una plataforma. | [Pozas profundas del faro](2-3-refugio.webp) |

Las dos conchas se conservan como señal ya enseñada; unas pocas burbujas ilustradas salen de los broches, no dibujan un límite geométrico. El nadador, la fauna y el cabrestante se ven en el centro abierto. [Recortes en gris](lectura-sin-color.webp): en las imágenes A/B de cada fase se mantienen los controles; el recorte sólo complementa la inspección de la silueta. [Maestro original, procedencia y pivotes](../../../art/levels/costa_de_coral/refugios_v003.md).

**La costa no se mueve.** En las transiciones donde un banco exterior de caliza comparte cota y borde con otro banco real de arena, una veta de arena ocupa únicamente el interior del polígono existente, en una franja de hasta 160 px. Se usan coordenadas, sedimento y luz del banco vecino. En una superficie expuesta sin vecino no se crea la banda. [Contacto arena-caliza antes/después, 1280 y 640](2-2-costa.webp). Sobre esa misma línea, la diferencia absoluta RGB media (0–255, tres columnas a cada lado, muestreo vertical de y mundial 760 a 880) baja de **40,65 a 7,98** en 1280 y de **42,60 a 7,96** en 640. Es una medición local de la costura, no un índice artístico global.

## Alcance y validación

- Las 7/5/6 plazas permanecen en sus posiciones V9 y V4. Cada pareja consulta una sola vez por lado el primer apoyo estático y no usa `_process`, animación dependiente del reloj, partículas permanentes o colisionadores propios. Los 36 terminales tocaron un sólido en las tres escenas reales. Se conserva el perímetro jugable de ±78×65 px. No hay un arco sólido ni una puerta nuevas.
- Se conservan agua, flotabilidad, controles, cámaras, geometría, número de llaves/faroles, IDs y guardados. La rueda sigue siendo accionable; no se modificaron sus contactos, contrapesos o estados. No se toca código, arte ni combate de Corazán.
- El atlas de juego utiliza **91 196 bytes**, 768×512 RGBA (1,50 MiB decodificado sin mipmaps), con seis celdas que conservan alfa real. De 393 216 píxeles, 228 699 son transparentes. La separación útil de los seis recortes es de 7 px o más; la luz no se invierte para fabricar parejas. El maestro de 1536×1024 queda fuera del APK.
- En los tres encuadres de refugio a 1280×720, las llamadas de dibujo pasan respectivamente de **309→199**, **534→418** y **323→213**; en el recorte compacto de la costura, donde no aparece un refugio, pasan de **127→128**. Son muestras de esos encuadres en Compatibility/llvmpipe, no FPS de un móvil.
- Las comparativas cargan `game/boot/coral_level_01/02/03.tscn` tanto en la base como en la candidata; dos tamaños, controles visibles, cámara equivalente. La sonda coloca a Diego para fotografiar, no cuenta estas imágenes como una travesía real. No se efectuó prueba infantil ni en teléfono físico. Las comprobaciones de hardware y la suite completa en GitHub se informan por separado.

| Prueba focal (Godot 4.7.2 Compatibility) | 60 Hz, normal | 30 Hz, compacto |
|---|---:|---:|
| Censo, anclajes físicos, paso, mezcla y ausencia de nuevos cuerpos/relojes (`test_coral_refugios_v3.gd`) | 173/173 | 173/173 |
| Contactos de balsa/polipasto/rompiente/surgencia V9 (`test_coral_surface_mechanics_v9.gd`) | 46/46 | 46/46 |
| Contraola real del guardián V10 (`test_corazan_wave_counter.gd`) | 22/22 | 22/22 |

Para reproducir: `godot --headless --fixed-fps 60 --script res://tools/tests/test_coral_refugios_v3.gd`; usar `--fixed-fps 30 … -- --compact` para el modo reducido y espejo. Para capturar los dos tamaños en GL real, `CORAL_ARTE_V3_OUT=/ruta/salida godot --rendering-method gl_compatibility --fixed-fps 60 --script res://tools/tests/capture_coral_refugios_v3.gd`. Las pruebas de mecánica y guardián conservan sus propios argumentos (`-- --fps=30 --compact`, `CORAZAN_RATE=30 CORAZAN_COMPACT=1`).
