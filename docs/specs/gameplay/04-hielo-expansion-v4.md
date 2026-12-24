# Cumbres de Hielo · Ampliación V4 de tres aventuras (+2 min)

**Encargo de Ramón, 24/12/2026 17:55 CET.** Estudio iniciado en la referencia de proyecto `main afe39f6` / checkout `eab2f94`. Ampliar las tres aventuras de Cumbres, no el combate de Ventisquín. Sustituye la antigua hipótesis de duración del prototipo por el objetivo explícito de **105–135 s de actividad adicional**, objetivo 120 s, en cada aventura. Conservar [identidad mecánica](04-hielo.md), [bifurcaciones V8/V3](04-hielo-bifurcaciones.md), [dirección 0.45](../../PROMPT_REMASTER_DEFINITIVA.md), [ritmo entre fases](../../worlds/ritmo-entre-fases.md) y contrato de campaña. La ampliación empieza después de la anchura del recorrido antiguo, nunca borra ni resitúa pistas V3. El portón antiguo se traslada físicamente al final, manteniendo las tres llaves distintas y la misma lógica de inserción y paso. No inventar nueva misión o recompensa obligatoria.

## 1. Estudio de referencias y decisiones de adaptación

Consultadas fuentes públicas de Nintendo el 24/12; estas explican principios, no se incorporan sus personajes, niveles, gráficos, música o recursos. Se usa una referencia secundaria para identificar ejemplos concretos de niveles, claramente distinguida de la fuente oficial.

