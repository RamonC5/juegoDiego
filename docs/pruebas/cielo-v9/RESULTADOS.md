# Cielo V9 · elección de recorrido, corrientes y daño

Base main `e70dcdf61e44994932ed2cb628c562be26039ff0` (V8). [Spec V9](../../specs/gameplay/07-cielo-maniobras-rutas-v9.md) aprobada por Ramón el 24/12/2026, 14:52 CET. Alcance exclusivo de 7-1/2/3. No se reemplazaron los recursos originales por arte externo ni se alteraron los demás mundos. Las ilustraciones pendientes de V8 se mantienen como encargo diferenciado.

## Qué ha cambiado

- Nueve bifurcaciones físicas (tres por fase) y 32 islotes convexos nuevos dentro de los cruces ordinarios de la ruta original. Se puede correr y saltar por el camino inferior, o elegir el corredor aéreo; se reúnen en el mismo banco, antes de los objetivos. Las nueve funcionan en ambos sentidos y no requieren abrir parapente en el camino inferior. Conservar primer aprendizaje, 46 travesías, tres velas de enlace, cinco frentes y recuperación, tres llaves, dos faroles, portón y secretos. Las islas tienen acabado propio 0.45 y coronación concordante con colisión; no son plataformas de decorado.
- 52 campos vectoriales nuevos (26 en 7-1, 12 en 7-2, 14 en 7-3): lateral favorable y contrario, diagonal ascendente, corriente descendente y ráfaga variable. Las térmicas originales siguen. El campo se consulta por posición, se acota y no se suma indefinidamente; afecta a ala abierta y no a corredor, ni a las estaciones protegidas. Mantener, soltar y reabrir Salto, dirección izquierda/derecha y recuperación de altura son decisiones reales. Las mangas/cintas y la tela señalan el viento presente sin añadir instrucciones textuales ni anticipar ataques de enemigos. Desplazamiento táctil medido: ascenso diagonal de 62–79 px en 0,48 s, deriva lateral hasta 66 px sin eje, corriente descendente ~73 px con ala abierta y control de contraviento/inversión. Las máximas se refieren a los casos de ensayo, no a una velocidad constante impuesta.
- Cada bifurcación tiene su pluma baja y una opción de recogida aérea; se recolocan únicamente IDs comunes históricos de la misma fase. El premio bajo está a 177 px sobre plataforma y requiere un salto, no basta caminar. Se conserva el premio de balcón de precisión, las velas y todos los IDs secretos y especiales.
- Cámara consulta el apoyo más coherente con la elección física actual (no elección persistente ni un botón), sin perseguir el banco inferior mientras se asciende con ala; conserva rescate al descender, amenaza, seguimiento del rumbo físico y HUD.
- Daño de los seis tipos (cinco familias más Nimbón): el diagnóstico reproducido en V8 halló casos de cuerpo o proyectil en contacto físico que no dañaban porque se comparaba un radio con el centro de Diego. Ahora se barre el collider real de la criatura sobre la cápsula de Diego, incluyendo el contacto de extremo; Trompaviento usa su radio real y consulta el tramo previo a una roca. Cometín fija su diagonal al compromiso según la posición observada, no continúa teledirigido. Se preserva un corazón por ataque válido, prioridad de pisotón, protección legítima, visión, suelo, cota V7 y descanso en el centro de vela. Nimbón sigue cayendo con gravedad y turnos de pareja.

## Recorridos completos con fauna viva

En 12 recorridos de referencia desde el inicio hasta atravesar portón y guardar victoria, entrada virtual por el controlador real, tres llaves y dos faroles, sin teletransportes ni inmunidad artificial. Ruta aérea conserva el objetivo 40% vuelo/60% plataforma; ruta baja elige las tres bifurcaciones de cada aventura y reduce tiempo de vuelo. Los saltos entre islotes de la alternativa se cuentan como plataformas, no como navegación aérea, y la pausa y cinemática no cuentan. El porcentaje real dependerá del jugador.

| Fase | Aérea 60 normal | Aérea 30 compacto/espejo | Baja 60 normal | Baja 30 compacto/espejo |
|---|---:|---:|---:|---:|
| 7-1 | 43,6% | 44,0% | 32,5% | 32,7% |
| 7-2 | 42,0% | 42,1% | 35,0% | 35,0% |
| 7-3 | 44,6% | 44,3% | 35,7% | 35,8% |

328/328 comprobaciones (82 por cada combinación de recorrido/tasa), sin errores de script. Salud final 3/3 excepto 7-2 baja 60 y 7-3 baja 30 compacto (2/3); todos alcanzaron sus objetivos sin perder todo un intento. En la vela, el conductor ya no corre directamente al borde durante el ataque de su guardia: se refugia en el mástil central mientras ve su gesto/pasada y elige el borde en la ráfaga siguiente. No se modificó la física del guardia ni se concedió inmunidad para superar la prueba. En la ruta baja, si el pisotón devuelve impulso por encima del banco, el conductor continúa hasta el apoyo correcto en vez de contar el rebote como llegada de la rama.

