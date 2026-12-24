# Cielo V8 · Parapente (sección 8)

Estado parcial: rig, sujeciones y comportamiento visual implementados; el recurso raster nuevo de vela inflada está pendiente. ImageGen rechazó la generación con HTTP 429 `usage_limit_reached` el 24/12; el restablecimiento anunciado es 27/12/2026, 18:08 CET. No se generó arte mediante otro proveedor. Se conserva la tela ilustrada propia de la versión anterior como ala funcional y sus paneles originales, sin declararla sustituto final. Siguen pendientes la nueva textura de 12–18 celdas, las bocas de admisión con volumen, el nuevo emblema y la pieza raster de arnés. La geometría provisional de ala no pretende cumplir proporciones finales de esa ilustración.

## Comparación visual real

Godot 4.7.2, GL Compatibility Mesa por software/Xvfb, mismo inicio de 7-2, Salto mantenido, rumbo izquierdo, 31 ticks, 1280×720. Capturas completas, no composición:

| Base | Candidato, con tela anterior |
|---|---|
| ![Antes](7-2-base-1280.webp) | ![Después](7-2-candidato-1280.webp) |

Diego antes quedaba horizontal como nadador y las cuerdas terminaban en las manos. El candidato conserva el personaje y su material de vestuario pintados y articula una postura semi-reclinada, de cadera, muslos, rodillas y pies realmente adelantados; el cinturón y asiento sostienen la cadera. Las bandas de carga están conectadas a sockets distintos de los frenos, detrás de la cara y de enemigos. Frenos asimétricos, inclinación amortiguada por velocidad física y apertura progresiva sin retrasar sustentación. Solo W7 aventuras; Alisol usa exactamente su rig anterior.

Captura en la composición candidata, 640×360 con movimiento reducido y terreno ya redondeado: ![7-2 compacto](7-2-candidato-640.webp)

## Pruebas focales

- `test_paraglider_visual.gd`: base GL 36/36 (comprobaciones originales, capturas publicadas solo 7-2). Candidato 56/56 a 60 Hz/1280×720 y 56/56 a 30 Hz/640×360 con movimiento reducido; GL compacto con 4 capturas: 60/60. Mismos cápsula y sensores, material `forest_explorer`, rodillas adelantadas, dos puntos de carga independientes, error 0,000 px de anclajes, punto superior calculado de la misma geometría, pausa, inversión de rumbo según velocidad, repliegue y reaparición. El test base de Alisol permanece vigente.
- `test_paraglider_v8_physics.gd`: 12/12 a 60 Hz y 12/12 a 30 Hz compacto. Con la misma aventura real y las mismas entradas y el mismo sistema de vuelo, se alterna exclusivamente selección visual anterior/V8 en instancias independientes. Se prueban las tres aventuras y ambos signos: Salto, inversión, Acción, dejar de mantener Salto y reabrir, con ascenso en corrientes. 1080 muestras pareadas a 60 y 540 a 30: error 0,0000 px en posición y velocidad, mismos estados, salud, saltos y colisiones, sustentación y fuerza de tormenta. Se aísla fauna para comparar físicamente las dos presentaciones; no sustituye pruebas de recorrido con fauna viva.

No se ha medido rendimiento en Android físico, no se declara 60 FPS reales por usar `--fixed-fps`. Se agrupan los haces de suspentes con `draw_multiline` para evitar repetir una llamada por cuerda. Pendientes: clip completo, pruebas de relación del ala nueva con los malvados y HUD extremo, 20:9/4:3, arte de vela definitivo y revisión final al disponer de ImageGen. Los controles y física no se han modificado; el nuevo rig no añade colisión. La carga raster futura debe realizarse sin afectar Coral ni Alisol.
