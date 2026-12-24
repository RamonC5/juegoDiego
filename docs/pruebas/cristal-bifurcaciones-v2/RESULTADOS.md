# Cristal V2 — Dos subaventuras en cada aventura

Base exacta `cc2ffd2` (24/12/2026). Cada fase tiene un tramo independiente nuevo de 3330/4080/3880 px, no sólo una cornisa alternativa. Se sustituyen las extensiones V1 de una sola altura, se conservan las seis cámaras históricas pequeñas. El macizo de cristal divide físicamente el suelo elevado y el techo de la galería inferior, con canto irregular ilustrado y colisión propia. La geoda existente de 5-2 y 5-3 se convierte en ascensor de acceso a la subaventura alta, mientras que abajo hay obstáculos reales y pasos agachados.

## Recorridos de las dos alternativas con fauna viva

Godot 4.7.2, entrada táctil normal/compacta con espejo, audio silenciado, instanciación desde el selector real. Cada rama se recorre en su propia escena con vida y enemigos originales: colocación diagnóstica inicial exclusivamente en el cruce compartido, sin teletransporte durante el trayecto. Se verifican ambos territorios, vida, contacto y reacción del enemigo de la rama elegida, cero objetivo/ataques de la otra rama durante el recorrido central y cero cambio de carril antes de superar el canto final. Los dos ascensos de geoda se producen mediante contacto físico y el túnel se cruza agachado bajo el cuerpo sólido. Sin máscara, curación ni cámara manipuladas para ganar.

| Configuración táctil | Comprobaciones | Tránsitos | Corazones al llegar (orden 5-1 baja/alta, 5-2 baja/alta, 5-3 baja/alta) |
| --- | ---: | ---: | --- |
| 60 pasos físicos, 1200×540 | 84/84 | 6/6 | 3, 2, 3, 3, 3, 2 |
| 30 pasos físicos, 1200×540 | 84/84 | 6/6 | 3, 2, 1, 3, 3, 1 |
| 30 pasos físicos, 640×360 espejo | 84/84 | 6/6 | 3, 2, 1, 3, 3, 2 |
| 60 pasos físicos, 640×360 espejo | 84/84 | 6/6 | 3, 2, 2, 3, 3, 3 |

**336/336**, 24 cruces completos de los nuevos tramos con fauna viva. Las pruebas iniciales detectaron el problema de poder pisotear un volador bajo techo y de ser expulsado de la recepción demasiado pronto por un volador; se trasladó la Prismaleta de 5-1 a la galería alta y se seleccionaron guardias de suelo que pueden pisotearse en el túnel, así como Resonajo de suelo en 5-3 alto. Una caída tras superar el extremo completo del macizo puede aterrizar directamente en suelo común; no obliga a pisar todos los peldaños de bajada. En 30 pasos se termina en ocasiones con un solo corazón; no se ha medido la dificultad por un niño.

Reproducción:

```sh
CRISTAL_FORK_TICKS=60 godot --headless --audio-driver Dummy --path . --fixed-fps 60 --script tools/tests/test_crystal_campaign_forks.gd
CRISTAL_FORK_TICKS=30 godot --headless --audio-driver Dummy --path . --fixed-fps 30 --script tools/tests/test_crystal_campaign_forks.gd
CRISTAL_FORK_TICKS=60 CRISTAL_TOUCH_COMPACT=1 CRISTAL_TOUCH_MIRROR=1 godot --headless --audio-driver Dummy --path . --fixed-fps 60 --script tools/tests/test_crystal_campaign_forks.gd
CRISTAL_FORK_TICKS=30 CRISTAL_TOUCH_COMPACT=1 CRISTAL_TOUCH_MIRROR=1 godot --headless --audio-driver Dummy --path . --fixed-fps 30 --script tools/tests/test_crystal_campaign_forks.gd
```

## Conservación de la campaña

- Manifiestos base/candidata: conjuntos exactos de ID de piezas opcionales y posiciones respectivas de tres llaves, dos faroles, portón y descriptor/ubicación de secretos idénticos por fase. Se mantiene la cantidad de 74/80/86 piezas. La selección de rama no se añade a los guardados.
- Censo de instancias: 11→14, 14→17, 15→18; se mantienen todos los índices históricos de enemigo y las 3/4/5 especies. Una plaza histórica por fase se reasigna al territorio que le corresponde, y tres nuevas se distribuyen entre ambas ramas. No se repiten ni duplican enemigos de un carril en el otro.
- `test_world_05_routes.gd` recorrido de principio a fin por el túnel: 147/147. Por la galería alta, `CRISTAL_ALTERNATE=1`: 168/168. Ambos a 60 pasos físicos con fauna aislada en el recorrido completo, tras haber verificado combate vivo por separado en los tramos nuevos. En los dos recorridos se cruzan los mecanismos previos/posteriores, se guardan las dos veces, se reúnen tres llaves, se atraviesa el portón, persisten las victorias tras recarga y se abre Amatista en el selector. Tiempo simulado baja 179.1/222.8/285.5 s y alta 184.8/241.1/319.2 s, no es tiempo humano.
- `test_crystal_fauna_safety.gd`: candidata 167/169; base exacta cc2ffd2 149/151, mismos dos fallos en onda Pulsarra fuera del nuevo tramo («huir de la onda ya emitida conserva tres corazones y supera 110px» y «permanecer dentro de la onda emitida cuesta un corazón»). No se declara resuelto ni se atribuye al nuevo trabajo un fallo preexistente. Se conserva el resto de las pruebas, adaptando sólo la afirmación de censo a los nuevos refuerzos territoriales.

## Arte y cámara

Comparación real GL Compatibility, Mesa llvmpipe 4.5: 6 capturas de la base exacta y 12 de la candidata, muestras de ambas galerías en 1280×720 y 640×360 (espejo). Punto bajo de comparación A/B a misma resolución y posición (no un mockup); pares de subaventuras muestran ambas alturas reales de la candidata. Materiales originales de la remasterización 0.45 y canto irregular con colisión; las capturas pueden mostrar los avisos narrativos/colección preexistentes, no se añaden carteles. No se ha generado una ilustración raster nueva.

| Fase | Base frente al nuevo túnel (1280×720) | Dos subaventuras de V2 (640×360) |
|---|---|---|
| 5-1 | [Comparación](5-1-tunel-AB.webp) | [Dos galerías](5-1-dos-subaventuras.webp) |
| 5-2 | [Comparación](5-2-tunel-AB.webp) | [Dos galerías](5-2-dos-subaventuras.webp) |
| 5-3 | [Comparación](5-3-tunel-AB.webp) | [Dos galerías](5-3-dos-subaventuras.webp) |

Script de captura: `godot --path . --rendering-method gl_compatibility --fixed-fps 60 --script tools/tests/capture_crystal_campaign_forks.gd -- /ruta/resultados`. Para comparar la copia exacta de base, usar `CRISTAL_V2_CAPTURE_LANE=bajo` y la misma sonda externa.

Pendientes: partida completa con combate vivo de principio a fin en los seis itinerarios, control humano de 10 años y dispositivos físicos Android/Windows; tiempo de fotograma y rendimiento real. Los 336 checks focales sí incluyen combate real en las dos ramas de cada fase y cuatro configuraciones.