- [New Super Mario Bros. U Deluxe, Nintendo UK](https://www.nintendo.com/en-gb/Games/Nintendo-Switch-games/New-Super-Mario-Bros-U-Deluxe-1438640.html): nombra terrenos nevados, deslizamiento rápido sobre hielo y convertir temporalmente un objetivo en apoyo. Lo útil para Cumbres no es copiar un traje/Flor de Hielo, sino hacer que la velocidad y la propia materia del mecanismo modifiquen la plataforma. Diego sigue erguido al patinar; mantiene sus controles y sus objetos ya existentes. Un bloque de escarcha local puede desplazarse o romper un soporte al impacto, no dar un poder nuevo indefinido.
- [Super Mario 3D World + Bowser’s Fury, Nintendo, exploración](https://supermario3dworld.nintendo.com/explore/) y [Nintendo UK](https://www.nintendo.com/en-gb/Games/Nintendo-Switch-games/Super-Mario-3D-World-Bowser-s-Fury-1832228.html): el bioma frío alterna islas aisladas, saltos y patinaje. Adaptación 2D: alternar bancales con pendientes, recepciones, vehículos móviles y elecciones de impulso. El movimiento real reclama una decisión de ruta y altura; no repetir una pista plana con otro decorado.
- [Nintendo, Ask the Developer Super Mario Bros. Wonder, parte 3](https://www.nintendo.com/en-ca/whatsnew/ask-the-developer-vol-11-super-mario-bros-wonder-part-3/): los diseñadores diferencian superar mediante precisión y superar mediante algunas ideas/alternativas de acceso. Adaptación: prueba segura de una regla, incremento y combinación; no hacer obligatorio un salto al límite físico o una reacción no legible. Permitir una recepción y acceso de retorno cuando se elige mal.
- [Nintendo, presentación de Wonder](https://www.nintendo.com/au/news-and-articles/experience-the-unexpected-in-super-mario-bros-wonder-gameplay-presentation/) y [mundo de la Montaña](https://www.nintendo.com/my/switch/aqmx/world/index.html): variar terreno y altura en lugar de repetir el mismo ritmo; en Cumbres pasar de crestas abiertas a estratos de hielo y una tormenta antes del guardián. No copiar los efectos Wonder ni el escenario concreto.
- [Manual oficial de New Super Mario Bros. DS](https://www.nintendo.com/eu/media/downloads/games_8/emanuals/nintendo_ds_21/Manual_NintendoDS_NewSuperMarioBros_EN.pdf#page=11): el impacto bajo un bloque y el encadenado de salto con carrera ejemplifican interacciones que nacen del contacto y de la acción conocida. Adaptamos al golpe físico de un tapón de hielo, por abajo o con bloque de hielo lanzado que Diego ya sabe usar; sin dianas de Bosque ni botones nuevos.
- [Nintendo, Ask the Developer Wonder, parte 1](https://www.nintendo.com/en-gb/News/2023/October/Ask-the-Developer-Vol-11-Super-Mario-Bros-Wonder-Chapter-1-2460393.html) explica cómo prototiparon ideas de trazados que se mueven antes de escoger las que encajaban en el mundo. Aquí exige que contrapesos, trineos y costras muevan o retiren su colisión real, no animar la imagen sin cambiar el nivel.
- [Iwata Asks: Super Mario 3D Land, volumen 1, página 3](https://iwataasks.nintendo.com/interviews/3ds/super-mario-3d-land/0/2/) explica por qué las primeras situaciones respetan un orden de presentación y otras combinaciones se aplazan hasta conocer la acción. Justifica enseñar cada mecanismo sobre una aproximación segura y combinar después, sin adelantar a Ventón/Balumba ni exigir una habilidad no presentada.
- [Guías Nintendo, New Super Luigi U: Cumbres Granizadas 4-2, «Pingüizadores a gogó»](https://www.guiasnintendo.com/2c-switch/new-super-mario-bros-u-deluxe/guia-new-super-mario-bros-u-deluxe/l-fase-4-2.html), evidencia primaria específica consultada: una criatura deslizante cambia de uso al congelarse, puede servir de vehículo y un apoyo basculante premia actuar antes de perder altura. Es el principio concreto del trineo de hielo y del contrapeso que reacciona al peso en Cumbres. Nuestra criatura no se convierte en el vehículo: el jugador aborda una cubierta original independiente.
- [Guías Nintendo, Cumbres Granizadas 4-2 de New Super Mario Bros. U](https://www.guiasnintendo.com/2c-switch/new-super-mario-bros-u-deluxe/guia-new-super-mario-bros-u-deluxe/fase-4-2.html) combina criaturas rápidas, impacto por debajo y una elección de acceso a mayor altura. Respaldan tapón real de escarcha, recepción alternativa y plaza nativa en una pista rápida, no copiar enemigos ni tuberías.
- [Guías Nintendo, Cumbres Granizadas 4-5 de New Super Luigi U](https://www.guiasnintendo.com/2c-switch/new-super-mario-bros-u-deluxe/guia-new-super-mario-bros-u-deluxe/l-fase-4-5.html) contrapone techo de carámbanos y soportes móviles, y cambia la travesía al final por apoyos de hielo. Sustenta las combinaciones de gruta, aguja y contrapesos en 4-2. [Guías Nintendo, objetos](https://www.guiasnintendo.com/2c-switch/new-super-mario-bros-u-deluxe/guia-new-super-mario-bros-u-deluxe/objetos.html) describe soportes que ceden tras pisarlos y se reconstituyen: adaptamos la costra de hielo y su rescate físico, no el objeto ni su color de aviso.
- **Inventario secundario de niveles para contrastar, no fuente oficial**: [Frosted Glacier, Super Mario Wiki](https://www.mariowiki.com/Frosted_Glacier) describe campos de enemigos deslizantes, elevadores que cambian de posición con el peso, cuevas y torres con carámbanos y rutas de deslizamiento. Nos permite concretar variedad de microdecisiones: cuándo acelerar, cuándo saltar de una bandeja, cómo esquivar una caída, cómo utilizar un soporte desprendido. No se reproduce el trazado de esos niveles.

### Qué aporta y qué se descarta

Ya existen peraltes de Hielo y rampas con impulso, el ascensor histórico, caída de carámbanos con restos, fracturas progresivas y dos trazadas largas independientes. Volver a poner descensos idénticos o copiar plataformas flotantes supondría repetir V7/V8. Los nuevos ingredientes prioritarios son **contrapeso doble con reacción al peso; vientos rasantes que afectan realmente al desplazamiento en la pista; trineo de travesía voluntario que arranca por contacto; tapón de escarcha quebrantable por acción física; costras de recuperación local que no se convierten en pausa; placas deslizantes y alud corto legible por el terreno**. Se reutilizan las físicas probadas de carámbanos/cornisas cuando la combinación lo requiera y distinguir su comportamiento de una novedad. No hay mundos nuevos, nuevas especies ni llaves; tampoco un reloj de dos minutos, un tramo obligatorio de espera o un pasillo largo sin desafío. Evitar transformar a Diego en Mario o usar patineta/capacidades nuevas que desvirtúen su postura original.

## 2. Auditoría de tiempo, terreno y misiones en base

Pruebas de partida actual efectuadas antes de editar el juego, en Godot 4.7.2 Linux, simulador con física 60 Hz. `test_ice_campaign_acceptance.gd` cruza la ruta original con fauna aislada y reintentos de faroles; `test_ice_live_route_v5.gd` atraviesa la ruta original con fauna activa y evasión auténtica del conductor. No atribuir una duración humana medida a estos scripts.

| Fase | Anchura / meta X | Duración ruta con fauna viva | Aceptación geométrica | Pico en aceptación aislada | Censo base |
| --- | --- | ---: | ---: | ---: | ---: |
| 4-1 | 24490 / 24278 | 82,25 s | 83,07 s | 636,5 px/s | 14 |
| 4-2 | 26510 / 26298 | 96,85 s | 92,33 s | 636,5 px/s | 17 |
| 4-3 | 27830 / 27618 | 94,88 s | 95,53 s | 620,0 px/s | 18 |

106/106 comprobaciones de aceptación y 82/82 de ruta viva; las tres rutas vivas concluyen con 3 vidas. Es evidencia de la base, no de la ampliación. El cociente aproximado desplazamiento horizontal/tiempo real simulado es 293/270/289 px/s (incluye llaves y transiciones, no es la velocidad de carrera). Si el nuevo trayecto repite esa media activa, `[34500,33000,35000]` px se aproximan a 118/122/121 s. Son presupuesto de autoría, no duración certificada. La distancia incluye un claro final de 600 px; el punto de meta nuevo es `anchura anterior + longitud − 200`. Se ajustará por medición de cruce auténtico si alguna fase sale de 105–135 s, quitando o reajustando contenido/ritmo, nunca alargando pasillos, esperas o cinemáticas.

Inventario físico observado:

| Fase | Regiones de hielo previas | Descensos / agujas / cornisas previas | Microdesvíos V7 | Faroles activos previos X / claros físicos X | Claves / secreto |
| --- | ---: | --- | ---: | --- | --- |
| 4-1 | 43 | 1 / 0 / 0 | 2 | 6120, 18430 / 6120,12900,18430 | x4930/14045/21600; secreto x6240 |
| 4-2 | 50 | 3 / 6 / 0 | 2 | 6410,19770 / 6410,13760,19770 | x5170/14900/23395; secreto x13900 |
| 4-3 | 53 | 4 / 0 / 2 | 2 | 7090,20700 / 7090,14580,20700 | x5780/15775/24570; secreto x22290 |

Los tres pasos altos independientes previos, sus entradas V3, seis plazas de fauna propias y recompensas permanecen. La revisión de extensión no puede borrar esos desvíos ni reasignar sus premios. Las **cuatro nieves existentes de cada fase se conservan en su posición y con su colisión/control**, incluida la nieve del antiguo final que actúa ahora como transición de capítulo; no se añade nieve de frenado. Los seis tipos de interacción del nuevo tramo no forman parte del censo de las mecánicas antiguas: la instancia se aislará para que `descents`, `alcoves`, `cornices` y `forks` históricos no se confundieran con sus objetos nuevos.

## 3. Presupuesto físico de controles, saltos y recuperación

Parámetros base comprobados en `player_tuning.gd` y `diego.gd`: velocidad ordinaria de paseo 210 y carrera 330 px/s, hielo con mínimo 128 y objetivo de carrera 356,4; salto inicial 680 px/s, segundo 590, gravedad 1700 y aceleración aérea 1100 px/s². En pista no se permite frenado automático a cero ni inversión instantánea. Los impulsos reales existen en los labios históricos; **no subir las estadísticas globales**.

Cálculo discreto conservador previo (integración 30/60, sin colisiones; no sustituye prueba Godot):

| Movimiento | Altura de ápice a 30/60 | Alcance horizontal al volver a cota inicial a 30/60 |
| --- | ---: | ---: |
| Salto desde carrera | 124,7 / 130,3 px | 253 / 258,6 px |
| Salto lento (128 inicial, 210 objetivo) | 124,7 / 130,3 px | 159,2 / 162,1 px |
| Impulso de labio, 620 x y −825 y | 186,7 / 193,3 px | 352,4 / 354,8 px |
| Doble salto de carrera, segunda pulsación ~0,29 s | 211,8 / 220,7 px | 374 / 379,6 px |

Conclusión de diseño: un hueco ordinario de 95–145 px, con ambos labios visibles y recepciones ≥160 px, permite resolver con velocidad baja y salto normal o doble. Huecos de 165–230 px requieren doble/impulso **con** apoyo de rescate bajo el salto dentro de esa misma dinámica; los de 230–320 px se reservan al salto de impulso, trineo o balanza con ruta de recuperación física, nunca salto a ciegas. Ascensos de un apoyo al siguiente ≤100–115 px en opción normal, ≤160 en salto doble recuperable. Las plataformas que bajan mantienen recibidor; las que se rompen dejan trozos o repisa inferior jugable. La cámara compacta debe anticipar apoyo real sin esconder el pie bajo HUD ni Acción: una salida más alta de 165 px exige un apoyo intermedio; una recepción inferior requiere anticipación suave por altura y velocidad. No aumentar zoom ni fijar la cámara cuando Diego retrocede.

La pista curva y el desnivel conservan la inercia, contacto y pose de patinaje; las pocas cubiertas de un vehículo y los dos claros nuevos de roca/metal firme son apoyos de mecanismo, no zonas adicionales de nieve. El claro intermedio y el claro final de inserción son firmes y protegidos, nunca estrechos o expuestos. Los restantes tramos siguen siendo de hielo. El peligro solo daña según barrido físico en su volumen visible y jamás desde fuera de cámara; no se hace vulnerable a Diego por usar una ruta distinta. Ausencia de sonido y movimiento reducido mantienen indicaciones de forma (grieta, vibración de hielo, cable tensado, trayectoria del viento ambiental, aviso de caída; no se anuncian al jugador las trayectorias futuras de los enemigos).

## 4. Nuevas familias de situaciones (contrato jugable)

| ID de mecanismo | Comportamiento, decisión y arte/colisión | Prueba del contrario/control |
| --- | --- | --- |
| `grade` / `boost_gap` | Laderas escalonadas con contorno glacial irregular, curvas y labio físico. Impulso solamente al saltar con contacto/velocidad en el borde, no propulsión automática. Recepción física y camino de recuperación inferior. | Salto temprano no regala impulso; salto desde labio real sí. Volver utilizando repisa lateral; deslizarse erguido. |
| `wind` | Ventisca horizontal localizada que alterna brisa favorable y opuesta. Aceleración acotada en suelo helado, disminuye gradualmente en borde; no invierte al héroe ni lo empuja fuera de una recepción. Cintas y partículas coherentes con fuerza, reposo en refugio. | Sin viento fuera del volumen, cambio real de velocidad, oposición reduce impulso sin parar por completo; pausa congela, al salir cesa. No es el viento aéreo de Cielo. |
| `balance` | Dos bandejas de hielo/metal colgadas de cables y anclaje ilustrado: peso real sobre una baja ésta y sube la otra, con amortiguación y límites de cota. Las dos colisiones se mueven con el dibujo. No hay plataforma invisible bajo el hueco; existe rescate bajo las bandejas y salida reversible. | Sin contacto no cae; con pie real cambio opuesto, sin movimiento durante pausa, otro apoyo al que saltar dentro del alcance. Fallar no obliga perder vida. |
| `sled` | Trineo glaciar de viaje corto, arranca al peso desde la estación de embarque y vuelve vacío. Cuerpo animatable, tirantes y anclajes reales ilustrados con recurso original. Alternativa baja de apoyos para quien no aborda; no forzar esperar sin jugar. Diego erguido. | Contacto de pie arrastra al héroe, salto desde cubierta y posición de retorno; sin teletransporte. Retornar tras muerte. |
| `plug` | Tapón natural de escarcha fisurada integrado al terreno, libera un panel o permite paso alto por impacto real bajo él (salto) o bloque de hielo lanzado de un puesto local que se repone. Esquirlas de hielo y soporte físico que cae a su asiento, sin diana. La ruta inferior siempre tiene salida; el tapón no se convierte en requisito de llave ni deja puente fantasma. | Tocar por proximidad no rompe; choque válido y orientación correctos sí, colisión retirada/activada solo al cambiar geometría; fallo, retorno y reposición siguen posibles. |
| `icicle` | Agujas originales del glaciar que avisan con sombra, temblor y gota visible. Variante pequeña se deshace, variante pesada forma rampa física; combinar con paso sobre bandejas o repisa distinta. No se repite un carámbano en cada metro. | Advertencia por aproximación no por reloj global, ambas tasas físicas, evitar/recibir impacto visible, restos transitable solo cuando la pieza ha llegado. |
| `fragile` | Costras por peso, no por entrar en volumen imaginario. Secuencia de grietas irregular, caída de un apoyo a una recepción real más baja dentro del mismo desafío, salida lateral. Se rearman fuera de zona o por farol posterior. | Peso físico, pausa conserva aviso, después desaparece la colisión, recuperación alcanzable sin corazones forzosos. |
| `sliding_plate` / `avalanche` | Placas de hielo desprendidas que se deslizan por su cauce visible, y alud breve por detrás en 4-3 que obliga elegir impulso o refugio de roca fuera de su volumen. Material original de Cumbres, no bloque de lava ni monstruo reciclado de otro mundo. Desplazamiento basado en delta y barrido real del cuerpo/volumen visible, un único daño si no esquiva, nunca mata por proximidad sin contacto. No perseguir indefinidamente ni invadir faroles/puerta. | Salida no se dispara desde otra cámara; velocidad acotada, colisión/daño visible, salto o refugio permite paso, pausa y restitución. No actuar sobre el valle histórico. |

Todas las decisiones permiten volver (la posibilidad de regresar a por una llave se mantiene aunque el portón se haya desplazado). La repetición de mecanismo tarde combina decisiones previas, no aumenta si no aporta ritmo. El test no certifica que un caballete de dibujo sea soporte: usar el mismo borde de dibujo y forma física de contacto, material raster 0.45, perfiles glaciares contorneados, raíces de roca del recurso `gruta_glaciar`, trineos/anclajes `transbordador_v002` / `pilar_transbordador_v002`, carámbanos propios y bloque de hielo existente. Nada de recursos de Mario ni polígonos planos como arte final.

## 5. Composición de las tres ampliaciones

Coordenadas relativas a la **anchura antigua**, Y de entrada y salida 600. Cada capítulo de 4–5 mil px incluye 4–6 decisiones locales, con intervalos libres breves para leer la siguiente situación; ningún recorrido plano sin obstáculo/encuentro supera aproximadamente un tramo de vista normal. El presupuesto temporal es una estimación a contrastar jugando, no un reloj. Los bancos finales de 600 px incluyen llegada físicamente segura al portón. Los apoyos/recepciones de cada capítulo se integran entre segmentos, no se añaden sobre un suelo invisible continuo. `rest` contiene claro firme intermedio y claro firme final (aprox. X relativo 14600/13200/14100 + una salida prudente, más candidato final). `reward` designa una posición opcional físicamente elevada, no una pieza nueva ni premio obligatorio; solo se trasladarán piezas comunes mediante el contrato raíz, sin tocar IDs ni los premios de bifurcación/secreto.

### 4-1 · La ruta del viento blanco (34500 px)

**Enseña → varía → combina:** jugar con impulso, ritmo y plataforma que reacciona al peso en una cresta abierta. No copiar la pista íntegra de 4-1: introducir trineos cortos y viento rasante, huecos con cálculo real y cambio de ruta si pierde velocidad. Nuevas plazas solo Patifilo, Copalud, Estalino, sin adelantar especies de 4-2.

| Capítulo / tramo relativo | Situaciones y decisión principal | Fauna de plaza (orientación, no especie nueva) | t activa objetivo |
| --- | --- | --- | ---: |
| A · 0–4650 · Vega del hielo corrido | Pendiente suave de entrada, viento favorable aislado, dos huecos cortos con distinto desnivel, cresta de despegue, recepción abierta. | Patifilo en banco ancho; Copalud tras recepción, sin solapar viento. | 15–17 s |
| B · 4650–9500 · Cruce al viento | Ráfaga opuesta, curva de aceleración, primer contrapeso de dos bandejas con rescate, salto a orilla alta. | Patifilo y Estalino en plazas distintas y alcanzables. | 17–19 s |
| C · 9500–14600 · Trineos del espolón | Embarque por salto, trineo de viaje corto, alternativa de escalones bajos, labio con impulso, segunda recepción lateral y refugio firme de farol. | Copalud antes de la elección; Patifilo después, no en la cubierta. | 16–18 s |
| D · 14600–19800 · Barranco de contrapesos | Salida del refugio, dos contrapesos con posición/altura inicial distinta (separados por ladera), plataforma baja de recuperación y cresta de premio. | Dos plazas separadas: Patifilo y Estalino. | 17–20 s |
| E · 19800–24550 · Escarcha quebrada | Tapón helado liberable por golpe o bloque, desvío inferior, placa que desliza, saltos en terrazas con rampas. | Copalud y Patifilo en bancos distintos. | 16–18 s |
| F · 24550–29550 · Pico de ráfagas | Pulsos favorables/opuestos, salto calculado con margen, bloque deslizante de otra dirección, embarque opcional en trineo y salida alta. | Copalud y Estalino en sectores separados. | 17–19 s |
| G · 29550–33900 · Mirador de Ventisca | Ladera rápida, labio de impulso con rescate, combinación breve con bandeja y recepción final visible. | Patifilo protagonista, Copalud al otro lado; último enemigo lejos del claro de portón. | 15–17 s |
| 33900–34500 | Claro firme de llegada, no nieve adicional, portón en 34300 y espacio seguro para insertar las tres llaves. | Sin fauna ni proyectil alcanzable. | 2–3 s |

Total estimado 115–131 s. Los 14 encuentros nuevos se reparten como dos plazas por capítulo, separados por apoyos accesibles; si medición revela exceso de daño, corregir densidad/terreno sin ocultar el enemigo. Premio opcional en alto después de un salto de labio (A), acceso de viento alto (B), recepción lateral del trineo (C), salida del contrapeso (D) y tapón (E): cada posición sobre soporte/ruta real.

### 4-2 · Las galerías de las agujas (33000 px)

**Identidad:** alternar techo de hielo, lectura de caída, tapones, elevadores/bandejas y apoyo que se recompone; más pausas de decisión activas y menos carrera recta. No transformar todo en una cueva rectangular. Mantener el ritmo de peligro desde abajo/arriba propio de Cumbres, no de pirámide. Balumba ya introducido da protagonismo a la segunda mitad; Patifilo/Copalud siguen presentes y Estalino solo donde tiene altura justa.

| Capítulo / tramo relativo | Situaciones y decisión principal | Fauna de plaza | t activa objetivo |
| --- | --- | --- | ---: |
| A · 0–4300 · Umbral de la gruta | Entrada entre estratos reales; tapón golpeable desde abajo más desvío por salto, primera aguja pequeña, recepción entre rocas inclinadas. | Copalud y Balumba. | 15–17 s |
| B · 4300–8700 · Columnas de agujas | Dos formas de caída con avisos independientes: hielo pequeño que desaparece y pieza pesada que sirve de rampa, cruce con breve trineo y paso libre inferior. | Patifilo, Copalud, nunca bajo la aguja a la vez. | 16–19 s |
| C · 8700–13200 · Pozo de las pesas | Contrapeso doble con cota distinta, carámbano lateral visible al abandonar, segundo salto de plataforma y refugio firme de farol hacia 13200. | Balumba y Copalud en islas estables. | 16–19 s |
| D · 13200–18200 · Labio del hielo azul | Salida firme, tapón de escarcha con bloque de lanzamiento que vuelve a su estación (opcional), caída de placa, salto de borde a terraza original de hielo. | Balumba protagonista y Patifilo. | 17–20 s |
| E · 18200–23000 · Cueva de placas dobles | Aguja que forma una recepción, cadena escalonada de huecos cortos, trineo que sale por contacto y refugio de viento rasante sin nieve. | Balumba y Estalino en espacio abierto, no bajo techo cerrado. | 16–18 s |
| F · 23000–28000 · Cañón fracturado | Tapón elevado, placa deslizante visible, aguja que cae hacia un asiento, balanza con dos alturas y retorno bajo. | Copalud y Balumba, más Patifilo solo en banco de recuperación separado si QA lo justifica. | 17–20 s |
| G · 28000–32400 · Arco de salida | Dos agujas no simultáneas, tramo de bajada, contrapeso breve y salida vista con suelo de recuperación. | Balumba y Copalud, lejos de la meta. | 16–18 s |
| 32400–33000 | Claro final firme, portón en 32800. | Sin fauna. | 2–3 s |

Total 115–134 s. Seleccionar 14–15 encuentros locales según pruebas (los perfiles y alturas de especie siguen el contrato vigente). Premio opcional de golpe en A, rampa pesada de B, bandeja alta de C, paso liberado de D y recepción de E/F: mantener máximo seis capítulos con recompensa recolocada.

### 4-3 · Cornisas en la tormenta (35000 px)

**Identidad:** velocidad con presión de una tormenta, derrumbe encadenado y control de salto a recepciones. Los aludes son fenómenos breves legibles, no un muro matando por temporizador ni una persecución continua de toda la fase. Ventón y Balumba pueden ser mayores, con espacio de evasión, sin retirar a las especies ya conocidas.

| Capítulo / tramo relativo | Situaciones y decisión principal | Fauna de plaza | t activa objetivo |
| --- | --- | --- | ---: |
| A · 0–4700 · Grietas de la cresta | Una costra frágil de práctica con repisa baja, ladera, salto de impulso y segunda costra, ambas con grietas por peso. | Balumba y Copalud. | 15–18 s |
| B · 4700–9400 · Primer alud | Aviso ambiental, alud breve por detrás en bajada, dos salidas físicas (impulso/repisa protegida), viento favorable y hueco con recepción. | Ventón en banco ancho y Patifilo tras la salida, no dentro de zona de alud. | 16–19 s |
| C · 9400–14100 · Escalones de rescate | Bandejas por peso en dos alturas, costra frágil y hueco de impulso recuperable, camino de repisas que remonta al refugio firme de farol. | Balumba y Estalino con altura alcanzable. | 16–19 s |
| D · 14100–19500 · Paso de contrapesos | Salida firme, contrapeso alto, ráfaga corta legible, trineo de contacto y salida hacia cornisas inferiores, no repetir la avalancha larga. | Ventón, Copalud y solo si el espacio lo admite Balumba en tercer banco distinto. | 18–21 s |
| E · 19500–24600 · Cornisa de esquirlas | Costras que ceden por peso con dos apoyos bajos reales, tapón de escarcha que abre un acceso, labio de impulso y placa deslizante. | Balumba y Ventón en plazas separadas. | 16–19 s |
| F · 24600–29800 · Tormenta de hielo corrido | Viento alterno, segundo alud breve con salida inferior, trineo, dos costras con tiempos distintos, recepción visible antes del salto. | Patifilo y Balumba; opcional Estalino fuera del volumen de alud. | 18–21 s |
| G · 29800–34400 · Descenso de Ventisquín | Descenso rápido, salto de impulso recuperable, plaza ancha de Ventón, última costra con retirada segura, llegada al farol narrativo/portón sin combate nuevo. | Ventón y Copalud. | 15–18 s |
| 34400–35000 | Claro final firme, portón en 34800. | Sin fauna. | 2–3 s |

Total 116–138 s; si se confirma >135, reducir un cluster repetido o acortar un transporte, no suprimir ninguna nueva regla principal. 14–16 plazas nuevas; el gran Ventón debe tener un espacio de reacción real y el volante no ganar altura para evitar pisotón. Premios deliberados en la repisa de rescate A, salida alta de alud B, contrapeso C/D, tapón E y recepción F/G. Ninguna pieza exige perder una vida ni activar un alud obligatorio.

## 6. Integración y límites de implementación

Archivo específico previsto `game/features/levels/biomes/ice_expansion_v4.gd`. Implementa el contrato del instalador de campaña:

- `static func lengths() -> Array` devuelve [34500,33000,35000].
- `static func install(stage: ForestStage, start_x:float, goal_x:float) -> Dictionary`: la definición ya tiene ancho/meta nuevos. Añade geometría real solo después de anchura antigua, registrando cada apoyo de tierra y ledge con helper `campaign_extension.gd` cuando sea aplicable. Curvas, placas móviles, viento y tapones tienen sus propios nodos y colisiones. No confiar en suelo automático bajo el abismo. Para evitar dependencia circular, el helper se consulta en tiempo de ejecución.
- Devuelve `rest:Array[Vector2]` sobre bancos firmes, y `chapters:Array[Dictionary]` con `id/start/end/mechanics/tests`, y opcionalmente `reward:Vector2` sobre apoyo accesible. Entre 3–6 capítulos tienen recompensa común deliberada (no agregar pieza). Mantener puntos de anclaje seguros alrededor del 1/3 histórico y 2/3 ampliado: primer farol ideal en antiguo claro tardío x18430/19770/20700; segundo firme en relativo ~14600/13200/14100. El instalador raíz redistribuye los dos slots reales; los claros antiguos siguen presentes, cuatro nieves anteriores intactas (incluida la nieve de antigua puerta), nuevo refugio intermedio y claro final de roca/metal firme.
- `add_enemy(stage,kind,at,patrol,support)` del helper: solo especies ya presentadas, soporte y bordes físicos, progresión 3/4/5. No tocar `BiomeFauna` ni los enemigos anteriores, conservar IDs/índices. Objetos de lanzamiento existentes, si hay puesto nuevo, añadir su posición a la definición y a `object_stations`, `recovery_bounds` dentro del nuevo nivel. No generar dianas ni premio o ropa nuevos.
- La extensión se conecta al curso `IcePeaksRuns` para consultar superficies propias de hielo, pendientes/impulso por contacto, previsualización vertical suave cuando haya recepción real, y recuperaciones. No se añaden nuevos elementos a los arrays históricos de mecánicas, evitando atribuirlos a la ruta anterior. Nodo procesado en el ciclo físico del juego, pausado con etapa, arte por sectores y mecanismos locales, sin partículas activas fuera de la zona de cámara. Restituir tras `biome_respawned` únicamente tramos posteriores según posición de farol y restituir apoyos de retorno si se han roto dentro del corredor; proteger la ruta física anterior al farol.
- Un apoyo firme en claro final evita deslizamiento infinito ante portón. El guardián y prólogo no reciben la expansión. Coleccionables y secretos históricos con sus IDs (74/80/86 piezas, no superar 100); la reubicación de piezas comunes se hace exclusivamente en el hook de campaña.

## 7. Validación y criterio de aceptación

1. **Tiempo activo nuevo medido** por la escena real, entrar en antiguo X de enlace y cruzar las siete zonas hasta llegada al nuevo portón sin teletransporte durante el trayecto. Registrar segundos de simulación de la etapa entre entrada y llegada, decisiones físicas observadas y salud; comparar con las medidas base. Excluir pausa, reintentos y esperas artificiales; repetir hasta quedar 105–135 s. El conductor no modifica la velocidad, gravedad, vidas ni colisiones del jugador. La colocación diagnóstica inicial no equivale al recorrido completo desde inicio ni a una prueba humana.
2. **Recorrido físico de mecánicas**: contacto de pie en cada apoyo, receptor bajo cada hueco, al menos un contrapeso accionado por peso y un trineo abordado en el camino que los contiene; golpe de tapón válido desde debajo o con objeto y ruta alternativa; viento con fuerza real y sin deriva fuera; aguja/fractura/alud activos con recuperación, pausa y daño/colisión real. Verificar fallos y retorno usando recuperación, no sustituir evaluación por existencia de nodos. Travesías de 30/60 físicas; 1280×720 y 640×360 espejo en muestras. Desafíos que fallan a velocidad baja deben incluir apoyo real y poder afrontarse con doble salto normal.
3. **Fauna viva**: mostrar comportamiento local distinto y cuello de botella legible. No ocupar las bandejas móviles ni refugios de farol con enemigos que bloqueen el paso inevitablemente. Persecución desde zona visible, sin daño de arma ambiental fuera de cuadro. Medir victorias con salud válida, sin salvar por invulnerabilidad de ensayo. Aislar colisión de fauna solo en una prueba geométrica separada y repetir con fauna real.
4. **Persistencia y alcance**: IDs, llaves, faroles, cuatro nieves, pasos V3, secretos, tótems, puerta y jefes. Nueva meta cerrada hasta insertar tres llaves; atravesar físicamente tras apertura. Si falta llave, puede retroceder; ejecutar reaparición de ambos faroles sin recuperar vida al tocarlos, reconstruir mecanismos posteriores, conservar colección, no alterar desbloqueos. Verificar que la misión del paso anterior no queda alterada. Ensayos históricos de Hielo y alcance completo del instalador común.
5. **Arte/cámara**: capturas reales de los momentos de peso, viento, caída, labio, embarque y reencuentro; revisar luz, profundidad, bordes y legibilidad en 1280×720/640×360. Sin texto flotante ni obstáculos sin apoyo. Distinguir FPS físicos de rendimiento medido, dispositivo Android/Windows y juego humano. Entrega solo después de evidencia y estado de CI confirmado por responsable, suite completa manual según la preferencia del usuario.

## 8. Despiece de autoría y viabilidad del conductor (plan previo al código)

Se concreta una matriz no periódica de cinco células por capítulo. Número indica longitud horizontal real de una célula en px; el resto del capítulo no se completa con suelo gratuito. La suma de cada fila coincide con el capítulo, y la suma de las filas más el claro final de 600 da la longitud física de la fase. Una célula incluye entrada, peligro o mecanismo y recepción/salida; no equivale a copiar cinco veces el mismo objeto. Los encuentros y geometrías de cada célula tienen soportes/altura/avisos adecuados según fase y posición. El claro firme intermedio se reserva en la célula de final de C (única de ese tipo, además del final de meta).

| Fase-cap. | Células de izquierda a derecha (tipo: px) |
| --- | --- |
| 4-1 A | pendiente:900 · viento favor:950 · hueco:850 · labio de impulso:1050 · pendiente:900 |
| 4-1 B | viento contrario:900 · curva:1000 · contrapesos:1200 · hueco:900 · pendiente:850 |
| 4-1 C | trineo:1250 · hueco:900 · ladera:950 · trineo con recepción alta:1200 · transición y claro firme:800 |
| 4-1 D | ladera:900 · contrapesos:1300 · ladera breve:850 · contrapesos desfasados:1250 · hueco:900 |
| 4-1 E | tapón:1050 · hueco:850 · placa deslizante:1000 · ladera:900 · cresta:950 |
| 4-1 F | viento alterno:1050 · hueco:900 · placa:1000 · viento contrario:1000 · trineo:1050 |
| 4-1 G | ladera:900 · impulso:1050 · cresta:850 · contrapesos:1100 · transición final:450 |
| 4-2 A | tapón:1000 · ladera de gruta:700 · aguja:950 · hueco:850 · placa:800 |
| 4-2 B | aguja:900 · trineo bajo estrato:1050 · aguja con rampa:950 · hueco:750 · ladera:750 |
| 4-2 C | contrapesos:1150 · aguja lateral:850 · contrapesos elevados:1100 · hueco:800 · claro firme:600 |
| 4-2 D | ladera:850 · tapón:1200 · placa:950 · labio de impulso:1000 · tapón superior:1000 |
| 4-2 E | aguja:950 · cadena de huecos:900 · trineo:1200 · ladera:850 · viento rasante:900 |
| 4-2 F | tapón superior:1050 · aguja con rampa:950 · contrapesos:1200 · placa:900 · hueco:900 |
| 4-2 G | agujas sucesivas:950 · ladera:850 · hueco:750 · contrapesos:1100 · transición:750 |
| 4-3 A | costra:1000 · ladera:900 · hueco:850 · costras diferenciadas:1000 · impulso:950 |
| 4-3 B | alud:1150 · descenso:900 · viento favor:850 · labio de impulso:1000 · cresta:800 |
| 4-3 C | contrapesos:1150 · costra:1000 · impulso:1000 · ladera de recuperación:950 · claro firme:600 |
| 4-3 D | contrapesos altos:1260 · alud corto:1100 · trineo:1250 · costra:1090 · ladera:700 |
| 4-3 E | costras encadenadas:1100 · tapón:1050 · impulso:1050 · placa:1000 · ladera:900 |
| 4-3 F | viento alterno:1050 · alud:1150 · contrapesos:1150 · costras:1000 · trineo:850 |
| 4-3 G | ladera:850 · impulso:1050 · plaza ancha:850 · costra:1050 · transición final:800 |

Validación preliminar aritmética (Python, no edición del juego): sumas 33900/32400/34400 + 600 exactos. El claro de farol intermedio se sitúa aproximadamente a rel. 14300/12900/13800, en zona firme con margen de 220 px a ambos lados; el instalador común elige el banco seguro más cercano al 2/3 del ancho total. El claro de meta se sitúa sobre Y600 a rel. longitud−200, sin mecanismo ni fauna alcanzable. La transición desde antiguo ancho conecta con su final ground viejo (Y600); no saltar un hueco accidental en la costura, ni conservar el muro antiguo que impedía salir de su ancho.

### Geometría detallada y prueba de riesgo antes de implementar

- Cada banco plano de celda es un suelo real de material del mundo; los perfiles curvos se componen de segmentos de pendiente ≤0,7 y apoyo real bajo el pie. Separar dibujo por sectores/células, reutilizar material ilustrado en piezas ≤410 px para no estirar la textura por miles de píxeles. En hueco no dibujar un suelo completo detrás de la colisión; las repisas de salvamento visibles son auténticas.
- Bandejas: luz entre orillas ~520–640 px total con dos cubiertas ≥150 px, distancia útil de salto de 90–180 y carrera vertical limitada a ~80–95 px por lado. El cambio de diferencia de cota se resuelve con doble salto normal; la recepción inferior a y+115–145 permite volver en ambos sentidos, no quedar atrapado entre paredes sólidas.
- Sled: desplazamiento real de una cubierta entre muelles, ~1,5–2 s de recorrido activo; los apoyos alternos por abajo (saltos breves y regreso de cota) eliminan espera por borde vacío. Plataforma inicia en muelle y no se teletransporta al contrario; si llega tarde, puede elegir repisas. El hielo distingue el suelo de la plataforma móvil, sin asignar a Diego una postura agachada permanente.
- Tapón: objeto y soporte físicos separados. La posición para saltar debajo ha de tener altura de libre movimiento, pero estar a alcance del ápice de cabeza en un salto desde suelo (no golpear sólo una coordenada invisible); el puente/placa cae a un hueco separado y define su apoyo después por contacto. El objeto de lanzamiento vuelve a su estación; la ruta baja no depende de la acción. No diana, ni objeto imprescindible que se pierda para siempre.
- Costra: apoyo de 140–195 px, aviso 0,9–1,15 s. En carrera (356 px/s) el tiempo de paso nominal es 0,39–0,55 s; en hielo lento (128) 1,09–1,52 s puede caer, por lo que la recepción inferior es obligatoria y vuelve a elevar hasta el siguiente suelo con salto doble. El contrajuego no necesita sonido.
- Viento: fuerza rasante local maximizando inercia sin perder control. Empuje físico acotado y cap local alrededor de 490–500 px/s; contrario nunca invierte automáticamente ni reduce por debajo del mínimo de hielo. El objeto de salida está fuera del volumen. En aire el controlador normal permite corregir. Visualización por inclinación del estrato/chorro de copos moderado, animación detenida en pausa y simplificada con movimiento reducido.
- Aguja/placa: escoger una superficie plana real para su recepción. Advertencia y zona de daño visibles. El proyectil ambiental se mide contra cápsula y barrido en pasos 30/60, no por círculo de mera proximidad; un impacto causa daño ordinario y cesa la amenaza. En alud breve por detrás, existe salida alta físicamente fuera de volumen antes de que la masa alcance la posición; no activar si queda fuera de cámara ni encerrar desde otra rama. Control de cámara de llegada anticipa suelo, la amenaza nunca cruza un refugio de farol.
- El controlador de prueba conocerá las posiciones de labios y puntos de embarque **del diseño que se ve**, no posiciones futuras de enemigos. Partirá como diagnóstico del banco de entrada real; cruce continuo de cada célula mediante dirección/salto/acción y contacto, incluidas al menos una activación de cada mecanismo nuevo por fase cuando esté presente. Registrar tiempo de etapa entre entrada y salida, contactos, daño y salud, pausa y reaparición. El test no transforma un recorrido posterior a la antigua meta en una partida íntegra con tres llaves; esa es una validación de campaña adicional. Los tests históricos con coordenadas rígidas se tendrán como referencia V3 explícita, no se cambian condiciones para fingir que la ampliación no alteró el punto de meta/faroles. Si se adapta un conductor histórico, debe respetar el nuevo farol por posición real y atravesar después cada célula con sus controles.

Comprobación de presupuesto adicional, no partida real: un modelo de tiempo por célula con velocidad horizontal media de 350 en laderas, 390 con brisa favorable, 295 con oposición, 310–330 en travesías y 335 en media, añade 0,10–0,85 s según salto/maniobra/embarque, no tiempo de espera fijo. La suma aproximada es 116,0 s (4-1), 119,4 s (4-2) y 117,3 s (4-3). Estos números confirman la escala de la propuesta frente a las partidas base, pero no constituyen una medición de juego. Una partida más cauta puede durar más; una ruta distinta debe seguir siendo viable y no se modifica artificialmente la velocidad para clavar el tiempo. Se medirá la actividad de la extensión con los datos del instalador `campaign_expansion_v4` (`start/old_goal/old_width/length/goal/old_enemy_count`; después `rest/chapters/checkpoint_positions`) y el cruce real del controlador.

### Perfil vertical a escala de capítulo

La entrada y el portón permanecen a Y600, pero **no se reinicia cada célula a la misma altura**: ése sería otro circuito monótono. La espina enlaza cotas de capítulo con transiciones suaves, yuxtapone bandejas que ascienden/bajan, repisas de salvamento y techos de estrato sobre el camino. Interpolar al comienzo/final de cada célula dentro de su capítulo, respetar salto normal y limitar desnivel útil entre labios. Viento rasante se aplica a la superficie real de cada cota. Las zonas de roca firme de farol intermedio/portón mantienen Y600 para su recepción segura.

| Fase | Entrada → salida A → B → C (farol) → D → E → F → G → portón |
| --- | --- |
| 4-1 | 600 → 500 → 680 → 600 → 440 → 615 → 525 → 600 → 600 |
| 4-2 | 600 → 680 → 475 → 600 → 485 → 710 → 510 → 600 → 600 |
| 4-3 | 600 → 400 → 675 → 600 → 405 → 700 → 425 → 600 → 600 |

El salto entre alturas macro ocurre mediante pendiente/nicho/transporte gradual, no cambiando Y por teletransporte. Cada célula tiene sus alturas de entrada y recepción; en bandejas de diferencial alto, limitar carrera de peso a `min(75, (170−diferencia_de_cotas)/2)` y ofrecer apoyo intermedio; en hueco, repisa Y=max(orillas)+110–125 permite volver con salto doble. La cámara no cambia zoom ni se fija al capítulo, se acompaña el contorno físico y la altura de Diego. El test preservará el ascenso/descenso de estos perfiles y no lo sustituirá por caminar sobre Y600.

## 9. Plan de conducción de prueba y riesgos de regresión

El instalador tarde no vuelve a llamar `stage.start()` ni a `CampaignBiomes.install`: esos reinicios duplicarían fauna, apoyos y objetos. Nuevos nodos sectorizados procesan solo mecanismos próximos; se registra cada plano de hielo de ampliación al curso existente sin mezclar arrays históricos. El curso comparte la estela de velocidad ya comprobada y limita aceleración de pendiente/viento por contacto. Los nuevos objetos de hielo se registran mediante `add_throwable(stage, at, 4)` (catálogo existente, índice 4) para que su estación y `DEFINITION.object_spawns` permanezcan alineados en reaparición. El grupo de claros de protección de fauna cubre los dos faroles reales seleccionados; además los nuevos enemigos quedan separados de las bocas de los huecos, mecanismos activos, descansos y puerta por margen físico.

Para medir el nuevo capítulo al jugar sin teletransportes intermedios:

- `grade/wind/plate/avalanche/icicle`: avanzar por dirección normal, leer forma y movimiento real del peligro, saltar/retomar en su apoyo. No congelar el enemigo ni consultar trayectoria futura de su ataque. El conductor puede conocer el perfil de entrada y recepción que se ve (como cualquier jugador); no usa posiciones ocultas de proyectiles del oponente.
- `gap/boost`: tomar salto desde el labio visible y en el sentido de velocidad; decidir doble salto al agotarse el ascenso si queda distancia, o encajar en la repisa de rescate y remontar a la orilla. Verificar los contactos de suelo y no saltar automáticamente por el reloj de una pantalla.
- `balance/sled`: dirigir físicamente al centro visible de la cubierta móvil, observar al menos un contacto real, cambio de cota/avance y abandono en la recepción. El conductor puede parar en una cubierta de transporte (no se convierte en pausa sobre la pista de hielo), sin meter reposición si pierde el embarque. Alternativa baja comprobada por controles.
- `plug`: salto desde debajo/objeto auténtico, probar la retirada de su colisión por impacto, liberación del soporte y paso; puede elegir rama inferior si no lo consigue. Un test específico por mecanismo puede iniciar diagnósticamente en su propio apoyo, aunque el recorrido completo del añadido solo se coloca en su entrada. No simular activación llamando `receive_thrown_hit`, `take_damage` o setters de posición directamente.
- `fragile`: prueba de éxito a velocidad normal y fallo deliberado con caída sobre recepción física. Comprobar pausa, restauración espacial por farol y regreso; no adjudicar pérdida de vida a quien usa el rescate legítimo.

La duración activa real se obtiene de `stage.seconds` desde la antigua entrada hasta el reencuentro final, no de `fixed-fps` ni de contar nodos. Tomar decisiones por posición y altura, de modo que no falle el límite de un antiguo driver de 1800 fotogramas confundiendo 120 s de juego con bloqueo. Si se adapta `test_world_04.gd`/ruta viva histórica, verificar el slot de farol según las posiciones reales de la etapa, no según i=3/6/9, y cruzar el añadido antes de usar su conductor de portón. El ensayo focal de ampliación deja el portón cerrado si no se han recogido las tres llaves (colocación inicial), y la campaña prueba las llaves e inserciones con entrada normal. Los IDs históricos de premio y fauna se contrastarán con base, y ningún cambio de expectativas sustituye un fallo físico auténtico. En tablero de riesgo, los cinco IDs W4-1 que la prueba de ritmo exige en posición fija (`12550/551`, `15710/551`, `16346/401`, `16476/401`, `16660/551`) se excluyen expresamente de la recolocación global, igual que los premios de peralte, bifurcación, refugio y secreto.

Límites de rendimiento de autor: usar un nodo de dibujo por célula/sector de hielo, no una llamada de dibujo de todo el mundo largo por fotograma; la física de mecanismos y partículas fuera de la zona activa queda tranquila. Registrar cantidad de apoyos/nodos y medir tiempo real si el entorno lo ofrece, sin presentar una ejecución `--fixed-fps 60` como FPS de teléfono.

### Sonda física previa de controles (sin editar runtime)

Se ejecutó una sonda externa de solo lectura contra el boot real 4-1 de base, en banco despejado X5500/Y600, sin contacto de fauna para medir exclusivamente movimiento. Se mantuvo dirección durante 0,48 s y pulsó Salto auténtico, sin reposicionar durante el arco. Resultado de Godot 4.7.2:

| Hz | Salto a paso helado | Salto a carrera | Altura de ápice comprobada | Soltar 0,65 s e invertir 0,35 s en hielo, desde 356,4 px/s |
| --- | ---: | ---: | ---: | --- |
| 30 | 168,56 px | 264,60 px | 124,67 px | 284,4 → 244,8 px/s, continúa hacia delante |
| 60 | 168,28 px | 264,18 px | 130,34 px | 286,2 → 248,4 px/s, continúa hacia delante |

Todos aterrizan a Y600 sin caída, vuelo de aproximadamente 0,8 s; ninguna muestra modifica suelo, gravedad o posición intermedia. Confirma la dificultad relativa de huecos básicos de 95–145 px y que un mando contrario no invierte por sí solo el deslizamiento; prever salto de giro o cubierta firme en la alternativa de regreso. La futura extensión no reduce esta inercia general. El presupuesto de salto doble/impulso conserva su margen analítico más conservador hasta la prueba de cada mecanismo nuevo.

Regresiones base adicionales ejecutadas durante el estudio (misma referencia, 60): `test_ice_banked_routes.gd` 37/37, `test_ice_descents.gd` 19/19, `test_ice_phase_variation.gd` 28/28, `test_ice_rhythm_replacements.gd` 38/38. En total 122/122 de mecanismos y ritmo, además de aceptación 106/106 y ruta viva 82/82. No son resultados de V4; proporcionan comparación explícita para detectar cambios no deseados.

Verificación aritmética de la matriz vertical: al interpolar linealmente las cotas macro sobre las longitudes de célula, la mayor diferencia entre entradas/salidas consecutivas resulta 44,5/56,2/67,3 px en 4-1/4-2/4-3, con máximos Y680/710/700. Por tanto una recepción nominal `max(orillas)+125` queda en Y805/835/825 respectivamente (límite absoluto 845, por encima de la condición de caída mortal Y980). La carrera admisible de cada lado de una balanza, si se situase en la célula de mayor desnivel, conserva como mínimo 62,7/56,9/51,4 px para producir movimiento visible sin superar 170 px útiles de diferencia. Verificaremos con físicas reales las desviaciones de esos valores nominales.

### Coste de recursos y límites de escenario

Los tres finales quedarían en X58790/59310/62630 aproximadamente; la cámara se limitará al ancho nuevo por el instalador común antes de construirla. La precisión espacial 2D restante es sobrada para márgenes habituales de colisión, pero se probarán las últimas celdas, no solo el inicio. La cota máxima de recepción Y845 mantiene margen 135 px frente al límite de caída Y980. El conjunto de sprites nuevos reutiliza texturas cargadas de entorno Cumbres (gruta 1260×465, transbordador 390×212, pilar 376×768, carámbano 170×312) y objeto existente (bloque de hielo 1254×1254); no hay nueva hoja de gran tamaño por célula ni texturas clonadas. Componer dibujo estático por sectores y mecanismos de proximidad evita aumentar trabajo por fotograma proporcionalmente a toda la longitud nueva. Estos datos de dimensiones son de la base; solo medición real posterior podrá acreditar un rendimiento.

## 10. Ajuste de autoría tras cruce real (V4 entregable)

Las tablas de §§3–8 son el plano del estudio previo (no se reescriben como evidencia a posteriori). El primer paso por las 35 células reveló tres diferencias que el cálculo no podía anticipar:

1. Una costura de banco rectangular con perfil unidireccional podía parar a Diego o dejarlo penetrar bajo el suelo tras un golpe. Se unifica el soporte de pendiente en un polígono sólido cerrado que coincide con el perfil superior y la masa de hielo. El material original de estratos se prolonga por toda la curva y el pie sigue la superficie, no una arista geométrica dibujada sin soporte.
2. Una vez eliminados esos atascos, los tres cruces vivos de 35 células quedaron en **102,80 / 101,07 / 101,93 s**. En lugar de frenar al jugador o alargar un pasillo, se añadieron cuatro situaciones activas por aventura. Son 39 células, siete capítulos y un claro final de 600 px. Las longitudes definitivas de lengths() son **38800, 37200, 39350**. Los comienzos y cotas interpoladas se regeneran desde la matriz completa de ice_expansion_v4.gd.
3. La primera posición de aviso de placa/alud daba al jugador rápido tiempo de pasar por delante antes del contacto. La masa ahora entra desde la salida del banco, avisa al acercarse y recorre una trayectoria opuesta legible. La prueba física sin esquiva verifica pérdida de un corazón por contacto visible; nunca es daño por volumen invisible ni por fuera de pantalla.

| Fase | Células nuevas (inserción sobre §8) | Longitud definitiva |
| --- | --- | ---: |
| 4-1 | A contrapeso 1100 tras brisa; B viento alterno 1050 tras contrapeso; D labio 950 antes del hueco; G trineo 1200 antes de último banco | 38800 |
| 4-2 | A aguja 950 tras hueco; C tapón 1050 antes del refugio; E trineo 1050 antes de viento; G contrapeso 1150 tras el anterior | 37200 |
| 4-3 | A costra 1000 al finalizar; B alud 1150 antes del labio; D labio 1050 tras trineo; G contrapeso 1150 antes de la transición | 39350 |

Las cuatro nieves anteriores, los encuentros históricos de las bifurcaciones, los IDs, tres llaves, dos faroles y siete capítulos se mantienen. El nuevo labio conserva el criterio de contacto/velocidad, con tolerancia vertical correspondiente al relieve de su rampa (no al y del último px). Se demuestra la salida a 610 px/s al pulsar salto sobre la rampa y recibir físicamente al otro lado. El impulso no altera el salto ordinario.

Pruebas reproducibles y alcance: [RESULTADOS](../../pruebas/hielo-expansion-v4/RESULTADOS.md). El diagnóstico de tiempos prepara el comienzo del añadido y no recoloca durante el cruce; se distingue del conductor de campaña que empieza en el primer apoyo de la fase, consigue las tres llaves, atraviesa el añadido y acciona el portón con los mandos existentes.
