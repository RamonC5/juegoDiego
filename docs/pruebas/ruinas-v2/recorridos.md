# Ruinas del Sol · segunda revisión del recorrido completo

Base exacta de esta pasada: `f2a25b494c92c7a5039e77f40be47e929ac3af1d` (después de PR16). Se conservan 24 aventuras de campaña, las tres llaves de cada Ruinas, sus dos faroles jugables sin curación y sus tres claros físicos de autoría. Ningún cambio de este documento altera los secretos aprobados, el jefe o los demás mundos.

## Diagnóstico físico, no solo el nombre de la zona

Se inspeccionaron las tres escenas instanciadas en Godot después de la compactación real de `RoutePacing`, las 16 regiones de autoría y las posiciones de apoyos, cámaras, enemigos, cristales, salida y claros. En 3-1 permanecían dos escalinatas `stones` calcadas en x15750–18900 y x31835–34985. 3-2 obligaba a embarcar en la losa horizontal de x16870–17950 y volvía a repetir dos arcos al final. 3-3 repetía ese doble arco en x23060–24320 y otro ferry plano en x38920–40000 antes de su última llave. Cambiaba el fresco, pero el gesto se reconocía como la misma secuencia.

No se ha vuelto a rellenar una región omitida por la compactación anterior (3-1 cornisa de las vasijas: 585 px de enlace; 3-2 patio de estatuas: 315 px; 3-3 paseo de estelas: 135 px). Tampoco hay una puerta extra antes de las tres llaves. Los seis cambios se integran en `ruins_route_variation.gd`, sobre la copia física compactada. Antes de sustituir un rectángulo o un transporte se comprueba que la referencia original existe; si un perfil futuro altera la autoría, no se retira media ruta. Los recursos `.tres` y las coordenadas de identidad de colección permanecen intactos.

| Aventura y tramo | Antes | Nueva decisión y retorno |
| --- | --- | --- |
| 3-1 · Pórtico del vigía (región 6, x16780–18120) | Escalinata opcional repetida | Dintel sólido con abertura real de 66 px: agacharse por debajo o ascender y520→445→370, coronación y descenso y450→525. Ambos sentidos vuelven al mismo suelo; el cristal inicial y el sol de arriba se pueden omitir. |
| 3-1 · Patio hundido (región 12, x33020–33920) | Misma escalinata y suelo llano | Saltos a cornisas de y525/458/520 o descenso al suelo firme de y688; peldaños de rescate y640, vuelta por cualquiera de los bancos. No es un abismo: permite practicar alturas sin perder progreso. |
| 3-2 · Cantera a dos alturas (región 6, x16870–17950) | Esperar la losa horizontal | Elegir repisas y550/472/418/500 sin esperar o la misma losa inferior. Tres ménsulas bajas y650–668 reciben una caída parcial; desde el centro se ve llegar la losa y se embarca interceptándola, no persiguiéndola hacia el vacío. |
| 3-2 · Contrafuerte y pesa (región 14, x38885–40425) | Dos arcos de agacharse seguidos | El primero conserva su abertura, el segundo se convierte en contrafuerte x39725/y508 que se salta de pie. Subida opcional a repisa y446: espera ante la pesa anunciada, cruza cuando queda en reposo y saltito voluntario para el cristal. El suelo principal y el siguiente reto permanecen abiertos; la pesa no condiciona llave alguna. |
| 3-3 · Gradas del templo (región 8, x23060–24320) | Otra pareja de arcos bajos | Tres pilares sólidos y505/425/355, con peldaños intermedios de recuperación y540/505, y regreso por y450/525. Se aprende a recuperar la cota sin perder vida cuando se baja entre dos columnas. |
| 3-3 · Losa ascendente (región 14, x38920–40460) | Ferry horizontal antes de otra sala | La misma losa `ruinas_03_13_0` sube en diagonal de x39060/y605 a x39860/y440. El trinquete de peso existente permite detener y reanudar el viaje. Tres apoyos bajos permiten recuperar una recepción perdida, desembarco alto y descenso hacia el contrapeso final. Percha opcional x40110–40265/y235, alcanzable por doble salto y vuelta al desembarco; cristal máximo, nunca llave. |

