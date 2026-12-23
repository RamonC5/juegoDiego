# QA independiente de los portones

Godot 4.7.2 estable, Linux x86_64, audio Dummy, headless. Base `74d5c7bd60ec57345044012be9d9acd6fbb8deb7`: las 24 metas abrían al recoger tres llaves; un sensor de proximidad podía completar. Se conserva ese contrato exclusivamente en el banco de práctica ajeno a la campaña publicada. Las 24 aventuras reales usan ahora inserción y travesía independientes.

## Ejecución reproducible

Desde el repositorio importado, con un perfil temporal distinto por ejecución (Windows se ejecuta en Actions):

```bash
for fps in 30 60; do
  for suite in test_exit_gate_key_states test_exit_gate_physical_crossing test_exit_gate_insert_actions; do
    XDG_DATA_HOME="$(mktemp -d)" "$GODOT_BIN" --headless --audio-driver Dummy --path . \
      --fixed-fps "$fps" --script "tools/tests/$suite.gd"
  done
done
```

La matriz utiliza 27 estados válidos por portón (cada llave ausente, recogida o insertada), y seis órdenes distintos por portón. Prepara la disponibilidad del inventario para cubrir exhaustivamente identidades; nunca asigna directamente una inserción, una apertura ni una victoria. Las inserciones provienen de pulsaciones y del contacto confirmado por la pieza de la mano. El banco de cruce recoge las 72 llaves mediante contacto en sus plazas reales y prueba colisión, apertura física, pausa, avance, persistencia y siguiente destino. Sus posiciones iniciales locales no constituyen una partida completa.

| Prueba | 30 FPS | 60 FPS |
|---|---:|---:|
| `test_exit_gate_key_states` | [6457/6457, 648 estados y 144 órdenes, 80 s reales](evidencia/qa-matriz-30.log) | [6457/6457, 648 estados y 144 órdenes, 93 s reales](evidencia/qa-matriz-60.log) |
| `test_exit_gate_physical_crossing` | [697/697, 24/24 salidas](cruce-30.log) | [697/697, 24/24 salidas](cruce-60.log) |
| `test_exit_gate_insert_actions` | [86/86](evidencia/qa-accion-30.log) | [86/86](evidencia/qa-accion-60.log) |

[Tiempos de pared de la matriz](evidencia/qa-matriz-tiempos.log): 80 s y 93 s en esta máquina. El límite CI de 720 s por suite deja margen amplio sin reintentar ni ignorar fallos.

En cada primera aventura se prueba el rechazo de señales falsas, teletransporte, sobrevuelo, reversión y cruce en sentido contrario. En el cruce positivo, los tres encajes están completos, las hojas ceden a la cápsula real y se emite una sola victoria. Los 24 cruces conservan los tres corazones. La prueba de montura mantiene pulsado avanzar desde el último encaje, espera al vano físicamente suficiente para Ramón, conserva la montura y exige que salga toda su silueta. No altera máscaras ni quita enemigos. El banco de teclas/tacto verifica Acción iniciada fuera de alcance, tecla mantenida sin repetición, pausa, foco, retroceso, daño, muerte antes/durante apertura, recuperación de farol, reinicio, pieza sostenida, giro y encaje en la mano (≤2 px), móvil 640×360 con controles invertidos, controles normales, nado y exclusión de los ocho jefes y del prólogo. El caso de nado ubica **un portón de ensayo en un volumen Coral existente**, ya que las salidas reales de Coral se encuentran en seco; conserva el controlador del agua y recibe el gesto táctil real, no finge una salida publicada en el mar.

## Regresiones a 60 FPS

Los guiones preexistentes mantienen sus condiciones de progresión, saltos, llaves, faroles, enemigos y resultados. Se cambian las expectativas antiguas de autoapertura por la secuencia de entradas que exige la nueva spec. Las rutas que originalmente aislaron el combate siguen aislándolo; no se usan como prueba de dificultad ante fauna activa. En el ensayo histórico `forest_mechanics.tres` se conserva la puerta antigua porque no pertenece a la campaña publicada.

