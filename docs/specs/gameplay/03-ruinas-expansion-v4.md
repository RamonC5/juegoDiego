# Ruinas del Sol · ampliación V4 de las tres aventuras

Estudio previo iniciado a las 16:55 UTC del 24/12/2026. **No se inicia la implementación hasta acabar el mínimo de 30 minutos de estudio de campaña y recibir el visto bueno de integración.** La petición es ampliar en dos minutos de juego real cada aventura, no prolongar pasillos o repetir obstáculos. Mandan el PROMPT_REMASTER_DEFINITIVA, `03-ruinas.md`, fauna V8, bifurcaciones V3, la spec común de puertas/faroles y los controles táctiles: este documento los complementa. El jugador debe sentir que descubre estancias distintas de la pirámide, no simplemente recorrer una carretera larga.

## 1. Referentes y traducción, no copia

Referencias primarias de Nintendo, consultadas el 24/12:

| Referencia oficial | Principio de dinamismo | Aplicación original en Ruinas |
|---|---|---|
| [New Super Mario Bros. U Deluxe, fase 2-1](https://www.guiasnintendo.com/2c-switch/new-super-mario-bros-u-deluxe/guia-new-super-mario-bros-u-deluxe/fase-2-1.html) | Apoyos de piedra que ceden al pisar y surtidores de arena | Losas de arenisca lastradas que responden al peso y pozos de sedimento con plataformas elevables |
| [2-2](https://www.guiasnintendo.com/2c-switch/new-super-mario-bros-u-deluxe/guia-new-super-mario-bros-u-deluxe/fase-2-2.html), [2-3](https://www.guiasnintendo.com/2c-switch/new-super-mario-bros-u-deluxe/guia-new-super-mario-bros-u-deluxe/fase-2-3.html) | Diferencias entre exterior y cueva, surtidores, rutas altas y bajas | Tolvas, cámaras en penumbra legible y galerías con recuperación por repisas inferiores |
| [Torre del desierto](https://www.guiasnintendo.com/2c-switch/new-super-mario-bros-u-deluxe/guia-new-super-mario-bros-u-deluxe/fase-2-torre.html) | Accionamiento de tornillos que desplazan bloques temporalmente, bolas rodantes | Discos de contrapeso agachables, tornos solares y canal de piedras labradas |
| [2-4](https://www.guiasnintendo.com/2c-switch/new-super-mario-bros-u-deluxe/guia-new-super-mario-bros-u-deluxe/fase-2-4.html), [2-5](https://www.guiasnintendo.com/2c-switch/new-super-mario-bros-u-deluxe/guia-new-super-mario-bros-u-deluxe/fase-2-5.html) | Alternancia de alturas, proyectiles y soportes que se elevan con el contacto | Ascensores de arena y losas activadas por peso con nichos de espera |
| [Castillo](https://www.guiasnintendo.com/2c-switch/new-super-mario-bros-u-deluxe/guia-new-super-mario-bros-u-deluxe/fase-2-castillo.html) | Coordinación de plataformas y grandes bloques móviles | Secuencias de contrapesos encadenados y puertas de presión en cámaras solares |
| [Super Mario Odyssey](https://www.nintendo.com/es-es/Juegos/Juegos-de-Nintendo-Switch/Super-Mario-Odyssey-1173332.html) | Exploración de escenarios temáticos con diferentes alturas y espacios | Pirámide, terraza, cantera y observatorio conectados físicamente |
| [Ask the Developer: Super Mario Bros. Wonder, capítulo 3](https://www.nintendo.com/en-gb/News/2023/October/Ask-the-Developer-Vol-11-Super-Mario-Bros-Wonder-Chapter-3-2461479.html) | Variedad, descubrimiento y decisiones accesibles | Alternar prueba, dominio y descanso; rutas de rescate sin castigar un único error |

Se adoptan principios de diseño, nunca mapas, diseños exactos, personajes, imágenes, melodías ni grabaciones protegidas. Se conserva la identidad de Ruinas del Sol.

## 2. Inventario observado y presupuesto

Instantánea de escenas inicializadas en ejecución desde el checkout de campaña: las tres aventuras tienen la misma estructura general y un tramo con bifurcación V3 autónoma, pero la última llave queda lejos de una salida situada en el borde del escenario. Todas las superficies terminan en la anchura publicada. Medición base de recorrido continuo de geometría/objetivos sin fauna (no una partida humana ni tiempo de referencia de combate):

| Aventura | Anchura / portón anterior | Faroles activos | Última llave | Bifurcación V3 x | Fauna (familias) | Opcionales | Tiempo base |
|---|---:|---|---:|---|---:|---:|---:|
| 3-1 | 47585 / 47405 | 12760,35145 | 41363 | 35770–38590 | 27 (3) | 74 | 196,53 s |
| 3-2 | 47325 / 47145 | 12760,34885 | 41038 | 31930–34750 | 21 (4) | 80 | 238,78 s |
| 3-3 | 47250 / 47070 | 12760,34810 | 41183 | 6010–8830 | 22 (5) | 86 | 255,22 s |

Velocidad efectiva base estimada: 240, 197, 184 px/s. Suelo/cámara original concluyen antes de la ampliación; la última intervención no reemplaza los espejos, puzles, contrapesos, rutas V3 ni estaciones originales. Nuevos capítulos estrictamente contiguos a la anchura previa. El portón existente se reubica con 3 llaves, conserva su ID, encaje de llaves y cruce físico. No se añade segundo portón ni cuarta llave. No aumenta número de piezas, hojas ni IDs: 3–6 recompensas comunes no especiales se redistribuyen a apoyos altos que requieren saltar/desviar ruta; nunca secretos/premios V3. El integrador conserva 2 faroles, evaluará mover los mismos índices al remanso original x25360 (aprox. 1/3) y al nuevo remanso inicial +420 (aprox. 2/3); los claros físicos existentes no se borran.

| Aventura | Longitud anexo | Objetivo nuevo x | Tiempo activo objetivo | Marcha ideal 330 px/s | Tiempo adicional de juego requerido |
|---|---:|---:|---:|---:|---:|
| 3-1 | 26000 | 73385 | 105–135 s | 78,2 s | 27–57 s |
| 3-2 | 24500 | 71625 | 105–135 s | 73,6 s | 31–61 s |
| 3-3 | 24500 | 71550 | 105–135 s | 73,6 s | 31–61 s |

Los tiempos incluyen saltos coordinados, aproximarse a un disco, subir por ascensores y esquivar/derrotar fauna. No cuentan derrotas, pausa, teletransporte, cargar partida ni esperar parado artificialmente. Presupuesto local 120 s orientativo, no medición. La aceptación exige recorrido de principio a fin del añadido con controlador, sin usar cambios directos de posición ni suprimir mecanismos; distinguir prueba geométrica/física y fauna viva. Evaluar cuánto tarda además una partida humana posterior; no afirmar que se probó con un niño.

## 3. Lenguaje mecánico original

- **G, pozo de arena:** losa de piedra realmente móvil, presión cíclica de sedimento; polvo y relieve anuncian aproximadamente 0,7 s; subida 1,3 s, espera 0,7–1 s y descenso. Desnivel de 125–220 px; el cuerpo transporta a Diego con sus colisiones y puede rescatarse por repisa baja. No salto invisible de 220 px.
- **S, losa lastrada:** contacto real con pies provoca descenso limitado de 65–110 px, sin destruir el soporte. Al soltar se recupera. Su faldón/polea es visible y hay apoyo secundario; no perder una vida por esperar sobre ella.
- **T, disco de torno:** mantener abajo/agachado sobre sello de piedra mueve bloque unido a torno, por 140–260 px horizontal o 100–180 vertical, hold y retorno. No añade botón, no requiere precisión de píxel. Reaccionar pulsando otra vez. Relieve y contrapeso giran con estado real; bloque no aparece por arte de magia.
- **P, prensa:** contrapeso baja/bloque separa volúmenes de paso; el jugador espera en nicho visible o cruza durante hueco. Si existe intersección se retiene/retrae, no aplana a Diego. Abrir/cerrar modifica el collider, no solo el dibujo.
- **R, piedra rodante:** roca labrada física recorre un canal delimitado, avisa con polvo en origen visible, tiene trayectoria orientada/pendiente y contacto barrido sin atravesar hitbox; velocidad ~210–280 px/s. Alcanza a Diego, no paredes interpuestas; una colisión aplica el daño usual, sin garantías de invencibilidad ni trucos de máscara. Refugios elevados y salida antes de reinicio.
- **E, contrapesos encadenados:** dos o tres cuerpos físicamente móviles con distintas alturas, con fases que se leen de sus apoyos y cadenas; no plataformas que levitan. Variar secuencia y necesidad de desplazarse/escoger nicho.
- **L, legibilidad espacial:** exterior, galería, pozo, techo y claro con siluetas y arte de profundidad diferenciados, soportes visibles anclados al relieve real. Interiores no ocultan caminos de colisión, evitar largas líneas rectas y techo falso.

Envolvente de física existente: andar 210, correr 330 px/s, g1700, salto680 y segundo590, alzadas ideales 136/+102 px. Saltos simples de diseño ≤180 px de hueco y alzadas normales ≤100 px; dobles ≤280 px. Los desniveles mayores reciben elevador o escalones reales. Probar 30/60, normal y compacto: toda recepción necesaria se anticipa visualmente y cabe en la zona jugable excluyendo HUD y controles; ni pausa ni efectos alteran física.

## 4. Ritmo y diseño por aventura

El rango es relativo a la antigua anchura y no describe un corredor vacío. Cada capítulo incluye varios apoyos, variaciones de altura, peligros con descansos y cambios de recorrido; el objetivo de P50 es 120 segundos activos (aproximación). Se alterna exterior luminoso e interior protegido por arquitectura; no se repite una misma celda con distintos nombres. Ceder un salto o retorno nunca bloquea más de un ciclo ordinario; el jugador puede recular.

### 3-1 · Aprender los ritmos de la pirámide

| Tramo | Capítulo | Mecánica propia / contraste | Tiempo |
|---|---|---|---:|
| 0–3500 | estela_umbral | Remanso +420, dos losas S que ceden al pisar y terrazas de duna | 15 s |
| 3500–7100 | pozo_del_sol | Dos G con distinta altura y orientación, repisa lateral; premio en friso alto | 18 s |
| 7100–10800 | canal_de_estelas | R hacia el canal con nichos y salidas por escalera; cruce y salto | 16 s |
| 10800–14500 | torno_del_patio | T acciona bloque ascendente, regresa despacio; posibilidad de reintentar | 19 s |
| 14500–18300 | galeria_de_sedimento | S y cornisa alta, alternativa de abertura inferior; premio deliberado | 17 s |
| 18300–22100 | reloj_de_arenisca | E de brazos contrapuestos y R en canal exterior separado | 18 s |
| 22100–26000 | umbral_del_compas | T abre prensa P; frontón del portón, claro final ≥500 px | 17 s |

Fauna ya existente: Arcilón (peso), Dunizco (arena), Tablizo (alas). Enseñar primero una de las conductas en entorno controlado y después combinar dos, no apilar todas junto al mecanismo.

### 3-2 · Cantera y sedimentos móviles

| Tramo | Capítulo | Mecánica propia / contraste | Tiempo |
|---|---|---|---:|
| 0–3400 | boca_de_la_cantera | Remanso +420, losa S inferior, transición al interior | 17 s |
| 3400–6900 | vasos_del_desierto | G en tolva profunda y segundo surtidor corto, premio tras subir | 18 s |
| 6900–10300 | friso_movil | T mueve bloque en horizontal, retorno visible, salto lateral | 16 s |
| 10300–13800 | cantera_rodante | R por dos canales a distinta altura y P; nicho intermedio | 18 s |
| 13800–17300 | nicho_del_escarabajo | Pasar bajo arco agachado o subir a cornisa con E diagonal | 17 s |
| 17300–20900 | contrapesos_del_cauce | E y T enlazados, recuperación S inferior; premio alto | 18 s |
| 20900–24500 | puerta_de_luz | P alterna con refugios y R independiente, claro final ≥500 px | 16 s |

Fauna: las tres familias anteriores más Pilastrón, reservado para tramos con refugio y espacio de acción. Los grandes no impiden la única recepción, la primera entrada al nuevo capítulo queda libre.

### 3-3 · Observatorio y eclipse

| Tramo | Capítulo | Mecánica propia / contraste | Tiempo |
|---|---|---|---:|
| 0–3300 | escalera_del_calendario | Remanso +420, ascensión de escalones y E con variación de altura | 17 s |
| 3300–6650 | camara_de_la_pesa | Dos P alternadas, pausa en cámara intermedia | 19 s |
| 6650–9950 | conducto_del_sol | R, torno T, salto a rescate inferior | 17 s |
| 9950–13350 | azotea_del_eclipse | Tres S con distinto recorrido, G de salida, premio elevado | 18 s |
| 13350–16700 | doble_cabrestante | E y T en dos alturas, reintento sin reloj | 17 s |
| 16700–20100 | vestibulo_del_equinoccio | P y sello T con orden visible por relieve, premio opcional | 18 s |
| 20100–24500 | umbral_del_observatorio | R + S alternadas, dintel bajo/alto y claro final seguro ≥500 px | 14 s |

Fauna: añade Solrueda sin excluir a Arcilón, Dunizco, Tablizo y Pilastrón. El aumento de dificultad viene de tomar decisiones, no de reducir el tiempo de reacción a un fotograma ni de inflar corazones. Hasta 10–14 encuentros como presupuesto inicial, ajustado tras la prueba viva (5–10 definitivos), de las familias ya autorizadas, con activación por proximidad, persecución V8 y techos alcanzables. Evitar fauna simultánea en el mismo ascensor o en claro de farol/portón. Reutilizar rosters y `spawn_index` únicos; metadatos de soporte real y patrulla restringida.

## 5. Acabado y aceptación

- Uso de arte de arenisca, relieves, juntas, friso y luminosidad original W3 (`solar_ruins_art`, `solar_ruins_v2_art`, `solar_route_surface` y atlas solar). Recortar sin deformar. No rectángulos planos ni figuras básicas como arte final. El apoyo visible y el collider coinciden; cada plataforma móvil tiene origen arquitectónico (ranura, vara, cadena o tolva). Profundidad y silueta distintas entre estancias; no pintar como suelo los huecos. Contraste en escala de grises, 640×360 y 1280×720. Capturas comparables en acción, no solo diagramas.
- Efectos de polvo/fracturas limitados y asociados al estado físico; funcionamiento igualmente sin audio y en movimiento reducido. No se añade ni sustituye música/audio. Si no existen recursos reutilizables autorizados, no inventar grabaciones. Pausa detiene toda física; la velocidad de los mecanismos debe ser la misma en 30/60.
- Validar desde entrada normal de aventura y puerto/objetos existentes, conservación de 3 llaves, 2 faroles, puerta real, secretos, 74/80/86 piezas y IDs, bifurcación V3 de ambos territorios, sin cambiar otros mundos ni jefes. Nada exige importar un guardado nuevo.
- Medir recorrido activo de cada extensión, sin teletransportes en su tramo, primero sin fauna solo como diagnóstico geométrico y después fauna viva con entradas reales; indicar corazones, reintentos, fallos y tiempos. Las recompensas opcionales deben requerir desvío, no marcha horizontal normal. Las caídas de losas dejan recuperación real; prueba de reintento de cada torno/prensa/ascensor y daño causal de piedra. No falsear pruebas con colisiones alteradas, `take_damage` deshabilitado, velocidad forzada ni `position` directa dentro del tramo medido.
- Prueba focal de 30/60, táctil compacto y visual normal si el entorno lo permite; distinguir mediciones reales de estimaciones, rendimiento de escritorio de dispositivo físico y una simulación de una partida humana.

## 6. Contrato de integración

Módulo exclusivo `game/features/levels/biomes/solar_expansion_v4.gd`: `static func lengths() -> Array` devuelve [26000,24500,24500]; `static func install(stage:ForestStage,start_x:float,goal_x:float)->Dictionary` construye escenarios nuevos tras `stage.start()`, con definición de anchura y meta ya ampliada. Usa `campaign_extension.gd` para suelo, cornisa y fauna (registro exacto de colisión); no duplica instalaciones anteriores. Metadatos de salida: `rest:Array[Vector2]` sobre bancos seguros y `chapters:Array[Dictionary]` con id/start/end/mechanics/tests, y `reward:Vector2` en 3–6 capítulos. El integrador traslada piezas comunes no especiales sin variar ID. No se oculta el antiguo suelo, no se cambian las llaves existentes ni se pisa fauna de la ruta original. El portón/seguro de llegada y la cámara comparten el nuevo goal_x; el último tramo de 500 px no contiene enemigos ni mecanismos de daño. Los auxiliares y pruebas focales serán exclusivos de Ruinas.

## 7. Plano de ingeniería del añadido (antes del código)

Cada capítulo tiene dos secuencias situacionales, un tramo de entrada/salida y cambio topográfico entre ambas. Coordenadas siguientes en px **relativas al capítulo**. `tipo(x, ancho, y entrada → y salida)`. El pozo posee suelo recuperable a y 700–730 y una recepción que no excede el salto doble desde aquella losa. Para G/T, la losa llega a cota destino y el jugador recupera la orilla alta mediante ella; para S/E, varias piedras reparten el vano. Las orillas de R y P son suelos continuos de cota indicada. A indica arco bajo físico con dos soluciones locales (pasar agachado o saltar sobre dintel), no un dibujo ni una segunda ruta larga que sustituya a V3.

| Aventura · capítulo | Primer reto | Segundo reto | Contraste |
|---|---|---|---|
| 3-1 · estela_umbral | S(1120,520,600→550) | S(2400,480,555→600) | contacto, un peso lento y otro corto; patio abierto |
| 3-1 · pozo_del_sol | G(540,480,600→430) | G(2100,510,570→410) | dos subidas de distinta amplitud, pozos visibles |
| 3-1 · canal_de_estelas | R(420,930,575→575) | R(2110,1020,600→600) | refugios laterales alternados, canal inverso |
| 3-1 · torno_del_patio | T(540,510,600→440) | T(2100,490,575→455) | transporte accionado por los pies, retorno pausado |
| 3-1 · galeria_de_sedimento | S(680,520,560→510) | A(2350,260,600→600) | salir por arriba o bajo el arco, galería clara |
| 3-1 · reloj_de_arenisca | E(580,660,600→535) | R(2260,900,570→570) | coordinación vertical, canal exterior |
| 3-1 · umbral_del_compas | T(500,490,600→455) | P(2580,260,600→600) | disco y prensa, claro final 1060 px |
| 3-2 · boca_de_la_cantera | S(1080,535,600→500) | A(2390,280,600→600) | ruina quebrada y paso bajo/alto |
| 3-2 · vasos_del_desierto | G(440,540,600→410) | G(2040,480,570→445) | gran tolva y segunda corta, luz de tiro |
| 3-2 · friso_movil | T(520,510,600→470) | E(2170,580,545→490) | torno horizontal ascendente, friso colgado |
| 3-2 · cantera_rodante | R(440,960,545→545) | A(2050,200,600→600), P(2390,260,600→600) | canal superior, bóveda cortarrayos y prensa inferior |
| 3-2 · nicho_del_escarabajo | A(570,330,600→600) | E(2010,650,565→465) | cornisa de exploración y galería elevada |
| 3-2 · contrapesos_del_cauce | E(620,620,600→530) | T(2180,510,570→430) | pozos de contrapesos en sentido opuesto |
| 3-2 · puerta_de_luz | P(550,250,600→600) | R(1800,900,600→600) | alternar presión y salto, claro final 900 px |
| 3-3 · escalera_del_calendario | E(960,580,600→525) | T(2120,490,570→430) | ascensión de rueda solar |
| 3-3 · camara_de_la_pesa | P(630,250,530→530) | P(2040,280,600→600), A(2700,235,600→600) | dos prensas desfasadas, descansillo y bóveda de escape |
| 3-3 · conducto_del_sol | R(430,920,580→580) | A(1640,210,600→600), T(2090,500,600→455) | refugio bajo, corte físico de línea de visión y torno |
| 3-3 · azotea_del_eclipse | S(440,680,600→530) | G(2010,490,580→425) | tres piedras cedentes y salto a surtidor |
| 3-3 · doble_cabrestante | E(440,690,600→515) | T(2010,510,550→410) | dos alturas ligadas y torno más exigente |
| 3-3 · vestibulo_del_equinoccio | P(530,250,540→540) | P(2390,270,600→600) | primera prensa rítmica, última de disco |
| 3-3 · umbral_del_observatorio | R(420,1050,600→600) | S(2180,520,555→520), A(3300,280,600→600) | piedra, losa y dintel, despeje final ≥600 px |

Estas coordenadas son autoría, no medidas de juego: se ajustan tras pruebas reales de recepción, ritmo y legibilidad. El paso entre cotas presenta escalones de piedra o rampas de apoyo real, no un tramo rectangular de 2.000 px sin acción. Solo en entrada/salida, refugio o canal que requiere correr se supera una superficie horizontal de 500 px. Cada premio nuevo posicionado (misma ID histórica) se coloca sobre una cornisa accesible y fuera de la línea normal de pies; por capítulo no duplicar el número de premios.

Ingeniería prevista: heredar `ForestMovingPlatform` para losa dinámica y aprovechar su cuerpo `AnimatableBody2D`, soporte unidireccional, prioridad física −10, transporte real de pasajero y reinicio; controlar por contacto `carries(hero)` o tiempo en estado local. T utiliza el control existente `crouch`, con un retén que permita saltar a la salida aun después de soltar. P usa hoja colisionable y se detiene si su barrido intersecta la cápsula; R comprueba segmento barrido, no un hitbox fijo a la posición final, y obstáculo real. Las piezas físicas nuevas se indexan expresamente en `solar_camera_preview` (por recinto local y referencias de colisión, no alturas ficticias); el encuadre conserva su amortiguación. El fondo utiliza `solar_gallery_v2` y el mismo fresco pintado, patios, ventanas y tiros con distinta silueta, no otra instalación completa de la pirámide. Los nodos de arte enlazados a mecanismos solo redibujan cerca de la cámara; no se retesela el anexo entero cada fotograma.

### Verificación analítica de la envolvente (estudio, no prueba de ejecución)

Integración explícita de la gravedad original `v+=1700*dt; y+=v*dt`, horizontal ideal a 330 px/s y segunda pulsación variada en todos los ticks posibles del primer arco. Recorridos horizontales máximos aproximados al cruzar la cota en descenso (sin margen de cuerpo, aceleración, daño, velocidad de losa ni ayuda del jugador):

| Alzada hasta recepción | 30 Hz salto simple / doble | 60 Hz simple / doble |
|---|---:|---:|
| −140 (recepción inferior) | 319 / 539 | 319 / 550 |
| 0 | 253 / 473 | 259 / 484 |
| +80 | 209 / 429 | 215 / 435 |
| +120 | 154 / 363 | 171 / 391 |
| +170 | — / 352 | — / 363 |
| +190 | — / 330 | — / 341 |
| +220 | — / — | — / 286 |

Por eso no diseñar un aterrizaje obligatorio en subida de 220 px, aun cuando una rama a 60 Hz parezca alcanzable; a 30 Hz puede ser imposible. Los vanos altos G/T de 480–540 y desniveles 120–190 exigen un apoyo intermedio; los E de 580–690 tampoco se saltan desde el borde de una sola vez. Las travesías entre centros de losas se convierten en saltos cortos desde sus bordes. Una losa S final descendente admite que un jugador experto haga un doble salto largo como atajo local, no que se salte capítulos ni objetivos históricos. Esta tabla no certifica que los cuerpos ni sus recepciones estén construidos correctamente: se contrastarán con entrada real.

Los encuentros de fauna grande del añadido tendrán una vasija de barro existente (catálogo de proyectiles del juego, índice 3) en un banco firme anterior, con reposición y límite de recuperación normales. También en uno o dos patios con fauna pequeña para permitir resolver por salto o lanzamiento. No añaden moneda ni llave; no se exige recogerlas para activar mecanismos. El disco, el peso, la arena y las prensas sustituyen cualquier tentación de repetir dianas de Bosque; el jugador usa los verbos existentes (saltar, agacharse, transportar/lanzar), sin instrucciones extra en el recorrido.

Segundo contraste de ritmo antes de implementar: sobre la marcha ideal en horizontal, el modelo de esfuerzo añade aproximadamente G +2,8 s, S +1,2, T +1,9, P +1,7, R +1,0, E +2,4, A +1,6; reserva además ~8 s de escalones y ~7 de esquivas/decisiones de combate por aventura. Aplicado al plano previo a los ajustes de prueba (3-3 de 23700 px, sin las tres bóvedas adicionales) daba 116,8 / 115,0 / 110,7 s. Es una estimación sensible a los ciclos y habilidad, no tiempo de juego comprobado. No se impone el intervalo con esperas artificiales; podrá modificarse longitud, orden o cantidad de situaciones si una medición de partida razonable queda fuera del margen.

Sonda previa temporal sobre la escena 3-1 original, contactos táctiles reales, fauna aislada únicamente para medir cinemática, carrera 330 px/s: a 30 Hz/640×360 se observa salto simple de 124,7 px de alto / 264,0 de alcance en firme, doble pulsando cerca del ápice 215,6 / 429,0; a 60 Hz/1280×720 simple 130,3 / 264,0, doble 227,4 / 423,5. Al agacharse la cápsula mide 58 px y marcha 90 px/s. Se observó que el arrastre fijo de 49 px del conductor histórico producía sólo 253 px/s en 1280×720; se calibró la distancia del gesto a las dimensiones reales de los controles (`_travel`, `_dead_zone`), no se modificó física ni entrada virtual. Esta comprobación de base respalda los vanos altos y la abertura de 65–69 px de los dinteles. La prueba de duración V4 reproducirá el gesto correctamente dimensionado y distinguirá si realmente se corre, no confundirá un error de driver con mayor duración del diseño.

Inspección de atlas de arte original: `mural.webp` ya contiene arco abierto con estandartes y relieve de halcón, además de relojes/tornos pintados; estos dos últimos no se colocan detrás de mecanismos nuevos porque simularían otra parte móvil que no funciona. Se aprovechan los módulos de ventana fracturada, patio y tiro de `solar_gallery_v2`, con cámaras de sillería retranqueada (`chamber_recess`) en pozos/contrapesos. `sun_relief.webp` aporta textura de arenisca agrietada y un rostro solar tallado para la roca rodante (contorno físico conservador); `parts.webp` aporta poleas, pesas, ruedas, pistón y disco solar con alfa. Mantener proporción de las fuentes y contrastar el suelo cercano contra el fondo cálido oscurecido; no usar la figura del halcón como criatura jugable ni el medallón del fondo como diana.

### Protocolo de la prueba focal a ejecutar tras el estudio

Instanciar el catálogo real de la aventura, colocar el punto de inicio focal una sola vez en la antigua orilla firme (antes de x inicial) y después no escribir nunca la posición de Diego. Medir ticks de 30/60 con controles táctiles: desplazamiento escalado según área del HUD, Salto desde botón, agacharse con arrastre abajo, acción de vasija si se usa. Avanzar por orillas auténticas (subida con salto; espera de caída física en bajada); embarcar en losa usando cota/posición observada, no la de destino; comprobar `carries` real, llegar a otra losa/salida y volver a banco. En T mantener agacharse sobre cuerpo real hasta que alcance salida; no invocar el estado de mecanismo. En G/E calcular relación de cota, no saltar a un destino imposible. En P esperar su apertura por ciclo o pisar disco real, y comparar forma física de hoja; no cambiar `open_progress`. En R saltar cuando la roca se aproxima, y en sonda independiente verificar que una colisión visible de su cuerpo causa el daño normal. En A demostrar agachado bajo dintel o subida sobre su apoyo verdadero. Registrar tiempo y salud por capítulo, andadura/reintentos, contacto con apoyos y recepción; parar ante fallo, no recolocar para salir. Llegar desde el añadido hasta el banco del portón; la comprobación de insertar todas las llaves históricas se hace en prueba común de misión (la sonda focal no se fabrica las llaves). La prueba continua histórica tiene expectativas antiguas de faroles/portón: si se usa, adaptar el conductor al mapa V4, no informar como verde si se detiene por el mapa nuevo.

Captura previa de referencia en Godot Compatibility/OpenGL, 1280×720, pie real en (47095,600), 3-1: el portón anterior está en el patio exterior tras la última galería; la cenefa tallada continúa hasta el límite. Por tanto el anexo comienza con patio abierto, no coloca una pared nueva directamente pegada a la antigua falsa entrada ni reproduce el cartel/portón al comienzo. Conservar ese material al comparar el mismo punto anterior después del traslado, y revisar además una vista del pozo y del torno en acción.

## 8. Ajustes de aceptación derivados de los recorridos vivos

La primera pasada con fauna viva mostró que un enemigo aéreo sobre una recepción necesaria podía interrumpir varios embarques y, a 60 Hz en 3-2/3-3, perseguir hasta causar derrota. No se modificó ni la velocidad V8 ni el daño. Se separó el nacimiento de fauna de estribos obligatorios (300 px de margen inicial; 180 px de otras trampas), se ordenaron los encuentros por bancos disponibles y se añadieron dinteles de sillería con altura superior 175 px y abertura inferior 65 px en cantera, cámara y conducto. Su cuerpo bloquea físicamente la línea de visión, no una prohibición artificial de perseguir. Diego elige cruzar agachado o subir con doble salto. La roca conserva daño en todo su trayecto, con retén de la tolva para no emerger dentro de Diego. El observatorio ganó una última maniobra de dintel y 800 px (3-3 pasa de 23700 a 24500), por quedar inicialmente bajo el objetivo técnico de tiempo sin fauna.

Pruebas finales con fauna activa, seis recorridos continuos desde la orilla antigua al banco del portón, sin recolocar a Diego durante ellos:

| Nivel | 30 Hz/640×360 espejo | Salud | 60 Hz/1280×720 | Salud | Contactos de losa | Fuera de encuadre |
|---|---:|---:|---:|---:|---:|---:|
| 3-1 | 113,60 s | 1/3 | 113,30 s | 1/3 | 13 por ruta | 0 |
| 3-2 | 110,77 s | 2/3 | 112,38 s | 1/3 | 12 por ruta | 0 |
| 3-3 | 114,63 s | 3/3 | 115,72 s | 3/3 | 13 por ruta | 0 |

Son segundos simulados con mandos táctiles, no medición humana; incluyen daños normales y reacciones sin máscaras alteradas. Las colocaciones focales iniciales son anteriores al anexo; el inventario histórico, llave y cruce final se auditan además con la prueba común de campaña. Evidencia: `tools/tests/test_ruins_expansion_v4.gd` y `docs/pruebas/ruinas-expansion-v4/RESULTADOS.md`.

Inventario final de las escenas cargadas: 37/31/27 enemigos normales (10/10/5 encuentros nuevos), soporte móvil total 15/21/23 y 74/80/86 piezas. La menor densidad de fauna añadida en 3-3 responde a la observación: sus 15 maniobras, varias de espera sobre apoyo y prensa, son ya más exigentes; no se coloca otra criatura en la recepción para cumplir una cuota. Conserva las cinco familias históricas y sus ataques en el recorrido completo. Cuatro recompensas comunes reubicadas por aventura con mismo ID, dos faroles en x25360 y x48005/47745/47670 respectivamente.
