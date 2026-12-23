# Portones: auditoría de aproximación y encuadre

Base de comparación: `74d5c7bd60ec57345044012be9d9acd6fbb8deb7`. Las posiciones son las de las escenas cargadas por el catálogo **después** de compactar con `RoutePacing`. La auditoría inicial posiciona al héroe en coordenadas controladas, suspende su movimiento y el de la fauna mientras mide geometría y cámara, y excluye únicamente el collider de la antigua puerta en rayos del suelo/paso. No es una partida completa, un playtest humano, una prueba de cruce jugable ni una medición de rendimiento. La ruta de salida se prueba aparte.

## Inventario real de aproximación

Todas las 24 metas están a y=600. Se muestreó el suelo efectivo de −600 a hasta +220 px en intervalos de 10 px (límite derecho real menos 20), y se contrastaron definiciones, colliders/pasos de autoría, cuerpos de fauna, clave final y cámaras. Las columnas relativas tienen origen en la meta, no en la posición previa a la compactación. `≤−600` indica al menos todo el tramo muestreado, no una afirmación de que toda la ruta sea llana. El margen derecho es el límite del mapa; no una orden de extenderlo. La fauna próxima es el ejemplar original más cercano dentro de 2000 px o cuyo extremo de patrulla entra en la consulta.

| Fase | Meta x | Margen derecho | Suelo efectivo desde x relativo | Fauna próxima (x relativo) | Última llave x relativo | Riesgo inicial específico |
|---|---:|---:|---:|---:|---:|---|
| 1-1 | 40850 | 200 | ≤−600 | lenguin -620 | -215 | Raíz anterior −310; rama/resorte −80 y−89 y copa −221 y−231. Llave a −215 y−393: conservar ruta alta. |
| 1-2 | 71910 | 180 | ≤−600 | lenguin -620 | -4720 | Raíz de dianas anterior −30 y ancho76; separarla del portón sin mover estaciones/IDs. Ramón puede llegar montado. |
| 1-3 | 71910 | 180 | ≤−600 | avellanin -620 | -4720 | Raíz de dianas anterior −30 y ancho76; separarla del portón sin mover estaciones/IDs. |
| 2-1 | 63645 | 210 | ≤−600 | pinzamarea -560 | -10095 | Meta seca; Pinzamarea con margen de persecución hacia salida. |
| 2-2 | 52810 | 210 | ≤−600 | erifaro -500 | -8570 | Meta seca; Erifaro con margen de persecución hacia salida. |
| 2-3 | 52985 | 210 | ≤−600 | erifaro -360 | -12080 | Meta seca; Erifaro a −360, patrulla hasta −200. Evitar ataque al usuario del cierre. |
| 3-1 | 47405 | 180 | ≤−600 | dunizco -490 | -6042 | Dunizco próximo; conservar nicho y retorno. |
| 3-2 | 47145 | 180 | ≤−600 | dunizco -490 | -6107 | Dunizco; motivo Orilla de ánforas/llama junto al vano. |
| 3-3 | 47070 | 180 | ≤−600 | dunizco -490 | -5887 | Dunizco; motivo Orilla de engranajes junto al vano. |
| 4-1 | 24278 | 212 | ≤−600 | ninguna consultada | -2678 | Nieve real desde al menos −200 hasta +100 (muestras). |
| 4-2 | 26298 | 212 | ≤−600 | copalud -1448 | -2903 | Nieve real en aproximación y vano; gruta de carámbano a −888. |
| 4-3 | 27618 | 212 | ≤−600 | balumba -1558 | -3048 | Nieve real en aproximación y vano; no añadir otro descanso. |
| 5-1 | 43375 | 220 | ≤−600 | ninguna consultada | -2102 | Salida sobre roca; no requiere pulsos adicionales. |
| 5-2 | 48115 | 220 | ≤−600 | ninguna consultada | -2232 | Salida sobre roca; conservar vuelta al último mecanismo. |
| 5-3 | 50920 | 220 | ≤−600 | ninguna consultada | -2292 | Salida sobre roca; no requiere sonido ni energía para la puerta. |
| 6-1 | 35315 | 190 | ≤−600 | lodolapo -1755 | -3786 | Suelo firme; fauna de orilla anterior. |
| 6-2 | 37535 | 190 | ≤−600 | ninguna consultada | -4866 | Suelo firme, margen de salida válido. |
| 6-3 | 39110 | 190 | -340 | ninguna consultada | -5086 | Orilla firme final desde −340; último hueco anterior; liana a −248 y−226. |
| 7-1 | 41180 | 190 | -420 | paracaidita -844 | -6350 | Isla final desde −420; ave en ruta previa. No terminar por sobrevuelo. |
| 7-2 | 43725 | 190 | -420 | ninguna consultada | -6730 | Isla final desde −420; aterrizaje amplio antes de cierre. |
| 7-3 | 47160 | 190 | -420 | ninguna consultada | -7660 | Isla final desde −420; aterrizaje amplio antes de cierre. |
| 8-1 | 33635 | 225 | ≤−600 | ninguna consultada | -5415 | Suelo continuo, cascada de lava del fondo podía parecer atravesar el vano. |
| 8-2 | 34427 | 225 | ≤−600 | ninguna consultada | -5765 | Calzada firme final, sin foso bajo el cierre. |
| 8-3 | 36278 | 225 | ≤−600 | ninguna consultada | -6525 | Calzada firme final; conservar regreso y mecanismos anteriores. |