Por cada tramo, el conductor de pruebas recorre la opción principal y la alternativa mediante el mismo controlador de Diego, con salto, agachado, avance, reposo y contacto de suelo reales. La sonda focal toma el comienzo una sola vez en firme, recorre ambas opciones y vuelve sin teletransportar a Diego. El recorrido continuo parte siempre del *spawn* y llega a la salida. Se distinguen las decisiones de los desafíos de llave, que conservan las cámaras reales y sus IDs.

## Premios señalizados: identidad y sitio físico

El roster histórico de cada escena continúa en 74 / 80 / 86 opcionales incluidos cristales; no aumenta el presupuesto. Se recolocan dos soles comunes ya existentes por aventura, además de los dos soles ópticos anteriores que conservan ID y posición. Solo un cristal de recorrido por aventura cambia su posición física; no es un cristal de secreto, y su dificultad sigue siendo inicial/intermedia/máxima. El ID de guardado se genera con la coordenada histórica, no con la nueva.

| Aventura | ID histórico de cristal (prefijo de nivel `world_03_level_NN/crystal/`) | Posición física anterior → nueva | Acción para obtenerlo |
| --- | --- | --- | --- |
| 3-1 | `27125/205` | (27125,205) → (17495,315) | Corona del vigía, por saltos regulares. |
| 3-2 | `45915/65` | (42840,65) → (40185,320) | Borde seguro, esperar el péndulo en reposo y un salto voluntario desde y446. |
| 3-3 | `46125/-60` | (42975,-60) → (40190,186) | Desembarco alto, doble salto hasta percha y235; descenso libre. |

Los seis soles (prefijo de nivel `world_03_level_NN/leaf/`): 3-1 `16855/470` → (17350,321), `36085/392` → (33420,409); 3-2 `18260/551` → (17500,369), `43350/551` → (40180,397), fuera del barrido de la pesa; 3-3 `23535/445` → (23860,220), `43650/551` → (40110,391). La colección ya obtenida continúa tomada y la alternativa baja omite los cristales sin impedir ninguna llave. En 3-2 y 3-3 la selección de soles queda fuera de las fuentes, espejos y receptores de los relés; el filtro es exclusivo de estas escenas de campaña, nunca de otros mundos.

## Repetir las pruebas

Importar recursos con la versión oficial Godot 4.7.2, en Compatibility y con un perfil temporal separado. No confundir `--fixed-fps` (cadencia del arnés) con FPS de un dispositivo.

```bash
godot --headless --audio-driver Dummy --path . --import
for fps in 30 60; do
  for alt in 0 1; do
    for live in 0 1; do
      RUINAS_LIVE="$live" RUINAS_ALTERNATE="$alt" godot --headless --audio-driver Dummy --path . --fixed-fps "$fps" --script tools/tests/test_ruins_journey_routes.gd
    done
  done
done
# Dos elecciones completas con eventos reales del HUD táctil, sin entradas virtuales.
RUINAS_TOUCH_MIRROR=0 RUINAS_ALTERNATE=0 godot --headless --audio-driver Dummy --path . --fixed-fps 60 --script tools/tests/test_ruins_touch_journeys.gd
RUINAS_TOUCH_MIRROR=1 RUINAS_ALTERNATE=1 godot --headless --audio-driver Dummy --path . --fixed-fps 30 --script tools/tests/test_ruins_touch_journeys.gd
# Focos de ida y vuelta; adicionalmente salto variable del cristal del contrafuerte.
RUINAS_TOUCH_MIRROR=0 godot --headless --audio-driver Dummy --path . --fixed-fps 60 --script tools/tests/test_ruins_route_variation.gd
RUINAS_TOUCH_MIRROR=1 godot --headless --audio-driver Dummy --path . --fixed-fps 30 --script tools/tests/test_ruins_route_variation.gd
RUINAS_SUITE=2 RUINAS_TOUCH_MIRROR=1 RUINAS_VARIABLE_CRYSTAL=1 godot --headless --audio-driver Dummy --path . --fixed-fps 30 --script tools/tests/test_ruins_route_variation.gd
```

