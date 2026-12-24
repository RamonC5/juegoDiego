# Ampliación V4 de Super Diego · resultados
[Estudio previo](ESTUDIO.md) · [Especificación común](../../specs/gameplay/expansion-campana-v4.md).
Las ocho ampliaciones se construyen después del recorrido anterior; no se añade una cuarta fase ni se reconstruye el mapa de otro juego. Las 24 conservan llaves, IDs, secretos, dos guardados temáticos y los tres claros históricos. Se mantiene la bifurcación V2/V3, traslada el único portón y se reconstruyen los anclajes del HUD. El contenido añadido no tiene temporizadores de espera obligatorios.

## Medición de duración

Segundos simulados del añadido, obtenidos con controles del juego y colisiones. Las rutas de medida aisladas desactivan **fauna**, no el terreno, el mecanismo ni los peligros del escenario; las pruebas vivas se detallan aparte. Cielo se mide como diferencia de partida completa con fauna viva respecto a la base del mismo conductor. No constituye un cronómetro de primera partida humana.

| Bioma | Fase 1 | Fase 2 | Fase 3 | Conductor |
|---|---:|---:|---:|---|
| Bosque | 126,32 | 130,75 | 120,82 | 60 normal, añadido continuo, fauna aislada |
| Coral | 117,75 | 118,52 | 112,08 | 60 normal, recorrido completo con fauna, añadido medido |
| Ruinas | 113,30 | 112,38 | 115,72 | 60 normal, añadido continuo con fauna viva |
| Hielo | 119,02 | 113,83 | 113,75 | 60 normal, partida completa con fauna viva |
| Cristal | 130,90 | 127,20 | 128,70 | 60 compacto espejo / 30 física real viva, añadido |
| Pantano | 122,37 | 128,43 | 124,88 | 60 normal, añadido continuo, fauna aislada |
| Cielo | 111,40 | 128,70 | 113,00 | 60 normal, diferencia de recorrido completo vivo |
| Volcán | 115,98 | 115,27 | 112,13 | 60 normal, recorrido completo, fauna aislada |

Total de referencia ≈ **47,9 min adicionales**, media ≈ 119,7 s por aventura. Las mediciones por bioma tienen distinta metodología declarada: no sumar como si fueran un registro de una sola partida. Todas quedan en la banda de 105–135 s; la habilidad y las decisiones pueden acelerar o alargar el viaje.

## Evidencia por mundo

- [Bosque Esmeralda](bosque/RESULTADOS.md): 48/48 normal60 y compacto30; 111/111 mecanismos por variante, fauna focal viva y contactos. La ruta viva integral 1-1 quedó incompleta en el último capítulo; no se atribuye victoria inexistente.
- [Costa de Coral](../coral-expansion-v4/RESULTADOS.md): recorrido completo de las tres fases, agua/superficie, comprobación de cápsula y dos perfiles.
- [Ruinas del Sol](../ruinas-expansion-v4/RESULTADOS.md): 72/72 recorridos vivos de anexo, 34/34 mecanismos, 2/2 captura; no se atribuye un recorrido del prefijo histórico.
- [Cumbres de Hielo](../hielo-expansion-v4/RESULTADOS.md): 82/82 ruta integral viva, 106/106 aceptación, física y contactos en 30/60, táctil y 14 capturas.
- [Cuevas de Cristal](../cristal-expansion-v4/RESULTADOS.md): 291/291 ruta baja completa, 312/312 ruta alta, 160/160 pruebas táctiles vivas en anexo y 21/21 adversariales. Dos fallos de onda Pulsarra reproducidos en base y candidato, no se ocultan.
- [Pantano de Raíces](../pantano-expansion-v4/RESULTADOS.md): 362/362 perfiles de recorrido, 151/151 entrada completa con portón persistido, fauna focal, mecánicas y toque/espejo, capturas.
- [Cielo y Volcán](cielo-volcan.md): recorrido continuo, contacto, marea, puente y encuadre de llegada.

## Comprobaciones comunes

- test_campaign_expansion_scope.gd: 573/573 en 32 escenas, misma referencia de IDs, plazas antiguas, secretos, 3/4/5 especies, dos sensores en suelo, portón y HUD al final nuevo. Para Bosque/Hielo la referencia de piezas se recapturó tras dos frames en el worktree histórico (la colocación V3 es diferida); no se aceptó una desviación de un premio protegido.
- test_campaign_forks_scope.gd: 427/427, compara las misiones originales con su antigua geometría declarada y los encuentros de ambas bifurcaciones, no se deshabilita la ampliación; el test V4 valida por separado el nuevo final.
- test_journey_progress_model.gd: 792/792, 24 perfiles reales, tiempo de preparación mediana 1,849 ms, p95 7,175 ms en este entorno.
- test_journey_gate_contract.gd: 288/288, 24 portones físicos.
- test_campaign_replay.gd: 47/47; auditoría adicional de 17/17 de perfiles v1, marca antigua, nueva marca y medalla, IDs de piezas tomadas y caché de recursos de nivel.
- Jefes, prólogo y entrenamiento fuera de alcance. No se han ejecutado todas las suites ni se afirma rendimiento de Android o partida humana real. APK independiente del workflow manual de validación.