**Observaciones técnicas:** Coral 2-1/2-2/2-3 no tiene agua en x=meta−600…meta+200 en estos sondeos; el cierre se usa de pie en costa seca, no se modifica el nado. Hielo conserva los bancos de nieve reales. Los rayos horizontales a alturas −20, −55, −95 y −145 dan paso libre (excepto las antiguas raíces solapadas de 1-2/1-3). Los de −200 alcanzan la copa de 1-1: no debe perderse acceso a la tercera llave alta. La puerta anterior `copas_porton_15` / `raices_porton_15` sigue siendo un puzle independiente: no se elimina ni se considera resuelta por recoger/insertar llaves. Los motivos de `PaintedScenery/Orilla` se deben separar de la abertura cuando se solapan con ella. Los márgenes del final no implican inmunidad: los ajustes de persecución/proyectiles, guardado y retorno corresponden a sus pruebas de integración.

## Comparación 640×360: cuadro anterior y prototipo de cámara

Primera comparación controlada en la misma meta y posición de llegada (Diego en meta−185): versión anterior real y nuevo helper en su primera ejecución con envolvente conservadora de los 24 conceptos, **antes** de terminar de cargar los recursos definitivos. Los valores son coordenadas y tamaño de lienzo lógico, no píxeles físicos de un teléfono. Placa y pie aproximados según altura aprobada; la prueba final utiliza `gate.camera_bounds()` del arte definitivo en lugar de la envolvente aproximada.

