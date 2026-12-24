# Costa de Coral · bifurcaciones 24/12/2026

Base `a888b5cda98320cb51771cfc34748ab7e3c86765`, Godot 4.7.2 oficial Linux Compatibility. [Spec previa](../../specs/gameplay/02-coral-bifurcaciones.md). Las dos alternativas se añaden en las tres aventuras normales: 46 apoyos reales (43 estáticos con contorno pintado y 3 barcas con transporte físico por el peso), seis ensenadas con entrada común, dos medios y salida común. Se conservan las playas, pozas, corrientes, pecios, fauna y misiones V9. No se modifican Corazán, otros mundos, inventario ni guardado.

## Decisiones de recorrido y prueba focal

`tools/tests/test_coral_bifurcations.gd` abre las escenas públicas de las tres aventuras, coloca **sólo al inicio** en la misma orilla con `respawn`, y recorre el resto mediante las entradas existentes de Diego, sin desplazamiento directo ni invulnerabilidad, con toda la fauna en su estado normal. Se contabilizan contactos de piso con cada apoyo nuevo en la opción aérea, profundidad real y salidas secas en la acuática, llaves/faroles inalterados y cápsula real reducida 2 px consultada contra los sólidos nuevos. Las pruebas táctiles en compacto se realizan en una instancia nueva con fauna aislada y toques/arrastres de dos dedos reales del motor (sin atribuir experiencia de usuario de teléfono).

| Aventura · plaza | Superficie (60 Hz, s) | Buceo real (60 Hz, s húmedos) | Superficie (30 Hz, s) | Buceo real (30 Hz, s húmedos) |
|---|---:|---:|---:|---:|
| 2-1 Bajío de abanicos | 17,60 | 17,08 | 17,37 | 16,40 |
| 2-1 Escollera segunda cala | 11,03 | 9,93 | 11,00 | 9,80 |
| 2-2 Rada astillero | 17,90 | 21,75 | 17,77 | 21,77 |
| 2-2 Costillas pecio | 20,12 | 28,03 | 19,97 | 27,77 |
| 2-3 Escarpa espuma | 18,20 | 26,67 | 18,07 | 35,53 |
| 2-3 Remanso faro | 17,35 | 16,97 | 17,37 | 17,23 |

- **60 Hz normal, fauna viva:** 49/49 comprobaciones, 12/12 cruces, 13.916 muestras físicas contra nuevos apoyos, cero penetraciones. Todos vivos, 11 cruces con tres corazones y uno (buceo rada) con dos.
- **30 Hz compacto, espejo, fauna viva:** 73/73 comprobaciones (incluye sonda táctil independiente descrita), 12/12 cruces, 7.185 muestras contra nuevos apoyos, cero penetraciones. Todos vivos, 10 con tres corazones y dos buceos con dos (costillas y escarpa).
- Dos cruces por plaza no equivalen a 12 partidas completas; los ensayos de referencia V9 de principio a portón se detallan aparte. Las duraciones de las ramas no sirven para calcular el reparto temporal de toda la fase.
- Diseño previo ajustado tras observar que una cubierta baja estrangulaba la cápsula en el descenso de la playa. Las primeras y últimas repisas se elevan 80 px respecto a orilla, dejando espacio bajo ellas. La salida por brazada junto a apoyos bajos conserva la mecánica anterior. El pecio de carga se rodea por su pasadizo inferior real; el segundo pecio ofrece un estrato superior sumergido; remanso tiene una opción profunda adicional, no obligatoria.

## Integridad de fauna y misión

A/B de los recursos reales en mismo Godot: igualdad exacta del array `DEFINITION.enemy_spawns`, slots de especie, posiciones y elenco de depredadores. Censos: 49+8, 42+12 y 39+9. La instalación de bifurcaciones se realiza **después** de seleccionar y crear las plazas originales de fauna, no se recompone el reparto global por las cubiertas nuevas. Verificación de alcance de campaña 262/262 por integración. La fauna viva sigue viendo/alcanzando Diego y las colisiones nuevas no son inmunidad.

