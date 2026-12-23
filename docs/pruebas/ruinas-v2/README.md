# Ruinas del Sol · segunda revisión integral

Alcance: las tres aventuras de Ruinas del Sol, no el jefe ni la campaña
restante. Base `f2a25b494c92c7a5039e77f40be47e929ac3af1d`, PR #16 ya
fusionada. Rama de trabajo `codex/gameplay-ruinas`, sin fusionar.
Inicio 22/12/2026 20:38 CET. Véase [encargo y plan previo](ENCARGO.md).
Este índice distingue pruebas hechas, comparaciones intermedias y validación
pendiente; las cifras de cada informe pertenecen a los SHA que indica.

## Requisitos de la especificación

| Criterio de [03-ruinas](../../specs/gameplay/03-ruinas.md) | Evidencia verificable |
| --- | --- |
| 3-1: polvo iluminado, símbolos gemelos, anticipar el siguiente giro; puerta con reflejo | `test_ruins_optical_physics` comprueba las tres orientaciones, previsión bloqueada/limpia, piedra física, receptor, pausa, rectificación desde el otro lado y puerta enclavada. [14 heliostatos históricos](heliostatos.md) y [corredores de luz](claridad-heliostatos.md) conservan IDs, tienen apoyos reales y no confunden un sol coleccionable con un receptor. |
| 3-2: dos reflectores, arena por turnos, nicho y elección por el lado libre; escarabajo exterior | `test_ruins_optical_physics` y `test_ruins_legacy_stress` prueban la arena real, sombra, oclusión, retorno y refugio, incluidas bandejas móviles y corredor bajo con margen físico. [Pesa opcional](../ruinas/v2-pesa-qa.md) y [fauna](../ruinas/fauna-segunda-revision.md) prueban que hay contrajuego visible y no castigo al quedar abajo. |
| 3-3: dos haces a distinta altura y contrapeso; fijar, soltar prematuramente, rectificar y ascender | Pruebas ópticas y de pirámide comprueban ambos haces independientes, caída prematura, luz cortada, enclavamiento, colisión sincronizada, contrapeso auxiliar, subida y descenso. [Pesa y contrapeso](../ruinas/v2-pesa-qa.md). |
| Tres experiencias diferentes, no un circuito repetido | [Seis sustituciones de recorrido](recorridos.md): pórtico y patio, cantera y contrafuerte, gradas y losa ascendente. Elecciones altas/bajas, retorno por apoyo real, cristal jugable opcional. Se conservan las cámaras históricas, pero el camino común deja de exigir las mismas maniobras. |
| Mandos clásicos, espejo y teclado; controles accesibles sin botones nuevos | [Cámara y táctil](../ruinas/camara-segunda-revision.md), [pulgar mantenido](tacto-continuo.md). Pruebas de pausa, cambio de tamaño, retorno de mover, hueco real sin falsa superficie, HUD pasivo compacto, señales sin depender sólo del color. La cruceta directa ofrece salto corto/largo real; el modo clásico conserva su toque de salto completo. |
| Arte original de remasterización, soportes anclados, lectura sin color, pausa/reducido | [Informe gráfico y paneles finales](arte.md), [seis recorridos reales](recorridos-capturas/), [heliostatos](heliostatos/), [capturas de cámara](../ruinas/camara-v2/), `test_ruins_presentation`. El material se reutiliza sin estirar las ilustraciones de personajes. No hay arte de otros juegos. |
| Preservar los 3/2/3 elementos de cada aventura, coleccionables, IDs y guardados, 3/4/5 especies, Escaral y otros mundos | `test_ruins_revision_scope` (407 comprobaciones por cadencia, 32 escenas), `test_campaign_pickup_routes`, `test_campaign_dynamics_contract`, `test_campaign_phase_switches`, `test_ruins_journey_routes`. Presupuesto 74/80/86 opcionales ≤100; tres llaves diferentes, dos faroles sin cura, tres claros, mismas especies/cantidades de fauna 25/19/20, secretos, tótems y jefe. |
| Rendimiento y reentrada sin quedarse trabado | [Transiciones reales](../ruinas/revision2-transiciones.md) y [retención de luz/arena](../ruinas/v2-retencion.md), `test_ruins_legacy_render_retention`. El conteo de dibujo y memoria bajo Compatibility software no es FPS de un móvil. |

## Checkpoints de trabajo (no APK final)