| Fase | Anterior: y corona / y pie | Nuevo: y corona / y pie | Zoom local nuevo | HUD/Acción (y) |
|---|---:|---:|---:|---:|
| 1-1 | 147 / 420 | 105 / 248 | 0.525 | 88 / 266 |
| 1-2 | 119 / 420 | 104 / 249 | 0.480 | 88 / 266 |
| 1-3 | 119 / 420 | 104 / 249 | 0.480 | 88 / 266 |
| 2-1 | 148 / 420 | 105 / 248 | 0.526 | 88 / 266 |
| 2-2 | 138 / 420 | 105 / 248 | 0.510 | 88 / 266 |
| 2-3 | 124 / 420 | 104 / 249 | 0.488 | 88 / 266 |
| 3-1 | 163 / 305 | 107 / 248 | 0.520 | 88 / 266 |
| 3-2 | 159 / 305 | 105 / 248 | 0.513 | 88 / 266 |
| 3-3 | 149 / 305 | 104 / 249 | 0.482 | 88 / 266 |
| 4-1 | 149 / 420 | 105 / 248 | 0.528 | 88 / 266 |
| 4-2 | 130 / 420 | 104 / 249 | 0.497 | 88 / 266 |
| 4-3 | 121 / 420 | 104 / 249 | 0.483 | 88 / 266 |
| 5-1 | 147 / 302 | 105 / 248 | 0.518 | 88 / 266 |
| 5-2 | 139 / 302 | 104 / 249 | 0.494 | 88 / 266 |
| 5-3 | 134 / 302 | 104 / 249 | 0.480 | 88 / 266 |
| 6-1 | 0 / 271 | 105 / 248 | 0.528 | 88 / 266 |
| 6-2 | -13 / 271 | 105 / 248 | 0.506 | 88 / 266 |
| 6-3 | -36 / 261 | 104 / 249 | 0.486 | 88 / 266 |
| 7-1 | 84 / 304 | 105 / 248 | 0.533 | 88 / 266 |
| 7-2 | 69 / 304 | 105 / 248 | 0.503 | 88 / 266 |
| 7-3 | 57 / 304 | 104 / 249 | 0.480 | 88 / 266 |
| 8-1 | 142 / 420 | 105 / 248 | 0.516 | 88 / 266 |
| 8-2 | 144 / 420 | 105 / 248 | 0.519 | 88 / 266 |
| 8-3 | 119 / 420 | 104 / 249 | 0.480 | 88 / 266 |

La base en 640×360 ponía el pie a y420 en los doce finales de Bosque, Coral, Hielo y Volcán (fuera de lienzo), y la corona bajo el HUD o fuera de lienzo en Pantano/Cielo. El helper `game/features/levels/keys/exit_gate_camera.gd` sólo se aplica a la aproximación de una aventura principal. Se compone después de la cámara del bioma, restaura el zoom propio antes del próximo cálculo y mezcla progresivamente por distancia. No cambia la física de Diego, los límites del mapa, el gesto de cámara al invertir ni el encuadre de zonas lejanas; no atrae la cámara a una puerta mientras se recorre la copa superior antes de llegar al suelo.

## Prueba en arte integrado

Godot 4.7.2, headless: `tools/tests/test_exit_gate_camera_scope.gd`, con ventanas lógicas 1280×720 y 640×360, control original y espejo, llegada/uso/salida posterior, pausa y restitución. No se simula la victoria ni se salta un requisito de llave. Se verifica la caja real del arte de cada una de las 24 metas, la posición real de los encajes y la sincronización cámara/lienzo/fondo. Las 72 mediciones de ranuras/contador en 640 de la primera pasada final a 60 fueron **16,8–19,1 px** de diámetro de ranura y **12,0–13,7 px** de altura nominal de fuente del contador (35 y 25 px de sus propios nodos). El texto del HUD y las dianas tienen su propia validación. El resultado representa geometría y legibilidad prevista, no una certificación humana.

- `test_exit_gate_camera_scope.gd`: **723/723** a 30 y **723/723** a 60, cero fallos/errores de script. Contiene 24 fases × 30 comprobaciones y tres comprobaciones del giro local de Volcán 8-3. En este último caso la cápsula se mueve con `move_right` / `move_left` reales, sin asignar velocidad: 123 muestras a 30 y 244 a 60; velocidad máxima de escala 0,567/s, desplazamiento proyectado 483,6/505,6 px/s, desfase cámara/fondo 0,000 px y vuelta al zoom original al retirarse. Preparación posicional del ensayo, no una partida completa.
- `test_camera_reversal.gd`: **134/134** a 30 y **134/134** a 60. Es la regresión previa de giro físico en los ocho mundos, buceo, nieve, viento, salto y faroles; no se modificó esa suite.

Reproducción desde proyecto importado (repetir con ambas cadencias):

```sh
godot --headless --path . --fixed-fps 30 --script tools/tests/test_exit_gate_camera_scope.gd
godot --headless --path . --fixed-fps 30 --script tools/tests/test_camera_reversal.gd
```

