# QA de composición: portones + main con fauna v2 y cierres de Ruinas

Combinación local de PR21 `140b87cb524098c456e8c7c90175c01efc122eaa` (árbol `9b409706aeddca1175899f947b23e95b61adb28f`) con main `976f0387bb5cd38b969b0586c7e7c23624ee158d`. Godot 4.7.2 Linux x86_64, headless, audio Dummy, perfil temporal independiente por proceso. Ejecuciones secuenciales. No se repite la matriz de 648 estados: `git diff` demuestra que el núcleo de los portones, el controlador de Diego, el conductor de cierre y el guion de matriz son idénticos a PR21, cuya [matriz completa](qa.md) pasó a ambas cadencias. Sí se repiten las travesías, la entrada contextual y la inteligencia/alcance del Bosque en el proyecto combinado.

## Aislamiento: diagnóstico y contraste real

La [primera ejecución sin adaptar la referencia histórica](evidencia/combinacion-main/scope-antes-delta-60-diagnostico.log) devolvió **39 diferencias de 636 comprobaciones**, salida 1, sin error de motor. Las 24 correspondían a `static_geometry_digest` (portones nuevos); dos a `route_digest` en 1-2 y 1-3 (última raíz), una al `fauna_digest` de 1-3 y las otras doce a los hashes de fauna/perfil de combate de las seis aventuras de Coral/Ruinas. No se consideraron éxitos ni se omitieron sin contraste.

El integrador comparó por separado el runtime de PR21 antes de la fusión y las filas completas de enemigos del main con fauna v2. La [referencia adicional](../../../tools/tests/fixtures/forest_fauna_v2_portones_delta.json) conserva el inventario histórico: los 39 campos modificados coinciden con la revisión de portones, la geometría efectiva de los 24 vanos coincide con PR21 aislada y se recomputan ocho límites territoriales en la combinación. Únicamente `copas_porton_15` y `raices_porton_15` cambian de posición de `meta−30` a `meta−350` (−320 px); identidad de ambas raíces, dianas y altura preservadas. Las ocho reservas son Lengüín #51 de 1-2, Avellanín #51 de 1-3, índices #24/#25/#21 de Coral y #22/#15/#16 de Ruinas. Solo se acorta el borde derecho físico de la última plaza, según su alcance de ataque y posición; la prueba reconstruye las filas esperadas de todas las criaturas, no cambia su aparición, anatomía ni diseño, ni declara una inmunidad global. Se mantienen los checks de las 32 escenas de referencia y se añade verificación de las filas territoriales, incluida la fauna sin modificación. El presupuesto usa el alcance real de la revisión v2 (la prueba física confirma sus cinco especies y tallas) y la duración/velocidad de los proyectiles antiguos; estar en el cierre no se convierte en invulnerabilidad de Diego.


Límites de la única diferencia territorial admitida, antes → después (píxeles de mundo):

| Fase · plaza (especie) | Presupuesto de ataque (px) | Patrulla derecha (px) | Persecución derecha (px) | Dominio derecho (px) |
|---|---:|---:|---:|---:|---:|
| 1-2 · #51 (lenguin) | 143 | 71420 → 71420 | 72030 → 71517 | 72054 → 71517 |
| 1-3 · #51 (avellanin) | 337 | 71420 → 71323 | 72030 → 71323 | 72059 → 71323 |
| 2-1 · #24 (pinzamarea) | 105 | 63315 → 63290 | 63795 → 63290 | 63821 → 63290 |
| 2-2 · #25 (erifaro) | 105 | 52470 → 52455 | 52960 → 52455 | 52987 → 52455 |
| 2-3 · #21 (erifaro) | 105 | 52785 → 52630 | 53135 → 52630 | 53162 → 52630 |
| 3-1 · #22 (dunizco) | 141 | 47085 → 47014 | 47525 → 47014 | 47555 → 47014 |
| 3-2 · #15 (dunizco) | 141 | 46825 → 46754 | 47265 → 46754 | 47295 → 46754 |
| 3-3 · #16 (dunizco) | 141 | 46750 → 46679 | 47190 → 46679 | 47220 → 46679 |

## Resultados focales de la combinación

