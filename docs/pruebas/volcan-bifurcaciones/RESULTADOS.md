# Volcán · Bifurcaciones de fundición

Base `a888b5c`, especificación [08-Volcán](../../specs/gameplay/08-volcan-bifurcaciones.md). Nueve decisiones físicas (tres por aventura), sin conectar orillas de lava por encima de las válvulas. Cornisas ancladas al banco seco, 3 elevadores de vapor por contacto y 3 planchas con hundimiento físico de hasta 38 px. Rutas bajas conservadas; 3 premios históricos altos por fase, sin aumentar la colección. Encuadre vertical amortiguado que enseña el apoyo inferior durante el descenso, sin modificar cámara de puentes ni otros mundos.

## Prueba jugable

Godot 4.7.2 Linux; controlador táctil desde el claro anterior al desvío, sin reposicionar al héroe durante un tramo. Los cuatro ensayos geométricos aíslan fauna pero mantienen colisiones del escenario y daño ambiental. En las dos muestras vivas de la decisión central de cada aventura se mantienen enemigos, colisiones y daño del juego. En ambas rutas de esas muestras se llega con tres corazones. Se comprobó el contacto real con cada una de las 36 repisas, elevación del pistón, deformación física de la plancha, pausa, reposición desde el farol, visibilidad del cuerpo y reencuentro.

| Focal | 30 Hz | 60 Hz |
|---|---:|---:|
| Normal, geometría | 102/102 | 102/102 |
| Compacto (640×360), espejo, geometría | 102/102 | 102/102 |
| Muestra viva | 42/42 compacto | 42/42 normal |

**492/492** comprobaciones focales. `test_volcan_reactive_live_crossings.gd` 14/14 cruces de puentes con fauna viva (60 Hz) y `test_world_08.gd` 110/110 (recorrido principal, válvulas, tres llaves, dos faroles, portón y acceso a Calderón). No equivale a partida completa escogiendo todas las nuevas ramas con fauna viva ni a medición de FPS o prueba humana en Android.

Reproducir focal: Godot --headless --audio-driver Dummy --path . --fixed-fps 30 --script tools/tests/test_volcan_campaign_forks.gd -- --ticks=30 --compact. Repetir 60, normal y añadir --live para muestra con fauna. La suite principal es manual.

## Capturas reales Compatibility

Cada aventura muestra el banco y la cornisa en modo compacto, más el apoyo alto en 1280×720. Se inspeccionaron 12 encuadres; las capturas guardadas se comprimen únicamente para documentación. Arte raster original 0.45, postes de acero articulados y textura de roca/metal existente, sin crear recursos externos.

| Fase | Banco base 640 | Banco nuevo 640 | Cornisa 640 | Cornisa 1280 |
|---|---|---|---|---|
| 8-1 | [base](8-1-640-base.webp) | [bajo](8-1-640-bajo.webp) | [alto](8-1-640-alto.webp) | [alto HD](8-1-1280-alto.webp) |
| 8-2 | [base](8-2-640-base.webp) | [bajo](8-2-640-bajo.webp) | [alto](8-2-640-alto.webp) | [alto HD](8-2-1280-alto.webp) |
| 8-3 | [base](8-3-640-base.webp) | [bajo](8-3-640-bajo.webp) | [alto](8-3-640-alto.webp) | [alto HD](8-3-1280-alto.webp) |

Pendiente: partida humana, teléfono físico y Windows; ensayo completo de rutas nuevas combinadas con toda la aventura.