La auditoría base registró `portones-field-audit-base.json` (24 entradas, sondeos, campos de cámara y fauna) en el entorno de trabajo temporal; `portones-camera-candidate2.log` contiene la comparación preliminar. Los logs de aceptación del arte integrado fueron `portones-camera-scope-{30,60}.log` y `portones-camera-reversal-{30,60}.log`. Aquí se conservan resultados y método reproducible, no rutas privadas del ordenador ni datos de usuario. Para evidencia visual real se utiliza además `tools/tests/capture_exit_gate_states.gd` en Compatibility con salida gráfica; APK/emulador y recorridos completos se verifican separadamente.

## Revisión gráfica compacta y ajuste del HUD

La primera pasada gráfica de 640×360 en 1-1 y 8-3 descubrió que el encuadre del portón era correcto pero que el ancho mínimo histórico de la fila de estadísticas recortaba **Pausa** fuera del lienzo. También se observó que el texto de acción se superponía a la cara del héroe y un matorral de 1-1 a las piernas. Se reutilizó el tamaño pequeño ya usado en Ruinas/Cristal/Pantano (iconos 26, contadores 84, etc.) en los otros cinco mundos sólo para aventuras principales de ancho lógico ≤720; al volver a 1280 se restauran sus tamaños normales. No se retiran estadísticas, no se ocultan llaves recogidas, no se toca el prólogo, una arena o práctica. La pista se alzó sobre la cara y la decoración del claro quedó detrás de Diego sin retirar su arte ni cambiar colisión.

**Capturas tomadas de las escenas reales** con `capture_exit_gate_states.gd`, Compatibility en llvmpipe, 640×360 y tacto espejo. El banco prepara las llaves mediante el contacto de recogida y luego acciona las tres inserciones y cruza el vano con el enrutador virtual de mandos; no está jugando las fases enteras. Hay 16 capturas por escena, cero fallos de la prueba de captura. Comparación de la **primera integración** del portón (no la versión anterior de main) frente al ajuste de HUD y visibilidad:

| Escena | HUD antes del ajuste | 3 recogidas, 0 insertadas | Giro/encaje de llave | Cruce real completado |
|---|---|---|---|---|
| 1-1 Bosque | [Antes](camara/world_01_level_01-hud-antes.webp) | [Cerrado](camara/world_01_level_01-3-recogidas.webp) | [Giro](camara/world_01_level_01-1-giro-encaje.webp) | [Cruce](camara/world_01_level_01-cruzado.webp) |
| 8-3 Volcán | [Antes](camara/world_08_level_03-hud-antes.webp) | [Cerrado](camara/world_08_level_03-3-recogidas.webp) | [Giro](camara/world_08_level_03-1-giro-encaje.webp) | [Cruce](camara/world_08_level_03-cruzado.webp) |

Estas capturas verifican lectura y no superposición del HUD/tacto en esos dos extremos: Pausa mide 60×54 px lógicos, Vestuario 82×54 y ambos quedan dentro del panel x16…624. Se preserva la visibilidad de los cuatro contadores. El alcance del gesto y el elemento de llave deben evaluarse también con las pruebas físicas de mano/encaje del conjunto; no se confunde una captura con sus tolerancias.

La ampliación de la suite tras ese hallazgo gráfico añade la comprobación de los cuatro contadores, ambos botones, la pista fuera de la cara, la llave superior real de 31 px y la restitución de HUD a 1280 en cada aventura. A cadencias 30 **y** 60 se obtuvieron **963/963** comprobaciones en cada ejecución, sin errores de script: ranura efectiva 16,8–19,1 px, llave 14,9–16,9 px y contador 12,0–13,7 px (72 mediciones de cada uno por cadencia). Giros físicos y restitución de zoom conservan los resultados anteriores. Logs de esta última revisión: `portones-camera-scope-final-30.log` y `portones-camera-scope-final-60.log`.