En la prueba de campaña 2-3 se detectó una penetración transitoria (11 muestras, hasta x22383 / pie y945) al encajarse Diego contra un bloque original de x22340, y=930 por fauna móvil desde arriba. La geometría está fuera de ambas bifurcaciones y era idéntica en base/candidato, pero las entradas/tiempos nuevos expusieron el problema. No se excluyeron muestras ni se tocaron los controles de Diego para ocultarlo. Se corrigió localmente en `coral_enemy.gd`: oposición física recíproca exclusivamente entre criatura móvil de Coral y Diego si comparten agua en las aventuras V9 con bifurcaciones. La máscara del jugador, contacto, daño, impulso, velocidades y temporizadores no cambian. Pruebas posteriores confirmaron la ruta completa 2-3 dos veces, cero muertes y cero penetraciones, así como **132/132** de `test_coral_v9_fauna_motion.gd` a 60 Hz (ataques, defensas, persecución, rodada, peces saltadores, escape y combate real). El catálogo antiguo con coordenadas V8 no se usa como referencia V9: las plazas fueron reemplazadas en V9.

## Ruta de referencia completa V9 · 60 Hz, fauna viva

Medición original de `test_coral_v9_route.gd` sin cambiar el clasificador: selector→3 llaves→dos faroles→cruce real portón→guardado. Los porcentajes admiten elecciones distintas; las ramas nuevas no imponen el 60/40. El tiempo de intentos fallidos no se agrega a la ruta resuelta.

| Fase | Prueba | Tiempo activo | Superficie · nado | Inmersiones con vuelta | Muertes | Penetraciones |
|---|---:|---:|---:|---:|---:|---:|
| 2-1 | 23/23 | 253,78 s | 61,52% · 38,48% | 6 | 1 | 0 |
| 2-2 | 21/21 | 245,17 s | 56,89% · 43,11% | 6 | 0 | 0 |
| 2-3 | 23/23 (dos ejecuciones) | 224,98 s | 63,52% · 36,48% | 4 | 0 | 0 |

## Comparativas gráficas

12 pares A/B al encuadre idéntico: seis plazas a 1280×720 y 640×360. Base artística: checkout anterior a la instalación de bifurcaciones, con el mismo `coral_stage.gd` (SHA-256 `5b3123f9a5b33514a0d211e2b066b79da0e58b078c8f96fe2b16426b6de63778`). Herramienta reproducible `tools/tests/capture_coral_bifurcations.gd`, render real GL Compatibility/llvmpipe 4.5 en Xvfb TCP local. Inspección visual detectó arcos procedimentales demasiado cuadrados y cascos aparentando flotar por encima del mar: reemplazados por pilares raster de arrecife, escalados uniformemente y anclados al lecho; cascos sólo a cota de flotación. No se redibujan assets, ni se afirma generación nueva. Ejemplos: [2-1 1280](capturas/2-1-bajio_abanicos-1280.webp), [2-2 1280](capturas/2-2-rada_astillero-1280.webp), [2-3 640](capturas/2-3-remanso_faro-640.webp). La cámara editorial centra la decisión y no mide seguimiento real o FPS. Capturas diagnósticas de entrada, no una partida completa.

## Reproducción focal (manual)

- `godot --headless --path . --fixed-fps 60 --script tools/tests/test_coral_bifurcations.gd -- --ticks=60 --live`
- `godot --headless --path . --fixed-fps 30 --script tools/tests/test_coral_bifurcations.gd -- --ticks=30 --compact --live --touch`
- `SUPER_DIEGO_TEST_CORAL_OCEAN=3 godot --headless --path . --fixed-fps 60 --script tools/tests/test_coral_v9_route.gd -- --ticks=60`
- `godot --headless --path . --fixed-fps 60 --script tools/tests/test_coral_v9_fauna_motion.gd -- --fps=60`

No se ha probado teléfono físico, usuario infantil humano, FPS real, sonido ni nueva exportación Android en este lote independiente. CI sigue manual para pruebas amplias y será integrada por el responsable de campaña.
