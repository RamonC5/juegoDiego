# Fauna V8 · equilibrio de ataques — 24/12/2026

[Spec](../../specs/gameplay/fauna-carga-equilibrada-v8.md). Base main `1b796d6cc396a836a369322a5c328b87c2e46f15` (APK #457). Sólo se cambian 3 archivos de ejecución: presupuesto TELL común (+20% sobre V6 con tope histórico), preparación de Coral (+0,10 s) y reloj de aviso de sus depredadores (+0,10 s). No se toca movimiento, caza, compromiso, daño, recuperación, física, geometría, guardados ni jefes.

## Ejemplos de tiempos efectivos

Mediciones con Godot 4.7.2, 60 Hz físicos. V6 es la preparación nominal anterior calculada por el contrato probado (Bosque/Volcán también comparados ejecutando exactamente la base del APK). El instante STRIKE puede incluir hasta un paso físico de redondeo o esperar si no se cumplen alcance, línea, apoyo y turno.

| Mundo / criatura | V6/V9 nominal (s) | V8 nominal (s) | V8 primera suelta (s) |
|---|---:|---:|---:|
| 1 Lengüín | .581 | .697 | .700 |
| 1 Bananeco grande | .864 | 1.037 | 1.050 |
| 2 Brincamar | .840 | .940 | Observación de TELL y combate V9 |
| 2 Pinzamarea normal | .660 | .760 | Observación de TELL y combate V9 |
| 3 Arcilón práctica | .752 | .903 | .917 |
| 4 Patifilo | .515 | .618 | .633 |
| 5 Geodín | .647 | .776 | .783 |
| 6 Turbiona en balsa | .825 | .990 | 1.000 |
| 7 Nubalto | .436 | .523 | .533 |
| 8 Forjillo | .449 | .539 | .550 |

## Pruebas focales

Los scripts conservan sus nombres históricos para CI. Ejecución mediante escenas auténticas, sin escribir el reloj ni forzar un golpe. Donde se aísla fauna se conserva el cuerpo y el ataque del actor ensayado; se prueba también persecución y combate real. No se confunde fijar pasos físicos con FPS de un dispositivo.

| Mundo y prueba | 60 Hz | 30 Hz |
|---|---:|---:|
| Bosque — carga, esquiva y bloqueo del rumbo | 56/56 | 56/56 compacto espejo |
| Coral — defensa, movilidad, carga, contacto y brazada V9 | 143/143 | 143/143 |
| Coral — depredadores V9 | 51/51 | 51/51 compacto |
| Ruinas — preparaciones físicas | 20/20 | 20/20 |
| Hielo — persecución, compromiso, altura y giro | 209/209 | 210/210 táctil espejo |
| Cristal — carga y daño único | 32/32 | 32/32 |
| Pantano — carga y Turbiona sobre balsa | 23/23 | 23/23 compacto espejo |
| Cielo — persecución y compromiso | 56/56 | 54/56 compacto (2 fallos previos, abajo) |
| Volcán — seis plazas y tamaño | 18/18 | 18/18 compacto |

Además: Pantano fauna y emboscadas 75/75, Cielo fauna y velas 230/230, Nimbón 161/161, comparación de alcance de las 32 escenas 313/313. Mismos IDs, llaves, faroles, secretos, plazas y arena; todos los cambios de comportamiento responden sólo al nuevo intervalo.

**Travesías Coral completas con fauna viva:** 2-1 23/23, 2-2 21/21, 2-3 25/25 (69/69). 62,69/37,31%, 56,48/43,52% y 62,28/37,72% superficie/nado respectivamente; 42.869 muestras físicas, cero penetraciones y cero nado seco. Las tres llaves, dos faroles, portón y acceso Corazán conservados.

### Límites y diferencias comprobadas

- Cristal, test amplio de seguridad de fauna: 149/151 en candidato y **149/151 en la base exacta #457**. Los mismos dos casos históricos de huida/permanencia en la onda; no se modificó física, daño o trayectoria de la onda. En el ensayo focal V8 se cuenta daño cero mientras TELL continúa; un contacto en el primer paso STRIKE es permitido y se comprueba que descuenta sólo un corazón. No se anuncia la onda con un círculo previo.
- Cielo, 30 Hz compacto: 54/56 en candidato y **54/56 en #457**, las mismas dos comprobaciones de oclusión/memoria en la aguja de 7-3. La carga, persecución y suelta pasan. No se alteró oclusión para pintar verde una prueba antigua.
- Hielo, 30 Hz: la inversión física conserva puntería y movimiento (19,08 px en TELL) frente a una muestra histórica con corte 20 px. Se explicita tolerancia de un paso de hasta 2 px a 30 Hz (1 px a 60); giro, seguimiento, dirección y salud continúan siendo obligatorios. Repetición 210/210.
- El ensayo antiguo de depredadores V5 con plazas obsoletas de Coral reproduce 4 fallos idénticos en #457. La versión vigente V9, que selecciona plazas navegables reales, supera 51/51 en ambas frecuencias; no se atribuye el resultado de V5 a esta revisión.
- No se ejecutó el conjunto completo de Actions automáticamente: conserva solicitud manual. No se ha medido FPS de teléfono real, ni jugado humanamente con un niño.

## Reproducción

`GODOT_BIN=/ruta/godot`: ejecutar `tools/tests/test_forest_fauna_v6_windup.gd`, `test_ruins_shortened_windup.gd`, `test_crystal_shortened_windup.gd`, `test_swamp_charge_timing.gd`, `test_volcan_windup_v6.gd` con `--headless --audio-driver Dummy --path . --fixed-fps 30/60 --script ... -- --ticks=30/60 --fps=30/60` según el controlador. Cielo y Hielo: `test_sky_reactive_pursuit.gd` y `test_ice_reactive_pursuit.gd`. Coral: `test_coral_v9_fauna_motion.gd` y `test_coral_v9_predator_combat.gd`. Comparación real de inventario: `test_campaign_forks_scope.gd`.