| Suite | 30 FPS | 60 FPS |
|---|---:|---:|
| `test_exit_gate_physical_crossing` | [697/697 · 24/24 salidas](evidencia/combinacion-main/test_exit_gate_physical_crossing-30.log) | [697/697 · 24/24 salidas](evidencia/combinacion-main/test_exit_gate_physical_crossing-60.log) |
| `test_exit_gate_insert_actions` | [86/86](evidencia/combinacion-main/test_exit_gate_insert_actions-30.log) | [86/86](evidencia/combinacion-main/test_exit_gate_insert_actions-60.log) |
| `test_forest_combat_profiles` | [1273/1273](evidencia/combinacion-main/test_forest_combat_profiles-30.log) | [1273/1273](evidencia/combinacion-main/test_forest_combat_profiles-60.log) |
| `test_forest_physical_reach` | [278/278](evidencia/combinacion-main/test_forest_physical_reach-30.log) | [278/278](evidencia/combinacion-main/test_forest_physical_reach-60.log) |
| `test_forest_fauna_v2_crossings` | [43/43 · 7/7 cruces](evidencia/combinacion-main/test_forest_fauna_v2_crossings-30.log) | [43/43 · 7/7 cruces](evidencia/combinacion-main/test_forest_fauna_v2_crossings-60.log) |
| `test_forest_fauna_v2_decisions` | [334/334](evidencia/combinacion-main/test_forest_fauna_v2_decisions-30.log) | [334/334](evidencia/combinacion-main/test_forest_fauna_v2_decisions-60.log) |
| `test_exit_gate_camera_scope` | [963/963](evidencia/combinacion-main/test_exit_gate_camera_scope-30.log) | [963/963](evidencia/combinacion-main/test_exit_gate_camera_scope-60.log) |
| `test_camera_reversal` | [134/134](evidencia/combinacion-main/test_camera_reversal-30.log) | [134/134](evidencia/combinacion-main/test_camera_reversal-60.log) |
| `test_forest_fauna_v2_scope` · con delta exacto | [719/719](evidencia/combinacion-main/test_forest_fauna_v2_scope-30.log) | [719/719](evidencia/combinacion-main/test_forest_fauna_v2_scope-60.log) |
| `test_exit_gate_forest_terminal_live` · prueba focal del integrador | [22/22](evidencia/combinacion-main/live-forest-terminal-30.log) | [22/22](evidencia/combinacion-main/live-forest-terminal-60.log) |

Las 24 metas locales se resuelven recogiendo las llaves físicamente, introduciéndolas por Acción y atravesando la hoja abierta con los tres corazones. Las 86 maniobras de entrada contextual incluyen contacto de mano/llave, pausa, daño, recuperación, teclado y gestos táctiles, montura, nado de ensayo, y exclusión de prólogo/jefes. Las siete lianas obligatorias del Bosque se cruzan físicamente con fauna activa, sin daño ni máscaras artificiales; la matriz de decisiones usa mandos clásicos en normal a 60 y táctil compacto invertido a 30. El banco focal no equivale a una partida humana completa.


La prueba del integrador [suite versionada](../../../tools/tests/test_exit_gate_forest_terminal_live.gd) parte de una plaza local con la raíz previa preparada por `restore_state` y las llaves mediante el callback normal (no constituye una recogida física de todo el recorrido). El malvado real ve a Diego y fija el ataque, con 0,103 s restantes antes de disparar. Diego se retira mediante controles físicos, entra en el claro, espera cinco segundos y realiza los tres encajes y el cruce sin daño, sin modificar sus máscaras ni asegurar inmunidad. En ambos ritmos se midió el máximo de Lengüín a `meta−489,86 px` (límite `−393`) y Avellanín a `meta−587,85 px` (límite `−587`). La avellana real llegó como máximo a `meta−476`, fuera del umbral `meta−200`; salud de entrada y salida 3/3 en ambos encuentros. Este es un contraste físico adicional a la fórmula territorial y no una prueba de una partida completa. Reproducir desde el proyecto importado con un perfil temporal: `GODOT_BIN --headless --audio-driver Dummy --path . --fixed-fps 30 --script tools/tests/test_exit_gate_forest_terminal_live.gd` (también a 60). La suite versionada verifica además la persistencia de la victoria en perfil aislado.

[Registro de salidas de procesos y duración](evidencia/combinacion-main/resultados-procesos.log); el scope a 30 tardó 16 s reales. La ejecución a 60 y el encuentro vivo se contrastaron además en los registros del integrador.

## Rutas y cierres de escena

| Suite | 60 FPS |
|---|---:|
| `test_tuti_objectives-60` | [345/345](evidencia/combinacion-main/test_tuti_objectives-60.log) |
| `test_forest_campaign_acceptance-60` | [176/176](evidencia/combinacion-main/test_forest_campaign_acceptance-60.log) |
| `test_solar_pyramid_routes-60` | [94/94](evidencia/combinacion-main/test_solar_pyramid_routes-60.log) |
| `test_world_03_routes-60` | [107/107](evidencia/combinacion-main/test_world_03_routes-60.log) |
| `test_world_03_traverse-60-phase1` | [23/23](evidencia/combinacion-main/test_world_03_traverse-60-phase1.log) |
| `test_world_03_traverse-60-phase2` | [28/28](evidencia/combinacion-main/test_world_03_traverse-60-phase2.log) |
| `test_world_03_traverse-60-phase3` | [30/30](evidencia/combinacion-main/test_world_03_traverse-60-phase3.log) |

Los guiones de campaña que ya aislaban combate lo siguen aislando: no se ha introducido ningún atajo para pasar portones. Los finales de `test_solar_pyramid_routes` y `test_world_03_routes` conservan tres inserciones y paso físico de PR21 y `retire_scene` de PR17; `test_world_03_traverse` conserva también el retiro robusto. La salida limpia en Linux no sustituye la comprobación nativa del mezclador en Windows; esta queda en Actions junto con la exportación e instalación del APK. No validado en teléfono físico.
