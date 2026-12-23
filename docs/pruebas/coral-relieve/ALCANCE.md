# Costa de Coral — alcance protegido V8

Verificación con `tools/tests/test_coral_combat_scope.gd`, Godot 4.7.2,
60 Hz: **71/71**. Las referencias históricas conservan su contenido:
[`coral_combat_scope.json`](../../../tools/tests/fixtures/coral_combat_scope.json)
(main anterior al combate `de3f192d4bd47492a5de3c0c0ff7e0ef36873b89`) y
[`coral_relief_scope.json`](../../../tools/tests/fixtures/coral_relief_scope.json)
(main exacto anterior al relieve `fd09cbb`). No se reemplazó el inventario
anterior por una captura de la candidatura. El nuevo
[`coral_relief_scope_delta.json`](../../../tools/tests/fixtures/coral_relief_scope_delta.json)
contiene sólo los cambios aprobados por geometría, con valor anterior y
nuevo, índice y motivo. Las coordenadas de la referencia V5 y del delta
se expresan en centésimas de píxel. Las altas/bajas de pasajes son
multiconjuntos, no una lista completa regenerada.

| Aventura | Fauna ordinaria | Depredadores | Volúmenes | Refugios reubicados | Plazas fauna modificadas | Volúmenes con flujo/respiradero adaptado | Pasajes antiguos retirados / nuevos añadidos |
|---|---:|---:|---:|---:|---:|---:|---:|
| 2-1 | 49 | 13 | 13 | 0 | 11 | 5 | 16 / 33 |
| 2-2 | 42 | 17 | 9 | 0 | 12 | 4 | 10 / 26 |
| 2-3 | 39 | 11 | 16 | 0 | 12 | 3 | 7 / 30 |

Se constatan identidad y posiciones de las tres llaves, faroles, estaciones
de objetos, posiciones y cotas de los refugios y volúmenes, permisos,
alturas exteriores, corrientes base, pecios y sus cargas. Distribución de
especies y multiconjunto de tallas de cuerpos (altura y semiancho) iguales.
Los depredadores conservan tipo y volumen: el único cambio es el pez espada
2-1, índice 2, home `(8440,1060)` **sin cambio**; límites de patrulla
X `8010–8910 → 7500–8910`, ajustados al corredor físico. No se pierde ningún
pecio ni paso de pecio. Las reubicaciones de fauna incluyen cambios de
cota de apoyo, reasignación de nadadores a agua libre y reordenación de
índices; el manifiesto cita la plaza anterior y el capítulo correspondiente.
Todos los pasos con etiqueta de relieve pertenecen al capítulo físico
real. El inventario de IDs se verifica por separado en la prueba de ruta.
Se comprueba el opt-in del combate ofensivo en las tres aventuras sin
extenderlo al jefe: Corazán mantiene su opt-out, sus aguas no tienen perfiles o
labios nuevos, y `floor_y_at` devuelve el mismo límite exterior.

El manifiesto se contrastó con ambas referencias, abortando su generación
si cambiaban campos protegidos. La comprobación de coordenadas en
centésimas se normaliza al formato numérico JSON en ambos árboles, sin
reducir la tolerancia de representación. Los deltas de fauna son
inventario, no una demostración de persecución/derrota: la prueba de
geometría/agua y ensayos de fauna y rutas aportan evidencia independiente.

## Regresión de combate V5 tras el relieve

Las suites existentes se ejecutaron con las mismas aserciones y escena de
campaña, sin cambiar mecanismos de combate ni estados de enemigo:

| Suite | 60 Hz 1280×720 | 30 Hz 640×360 táctil espejo |
|---|---:|---:|
| `test_coral_swim_impulse.gd` | 57/57 | 57/57 |
| `test_coral_catalogue_combat.gd --tactil` | 94/94 | 94/94 |

Impulso: ocho rumbos en plaza libre, preparación 8/4 pasos, activo 14/7
pasos (mismos tiempos), velocidades relativas máximas 415,00–415,26 px/s;
recorrido activo 86,01–95,30 px a 60 Hz y 87,57–95,53 px a 30 Hz. Pasan
choque contra roca, rearme, pausa, pulsación mantenida, dos pulgares del
control clásico, prioridad de Acción/objeto, canal abierto y unión de aguas.

En catálogo se actualizaron **sólo los tres selectores de `home`** que
corresponden a posiciones oficialmente reubicadas en el manifiesto delta.
No se redujo ninguna aserción ni se cambió la producción de combate.

| Plaza original | Home X antiguo → nuevo | Aproximación |
|---|---:|---|
| 2-1 Brincamar | 22525 → 22486 | Izquierda (igual) |
| 2-3 Tintapop anclado, h48 | 15474 → 15646 | Derecha, línea física libre |
| 2-2 Pinzamarea gigante, h106 | 10220 → 11259 | Derecha, talud transitable |

El primer catálogo encontró 8 fallos de selección por X antiguas. Al
actualizar las X, la aproximación anterior de Tintapop chocaba con el
nuevo arrecife y el corredor izquierdo del gigante no permitía medir avance
libre. Se usó el lado derecho de ambos encuentros reales, sin cambiar el
sólido ni las reglas de ataque. Tintapop conserva anclaje, orienta el ataque
124,36/121,88 px a 60/30 y puede derrotarse por brazada. Pinzamarea gigante
avanza 90,98/91,64 px durante TELL con pico 162,66/166,32 px/s, además de
ser derrotado con el impulso del jugador. Las evasiones verticales y las
tres entradas de canal de Brincamar mantienen tres vidas. Los seis
encuentros cumplen derrota física, seguimiento o anclaje y recuperación.

Ejecuciones: `--ticks=60` / `SUPER_DIEGO_CORAL_IMPULSE_COMPACT=1 --ticks=30`
para impulso; `--fps=60 --tactil` / `--fps=30 --tactil --compacto` para catálogo,
con `--fixed-fps` correspondiente. Son pruebas focales con táctil emulado,
no ensayo de teléfono físico ni ejecución de toda la suite CI.