La variante sin fauna se usa exclusivamente para provocar derrotas deliberadas y comparar apoyos/retornos en las mismas condiciones. La ruta viva conserva las dos máscaras, salud e inmunidad naturales y la escena de Escaral sin simular su derrota. Los eventos táctiles son automatizados por tick para verificar el juego, no una partida de una persona ni prueba de un teléfono físico. `RUINAS_SUITE=1|2|3` permite focalizar una sola aventura.

## Medición comparable

Base `f2a25b4`: principal viva 185,25 / 233,78 / 266,40 s simulados, 96/96 a 30 y 60 imágenes/s; táctil normal 184,50 / 233,77 / 266,17 s (99/99), espejo alternativo 188,68 / 233,77 / 267,67 s (103/103). Es el mismo recorrido automatizado, no el presupuesto histórico de 18–22 minutos de primera partida.

La pasada candidata con nueva composición, física, fauna, trampa y cristales completó el táctil normal en 196,67 / 233,77 / 256,32 s (132/132) y espejo alternativo en 200,05 / 241,70 / 259,40 s (136/136). Salud final 2/1/2 y 1/2/1 impactos naturales en cada una; máxima inmunidad 1,2 s real de daño. Los tres cristales reubicados se obtienen físicamente y persisten en la opción principal; pueden omitirse en la alternativa. No se ha aumentado la longitud ni impuesto tiempo artificial de espera. Estas cifras son una muestra instrumental de la revisión: no acreditan el ritmo de un niño de diez años.

| Ensayo local de recorrido, candidato `eda8dac` | Resultado |
| --- | ---: |
| Geometría principal 60 (dos reintentos por aventura), 193,68 / 235,55 / 251,17 s | 135/135 |
| Geometría alternativa 30, 199,80 / 231,80 / 254,32 s | 139/139 |
| Táctil principal 60 y espejo alternativo 30, fauna activa | 132/132 + 136/136 |
| Ida y regreso focal normal 60 y espejo 30, seis sitios | 130/130 + 130/130 |
| 3-2 espejo 30, salto opcional del cristal, recuperación en refugio (conductor clásico de esta pasada) | 42/42 |
| Manifiesto de campaña y alcance 32 escenas, 60 | 173/173 + 407/407 |
| Desvío histórico de balcón y cambios de escena activos, 60 | 78/78 + 130/130 |

En la recuperación de cantera, Diego cae por su propio movimiento a y650, espera e intercepta la losa antes de que pase (contacto real en y605), desembarca en y600. En el retorno de la losa ascendente baja desde y440 al apoyo y668 y salta de nuevo al banco y600. Ambas maniobras pasan normal y espejo, sin posiciones forzadas. Los cristales trasladados se verifican por ID exacto, contacto y recarga del archivo de colección. La primera sonda usó el salto clásico (altura completa). La prueba posterior de altura variable auténtica del contrafuerte se detalla a continuación. La separación de los soles respecto a los relés no se afirma solo por sus centros: se reserva el barrido completo del haz y se mide cada trayectoria visible mientras Diego gira los espejos. En la sonda real hubo 262 segmentos de 3-2 y 501 de 3-3, con mínima de 69,46 px a los centros de los premios en ambos casos (16/16 a 30 y 60 imágenes/s), presupuesto 80/86 intacto. El filtro anterior de solo el principio y final dejó un acercamiento intermedio de 5,83 px, corregido con muestreo angular de 0,04 rad y margen 44 px (se cubre la distancia entre muestras).

### El peligro se vence leyendo la señal, no bajando el daño