- 20:50 CET: `08d4a5e3f232442af5055b2ec43d71653b5bbdd6`. Diagnóstico y corrección de los rayos largos a través de roca y de las hojas de portón.
- 21:08 CET: `38e021ae34249497285d32481fd1a1a8f20752a0`. Core de mecanismos, rutas, cámara, fauna, presentación. [Workflow #387](https://github.com/RamonC5/juegoDiego/actions/runs/51157678927) **no genera APK**: Windows detectó 6 casos de apoyo recortado; Linux detectó una muestra de recogida que intentaba atravesar una puerta cerrada. Los resultados rojos se conservaron y se investigaron en la segunda iteración.
- 21:23 CET: `ad07a681566eb5a73d332c1e7b6d30303c93cb20`. Cámara, contrajuego, memoria y batching, pruebas adversarias de pesa y fauna. [Workflow #388](https://github.com/RamonC5/juegoDiego/actions/runs/51160655632) es un diagnóstico intermedio; no se entrega como compilación final.
- 21:46 CET: `7ce4925106708c4588018a1e19772ff8e5c3924b`. [Workflow #389](https://github.com/RamonC5/juegoDiego/actions/runs/51165841678) del cuarto checkpoint; suelo y losa visibles, firma de rayos dinámicos, retención y arte final, cinco premios centrales auditados. La siguiente iteración mejora la altura de los cinco relés de entrada, el margen del nicho y el recorrido de prueba del premio después del ascenso.
- **Congelación de producción 21:49 CET:** `9783722`, árbol Git de `game/` `4c02b98b6e9336b177a382d6794d7c631ddfc4fa`. A partir de aquí se completan pruebas, comparación y documentación; si se detecta un defecto real se registra y se vuelve a verificar. [Plano óptico elevado](altura-heliostatos.md), [lectura de relés y losa física](../ruinas/v2-reles-altos.md), [haces reducidos](../ruinas/v2-haces-retenidos.md), [ornamento fuera de cuadro](../ruinas/v2-ornamento-optico.md), [hallazgos de QA](../ruinas/revision2-focos-qa.md) y [cierre nativo Windows](windows-cierre.md).

## Verificación local sobre producción congelada

En la copia exacta `d1a6251` (árbol de juego congelado), se ejecutaron
30 suites del repositorio a cada cadencia: **4.112/4.112 a 30 y
4.112/4.112 a 60**, 8.224/8.224 comprobaciones y 60 procesos con exit 0.
Incluye contrato de campaña 173, ritmo 546, 32 escenas de alcance 407,
recogida 209, 147 secretos, 220 guardianes, 189 transportes,
333 encuentros, 169 cambios de fase, 162 heliostatos, 16 relés,
148 óptica, 103 estrés, 127 legado, 29 tolerancia, 158 cambios activos,
173 presentación, 70 avisos en carrera y otras pruebas de Ruinas a
cada cadencia. No se cuenta el mismo ensayo repetido aquí como una
sola prueba de dispositivo. El test de retención óptica se amplió
después a 68/68 en tres tamaños, sin cambio de producción.

Además:
- [UX final](../ruinas/camara-segunda-revision.md): 4.818 aserciones
  oficiales más 360 focales de los cinco premios reubicados; todos
  visibles en 1200 y 640, normales/espejo y teclado.
- [Pulgar mantenido](tacto-continuo.md): 284/284 en dos viajes vivos
  completos, ventana de ocho ticks, salud 3/3 e inmunidad 0 en las
  seis aventuras; conserva pausa, premios, llaves, faroles y Escaral.
- [Cruceta y luz](recorridos.md): 150/150 y 153/153 con salto corto/largo
  real en ambos recorridos; auditoría de haces a lo largo de toda ruta
  140/140 y 144/144, cinco premios 33/33 ambas, barridos de arena y
  contrapesos 42/42 ambas. El recorrido completo visual en Compatibility
  obtuvo 161/161 y 165/165, con 16 capturas auténticas desde el spawn.
- [Estaciones y acabado final](arte.md): producción congelada, 24
  capturas / 56/56 comprobaciones, arte173/173 y retención27/27 ambas,
  pintura de estaciones históricas comparada −14,23% llamadas de dibujo
  en los siete instantes emparejados de tolvas/cestas (no FPS físico).
  El nuevo material granular añade 0,703 MiB al estar en Ruinas y se
  libera al volver al mapa. Los 30 fotogramas de relés elevados
  comprueban 5 recepciones y 2 portones en tres resoluciones con salud3.

Los recuentos se presentan por suite para no confundir muchas
verificaciones instrumentales con minutos de juego humano. Cada informe
contiene comandos, escenarios y límites. No se oculta la excepción
nativa anterior al parche de cierre ni la derrota del conductor bruto
al ignorar avisos: las reproducciones y correcciones se conservan.

## Límites y entrega

Las pruebas a `--fixed-fps 30/60` son cadencias del motor automatizado.
No constituyen un test de rendimiento en un dispositivo real ni una
prueba humana de primera partida. La ruta bruta automatizada no lee los
avisos: puede recibir daño; la pasada de contrajuego lee visualmente el
patrón y muestra una ruta segura sin cambiar hitbox, salud, invulnerabilidad
o controles de producción. Se conservan los resultados rojos como evidencia.
La validación de Windows/Android y el enlace de descarga se añadirán sólo
para el árbol exacto de la PR cuando se hayan verificado. La PR de arnés
Windows #17 es independiente y no se fusiona como parte de este encargo.
