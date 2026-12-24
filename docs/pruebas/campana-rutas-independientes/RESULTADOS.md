# Rutas independientes V2 · integración en los ocho mundos

Encargo de Ramón (24/12/2026, 16:23 CET), base `196b989563cf2de1470d183ab320ffae0dc5f43d` (APK #458). Se sustituyó la idea de «un salto por encima del camino» por **27 decisiones de recorrido sustanciales (54 brazos)** repartidas por las 24 aventuras. Coral instala dos por fase; cada una de las otras fases instala al menos una. Las decisiones menores históricas no cuentan en este inventario.

[Especificación común](../../specs/gameplay/bifurcaciones-independientes-v2.md) · [dirección artística](../../PROMPT_REMASTER_DEFINITIVA.md). Cada brazo tiene encuentros nativos y apoyos o agua reales. Las regiones no limitan al jugador; gobiernan el hábitat, la persecución y el contacto de los monstruos. La misión, controles clásicos, ajuste de preparación V8 y 3/4/5 especies siguen vigentes. No se han creado llaves, faroles, secretos, recompensas ni jefes nuevos. No se ha añadido música.

## Pruebas

| Mundo | Recorridos focales y evidencia |
|---|---|
| 1 Bosque | [180/180 verificaciones de las ramas vivas y 24/24 de daño real](../bosque-rutas-independientes/RESULTADOS.md), con 35 apoyos principales + rescate y nuevos encuentros propios. |
| 2 Coral | [97/97 normal60 y 121/121 compacto30 táctil espejo](../coral-rutas-independientes/RESULTADOS.md). Doce cruces por perfil; 69/69 de las tres aventuras completas, sin penetración de nuevos apoyos ni nado seco. |
| 3 Ruinas | [45/45 normal60 y 45/45 compacto30 espejo](../ruinas-expediciones-v2/RESULTADOS.md) por suma de fases verificadas tras ajustes locales; doce recorridos vivos, 135/135 misión continua con fauna aislada. |
| 4 Hielo | [164/164](../hielo-paso-alto-v8/RESULTADOS.md), cuatro perfiles, 24 cruces vivos con enemigos propios y rescate real de cornisa. 272/272 regresiones focales. |
| 5 Cristal | [336/336](../cristal-bifurcaciones-v2/RESULTADOS.md), 24 tránsitos vivos, 315/315 recorridos de misión con combate aislado, dos fallos históricos de onda reproducidos en base y candidato, no atribuidos a esta revisión. |
| 6 Pantano | [232/232 (58/58 × 4)](../pantano-bifurcaciones-v2/RESULTADOS.md) con fauna viva, 125/125 misión alta, 92/92 misión baja, 9/9 agarre y suelta de liana; 240 IDs de colección preservados. |
| 7 Cielo | [60/60 focales](../cielo-volcan-rutas-independientes/RESULTADOS.md), 82/82 misión completa viva, 977/977 pruebas históricas focales válidas. Fixture histórico obsoleto no considerado aprobado. |
| 8 Volcán | [48/48 focales](../cielo-volcan-rutas-independientes/RESULTADOS.md) con fauna, 102/102 cornisas anteriores aisladas, puentes y lava preservados. |

**Auditoría de 32 escenas:** [427/427](alcance-32-escenas.log) (24 aventuras, ocho arenas). Comprueba catálogo desbloqueado sin victoria ficticia, 3 llaves, dos guardados, 74/80/86 opcionales, IDs de colección, misión, tótems, cuerpos e índices de las plazas históricas, cada nuevo ejemplar declarado, 27 decisiones y ambos dominios disjuntos, además de todas las arenas intactas. Las fichas de dinámica V2 pasan el validador 8/8.

No ejecutar toda la suite automáticamente en push: el APK rápido permanece como antes y el flujo manual incluye pruebas focales V2. Los ensayos locales son reproducibles y usan Godot real; no prueban una partida humana ni FPS de un móvil físico. Las capturas son de escenas GL, no ilustraciones inventadas. La longitud de una rama no representa la duración completa de una fase ni obliga a jugar ambos caminos.