La pasada táctil con gestos mantenidos cada ocho ticks (espejo, ruta alternativa de 3-2) recibió tres golpes si ignoraba aviso de Arcilón, escarabajo y Tablizo. No se redujo el daño. Se añadió una variante del conductor de pruebas que espera el aviso visible, retrocede del arco de Arcilón y del rayo fijo de Tablizo, y salta hacia el nicho ante el escarabajo. No lee ni cambia inmunidad futura, no desplaza al héroe y no modifica el estado de ningún enemigo; comprueba el estado de aviso que la escena dibuja y emite contactos táctiles. El resultado `d4ec525` (fauna revisada) fue 47/47, 241,65 s, **3/3 corazones, cero golpes, inmunidad máxima 0,0 s**, con 375 reposiciones de gesto para 9403 evaluaciones y 53 saltos descentrados. Los tres avisos se sortearon sin daño (`3→3`). La variante de cinco ticks también conserva los tres corazones. No es una partida humana ni se extrapola a todos los niños.

```bash
RUINAS_SUITE=2 RUINAS_CAUTIOUS=1 RUINAS_ALTERNATE=1 RUINAS_TOUCH_MIRROR=1 RUINAS_COARSE_TICKS=8 godot --headless --audio-driver Dummy --path . --fixed-fps 30 --script tools/tests/test_ruins_coarse_touch_journeys.gd
godot --headless --audio-driver Dummy --path . --fixed-fps 60 --script tools/tests/test_ruins_relay_pickup_clearance.gd
```

## Segunda auditoría al congelar producción (`b716773`)

### La luz debe conducir a un receptor y no a un premio

Al probar giros completos se encontraron cinco soles que visualmente podían confundirse con el haz o su previsión, incluso si se recogían antes de verla. No se eliminó ni se añadió un identificador: se conservaron el roster y el orden del resto, y solo se desplazaron sus coordenadas reales. Las distancias son a un segmento realmente trazado, no a la distancia entre centros de dibujos. Se unieron las dos aventuras completas y los barridos focales desde suelo con controles físicos, con haces LIVE y PREVIEW y arena/oclusión real.

| ID histórico (`world_03_level_NN/leaf/…`) | Antes | Nueva posición | Mínimo antes → después (px) | Apoyo/acción |
| --- | --- | --- | --- | --- |
| 01 · `2590/551` junto al espejo | 2674,435 | 2605,440 | 20,27 → 84,68 | Salto voluntario desde suelo firme, al lado del emisor y fuera de su luz. |
| 01 · `3840/551` escalón del reflejo | 3337,477 | 3360,486 | 28,00 → 49,41 | Primer escalón y526: el reflejo despliega la piedra y el jugador sube. |
| 02 · `27790/551` nicho | 28108,453 | 28051,395 | 4,12 → 65,30 | Mismo nicho y502, lado izquierdo; salto voluntario, luego se vuelve al pedal. |
| 03 · `43840/551` peldaño | 40730,499 | 40730,440 | 3,02 → 44,48 | Primer peldaño real y548, salto voluntario. |
| 03 · `44160/490` ascenso | 41035,329 | 41235,245 | 0,57 → 158,46 | Salto desde la cornisa de retorno y378, tras enclavar ambos haces, cruzar puerta y recoger llave; nada de atajos. |

Por cada orientación de arena (-1/0/1) se observó la cobertura de ambos montículos de 0 a 1. En la cámara alta se probaron los nueve pares de orientaciones de ambos espejos, y en cada uno el recorrido completo de la lente de 0 a 1 por peso físico. El par correcto enclava al final. Las dos ejecuciones focales (42/42 cada una) y las dos rutas completas no hallaron ningún sol dentro de 34 px de un segmento LIVE/PREVIEW ni cristal en la franja de 44 px. Los cinco premios anteriores se recogen por contacto auténtico y, al volver a cargar la escena, conservan posición, ID y estado recogido: 33/33 con mano normal60 y espejo30, todas las escenas focales con tres corazones. La distancia a la llave del último premio es 103,94 px; no se confunde con ella ni adelanta su acceso.

