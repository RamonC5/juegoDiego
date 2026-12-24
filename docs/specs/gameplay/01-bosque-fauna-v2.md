# Bosque Esmeralda · Fauna inteligente, ataques naturales y lectura por animación y persecución continua (v5)

**Estado:** revisión v3 solicitada por Ramón el 23/12/2026 a las 15:46 CET, tras probar la v2 (PR #20, ya integrada en main). **Implementación v3 autorizada por Ramón a las 15:51 CET directamente en main («Realiza los cambios sobre main»).** [Validación y límites de la v3](../../pruebas/bosque-fauna-v3/RESULTADOS.md). La v2 aprobada a las 12:10 CET queda en el historial Git. [Evidencias de aquella implementación y pendientes](../../pruebas/bosque-fauna-inteligente/RESULTADOS.md).
**Revisión v4 autorizada a las 18:37 CET (23/12/2026):** Ramón observa en el juego que las criaturas siguen recorriendo de A a B sin perseguir a Diego a pesar de las revisiones anteriores. Corregir lógica y movimiento reales, no limitarse a documentación. Esta revisión incorpora el [contrato común de persecución reactiva](fauna-persecucion-reactiva.md); prevalece cuando una redacción histórica v2/v3 le contradiga. Auditoría de partida: main af227f1eeae420dcd53276200c42d4e3c2598a65.

**Revisión v5:** tras probar una versión del juego, Ramón insiste en que no le siguen, deben ir más rápido al verlo, continuar tras él aunque estén a punto de atacar y hacerlo hasta perderlo de vista. La v5 corrige la locomoción dentro del gesto de ataque, los límites artificiales respecto del punto de aparición y la carrera insuficiente. Prevalece sobre cualquier regla v4 previa de inmovilidad durante la preparación, velocidad de paseo como velocidad de caza, o retorno por distancia a A/B. Conserva el [contrato común de persecución reactiva](fauna-persecucion-reactiva.md) y el ataque físico comprometido sin seguimiento mágico.

**Fecha:** 23/12/2026. **Referencia de revisión:** `origin/main` `9c72da289ee9b7fd67630586df74e1fbd84f5154` (Super Diego 0.45).
**Alcance:** enemigos normales de las aventuras 1-1, 1-2 y 1-3. Nudor y el resto de mundos quedan fuera. Complementa [01-bosque.md](01-bosque.md), preservando sus mecanismos y rutas; la política de lectura del ataque de §0 sustituye cualquier indicación incompatible.

## 0. Decisión de diseño vinculante: combate sin ayudas predictivas

Ramón pide que los malvados funcionen de manera natural, como en un juego de plataformas clásico de la familia Mario Bros.: el jugador mira al enemigo y reacciona a su movimiento real, no a una interfaz táctica que le anuncia lo que va a pasar. El ejemplo concreto son Bananeco y los voladores (Velaluz, a los que se refiere como polillas). Esta v3 prevalece sobre cualquier referencia previa a trayectorias anunciadas, marcadores de detección, fijación anticipada, destino o sombra predictiva, incluida la lectura del ave en 1-3 de [01-bosque.md](01-bosque.md). Una sombra física que acompaña al animal sigue siendo válida; una diana de aterrizaje no.

- **No mostrar nunca** sobre el enemigo ni sobre Diego una exclamación de detección, icono de ojo, palabra «detectado», estado de alerta, cono de visión, punto de mira, flecha, destino, arco punteado, línea de lengua fantasma, carril de carga, área roja, anillo de bloqueo, retícula o proyección de la posición futura. Tampoco sustituirlos por una alerta equivalente en HUD, bocadillo, sonido de alarma, parpadeo ni vibración específica de haber sido visto. Los estados de percepción y geometría predictiva pueden existir internamente para IA, depuración o pruebas, jamás visibles en el juego normal.
- **Sí mostrar** gestos físicos del personaje: mirada y giro suaves, equilibrarse sobre una rama, levantar una fruta, juntar las alas, abrir la mandíbula, rascar la tierra, acelerar, frenar, cansarse. El sonido diegético de aleteo, fruta, contacto o pezuña es accesorio; el gesto debe bastar sin sonido. No convertir la pose en una señal congelada ni en un código de colores. Polvo y estela se producen por movimiento/contacto real, detrás del cuerpo, no dibujan su futuro recorrido.
- **Apuntar mientras prepara, comprometer al actuar.** La IA elige un tipo de acción y un rango alcanzable, no un punto inmutable de impacto con medio segundo de antelación. Adapta la orientación a observaciones reales hasta soltar la fruta, extender la lengua o despegar/iniciar una carga; sin giros instantáneos. A partir de ese momento mandan física, inercia, alcance y terreno; no hay proyectiles teledirigidos, trayectorias perfectas ni giros imposibles para corregir una esquiva. Si no puede reajustar de forma anatómica o segura, pierde el lanzamiento o vuelve a su postura de reposo.
- **Equidad sin sobreinformar:** la ventana de reacción se mide entre el primer gesto físicamente reconocible y el primer contacto dañino posible. No es un plazo de bloqueo del objetivo. Para cada ataque y talla, mantener o mejorar el margen v2 (véase §5); si hace falta, ralentizar el inicio, limitar alcance efectivo local, dar espacio o ampliar recuperación. Nunca resolverlo devolviendo la línea de predicción o reduciendo los corazones de Diego.
- No confundir anticipación natural con anuncio exacto. Un mono puede estar armando el brazo sin que sepamos si lanzará cerca o lejos; una polilla puede describir una curva hacia Diego y picar cuando hay una oportunidad sin marcar en el suelo dónde va a caer. Diego deduce la amenaza de la postura, el espacio y el movimiento del objeto.

## 1. Objetivo de jugabilidad

El Bosque debe parecer habitado por criaturas que ven, deciden y persiguen a Diego a una velocidad de caza reconocible, incluso mientras preparan su ataque, hasta perder visión real. No una colección de obstáculos que ejecutan ciclos memorizables. Cada criatura conserva su personalidad y su manera de atacar. Su tamaño tiene consecuencias físicas: un adulto alcanza más lejos, pero ofrece más tiempo para leer el movimiento y recuperarse. Diego puede esquivar, sorprender, pisar o usar el terreno; no necesita matar a todos.

Inspiración de alto nivel: precisión y lectura por silueta, animación y movimiento de los plataformas de Mario, lectura de enemigos y peso de Donkey Kong, fluidez y rutas de Sonic. No copiar personajes, sprites, niveles, melodías ni animaciones protegidas. Mantener el estilo original 2D pintado de la remasterización 0.45, accesible para diez años.

**Prioridades:** P0: detección/decisión real, lengua de Lengüín integrada y alcance adulto efectivo; P1: cinco identidades de combate y anticipación clara; P2: variedad de situaciones, pulido visual y rendimiento. No se acepta una mejora que solo aumente velocidades, vida o tamaño visual.

## 2. Diagnóstico de la v2 integrada (revisión de fuentes)

| Hallazgo comprobado en main | Problema de diseño | Revisión v3 |
|---|---|---|
| `biome_enemy.gd` — `_forest_tick()`, `forest_plan_locked`, `forest_lock_seconds` y `FOREST_COMBAT.fixed_warning()`: al entrar en el tramo final de TELL se congela el objetivo y se prolonga el aviso. | Diego ve una intención ya fijada demasiado pronto; la criatura repite un compromiso artificial aunque Diego se haya desplazado antes del lanzamiento. | Preparación orgánica con orientación actualizable; compromiso físico en el fotograma de ejecución. Conservar descanso y tiempos de reacción, no el bloqueo artificial previo. |
| `_forest_draw_warning()` dibuja puntos de la parábola, rayas discontinuas, flechas y anillos finales; `_forest_warning_path` alimenta también la lengua y los proyectiles. | Se entrega la solución de la esquiva mediante capas gráficas ajenas al mundo. | Retirar todas las capas predictivas de las cinco especies. Conservar geometría privada de colisión, dibujo del objeto real y sombras de contacto. |
| `forest_enemy_combat.gd` — `create()` y las funciones de ataque calculan un objetivo observado y, según perfil, una extrapolación; `_banana()` busca terminar a ≤3 px del objetivo, `_dive()` busca un destino. | La precisión matemática no debe traducirse en una diana exacta ni en una persecución automática perfecta. | Lanzamiento por orientación/potencia y observación inmediata, con rangos cerca/medio/lejos físicamente verosímiles. Vuelo y carga con aceleración y frenada, no interpolación a un destino mostrado. Colisión real. |
| `_forest_perceive()`, `_forest_scan()`, `_forest_react()` distinguen visión, memoria, NOTICE, CHASE, RETURN y terreno. | La detección es útil internamente; cualquier glifo, cartel o efecto de haber sido visto rompe la lectura clásica. | Mantener percepción y memoria discretas; expresar comportamiento con ojos, cabeza, cuerpo y desplazamiento. Revisar también el render de la clase base y las fichas de `fauna_01_02.gd`, incluidas entradas y perfiles grandes, para que ningún aviso heredado reaparezca. |
| La v2 incorporó anatomía de Lengüín, talla y rango, territorios, turnos y refugios de lianas. | Son mejoras que no deben perderse al cambiar la lectura del ataque. | Preservar todos los contratos de alcance, origen, colisión, pausa, contrajuego, progresión y aislamiento. Contrastar el árbol actual, no reintroducir los problemas del diagnóstico histórico v2. |

### 2.1. Evidencia y decisión v4: observar no equivale a perseguir

La v3 ya tenía detección y decisión, pero _forest_tick() llamaba a
_reposition() durante toda la recuperación, arrastrando a las criaturas
a su origen aunque siguieran viendo a Diego. La locomoción de algunas
especies se detenía demasiado pronto o dependía de la patrulla original.
En cinco plazas jugables aisladas sin cambiar apoyos ni colisiones,
dirigiendo a Diego con sus mandos después del primer golpe, el actor
observó al jugador durante la recuperación pero:

- Lengüín 1-1 x8640: 0 px hacia Diego.
- Velaluz 1-1 x16640: 180 px de retirada hacia el origen.
- Bananeco 1-1 x9430: sólo 6 px hacia Diego, hasta su origen, no por el jugador.
- Avellanín 1-2 x21100: 0 px hacia Diego.
- Trompiz 1-3 x29360: 199 px de retirada hacia el origen.

El contrato v4 separa **decisión de ataque y locomoción**. Percibir
legítimamente a Diego obliga a sustituir el paseo A/B por un desplazamiento
reactivo medible cuando su anatomía y camino lo permiten; no basta con
orientarse, declarar CHASE, variar el disparo o calcular una diana privada.
Si Diego se aleja, el animal se aproxima, y si cambia de lado, frena y
rectifica el rumbo dentro de su apoyo. Puede parar a distancia de ataque,
retroceder para defender su espacio o esperar durante el ataque ya
comprometido y el primer tramo vulnerable de recuperación. La v5
elimina la inmovilidad por el mero estado de preparación: durante
ese gesto sólo para si ya ocupa una posición útil, encuentra un
obstáculo o debe respetar una zona segura.
El resto del rearme sigue el último objetivo observado a paso moderado
**sin adelantar el siguiente ataque ni causar daño nuevo por perseguir**.
Sólo si pierde objetivo agota la memoria y vuelve a su zona o descansa;
no regresar automáticamente a A, ni quedarse atascado en RETURN por
una madera o un farol inaccesibles. Un nuevo avistamiento siempre puede
reiniciar la aproximación sin esperar llegar a A/B.

La adquisición incluye línea de visión, cámara y escucha cercana; el
seguimiento de una criatura que ya ha visto a Diego mantiene una banda
algo más amplia para evitar perderlo por unas pocas píxeles de desplazamiento.
La banda de seguimiento nunca elimina el raycast ni amplía alcance
ofensivo, turno, protección de entradas, faroles, portones o lianas.
La percepción se refresca a 10 Hz; la locomoción usa las muestras
legítimas con movimiento físico a cada paso. No extrapolar el movimiento
a una trayectoria exacta de acierto.

### 2.2. Evidencia y decisión v5: persecución real a velocidad normal y durante la preparación

Los ensayos v4 comprobaban desplazamiento durante la recuperación pero
no la situación de carrera mientras el animal prepara su golpe que
Ramón vuelve a señalar. Reproducido en el árbol exacto del APK #433
(main d2f26117), con todo el censo activo,
los cuatro animales móviles (Lengüín, Velaluz, Avellanín, Trompiz)
conservaban la visión mientras Diego se alejaba a 210 px/s de marcha
o 330 px/s de carrera, pero recorrían **0 px mientras seguían en TELL**.
Se confirma el origen en la rama _hold(delta) de TELL. Además, la
locomoción de caza usaba velocidades de patrulla de 76–137 px/s
según especie/talla, una pausa inmóvil durante 0,55–0,82 s de
recuperación y límites de 570 px desde el hogar (o el borde artificial
de movement_bounds) aun con suelo continuo y Diego visible.

La v5 exige una persecución continua en ROAM, TELL y RECOVER, con
velocidad de carrera **medible**, desde la primera detección legítima
hasta perder visión física. Preparar un ataque no congela el cuerpo:
se acerca, gira o frena según Diego, recalcula origen y orientación
desde su cuerpo actual y compromete el ataque en el instante real
de salida. Si no alcanza rango legal, gira o pierde visión, cancela
la salida y continúa persiguiendo/investigando, sin volver de oficio
a un extremo fijo. Si ya está a distancia útil, puede frenar o buscar
una posición de tiro clara; no empuja al jugador ni convierte la
preparación en daño. Tras la salida, la física de fruta, lengua,
carga y vuelo no se redirige con observaciones posteriores.

#### Velocidades nominales de persecución v5

| Especie | Caza (px/s lógicos, máximo según talla) | Personalidad y límite real |
|---|---:|---|
| Lengüín | 322 normal / 305 robusto | Corre a ras de suelo con zancadas articuladas; mantiene la distancia anatómica de lengua. |
| Avellanín | 335 normal / 318 adulto | Ágil; sigue incluso al corredor y busca lateral despejado para arrojar hacia ramas elevadas. |
| Trompiz | 282 normal / 270 robusto / 250 gigante | Caza pesada con inercia; carga ofensiva conserva su velocidad, alcance y recuperación independiente. |
| Velaluz | 382 normal / 365 robusto | Sigue la altura y el rumbo visible, no la sinusoidal ni los extremos de vuelo anteriores. |
| Bananeco | 212 nominal en rama | Se mueve más rápido y reajusta la salida, limitado por extremo físico, altura y madera de su anclaje; no se le exige perseguir por el aire. |

Contrastar con marcha de Diego 210 y carrera 330 px/s, no solo el
mando al 30–40 % o el jugador quieto. Requerir que el desplazamiento
observado en el mundo alcance una velocidad de caza mayor que su
patrulla y se adapte tanto al movimiento hacia delante como al giro.
La velocidad de marcha de la fauna no cambia cuando no ve a Diego.
La rápida caza no aumenta vida, daño, alcance ofensivo ni frecuencia.

#### Seguridad y continuidad

- Quitar los límites artificiales de 570 px desde A y el +/-950 de
  autoría cuando la criatura ve a Diego sobre suelo conectado. El
  apoyo real, los límites de escena, plataformas elevadas, rama,
  puertas, lianas, entrada de especie y claros/faroles sí delimitan
  el camino. No saltar mágicamente un foso ni deslizarse por un muro.
  El límite dinámico del portón se conserva **para todos** los
  perseguidores, incluidos los que parten lejos, mediante el
  presupuesto de alcance físico y la zona terminal protegida.
- Cámara visible obligatoria para una adquisición nueva y una acción
  ofensiva legible. Tras detectar a Diego, mantener seguimiento
  mientras haya LOS, alcance y altura físicos aunque la anticipación
  de cámara recorte al enemigo temporalmente. No generar ataques
  nuevos desde fuera de cuadro: cancelar el gesto si no se puede ver
  y seguir caminando/volando. La cámara no cambia los ojos de la
  criatura. No reiniciar por giro de sprite o distancia al origen.
  Respetar pérdida real de visión, memoria local, búsqueda breve,
  retirada y recuperación.
- Conservar toda la pausa ofensiva entre ataques. El apoyo inicial
  de recuperación se limita a 0,14–0,28 s en suelo; las alas recuperan
  altura de inmediato. El resto del enfriamiento no impide desplazarse.
  La locomoción de caza no añade daño por contacto que no existía.
- Si dos preparaciones válidas se aproximan al mismo carril, reservar
  una salida ofensiva por turno con arbitraje determinista al
  compromiso. Mientras espera, la otra criatura sigue moviéndose
  hacia una posición válida; no ametrallar ni encadenar golpes
  inevitables.
- En la aproximación obligatoria a una liana el ave busca posición
  diagonal de picado con al menos 70 px horizontales y 138 px de
  caída desde su origen a Diego observado. Se persigue físicamente
  a velocidad de caza para obtener esa geometría; si no cabe,
  se recoloca en lugar de lanzar un picado vertical inevitable.
  Conserva la retirada después del compromiso y la reserva real
  cuando Diego cruza las cuerdas. En campo libre sigue adaptando
  rumbo y altura sin regresar a un punto de patrulla.

### 2.3. V6: preparación ofensiva más ágil, sin congelar la caza

En las aventuras 1-1/1-2/1-3, acortar únicamente el tiempo de
preparación anatómica de la v5: multiplicar el presupuesto anterior
por 0,66 (reducción objetivo del 34 %) o por 0,72 en gigantes
(reducción objetivo del 28 %, talla ≥88 px o tier ≥2). Aplicar suelos
por contrajuego de 0,42 s para acciones normales, 0,52 s para ataques
pesados y 0,60 s para gigantes; práctica ≥0,58 s y cruce ≥0,52 s.
Nunca alargar una preparación que ya era inferior al suelo. El perfil
de cada animal, el alcance físico y la animación anatómica siguen
siendo los mismos; completar la pose en el intervalo más breve, sin
anuncios artificiales ni trayectoria pintada. No congelar el objetivo
antes de la salida ni acelerar percepción, persecución, recuperación,
proyectiles, ataque activo, daño, turnos o protección de orillas.
Un ataque válido sale antes; uno sin objetivo físicamente alcanzable
se cancela/recoloca exactamente como v5. El animal sigue cazando durante
la preparación y tras la recuperación, sin volver al paseo A/B mientras
vea a Diego. Mantener la velocidad nominal de caza de §2.2, incluso en
modo compacto. La norma v5 de no acelerar la frecuencia desde locomoción
permanece; esta revisión sólo modifica el presupuesto de TELL.

Aceptar con medición física real a 30/60 Hz, normal/compacto táctil
espejo, de las cinco especies y tallas grande/gigante y práctica. Medir
primera preparación hasta la salida, comparar contra el árbol exacto
anterior, conservar postura, compromiso, seguimiento y esquiva legal
tras la salida. No probar mediante llamada directa a funciones de IA.

### 2.4. V7: Velaluz mantiene una cota alcanzable

El vuelo de caza de Velaluz no debe huir verticalmente de un salto de
Diego. Al adquirir visión legítima fijar su techo de combate en la
posición física actual (Y local menor significa mayor altura).
Durante observación, caza, preparación y memoria no ascender para
perseguir al jugador: ajustar X y permitir descensos naturales.
El picado sigue siendo descendente y se compromete físicamente como
antes. Tras un picado ejecutado, la recuperación puede rearmar alas
hasta la cota de despegue, nunca por encima del techo de adquisición.
Un amago cancelado no concede ese ascenso. Vigilar la física e
inercia, no sólo el objetivo de vuelo, sin teletransporte.
En un carril obligatorio de lianas ya reservado, retirarse lateralmente
a la salida física más próxima en lugar de elevarse para evitar a
Diego; fuera de combate conservar patrulla, retirada y ala natural.
Tras pérdida real de visión y memoria, volver al vuelo de patrulla y
permitir una nueva adquisición; los faroles/reaparición limpian estado.

Mantener la percepción reactiva, persecución horizontal y aceleración
V5, preparación breve V6, picado no teledirigido, rechazo de trayectorias
inesquivables en orillas, terreno y refugios. No modificar tamaños,
ataques, colisiones de pisotón, salud, eliminación con piña ni
Bananeco (perchado en rama, no volador de caza). Validar mediante saltos
reales desde soporte de campaña, normal y compacto táctil espejo a
30/60 Hz: Diego sube y puede superar la silueta y pisarla sin perder
corazones mientras Velaluz no escala su objetivo al subir Diego.
Comparar las mismas posiciones contra la referencia, sin modificar
colisiones ni invocar métodos privados de derrota.

## 3. Modelo de decisión común, con personalidad por especie

Implementar un perfil **exclusivo** de world_01 (escenas 1-1/1-2/1-3). Preferir un módulo dedicado que use las capacidades existentes de `BiomeEnemy`; las otras 35 especies, los ocho guardianes y las galerías quedan con su conducta anterior. No introducir pathfinding global ni un modelo generativo en ejecución. Máquina de estados controlable y reproducible:

1. **Explora/patrulla:** solo cuando no detecta a Diego; conservar sector inicial, soportes y fauna progresiva. Mirada/respiración distintas, sin recorrer rutas idénticas independientemente de lo que hace el jugador.
2. **Detecta:** línea de visión desde cabeza/ojos al cuerpo real de Diego, con raycast de terreno y protección de faroles/claros. Foco frontal configurable y reacción cercana por pasos visibles o ruido del movimiento, siempre con obstáculos respetados. Si Diego se esconde, no leer su posición a través de troncos, lianas, plataformas ni puertas.
3. **Investiga/posiciona:** reacción natural de 0,18–0,30 s mediante giro de ojos/cabeza, postura y desplazamiento, sin ningún anuncio de detección; guardar última posición observada durante 0,7–1,2 s. Perseguir solo en el territorio autorizado. En la reacción inicial empieza a aproximarse con aceleración y velocidad de caza, sin iniciar todavía ataque. Su seguimiento no se cancela por rebasar el punto de aparición si continúa viendo a Diego y tiene apoyo físico conectado. Escoger suelo, rama, altura, distancia o lado apropiado. Mientras Diego siga visible, actualizar el destino de locomoción y corregir rumbo continuamente; el paseo A/B no prevalece sobre la observación. Enemigo terrestre frena antes de precipicios, no atraviesa sólidos, no salta obstáculos que no sabe salvar. Enemigo de copa no abandona el árbol arbitrariamente. Si no puede alcanzar una posición segura, esperar y regresar.
4. **Elige ataque:** usar distancia horizontal/vertical, velocidad del jugador, dirección, visibilidad, apoyo, montura y espacio libre para escoger una familia de acción. No mirar botones ni predecir futuras pulsaciones. Usar prioritariamente posición observada; en 1-1, anticipación de posición cero. En 1-2/1-3 se admite únicamente una corrección local basada en velocidad visible, ≤0,20 s y ≤45 px, sin resolver intercepciones perfectas. Si no hay rango útil, recolocar o esperar; no forzar un disparo.
5. **Prepara y apunta:** durante la animación viva se recalcula la intención según observaciones alcanzables a la cadencia de percepción, corrigiendo suavemente mirada, torso, mano o inclinación y continuando la locomoción reactiva del cuerpo mientras haga falta alcanzar rango o seguir a Diego; no detenerlo porque se activó TELL. No hay `fixed_warning` que obligue a congelar un objetivo antes de la ejecución: tomar la última posición visible válida en el evento anatómico de compromiso, con el giro y la orientación que permitan los límites reales del animal. Si Diego se oculta, cambia de altura o queda fuera de rango antes de ese evento, cancelar/recolocar de forma natural. Mantener el margen de reacción de §5 sin pausas artificiales.
6. **Ataca:** en la salida de la mano, apertura/extensión de lengua, aleteo de lanzamiento o primera zancada comprometida, derivar velocidad y dirección de la pose real, rango, potencia y espacio disponible. El objeto sigue gravedad/inercia; el cuerpo recorre una trayectoria con colisión, aceleración/frenado y giro limitado, jamás persecución mágica ni ajuste del destino para garantizar daño. Una esquiva tras el compromiso debe seguir siendo válida. El terreno, límites del soporte y zonas protegidas pueden cortar el ataque; no se dibuja su ruta futura.
7. **Recupera:** ventana real y visible de contraataque. Solo rearmar después de recuperar; conservar pisotón y objetos de Diego, inmunidad/daño normal, no segundo daño incidental durante una única animación. Primero asentar el cuerpo o recobrar altura desde su posición actual; tras una ventana de contraataque real, volver a acercarse al objetivo observado dentro del mismo territorio, sin atacar hasta cumplir toda la recuperación. Regresar al origen únicamente al perder objetivo. No teletransporte ni retirada automática aunque Diego siga delante.
8. **Pierde objetivo/descansa:** si Diego sale de zona, queda protegido o se aleja, abandonar persecución; nunca atacar desde fuera de cámara, reaparecer causando daño, ni seguirlo a través de un farol. Reanudación y giro naturales, sin oscilación izquierda-derecha por ruido (histéresis 0,15–0,25 s).

**Equidad:** programar ataques «inteligentes» en la selección y el posicionamiento, no ataques perfectos imposibles de esquivar. No ametrallar, no encadenar dos ataques que tapen la única salida, y no usar información detrás de obstáculos. La coordinación por turnos existente debe reservar un carril seguro y un intervalo de respiración. Una criatura que solo patrulla fuera de detección es correcta; que patrulle igual cuando ve a Diego, no.

## 4. Fichas específicas de las cinco criaturas

El censo y las plazas actuales se conservan; no crear clones de otra especie. Las oportunidades de uso se distribuyen con las tres aventuras, sin mostrar nuevas especies al comenzar.

| Especie | Comportamiento inteligente y alternativas | Ataque, contrajuego y aspecto |
|---|---|---|
| **Lengüín** (lagarto; 1-1) | Observa desde suelo/rama, se acerca por el mismo soporte hasta distancia útil; gira y frena si Diego retrocede; ajusta cabeza y hocico si Diego está ligeramente elevado. Si Diego está muy alto o detrás de una pared, no estira la lengua hacia él: espera, cambia de posición o retorna. | Ataque de lengua baja recta u oblicua leve (±15° inicialmente). Dirección y longitud variables dentro de su anatomía, animación de garganta y boca; sin lengua fantasma ni línea guía. Salto, retirada o golpe durante retracción. La lengua sale del interior de la boca, no de la frente: §6. |
| **Bananeco** (mono; 1-1) | Busca con la mirada a Diego y se mueve únicamente por su rama/anclaje. Escoge potencia corta/media/larga con la última posición visible al soltar. Sigue a Diego con ojos y giro de hombros mientras arma el brazo; si Diego cambia de lado, gira de forma natural o cancela. No fija la parábola con antelación ni fuerza el impacto exacto. No arroja a un claro protegido, ni debajo de techo si la parábola queda bloqueada. | Plátano levantado, mano y hombro articulados, zancada o balanceo sobre el apoyo y suelta desde el socket real. Velocidad en función de potencia/ángulo físicamente posibles; gravedad desde el primer fotograma de vuelo, contacto con obstáculos y un plátano por turno. No mostrar arco, diana, flecha ni anillo antes de lanzar. Diego cambia de lado, pasa bajo cobertura o aprovecha el descanso de la rama. |
| **Velaluz** (volador; 1-1) | Explora alturas y se aproxima a Diego con aleteo, velocidad e inclinación graduales. Decide cuándo bajar según cota, distancia visible y espacio de recuperación; corrige la aproximación hasta iniciar el picado, no fija de antemano un punto de aterrizaje. Se aleja si el obstáculo impide una maniobra segura. No repetir sinusoidal fijo ni seguirlo pegado sobre el jugador. Respeta carril y zona de liana; le permite aterrizar. | Alas recogen/apoyan el giro, cuerpo se inclina y acelera en un picado con impulso y giro limitado; curva real de recuperación y regreso al vuelo o percha. Sin diagonal dibujada, marcador de destino ni sombra adelantada; la sombra cae solo bajo la posición actual del cuerpo. Diego puede salirse de la diagonal o pisar en recuperación. La sombra se proyecta en terreno real, no adherida como pegatina al ave. |
| **Avellanín** (ardilla; añadido en 1-2) | Se aproxima por soporte, elige rodar la avellana si comparten suelo o lanzar un arco corto si Diego está ligeramente por encima. Se detiene y espera si está oculto; si está lejos/alto no dispara un objeto hacia un destino imposible. | Frena y alza la avellana desde pata/mano: rueda acompañándola con gesto a ras de suelo o flexiona y lanza desde arriba, según la posición visible al soltar; sin símbolos ni líneas guía. La avellana rueda por suelo, cae al acabar apoyo y se detiene contra roca. No atraviesa portones ni sigue magnéticamente. Salto/retirada/pisotón; interacción segura con Ramón. |
| **Trompiz** (jabalí; añadido en 1-3, robustos y gigante existente) | Detecta, orienta, busca espacio para carrera; si Diego cambia de lado antes de comprometerse, gira tras frenar y vuelve a adoptar la postura de carrera; si se oculta, no inicia embestida. Distingue cerca (pasos cortos y espera) de lejos (carga). No gira 180° en mitad del golpe, no salta fosos ni aplasta contra un bloqueo. | Pezuña rasca, hocico bajo, polvo de tierra; carrera impulsada desde el apoyo con recorrido físico, aceleración y frenada; nunca se pinta el carril. Adulto y gigante tienen más alcance físico y mayor recuperación. La ruta alta de la copa permanece viable; saltar o salir al lado seguro. |

En cada especie: preparación, ataque y recuperación deben poder distinguirse sin texto, sin sonido y en gris mediante pose, ritmo, silueta y movimiento del cuerpo/objeto real. No se permite ningún indicador de detección ni de trayectoria en ningún modo normal, compacto, espejo o movimiento reducido. Las criaturas no usan todas «correr detrás». El estado y objetivo se determinan por la situación y no por un temporizador idéntico.

## 5. Alcance anatómico y tallas

No alterar IDs, plazas, altura/anchura de las tallas ya aprobadas ni el número de enemigos. Separar parámetros `vision_range`, `engage_range`, `attack_reach`, desplazamiento máximo, velocidad, preparación natural (tiempo hasta contacto posible, no bloqueo de objetivo), recuperación, y radio/forma de daño. El alcance se mide **desde la boca/mano/hocico o el contacto del cuerpo** hasta el punto más lejano físicamente dañino, no desde el centro ni solo mediante un número de detección.

Valores de arranque orientativos en px del mundo, a contrastar en suelo/ramas despejados; no son promesas de tiempos reales ni autorizan romper los refugios. Las distancias de los proyectiles representan rango de impacto **efectivo**, no una velocidad arbitraria.

| Especie | Altura normal → variantes existentes | `reach` nominal actual normal | Objetivo de alcance efectivo libre (normal → adulto) |
|---|---|---:|---|
| Lengüín | 39 → 50 | 143 | 143 → 175–185, desde el hocico |
| Bananeco | 58 → 68/84 | 340 | 300–340 → 360–400 / 405–450 (parábola verificable) |
| Velaluz | 47 → 58 | 238 | picado 210–238 → 255–285, según espacio y altura |
| Avellanín | 54 → 76 | 247 | 230–247 → 285–330, rodadura o arco |
| Trompiz | 49 → 62/106 | 276; **215 gigante actual** | carrera 220–260 → 275–315 / 340–385, medida con suelo real |

Función inicial sugerida: multiplicador por talla respecto de la anatomía normal, con un mínimo verificable (mediano +15%, grande +25% y gigante +40% de recorrido/alcance efectivo respecto del pequeño en carril igualmente despejado), máximo configurado por especie y límites físicos de cada plaza. Si el espacio no lo permite, no inventar alcance a través de roca: escoger un ataque alternativo seguro o conservar el perfil pequeño en esa plaza tras auditoría. Corregir el clamp global de 215/220 **solo para Bosque** donde perjudica al gigante. No aumentar potencia/HP ni dar daño múltiple por tamaño. Prolongar preparación corporal y recuperación: mediano +0,12–0,22 s y +0,30–0,45 s; grandes +0,25–0,40 s y +0,45–0,70 s. El margen mínimo desde el primer gesto claramente legible hasta el primer contacto dañino posible será ≥0,42 s normal, ≥0,52 s mediano y ≥0,65 s grande, y nunca menor que la oportunidad efectiva de la v2 en un encuentro comparable. No congelar el objetivo para cumplir estos valores; usar movimiento, aceleración y distancia real. Medir a 30 y 60 y en la peor aproximación legal, incluidos Diego corriendo y montado. Mantener oportunidad demostrable de salto, retirada o ruta alternativa. Detectar desde más lejos que el golpe (orientativo 1,3× el alcance, máximo desde cámara/territorio seguro).

## 6. Lengua de Lengüín: unión artística y colisión

- El **socket de boca** se define por pose (cerrada, abrir mandíbula, extensión, retracción); medirlo en UV del raster aprobado de Lengüín y en los fotogramas de `tell01_02.webp` / sprite local. No asignar una coordenada inventada sin inspección de la ilustración. Registrar punto anatómico en ficha de arte, mandíbula superior/inferior, punto de salida, lado y escala. La posición mundial debe obtenerse de la transformación final de `EnemyVisual`/malla articulada, incluido espejo, escala uniforme, inclinación, gestos y reducción de movimiento.
- Abrir la boca con mandíbula/ cuello y apoyar patas; comenzar mostrando la raíz húmeda de la lengua en el interior del hocico. Extensión con aceleración, ligera curva y sección que se afina hacia una punta redondeada; retracción hacia el mismo hueco. No línea recta flotante, círculo separado, deformación del cuerpo o lengua recortada del aire. Material orgánico original, contorno y luz coherentes con resto del sprite; detalles suficientes para leer el movimiento en móvil.
- Dibujo de lengua real y hitbox proceden de una única trayectoria geométrica. La cabeza puede corregir la intención durante la apertura de la mandíbula; al comenzar la extensión se compromete el ángulo y alcance anatómico sin seguir magnéticamente a Diego. El origen permanece unido al hocico durante el gesto. No dibujar una lengua fantasma antes de que salga. Si el cuerpo se desplaza, corregir raíz y recortar contacto; no alargar por error. Barrido físico por segmentos desde el punto de boca a punta, recorte por primer obstáculo (sin atravesar suelo/raíces), daño solo cuando la parte extendida toca a Diego por primera vez, no por el tramo aún no visible ni durante retracción inofensiva. Usar forma de daño proporcional al ancho visible, no un corredor de daño mucho más grueso que la lengua.
- La lengua grande es más larga **y algo más gruesa** desde la anatomía, no una escala independiente desconectada. Comprobar giro a ambos lados, alturas 39/50, movimiento reducido y pausa. Regla objetiva: separación boca-raíz visible ≤2 px de mundo en al menos 12 muestras por pose/talla/lado; punta dibujada frente al collider ≤3 px; ausencia de líneas de daño detrás de pared o fuera del cuerpo visible de la lengua. Capturas ampliadas y a resolución compacta real.
- No confundir Lengüín con Ramón: conservar el montaje, lengua de Ramón que rompe dianas, alimentación, pisotón, sombra, recompensas y poses aprobadas. Seguro para el jugador: sin gore, deformaciones ofensivas ni animación de masticar a Diego; el daño sigue el sistema de corazones.

## 7. Ritmo de las tres aventuras

- **1-1 — descubrir:** 3 especies (Lengüín, Bananeco, Velaluz). Primera aparición en plaza visible de aprendizaje con amplio suelo/árbol; distinguir salto sobre lengua, cobertura ante plátano y salida de diagonal. Más tarde, variantes medianas ya aprobadas y un adulto de copa en su plaza, sin cambiar el acceso a la liana.
- **1-2 — decidir:** añadir Avellanín tras el comienzo previsto (no antes del 20% incluidas visión y alcance), más protagonismo local. Ramón sigue opcional. Decidir si adelantar por el tronco, esquivar la avellana o esperar a que el mono termine; no bloquear diana/puente ni impedir comer a fauna normal. Mantener acceso a la fruta y rama tensada.
- **1-3 — combinar:** añadir Trompiz tras el primer tramo seguro, adultos y gigante existente en claro ancho. Combinar la aproximación y aleteo natural de Velaluz con la elección suelo/copa y el avance contra Trompiz. No encerrar a Diego entre una carga y una caída. Si hay dos amenazas, una actúa y otra prepara/espera con tiempo real.
- No reintroducir las dianas retiradas ni añadir circuitos repetitivos. Conservar 3 llaves distintas, 2 faroles sin cura, 3 claros físicos, secretos y tótems, ≤100 opcionales incluyendo cristales/fragmentos, progresión 3/4/5, premios e IDs de colección y guardados. Las 24 aventuras y ocho jefes desbloqueados en main, prólogo e historia no cambian.

## 8. Dirección artística y técnica obligatoria

Leer antes de editar: `AGENTS.md`, `docs/ARQUITECTURA.md`, `docs/DINAMICAS.md`, `docs/worlds/ritmo-entre-fases.md`, `docs/PROMPT_REMASTER_DEFINITIVA.md` especialmente §§6,9,10,12,15,19–21, `docs/REMASTER.md`, la ficha de cada personaje y [01-bosque.md](01-bosque.md). Usar el proceso de fichas v2 y validador real del repo. Estilo: cartoon 2.5D pintado, volumen, silueta clara, luz coherente, anatomía, alfa, apoyos anclados; ojos, cola, brazos, patas, alas y mandíbulas con animaciones propias. No rectángulos/segmentos planos como arte final, no estirar raster para fingir tamaño, no agrandar el nodo físico por escala. Variar animación sin cambiar caja de contacto inexplicablemente.

Implementar comportamiento nuevo por perfiles de Bosque, conservar la API existente que usan las demás escenas. Reutilizar raycast y geometría de ataque real. Consultas de percepción limitadas por distancia/cámara, máximo 8–12 Hz por enemigo activo (o medición equivalente); estados/colisiones a física estable; evitar recalcular por fotograma rutas, arte o mallas estáticas. Solo un proyectil normal activo por criatura y máximo de ataques simultáneos en un mismo carril acorde con refugios actuales. No acumular nodos, señales, listas de proyectiles o recursos al morir, reintentar o volver al mapa. Pausa congela reloj, preparación, proyectiles y movimientos. Movimiento reducido conserva cambios de postura/silueta esenciales; no añade avisos gráficos que no existan en modo normal. Mantener depuración de trayectorias y detección estrictamente fuera de la compilación jugable. El tutorial general de una especie puede existir en un claro de aprendizaje, sin seguir al enemigo ni anunciar cada ataque. No presentar FPS fijos como medición de rendimiento.

## 9. Plan de implementación posterior a aprobación

**Contexto histórico:** la petición documental inicial de v3 sólo autorizaba el documento; la v3 se implementó por orden posterior de Ramón. La v4 se autorizó el 23/12 a las 18:37; la orden v5 tras la nueva prueba indicada por Ramón autoriza reforzar la persecución, velocidad y locomoción durante la preparación en estas mismas aventuras. La instrucción más reciente sobre rama/main prevalece; no crear una rama automáticamente por la v2. Si pide directamente main, sincronizarlo, registrar SHA, trabajar sobre el main real y publicar allí únicamente tras pruebas.

1. Auditoría en el juego de las cinco especies, de las notificaciones de detección, señales heredadas, geometría de ataque y poses actuales. Capturar clips de referencia de antes del ataque y fotograma de salida. Registrar inventario, ficha de arte v2 y validación `--actual`.
2. Separar visualización jugable de percepción y geometría internas. Retirar render predictivo, avisos de detección, bloqueos del objetivo anticipados y su equivalente en fichas/tutoriales interactivos. Revisar `_forest_draw_warning`, `forest_plan_locked`, `_forest_warning_path`, `fixed_warning`, render de clase base y estados NOTICE; no borrar colisiones ni el dibujo de objetos reales. Restringir a world_01.
3. Perfiles de cada criatura, replanificación hasta ejecución según pose/rango y movimiento observado; movimiento aéreo y carrera con límites físicos, no un destino exacto mostrado. Ensayar cambios de lado, salto, cobertura, espera y retirada. No abandonar anatomía/rango v2, ni cambiar HP, censo o territorios.
4. Si las poses actuales no bastan, producir poses originales de calidad de la remasterización y animaciones propias. No sustituir por figuras o iconos. Ajustar origen y sincronización de la mano, lengua, alas, pezuñas y contacto real. Revisión visual a resolución móvil.
5. Validar aprendizaje, 1-1/1-2/1-3, lianas, Ramón, refugios, entradas, portones de salida si ya están en main y ritmo de fases. Pruebas a 30/60 con fauna y daño activos, entradas táctiles reales, sonido mudo y escala de grises; distinguir emulador de teléfono físico.
6. Ejecutar regresiones, comparar capturas/clip y perfil base/candidato, registrar resultados y limitaciones, crear commits explícitos dentro del alcance autorizado; si se pide main, verificar su SHA remoto final. Distinguir APK rápido compilado/firmado de una validación jugable completa. Por orden posterior del 23/12 a las 18:03, ejecutar la suite completa de CI exclusivamente cuando Ramón lo indique, no automáticamente con cada push. Las comprobaciones focales locales necesarias para la corrección no acreditan emulador ni teléfono físico.

## 10. Criterios de aceptación verificables

| Prueba | Criterio obligatorio |
|---|---|
| Detección/cambio de posición | Cada una de las cinco especies: Diego izquierda/derecha, cerca/lejos, a distinta altura y detrás de obstáculo; mínimo 4 situaciones por especie. Registrar detección, estado elegido, objetivo, recorrido y latencia. Visión bloqueada no causa golpe. Dos posiciones físicamente alcanzables distintas producen destinos/alcance distintos; criatura sin apoyo cambia de táctica, no teletransporta. |
| Persecución locomotora v4 | En escenas reales, iniciar a Diego una sola vez en una posición libre/apoyada y moverlo por sus controles a ambos lados, alejarlo, frenarlo, ocultarlo e invertir el movimiento. Muestrear posiciones reales de enemigo/Diego, velocidad, separación horizontal, apoyos y desplazamiento hacia objetivo durante ROAM y RECOVER. En un carril libre debe cerrar de forma medible la distancia o avanzar hacia el objetivo móvil tras la reacción/rearme, rectificar dirección sin regresar a extremos A/B, respetar el margen de ataque y perder objetivo sin atravesar sólidos/faroles. Comparar ambos lados y al menos un cruce en la misma ejecución para cada locomoción móvil con paso físico disponible. Bananeco: si la ruta de ramas impide cruzar en un solo ensayo, medir recorrido real hacia ambas orientaciones en dos muestras, conservando el arco de su rama; documentar la restricción. Un estado CHASE o un lanzamiento por sí solos no son prueba. Ejecutar test_forest_fauna_pursuit.gd a 30/60, más las regresiones de ataques y cruces de liana. |
| Persecución continua v5 | Diego usa el eje completo en marcha 210 y carrera 330 px/s (en el tacto clásico, eje 0,94 para separar marcha aproximada 197 de la carrera explícita activada al ≥0,95). Con el censo íntegro activo, registrar velocidad física mayor que patrulla y desplazamiento del cuerpo durante TELL con visión, no sólo durante ROAM/RECOVER. En un carril libre debe cerrar o mantener separación sostenida persiguiendo aunque exceda el viejo radio de 570 (y cruzar límite artificial de autoría) mientras exista suelo conectado y visión física, incluso al recortar al enemigo la cámara anticipada; ninguna adquisición o ataque nuevo fuera de pantalla. Recalcular objetivo y origen mientras prepara; cruzar de lado durante el gesto y comprobar nueva orientación, movimiento y compromiso/cancelación legítimos. Para mono, medir cambio real de posición dentro de rama cuando Diego modifica rumbo, o cancelación al perderlo tras madera; no exigir vuelo imposible. Verificar velocidad y persecución con física 30/60 Hz real y controles compactos de 640×360. Mantener separación justa en orillas, arbitraje al compromiso y ataques no teledirigidos. Suite test_forest_fauna_v5_pursuit.gd. |
| Reacción y juego justo | Cambiar de lado, saltar o frenar a mitad y cerca del final de la preparación. El animal ajusta el gesto y el intento de ataque a la última posición visible, o cancela si no llega a orientarse. Después de la suelta/arranque, una esquiva sigue siendo efectiva: no se retargetea el proyectil ni se gira el cuerpo de forma antinatural. Al menos dos secuencias por especie dependen del jugador y no del reloj. |
| Ausencia de HUD táctico | Inspeccionar fotogramas de patrulla, primera detección, preparación, ataque y recuperación de cada especie y talla a 1280×720 y 640×360, en color, gris, mudo y con movimiento reducido. Cero exclamaciones, textos, iconos de detección, trazas de trayectoria, retículas, conos, áreas de impacto, destinos, carriles o sombras predictivas antes de ejecutar. Sí fruta real en mano, aleteo, giro, señales de apoyo y contacto; ninguna etiqueta ni capa equivalente heredada. Revisar también las transiciones con lianas y Ramón. |
| Bananeco/Velaluz: compromiso físico | Repetir con posiciones iniciales iguales, variando la última maniobra 0,20–0,35 s antes de la suelta/picado. Si la nueva situación sigue alcanzable, el ataque sale con dirección/potencia físicamente distinta; si no, se cancela/se recoloca. Contrastar una desviación posterior a la suelta con impulso idéntico: plátano mantiene gravedad y velocidad, vuelo conserva inercia y no recaptura a Diego. No exigir acertar a ±3 px de una coordenada, ni leer el plan privado para decidir el gesto del conductor. La geometría interna sí puede registrarse como diagnóstico separado. |
| Tamaño y alcance | Para todas las variantes presentes, medir desde socket/actor real punto máximo de colisión, distancia de lanzamiento/recorrido, ventana gesto-contacto de §5 y recuperación. Diferencias mínimas §5 en carriles comparables; gigante > robusto > normal. Recorte por pared y borde; nunca salirse de soporte ni más daño por talla. |
| Lengua | 12 muestras por pose, talla y lado con cámara normal y compacta; boca-raíz ≤2 px mundo y punta ≤3 px de su colisión; paso a paso de extensión/retracción, movimiento reducido, pausa, suelo inclinado si existe. Probar objetivo en ambos lados, cercano, lejano, alto, pared y retraída; ni daño fantasma ni dientes flotantes. |
| Enemigos vivos y contrajuego | En las tres aventuras: golpe real al permanecer en el alcance físico y esquiva real, pisotón, objeto arrojado, retorno y oportunidad tras descanso por especie; Ramón monta/desmonta/come sin alterar sus reglas. Pasar por las zonas sin eliminar todos los enemigos. Refugios/faroles/llaves y lianas seguros. |
| Campaña, alcance y rendimiento | 1-1 a 1-3 completas con fauna viva y controles normales/táctil espejo/teclado, pausa, faroles, muerte/reintento, tres llaves, meta, recarga y acceso a Nudor. Repetir a cadencias 30/60; comparar duración simulada y salud con base. Verificar los otros 21 niveles y ocho arenas con inventario/IDs/colisiones y jugabilidad de referencia. Comparar capturas base/candidata mismo punto, cámara/escala, 1280×720 y 640×360 en color y gris, memoria tras 8 retornos al mapa, draw calls, frame time y nodos huérfanos. Mantener mandos y giro de cámara. |
| Calidad del arte | Inspección humana del propio equipo de trabajo en capturas/clip de cada especie: apoyos naturales, extremidades coordinadas, preparación mediante expresión, pose, movimiento y ataque desde el origen anatómico legible en móvil, nunca por un indicador superpuesto. Cualquier desajuste visual, recorte o animación de prototipo impide aprobar aunque las aserciones sean verdes. Una primera partida humana en teléfono es una validación aparte. |

Pruebas de partida: `test_forest_fauna_sizes.gd`, `test_forest_fauna_mount_size.gd`, `test_forest_large_mount.gd`, `test_fauna_entrances.gd`, `test_enemy_pursuit.gd`, `test_fauna_combat.gd`, `test_enemy_encounters.gd`, `test_biome_fauna.gd`, `test_forest_campaign_acceptance.gd`, `test_forest_revision_scope.gd`, `test_camera_reversal.gd`, `test_forest_mount_shadow.gd`. Reutilizar suites v2 de alcance, anatomía, decisión y aislamiento; añadir matriz nueva de replanificación durante gesto, compromiso físico, ausencia de capas anticipatorias y lectura visual. En recorridos táctiles, el conductor no puede esquivar leyendo el destino interno ni el contador de TELL; decidir a partir de pose/movimiento y espacio observables. Registrar además golpes naturales, recuperación y rutas alternativas; no dar inmunidad ni eliminar enemigos para aprobar un recorrido con fauna viva. No reemplazar aserciones de seguridad por comprobaciones solo cosméticas. Si una expectativa heredada contradice un cambio intencional, comparar contra base y documentar por qué la aserción equivalente no se relaja. No afirmar que se han ejecutado estas pruebas durante la redacción.

## 11. Definición de terminado

Las cinco especies ven dónde está Diego y escogen una acción distinta cuando cambia su situación; la trayectoria física cambia según se acerque, aleje o cambie de lado. Los contratos de persecución locomotora v4 y v5 deben superarse: correr a velocidad normal a partir de visión, seguir durante la preparación y el enfriamiento y atravesar el antiguo radio artificial sólo por terreno conectado, sin perder objetivo por volver a A/B. Dejan de «ir de punto A a B» sin reaccionar y no fuerzan regreso al origen durante cada rearme visible. Diego nunca ve que fue detectado ni una predicción de qué trayectoria seguirá el golpe. La preparación corporal y el ataque real son legibles y esquivables. El mono y los voladores reaccionan a los cambios durante la preparación, sin un destino prefijado ni correcciones mágicas tras comprometerse. Los grandes realmente llegan más lejos que los pequeños. Lengüín no separa lengua y cuerpo en ningún cambio de orientación/talla/pose. Las tres aventuras mantienen sus identidades, secretos, Ramón, llaves y faroles, sin degradar rendimiento ni calidad gráfica de la remasterización. Evidencias disponibles para revisión de Ramón en [resultados v4](../../pruebas/bosque-fauna-v4/RESULTADOS.md) y [resultados v5](../../pruebas/bosque-fauna-v5/RESULTADOS.md); cualquier ampliación futura conserva este contrato y sigue la autorización y la instrucción de publicación que dé.

**Actualización 24/12/2026:** [V8 · margen de reacción equilibrado](fauna-carga-equilibrada-v8.md) prevalece en la duración de preparación. Persecución, anatomía, cota física y ataque comprometido permanecen.
