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
Diego abandona el vaivén: acelera y ajusta rumbo y altura mientras prepara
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
| Estalino | 90 | 370 | Planea hasta altura lateral legible, reajusta en el aire, desciende hacia el punto observado al comprometerse; sin teledirección después. Doble salto o seguir avanzando durante descenso. |
| Ventón | 48 | 266 | Zancada potente de gran masa; prepara puños mientras se aproxima, golpe breve sobre apoyo real. El salto y la repisa quedan libres. |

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
