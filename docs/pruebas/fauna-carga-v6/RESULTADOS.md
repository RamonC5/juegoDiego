# Preparaciones de fauna V6: verificación local

Base 138ee908ee65ed58661276640d34cc982eee27a9 (#436). Las siete especificaciones y el contrato común V6 se aplican a las 21 aventuras de tierra y aire. Coral permanece excluido. No se altera daño, persecución, recuperación, tamaño o colisión. La validación completa de Actions se mantiene manual.

## Volcán

Comparación TELL → STRIKE física en las tres escenas reales, 60 Hz. Referencia normal y candidato compacto: 18/18 cada uno. Tres corazones en todas las entradas y hasta el compromiso del ataque, sin golpe anticipado ni trayectoria prefijada.

| Plaza | Base (s) | V6 (s) |
|---|---:|---:|
| Forjillo | 0,683 | 0,450 |
| Carbonujo | 0,800 | 0,533 |
| Cenizal | 0,750 | 0,500 |
| Magmalandra | 0,633 | 0,433 |
| Carbonujo gigante | 1,000 | 0,733 |
| Obsidionte | 0,933 | 0,617 |

## Otros biomas

- [Bosque](../bosque-fauna-v6/RESULTADOS.md): siete casos válidos, cinco especies y cuatro modalidades; el informe distingue las comprobaciones observadas y las eliminadas del fixture inviable.
- [Ruinas](../ruinas-carga-v6/RESULTADOS.md): 19 preparaciones físicas medidas, 47 comprobaciones de regresión parciales sin fallo observado.
- [Hielo](../hielo-carga-v6/RESULTADOS.md): contrastes parciales a 30/60, Patifilo, Copalud y Estalino.
- [Cristal](../cristal-fauna-v5/RESULTADOS.md): 32/32 a 60 Hz normal.
- [Pantano](../pantano-fauna-v5/CARGA-23-DIC.md): Lodolapo, Nenúflig y Raizanco a 30/60; casos restantes pendientes, incluida regresión de balsas.
- [Cielo](../cielo-carga-v6/RESULTADOS.md): tiempos físicos parciales a 30/60, persecución mantenida.

La saturación del entorno de ejecución interrumpió matrices y regresiones largas. No se declaran completas las pruebas interrumpidas; quedan disponibles para ejecución manual. No se ha probado en un teléfono físico.

La prueba de aislamiento final a 60 Hz pasó **1412/1412**: 130 enemigos de Coral conservan expresamente su tiempo previo, más los 1282 contratos existentes de geometría, fauna, progresión y otros sistemas.

La regresión V5 de Volcán a 60 Hz pasó **53/53** después de delimitar la medición de ausencia de traza/daño al estado TELL (el ataque puede comprometerse antes de 0,60 s en V6); conserva velocidad, inversión, pérdida de vista, banco de lava, lengua y puente con 95 contactos reales.
