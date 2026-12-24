# Cuevas de Cristal — fauna reactiva v5

Normativa: [fauna-persecución-reactiva](fauna-persecucion-reactiva.md),
[05-cristal](05-cristal.md), [dirección artística](../../PROMPT_REMASTER_DEFINITIVA.md)
§§4, 6, 9, 10, 13, 15, 19, 20. Exclusivo de las aventuras 5-1, 5-2 y 5-3.

## Diagnóstico y objetivo

La referencia de main #434 usa un pequeño sesgo hacia Diego únicamente en
patrulla. Al empezar TELL congela los pies y calcula carriles, círculos y
proyectiles según una observación antigua. El murciélago incluso imprime
una pista textual de esquiva. Debe desaparecer todo esto para la fauna:
la percepción legítima inicia una caza real, continua, y el ataque se
compromete al ejecutarse, nunca cuando se anuncia la intención. No añadir
vida, daño, ejemplares, avisos tácticos ni controles.

## Catálogo físico (px/s de objetivo, no promesa de velocidad medida)

| Fauna | Patrulla histórica → caza | Preparación y salida | Contrajuego |
|---|---:|---|---|
| Geodín | 98, patín variable → 305 | Acelera y gira entre apoyos; corona y patas se afianzan al embestir en carril físico limitado por piedra, suelo y borde. Compromiso a la salida. Ejemplar mediano o faceta conserva su masa y largo cuerpo, con velocidad 92%. | Salto sobre su cuerpo o retirada con carrera. No cruza un vacío ni gira durante la carga. |
| Pulsarra | 54, flotación → 248 | Lengüetas se tensan mientras se aproxima en altura. La onda nace del centro al emitir, se expande recortada por piedra; nunca se pinta el radio futuro. | Cambiar altura o dirección y refugiarse detrás de roca. La onda no se traslada. |
| Prismaleta | 105, planeo → 320 | Aletea buscando una altura desde la que plegar las alas; persecución durante preparación, picado comprometido a la última posición visible. | Salir del arco después de iniciar el picado; el vuelo no corrige su dirección tras despegar. |
| Resonajo | 80, saltitos → 270 | Se desplaza durante preparación de dos fragmentos. Desde su encastre real apunta al soltar una pareja escalonada (baja y alta) con gravedad y tiempo de vuelo. | Esquivar el primer fragmento y mantener margen para el segundo. No hay arco futuro ni proyectiles teledirigidos. |
| Esquirlín | 74, paso lateral variable → 285 | Avanza hasta alcance efectivo, abre la pinza articulada, reorienta hasta comprometer lado y alcance. | Cambiar de lado o saltar tras el compromiso; no arrastra el golpe con Diego. |

Marcha Diego = 210, carrera = 330. La fauna acelera notablemente respecto
de su patrulla, sin superar de forma sostenida la carrera rápida del
jugador en terreno libre. Los máximos reales dependen de apoyos y frenada.
Al perder visión por geometría se investiga brevemente el último punto
real, no la información a través de paredes. Recorte de cámara por sí
solo no borra una persecución viva, pero no se inician golpes ni se daña
desde fuera de encuadre. Usar pose y articulaciones de la remasterización,
sin deformar el arte y sin exigir audio. Ningún texto, exclamación,
diagonal, círculo de predicción ni indicador de detección.

## El pulso de 5-2 no es un sexto enemigo

Prismaleta de eco es la plaza histórica vinculada al pulso inferior del
puente: espera sobre la orilla, reconoce la onda física de contacto, cruza
arriba del receptor por un carril realmente despejado y descansa en la
otra percha. No persigue fuera del guion ni ataca en ausencia de pulso.
El carril se calcula al salir, no se revela; el aleteo/pose sí anuncia su
cruce. La placa superior fija la recepción sin necesitar que Diego
derrote al animal. El pulso inverso cruza al lado opuesto; pausa, farol y
nueva partida limpian solicitudes pendientes. Nunca duplicar animales,
ondas o golpes. Los recorridos normales conservan fauna propia y las
recepciones protegidas no se convierten en arenas.

## Contrato de integración

- 5-1 aprende las primeras tres especies, 5-2 añade Resonajo y conserva
  cruce del eco, 5-3 introduce Esquirlín. Preservar plazas, mediano y gigante,
  raster, índices, colisión y sensor de pisotón; mismo daño y recuperación.
- No invadir claros de faroles/portón, placas, receptores, reflejos ni
  puentes activos. Conservar llaves, cristales, secretos, jefe y geometría.
  Los mecanismos son señales ambientales, no avisos de la IA.
