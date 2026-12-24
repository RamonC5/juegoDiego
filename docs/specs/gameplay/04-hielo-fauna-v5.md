# Cumbres de Hielo · fauna reactiva v5

Alcance autorizado: las tres aventuras del mundo 4 (no Ventisquín ni galería).
Contrato vinculante: [persecución reactiva v5](fauna-persecucion-reactiva.md),
[Hielo](04-hielo.md) y [dirección artística](../../PROMPT_REMASTER_DEFINITIVA.md)
§§6, 9, 10, 15, 19, 20. Base del audit: main `1abda893`.
Conservar plazas, introducción progresiva 3/4/5, recursos, dos faroles,
llaves y secretos, transporte, los cuatro claros de nieve, carámbanos y
cornisa. No hay cambio en el controlador de Diego, vida, daño ni jefe.

## Comportamiento que debe sentirse

En la pista, un animal tranquilo patrulla como antes. Cuando ve físicamente a
Diego abandona el vaivén: acelera y ajusta rumbo y descenso dentro de su cota mientras prepara
la maniobra. Ni el extremo del paseo ni un cambio de cámara hacen olvidar
una observación física válida. En terreno real se limita por apoyo, borde,
muro, precipicio, farol y portón; nunca por un A/B ficticio. Al soltar,
la trayectoria queda comprometida y puede esquivarse. Tras asentarse,
continúa cazando aunque el siguiente ataque siga en enfriamiento.
Al perder línea de visión usa brevemente la última observación legítima;
después vuelve al estado tranquilo. No adquiere fuera de cámara ni hace
daño invisible; no dibuja miras, !, columnas de predicción ni abanicos
antes del ataque. Mantener señalización ambiental de hielo y carámbanos.

La nieve permite frenar a Diego. El hielo le conserva impulso y supera la
marcha nominal (210 px/s; carrera 330). La fauna no necesita superar todos
sus descensos: la ventaja de velocidad de Diego y elegir repisas/carriles
siguen siendo contrajuego. Cada ataque exige trayectoria posible y ventana
corporal anunciada; si pierde el tiro debe recolocarse, no inventar un
contacto. Las articulaciones existentes y raster, sin estirar la silueta,
mantienen lectura por forma y movimiento sin depender del color ni sonido.

| Especie | Patrulla original (px/s nominal)| Caza objetivo (px/s)| Gesto / compromiso / escape |
|---|---:|---:|---|
| Patifilo | 97 | 344 | Patina, orienta pico/aleta al blanco mientras sigue; ráfaga recta desde el pico al soltar. Saltar por arriba o mantener impulso. |
| Copalud | 72 | 314 | Brincos cortos con avance durante preparación, manos orientadas al objetivo observado; dos bolas balísticas sin reajuste tras emisión. Salto y cambio de cota. |
| Balumba | 58 | 290 (gigante 264) | Impulsos de coraza y giro pesado; abanico de tres trozos en el plano que realmente ocupa Diego, acoplado a la cáscara. Gigante conserva alcance y abanico más ancho de ventisca al nivel del hielo; saltar o ganar altura. |
| Estalino | 90 | 370 | Planea lateralmente sin subir por el salto de Diego, desciende hacia el punto observado al comprometerse; sin teledirección después. Puede esquivarse avanzando o vencerse con salto y pisotón real. |
| Ventón | 48 | 266 | Zancada potente de gran masa; prepara puños mientras se aproxima, golpe breve sobre apoyo real. El salto y la repisa quedan libres. |

## Ritmo de ataque · revisión de carga

La persecución anterior permanece: no esperar quieto al gesto ni congelar
el objetivo hasta la suelta. En las tres aventuras, y solo para fauna
normal, reducir el tiempo de preparación respecto a la v5: multiplicar
por 0,66 para fauna normal/pesada y 0,72 para gigantes. Conservar pisos de
0,42 s para los ligeros, 0,52 s para ataques pesados o cuerpos de al menos
65 px y 0,60 s para gigantes de al menos 88 px; respetar práctica (0,58 s)
y cruce (0,52 s). El piso no alarga ninguna preparación previa. Aplicar
la reducción después de calcular el tiempo del encuentro original.

El gesto corporal pasa al siguiente estado al terminar el tiempo real de
preparación: sin iconos añadidos ni trayectorias predictivas, con aviso
proporcionado a la masa, postura y alcance. No comprimir recuperación,
no cambiar colisiones, daño, velocidad de los proyectiles ni la inercia
de Diego. Mantener el salto y la retirada sobre hielo como alternativas.
La prueba debe medir tanto duración configurada como el tiempo real entre
TELL y STRIKE a 30/60 Hz y comprobar seguimiento, compromiso único,
oclusiones, protección y contrajuego con las ventanas más cortas.

## Voladores alcanzables durante la caza

Estalino es el único volador de hábitat `air` del Hielo. En el instante de
adquirir visión fija su cota superior de combate a la altura propia real
(no a la cabeza ni a los pies de Diego). Mientras persigue, prepara o
recuerda al jugador, ningún salto de Diego eleva esa cota. Se conserva el
rumbo lateral, el descenso comprometido y el regreso desde el picado hasta
la altura inicial alcanzable. La patrulla vuelve a su ruta propia al
perder la percepción, sin acumular altura de saltos anteriores. Si el
jugador está demasiado alto para un picado válido, Estalino recoloca el
rumbo o espera un ángulo de descenso; no asciende para inventarlo.

Con los controles habituales, el jugador debe alcanzar el plano superior
de contacto y poder pisar el animal mientras cae. No ampliar el sensor
ni disminuir su salud artificialmente: el contrajuego proviene del techo
real del cuerpo. El tiempo de preparación V6, geometría del picado, velocidad
horizontal, aviso corporal y protección de bancos de nieve permanecen.
Comprobar el salto real y el techo de combate en 4-1, tanto con teclado
virtual como con controles táctiles espejo; instrumentar el rebote sin
invocar la derrota privada ni asignar velocidades del actor.

## Protección de la ruta

Mantener protección de entrada, faroles y llegada incluso con el
seguimiento prolongado. No invadir bancos protegidos de frenada,
puzzle de cresta o recorrido de rescate con un ataque no legible.
No volar sobre una barrera sólida, ni arrastrar a Diego sobre un vacío.
Conservar salto/derrota por pisotón y objetos lanzables. Pausa y reaparición
limpian efectos y observación según el servicio existente.

## Evidencia exigida

Escenas reales 4-1/4-2/4-3, 30/60 pasos de física, controles normales
y táctiles clásicos espejo 640×360. Comparar marcha y carrera reales,
medir desplazamiento durante TELL, velocidad y cambio de dirección,
cancelación tras cobertura, caída y trayectoria emitida. Una reserva
física no cuenta como persecución libre. Comprobar el gigante concreto,
entrada, portón y soporte; al menos una plaza con fauna viva.
Repetir pruebas focales de hielo sin suite completa. Registrar límites
honestos de medición: no atribuir un ensayo local a un móvil físico.

Evidencia local de implementación: [mediciones y pruebas](../../pruebas/hielo-fauna-v5/RESULTADOS.md).

Evidencia de la revisión de carga: [comparativa de tiempos](../../pruebas/hielo-carga-v6/RESULTADOS.md).

Evidencia de altura alcanzable: [pisotón físico y techo de combate](../../pruebas/hielo-altitud-v7/RESULTADOS.md).

**Actualización 24/12/2026:** [V8 · margen de reacción equilibrado](fauna-carga-equilibrada-v8.md) prevalece en la duración de preparación. Persecución, anatomía, cota física y ataque comprometido permanecen.
