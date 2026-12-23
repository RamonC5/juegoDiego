# Cumbres de Hielo · carga de ataques

Referencia exacta: main `138ee908ee65ed58661276640d34cc982eee27a9`.
La revisión conserva la persecución física v5 y reduce solo el tiempo de
preparación de fauna normal W4 mediante el contrato común, aplicado al
comenzar TELL. Sin alterar ataque comprometido, daño, recuperación, física
de Diego ni Ventisquín.

## Medición real

Godot 4.7.2, escenas reales, misma prueba en referencia y candidato:
`tools/tests/test_ice_reactive_pursuit.gd` (`--baseline` en referencia).
Se cuenta la transición TELL a STRIKE por pasos físicos, con aislamiento
del enemigo bajo medida en el ensayo de compromiso y fauna activa en
ensayos de retirada. Se coteja la duración real con la configurada a un
paso de tolerancia; el criterio de velocidad y avance previo no se rebaja.

| Plaza | FPS/controles | Antes (s reales) | Después (s reales) | Configuración antes → después (s) |
|---|---|---:|---:|---:|
| 4-1 patifilo 16800 | 30/normal | 0.800 | 0.533 | 0.7800 → 0.5148 |
| 4-1 copalud 8604 | 30/normal | 0.833 | 0.567 | 0.8300 → 0.5478 |
| 4-1 patifilo 16800 | 30/espejo | 0.800 | 0.533 | 0.7800 → 0.5148 |
| 4-1 copalud 8604 | 30/espejo | 0.833 | 0.567 | 0.8300 → 0.5478 |
| 4-1 patifilo 16800 | 60/espejo | 0.783 | 0.517 | 0.7800 → 0.5148 |

## Estado de ejecuciones

| Árbol | FPS/controles | OK registrados | Fallos | Finalizada |
|---|---|---:|---:|---|
| base | 30/espejo | 144 | 0 | No, parcial |
| base | 30/normal | 147 | 0 | No, parcial |
| base | 60/espejo | 138 | 0 | No, parcial |
| base | 60/normal | 127 | 0 | No, parcial |
| nuevo | 30/espejo | 147 | 0 | No, parcial |
| nuevo | 30/normal | 144 | 0 | No, parcial |
| nuevo | 60/espejo | 135 | 0 | No, parcial |
| nuevo | 60/normal | 138 | 0 | No, parcial |

Los resultados parciales no acreditan una suite terminada ni una prueba en móvil físico. Las comprobaciones de persecución y escape conservan exigencias previas. No se ejecuta la suite CI completa.