### Recorrido y contrajuego continuo en ambas manos

Sobre la producción congelada, el conductor de gestos clásico y con fauna activa completa las tres aventuras seguidas y abre la arena de Escaral sin simular su victoria. Es una pasada instrumentada reproducible, no una partida humana:

| Controles / ruta | Comprobaciones | Tiempo simulado 3-1 / 3-2 / 3-3 | Vida final |
| --- | ---: | --- | --- |
| Clásico principal normal60, óptica incluida | 140/140 | 197,73 / 245,38 / 257,53 s | 3 / 3 / 2 |
| Clásico alternativa espejo30, óptica incluida | 144/144 | 201,10 / 242,00 / 263,30 s | 3 / 3 / 2 |
| Cruceta directa, salto variable principal normal60 | 150/150 | 196,97 / 246,17 / 257,17 s | 3 / 3 / 3 |
| Cruceta directa, salto variable alternativa espejo30 | 153/153 | 198,25 / 241,67 / 270,92 s | 3 / 3 / 3 |

Se leen 9 llaves, 6 faroles sin curación y las tres victorias del archivo. En clásico, el único golpe natural de cada pasada fue en 3-3; la máxima inmunidad registrada fue 1,2 s. La cruceta directa no recibió impactos en estas dos pasadas y nunca tuvo inmunidad. No se ha reducido el daño para obtener estos resultados. La fase2 compacta 640×360 en cruceta directa espejo también completó 50/50 con 3/3 y daño cero; el ensayo independiente del clásico a 640 normal30 y espejo60 completó 47/47 cada uno.

Un aprendizaje de conducción fue relevante: tras leer al escarabajo, no hay que volver contra su cuerpo porque se haya rebasado una coordenada intermedia del guion. El recorrido ahora salta y sigue físicamente hasta el refugio x27910, y solo se considera atravesado ese marcador de paso (no llave ni pedal). Las pasadas de espejo 30 y GL completo de 3-2 llegaron a ese banco y a la meta con tres corazones. La lectura de avisos se registra por ciclo de ataque; no se retrocede hacia quien ya quedó detrás. El ensayo de gestos mantenidos cada ocho ticks en 3-1 también mostró la posibilidad de vencer los avisos y la recepción prudente en la repisa, sin alterar la fauna.

En la terraza final, una recepción en la esquina de la piedra x45215/y515 dejaba el pie en x45199,69/y522,74, con normal real (-0,817,-0,576), suelo y pared, velocidad cero y sin enemigo en contacto. El guion insistía únicamente en avanzar; la prueba corregida responde como el jugador: tras diez ticks bloqueado contra la esquina de un apoyo elevado real, pulsa Salto. Se reprodujo el punto exacto y el pie pasó a x45209,8/y456,59 en vuelo y a x45442,74/y514,93 en contacto de suelo, completando la meta. **No se cambió una colisión ni se ocultó una derrota:** se verificó la maniobra de recuperación por el mando del jugador, no un supuesto arreglo del motor.

### Altura variable de verdad, no un interruptor en la etiqueta

El control clásico conserva por diseño el salto de altura completa al tocar. Para verificar también la opción de accesibilidad por altura variable se seleccionó la cruceta directa y `full_jump=false`; la prueba mantuvo la huella entre 6 y 24 ticks de física y la soltó de verdad. No hay eje virtual. La prueba focal del cristal del contrafuerte mantiene seis ticks (0,10 s), mide un ápice de 85,97 px y lo recoge con su ID histórico. En las rutas completas, los saltos cortos de ocho ticks en apoyos próximos midieron alrededor de 99,08 px y los largos alcanzaron 134–136 px en apoyos ordinarios (en algunos móviles, más energía por su trayectoria). Las tres aventuras se completaron con ambos tipos de salto en cada fase; el ascenso de la percha requiere dos nuevos contactos separados. El conductor toma carrera real sobre piedra antes de saltar una separación amplia, recibe en el borde alcanzable y camina sobre el apoyo al destino, en lugar de exigir un salto largo quieto desde mitad de la losa. En cantera baja embarca hasta la parte central del tablero antes de soltar el pulgar. No se cambió la preferencia del mando clásico ni la física de salto.