## Ensayos focales y de regresión

| Ensayo | Resultados | Qué demuestra |
|---|---:|---|
| `test_sky_walk_forks_v9.gd` | 147/147 a 60 normal + 147/147 a 30 compacto espejo | 9 bifurcaciones, los dos sentidos (18 cruces por variante) con control de salto real, apoyos y reencuentro; se aíslan enemigos para física de terreno. |
| `test_sky_cloud_banks_v8.gd` | 969/969 a 60 físicos | Geometría y terreno anteriores conservados, incluidas las islas añadidas. |
| `test_sky_vector_winds_v9.gd` | 71/71 × 4 (284/284) | 30/60, normal y compacto espejo, arrastre táctil real, fuerzas, giro y cota, reaparición/pausa, campo sin suma y corredor bajo sin fuerza. No se alteró la posición durante una maniobra. 71/71 adicionales en GL sin captura ni errores; un aviso de renderer de software se observó en la instrumentación GL al intercalar lectura de textura y pausa, no en ejecución normal sin captura. |
| `test_sky_damage_v9.gd` | 59/59 × 4 (236/236) | Las seis variantes golpean físicamente a Diego quieto vulnerable, con adquisición, gesto y ataque naturales. Contactos tangenciales, barridos, oclusión, fuera de cuadro, refugio, protección y un solo corazón. Base V8: 13 fallos de 57 comprobaciones; la candidata ejecuta dos verificaciones adicionales tras golpes que antes no llegaban, por eso el denominador cambia. |
| Regresiones de fauna | 230/230 cruces, 161/161 Nimbón, 10/10 cota aérea, 56/56 persecución V5, todos 60 normal | Se mantienen esquiva, parejas, pisotón, ataques visibles, protección centro vela, gracia de llegada y límites de cota. |
| `test_sky_v9_fork_camera.gd` | 66/66 × 2 | Selección espacial de ambas ramas por posición/velocidad, vista real de apoyo/cuerpo e inversión amortiguada en 30 compacto y 60 normal. Captura diagnóstica a partir de apoyos reales, no ruta completa. |
| `test_sky_v9_fork_rewards.gd` | 39/39 × 2 | Se recogen efectivamente las 9 plumas bajas por salto normal, sin vuelo; caminar no las regala. Cada alternativa alta conserva premio en el corredor. IDs y presupuesto 74/80/86. |
| Regresiones visuales y vuelo | 42/42 presentación, 23/23 refugios, 56/56 rig, 12/12 paridad física (1.080 muestras sin divergencia al cambiar solo presentación) 60 normal | Conservación de apoyos, rig original de Alisol, aterrizajes y celdas históricas. |
| `test_sky_revision_scope.gd --v8` | 256/256 | 24 aventuras y 8 jefes abiertos, conserva misión, tres llaves, 2 faroles, portón, identidades y recuentos. 21 aventuras y 8 jefes no modificados respecto a referencia. |

No se ejecutó suite completa: las nuevas pruebas están añadidas al flujo manual de CI `workflow_dispatch/full_validation`, APK rápido separado. No se presenta fixed-fps como rendimiento medido, ni estos ensayos como prueba en Android físico.

## Capturas reales de Godot 4.7.2 Compatibility

12 capturas base y 18 finales, dos formatos (1280×720 y 640×360), sin errores en el guion `capture_sky_v9_forks.gd`. Se inicia la muestra en coordenadas controladas, se aísla fauna para visualizar el escenario y se usa vuelo real durante la muestra alta. La captura no acredita una partida; los recorridos vivos se documentan aparte. El material original de las islas se conserva.

| Base entrada | Nueva entrada con isla inferior |
|---|---|
| ![Entrada base](7-1-entrada-base.webp) | ![Entrada V9](7-1-entrada-v9.webp) |

| Fase | Ruta de plataformas | Ruta de vuelo |
|---|---|---|
| 7-1 | ![7-1 baja](7-1-rama-baja.webp) | ![7-1 aérea](7-1-vuelo.webp) |
| 7-2 | ![7-2 baja](7-2-rama-baja.webp) | ![7-2 aérea](7-2-vuelo.webp) |
| 7-3 | ![7-3 baja](7-3-rama-baja.webp) | ![7-3 aérea](7-3-vuelo.webp) |

[Vista compacta 7-3](7-3-compacta.webp). Pendiente: arte definitivo ya solicitado de V8 (vela ram-air, Nimbón propio y nueva textura celeste), valoración de un jugador en un teléfono físico y FPS/memoria en ese dispositivo. No se afirma que la actualización sustituya el arte pendiente ni que el usuario haya realizado una partida física.
