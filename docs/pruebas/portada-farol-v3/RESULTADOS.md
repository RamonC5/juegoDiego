# Portada V3 · El farol de Tuti

Base `2eae7271f544824d3a19d71b897fbda2a21fccfd`, PR 26. Generación e integración tras selección explícita del concepto 3. [Spec V3](../../specs/ui/portada-super-diego-v3-farol-tuti.md) · [Origen, referencias y prompts](../../../art/branding/super_diego/portada-farol-v3/prompts.md).

## Resultado artístico

La base V2 presentaba un trozo del mapa y personajes de juego sobre una hilada de terreno. V3 emplea una panorámica original continua, cresta original de hierba y roca, bruma independiente, retrato de Tuti, cuatro ilustraciones nuevas de Diego con farol agarrado siempre por la misma mano, y cuatro de Ramón (adulto aventurero humano). Los ocho biomas se identifican en paisaje continuo; el camino lleva al fondo. No se ha modificado la marca 3D multicolor ni las tres acciones. Diego ocupa el primer plano; Ramón está en un plano de apoyo proyectado unos 40 px más alto en 720. Sus tamaños y sombras responden a la perspectiva. Los personajes son fieles a las referencias originales y sus bordes se revisaron sobre los fondos claros y oscuros reales.

La bruma, paisaje, promontorio, recuerdo, dos actores y sombras independientes tienen un ciclo de cámara de 16 s. Dos impulsos de Diego por ciclo, poses específicas de preparación, vuelo, llegada y reposo; Ramón cambia piernas, gesto, brazo y apoyo. La altura del salto es continua; raíz y sombras se calculan respecto al terreno, sin escalar las ilustraciones durante la acción. No se trata de una película pregrabada ni de una secuencia de animación fotograma a fotograma a 60 FPS: son poses ilustradas retenidas con interpolación de cámara y raíz. La preferencia de movimiento reducido congela todos los planos y ambos personajes. Ajustes, historia y mapa suspenden el proceso.

![Comparación real](antes-despues.webp)

![Portada a 1280 × 720](portada-1280.webp)

![Lectura a 640 × 360 y gris](movil-gris.webp)

![Cuatro momentos del ciclo](poses.webp)

Las capturas proceden de `game/boot/entrance.tscn` real, Godot 4.7.2, GL Compatibility Mesa llvmpipe con audio Dummy, incluidas 1280×720, 640×360, 1440×648 y 1024×768. No son maquetas. El script [capture_title_v3.gd](../../../tools/tests/capture_title_v3.gd) vuelve a producir las cuatro resoluciones, ocho momentos del ciclo, modal de ajustes y movimiento reducido. La prueba de ciclo recorre 961 estados por resolución. Las 138–139 llamadas de dibujo observadas en los cuadros de portada se comparan con 141 en la base; este contador no equivale por sí mismo a FPS o rendimiento Android. En ventana software se registró la advertencia de directorio de caché del shader no disponible, sin fallo de script ni captura.

## Verificación

| Prueba local en Godot | Resultado |
| --- | ---: |
| `test_title_v3.gd`: alfa, recursos, capas, raíces y sombras durante el ciclo; foco y targets ≥48 px, toque de Historia, saltar, Ajustes, preferencia persistida y JUGAR | 103/103 |
| `test_title_v2.gd`: contrato anterior de composición, controles y preferencias, también sobre V3 | 116/116 |
| `test_entrance.gd` | 3935/3935 |
| `test_phase_cards.gd` | 169/169 |

El selector y mapa adoptan el mismo acabado según la sección de entrada de la spec; sus comprobaciones independientes y las pruebas de inicio con película se registran a nivel de PR. Se mantienen los nombres de escenas, el progreso, los recursos de película original, música, controles de juego y guardados. Se han añadido los seis recursos y el nuevo script al comprobador de arte empaquetado. Las pruebas remotas y descarga de APK se reportan por separado. Falta validar en teléfono Android físico y por una persona jugando.

## Comprobación independiente de integración

- Portada V3: 103/103 a 30 y 60 Hz. Portada V2: 116/116 en ambas cadencias, se conserva su suite intacta. Película 21/21 a 30 y 60; [mapa y selección responsiva](../entrada-v3-mapa/RESULTADOS.md) 910/910 a ambas cadencias, con culminación y contrarreloj accesibles.
- Desde un directorio vacío, ZIP local exportado por el preset Android (119 MiB) con los seis recursos nuevos y el controlador presentes: **260/260** comprobaciones de arranque, las 11 nuevas de portada/mapa/selector más las 249 históricas de 32 escenas. Verificación de importaciones mediante `extract_android_levels.py`. No es aún el APK firmado.
- Medición real de 96 cuadros a 1280×720, mismo Godot 4.7.2 y Mesa llvmpipe, sin --fixed-fps. Base → V3: carga de la escena 3687 → 2272 ms; FPS medios 58,97 → 63,92; p95 19,322 → 18,604 ms; llamadas 141 → 138,59; texturas 280,85 → 291,43 MB. La memoria de texturas crece ~10,6 MB por las capas originales; estos valores orientativos son de render software, no validación de rendimiento de un móvil. Script: [measure_entry_v3.gd](../../../tools/tests/measure_entry_v3.gd).
- Compilación rápida y entrega remota serán confirmadas por Actions. La batería completa de #493 mantiene sus fallos heredados documentados en PR 26; no se declara revalidada toda la campaña por esta mejora de entrada.