Reproducción de los ensayos adicionales (Godot 4.7.2, `--fixed-fps` es reloj de simulación, no medición de rendimiento móvil):

```bash
# Todos los corredores ópticos y viaje completo; barrido focal en todas las orientaciones.
RUINAS_CAUTIOUS=1 RUINAS_OPTICS_EXPECT_CLEAR=1 godot --headless --audio-driver Dummy --path . --fixed-fps 60 --script tools/tests/test_ruins_optical_pickup_corridor.gd
RUINAS_CAUTIOUS=1 RUINAS_ALTERNATE=1 RUINAS_TOUCH_MIRROR=1 RUINAS_OPTICS_EXPECT_CLEAR=1 godot --headless --audio-driver Dummy --path . --fixed-fps 30 --script tools/tests/test_ruins_optical_pickup_corridor.gd
RUINAS_OPTICS_SWEEP=1 RUINAS_OPTICS_EXPECT_CLEAR=1 godot --headless --audio-driver Dummy --path . --fixed-fps 60 --script tools/tests/test_ruins_optical_pickup_corridor.gd
RUINAS_OPTICS_SWEEP=1 RUINAS_TOUCH_MIRROR=1 RUINAS_OPTICS_EXPECT_CLEAR=1 godot --headless --audio-driver Dummy --path . --fixed-fps 30 --script tools/tests/test_ruins_optical_pickup_corridor.gd
# Cinco identidades, contacto físico y reapertura de guardado.
godot --headless --audio-driver Dummy --path . --fixed-fps 60 --script tools/tests/test_ruins_optical_reward_collection.gd
RUINAS_TOUCH_MIRROR=1 godot --headless --audio-driver Dummy --path . --fixed-fps 30 --script tools/tests/test_ruins_optical_reward_collection.gd
# Cruceta directa auténtica, ambos recorridos; RUINAS_DIRECT_COMPACT=1 usa 640×360.
RUINAS_CAUTIOUS=1 godot --headless --audio-driver Dummy --path . --fixed-fps 60 --script tools/tests/test_ruins_variable_touch_journeys.gd
RUINAS_CAUTIOUS=1 RUINAS_TOUCH_MIRROR=1 RUINAS_ALTERNATE=1 godot --headless --audio-driver Dummy --path . --fixed-fps 30 --script tools/tests/test_ruins_variable_touch_journeys.gd
```

### Fotogramas de las dos alternativas jugadas

[Seis comparativas de recorrido sobre el framebuffer real de la producción congelada, con registro y comandos](recorridos-capturas/README.md). El viaje completo normal 60 produjo ocho vistas y 161/161 comprobaciones; la alternativa espejo 30 produjo ocho vistas y 165/165, incluyendo el salto real de recuperación de la esquina de terraza. En ambos se parte del nacimiento, se conserva la fauna activa y se lee el guardado real de las tres victorias. Las imágenes muestran el HUD y las colisiones por sus pies reales, sin recolocar a Diego sobre un apoyo.

Las tres fichas v2 de nivel pasan `--actual`; el inventario histórico del repositorio no incluye una ficha JSON v2 del jefe Escaral (solo su ficha Markdown) y los nombres documentales locales de cristales se repiten entre aventuras. No se ha cambiado esa documentación histórica ni los IDs de ejecución para forzar `--mundo`. Las pruebas de manifest y las 32 escenas sí comprueban IDs de ejecución distintos, el jefe real e invariantes de alcance. Quedan pendientes partidas humanas en teléfono y Windows físicos; la validación Android emulada y Windows automatizada se registra en Actions.