| Suite | Resultado |
|---|---:|
| [`test_biome_solhielo`](evidencia/qa-rutas-60/test_biome_solhielo.log) | 113/113 |
| [`test_boss_arsenal`](evidencia/qa-rutas-60/test_boss_arsenal.log) | 260/260 |
| [`test_bridges`](evidencia/qa-rutas-60/test_bridges.log) | 55/55 |
| [`test_campaign_replay`](evidencia/qa-rutas-60/test_campaign_replay.log) | 47/47 |
| [`test_coral_level_01`](evidencia/qa-rutas-60/test_coral_level_01.log) | 32/32 |
| [`test_coral_level_02`](evidencia/qa-rutas-60/test_coral_level_02.log) | 31/31 |
| [`test_coral_level_03`](evidencia/qa-rutas-60/test_coral_level_03.log) | 32/32 |
| [`test_coral_ocean_route`](evidencia/qa-rutas-60/test_coral_ocean_route.log) | 59/59 |
| [`test_forest`](evidencia/qa-rutas-60/test_forest.log) | 66/66 |
| [`test_forest_campaign_acceptance`](evidencia/qa-rutas-60/test_forest_campaign_acceptance.log) | 176/176 |
| [`test_forest_canopy_keys`](evidencia/qa-rutas-60/test_forest_canopy_keys.log) | 43/43 |
| [`test_forest_level_02`](evidencia/qa-rutas-60/test_forest_level_02.log) | 72/72 |
| [`test_forest_level_03`](evidencia/qa-rutas-60/test_forest_level_03.log) | 75/75 |
| [`test_forest_route`](evidencia/qa-rutas-60/test_forest_route.log) | 35/35 |
| [`test_route_pacing`](evidencia/qa-rutas-60/test_route_pacing.log) | 546/546 |
| [`test_solar_pyramid_routes`](evidencia/qa-rutas-60/test_solar_pyramid_routes.log) | 94/94 |
| [`test_tuti_objectives`](evidencia/qa-rutas-60/test_tuti_objectives.log) | 345/345 |
| [`test_world_03_routes`](evidencia/qa-rutas-60/test_world_03_routes.log) | 107/107 |
| [`test_world_03_traverse`](evidencia/qa-rutas-60/test_world_03_traverse.log) | 23/23 |
| [`test_world_04`](evidencia/qa-rutas-60/test_world_04.log) | 76/76 |
| [`test_world_05_routes`](evidencia/qa-rutas-60/test_world_05_routes.log) | 142/142 |
| [`test_world_06_routes`](evidencia/qa-rutas-60/test_world_06_routes.log) | 47/47 |
| [`test_world_07_routes`](evidencia/qa-rutas-60/test_world_07_routes.log) | 85/85 |
| [`test_world_08`](evidencia/qa-rutas-60/test_world_08.log) | 110/110 |
| **Total de aserciones, no número de partidas** | **2671/2671** |

La primera pasada reveló dos problemas de preparación del banco: una plataforma previa unidireccional de Pantano 6-1 aparecía como solape en la consulta genérica de formas aunque el personaje podía pasar por debajo; se filtró exclusivamente esa cara no bloqueante. Bosque 1-1 llega realmente a una rama a una cota superior al terminal; el conductor ahora baja andando por el borde de llegada y regresa físicamente al cierre. No se modifica la geometría, máscaras ni enemigos para que una prueba pase. Se corrigieron los bancos históricos para no exigir nueva funcionalidad fuera de las 24 aventuras. Una ejecución simultánea de rejuego fue interrumpida por el host (137, antes de terminar); la repetición secuencial produjo 47/47. Las cifras de la tabla son las ejecuciones finales válidas, sin esconder esos incidentes.

La CI ejecuta las cinco suites focales (matriz, cruce, entradas, cámara y arte) en Linux y Windows a ambas cadencias para la rama de portones; el retorno al mapa se comprueba en Linux 60, y la validación del APK comprueba los 24 perfiles empaquetados. La protección focal de cruce/entradas permanece en main. No son pruebas en el teléfono del usuario ni una partida de una persona; la ejecución nativa de Windows, la exportación APK y el emulador deben confirmarse por Actions antes de afirmar sus resultados.