- Medir entrada por mandos reales a marcha/carrera en las escenas nativas,
  delta físico 30 y 60, normal y compacto. Comparar patrulla, caza y TELL
  con movimiento y cambios de lado, pérdida de LOS y memoria, límites
  reales, compromiso y contrajuego. Registrar casos bloqueados como tales.
- Repetir cruce bidireccional del eco, resolver sin sonido, pausa/rearme,
  ambas recepciones, seguridad de llegada y pruebas focales de mecanismos.
  Conservar tramas de arte/niveles. No confundir headless/emulador con
  prueba humana ni teléfono físico.

La recepción de puente y las dos losas contiguas de una estación reservan
sólo su volumen físico y margen de maniobra, incluyendo los peldaños
reales que llevan a las estaciones altas. Una criatura puede acechar
desde el pasillo, pero no estacionarse encima de la plataforma requerida.
La restricción excluye nuevas cazas hacia la recepción e impide que el
cuerpo del adversario entre en ese volumen; **no anula un proyectil ya emitido ni concede
inmunidad a Diego**. La onda del murciélago especial conserva su evento.

Evidencia: [pruebas locales y comparación con #434](../../pruebas/cristal-fauna-v5/RESULTADOS.md).

## V6 — gestos más ágiles, caza viva

El aviso corporal de los cinco enemigos normales se acorta a un 66 % del
tiempo efectivo anterior (72 % para la plaza gigante), incluyendo el
ajuste de práctica/cruce. Mínimos: 0,42 s para golpes ligeros, 0,52 s
para pesados y 0,60 s para gigantes; prácticas 0,58 s y cruces 0,52 s
como mínimo. No hay un fotograma de daño previo a la suelta y no cambia
el alcance, la recuperación, el daño, la trayectoria física tras salir,
ni la dificultad de persecución: la criatura conserva velocidad, visión,
memoria, apoyo y orientación hacia Diego hasta el instante real de salida.
No añadir líneas, iconos, textos ni exigencia de oír una señal.

La Prismaleta de eco conserva ambas perchas y el disparador del pulso;
su suelo de preparación anterior (1,14 s) sigue la misma reducción. La
onda y la recepción mantienen sus tiempos y geometría independientes:
el vuelo no debe impedir resolver las placas ni las recepciones sin
sonido. No acelerar por separado el reloj de un mecanismo ni hacer daño
durante la preparación. El jefe y los tres niveles conservan arte y
mecánicas previas.

Medir segundos efectivos TELL→STRIKE en plazas reales con Diego visible,
a 30 y 60 Hz en pantalla normal y compacta/espejada; comparar con el
HEAD anterior y exigir una suelta más rápida, respuesta de salida
correcta, contacto auténtico de un corazón al quedarse quieto, y
contrajuego, recepción y reactivación reales sin ayudas artificiales.

## V7 — fauna aérea alcanzable

Pulsarra y Prismaleta buscan el plano de apoyo físico bajo la última
posición visible de Diego, no un punto móvil sobre su cabeza al saltar.
Sus pies planean a 55 y 67 px respectivamente sobre dicho apoyo; el
sensor de pisotón conserva su tamaño, posición y daño anteriores. No
ganan altura durante la persecución ni la preparación; pueden avanzar
horizontalmente, descender y picar en un golpe comprometido. El techo
de combate se fija cuando se adquiere visión, no sube por un salto
del jugador ni tras una reorientación. Recuperación y retorno siguen el
contrato común, sin trepar huyendo hasta una cota inalcanzable.

El eco especial de 5-2 permanece ligado al pulso: ambas perchas y el
tránsito físico por encima de las recepciones se conservan. Se elimina
el ascenso ornamental de 24 px del carril de cruce, tanto a la ida
como a la vuelta, y el anclaje se sitúa 15 px más bajo: su cabeza queda
al alcance de un salto completo desde la terraza alta. Los soportes
siguen libres y el vuelo no cambia
la lógica ni el ritmo de las placas, sin depender del sonido.

Validar el salto desde apoyo real, avance del animal mientras prepara,
techo y pisotón con el sensor de la escena, y ambas recepciones desde
las orillas de 5-2. No mover al enemigo ni desactivar su colisión;
duraciones V6, geometría, número de ejemplares y arte se conservan.

**Actualización 24/12/2026:** [V8 · margen de reacción equilibrado](fauna-carga-equilibrada-v8.md) prevalece en la duración de preparación. Persecución, anatomía, cota física y ataque comprometido permanecen.
