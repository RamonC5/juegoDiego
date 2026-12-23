# Ruinas v2 · el rostro de Diego no tapa el espejo

En la revisión de composición de 3-3 se confirmó visualmente que, de pie
sobre el pedal histórico (centro x1220/y437), la cabeza de Diego cortaba
la silueta y el símbolo del espejo. No se toca su pose ni se dibuja un
cristal falso por delante: emisor, espejo, receptor y sus soportes físicos
de presentación se elevan juntos **40 px**, conservando exactamente la
normal angular, el recorrido de giro y la base de contacto con el suelo.
Los rayos y la cámara leen las posiciones nuevas reales.

Se sondearon 14 estaciones con desplazamientos de 0, 15, 25, 35, 40 y
45 px: todas las incidencias y reflexiones correctas libres de piedra.
Para el desplazamiento seleccionado se repitió consulta de formas de
entorno con radios conservadores 32, 46 (incluye cuello) y 32 px de
emisor/espejo/receptor: ninguna pieza penetra una piedra real. Los apoyos
de los dos postes conservan las mismas abscisas y cotas de plataforma.
El manifiesto de todos los coleccionables de las tres aventuras permanece
**idéntico al de la corrección de corredores de luz**: no hay más
reubicaciones ni cambios de IDs.

En la ejecución anterior a ampliar la aserción de volumen se superaron
148/148 en las cuatro configuraciones (30 y 60 imágenes/s; normal y
compacto/espejo/reducido), mínimo del rayo real a premios 140,21 px a30
y 136,95 px a60 frente a 103,73 px anteriores; error máximo hoja/forma
0,0001 px. El ensayo focal deja constancia de la geometría y del mismo
aterrizaje de activación, no añade una acción.

Capturas Compatibility del mismo pie, cámara y pedestal, antes/después:
[previsión 1280](heliostatos/altura-relay-1280-ready.webp),
[recepción 1280](heliostatos/altura-relay-1280-lit.webp),
[previsión 640](heliostatos/altura-relay-640-ready.webp),
[recepción 640](heliostatos/altura-relay-640-lit.webp).
En ambas resoluciones el espejo y las marcas se leen por encima de Diego
y no hay cambio de cámara al resolver. El pie de Diego fue (1220,437)
antes y después; tras aterrizar, (1220,436,9339), mismo centro efectivo
de cámara (1220,196,9339). La comparación de color no es prueba de FPS
físicos ni de primera partida humana.

## Cinco relés de entrada de 3-2 y 3-3

Otra comparación real mostró que el espejo bajo de `SunRuinsStation`
quedaba casi totalmente detrás del torso de Diego mientras se preparaba
para agacharse. Se elevan juntos emisor, espejo y receptor **100 px**;
la ruta física de Diego, los cinco discos, ángulos, tiempos de carga,
la puerta y los apoyos permanecen iguales. La fuente y el receptor
conservan postes apoyados en el mismo suelo y el espejo su montura
original. La reserva de premios conserva tanto el corredor de luz elevado
como la franja inferior de aproximación, para no repartir de nuevo el
roster ya establecido. El manifiesto de las tres aventuras fue idéntico
antes y después de elevarlos; la única variación posterior fue la
posición ya auditada del sol de nicho de otra cámara.

Sonda por los cinco relés, variantes 0/65/75/85/95/100 px: las parejas
de rayos siguen llegando a destino en la pose inicial y, a 100 px, los
cinco volúmenes del raster (32/46/32 px) están libres de roca. La losa
vertical de 3-2 puede todavía cortar el rayo al pasar; la consulta física
sigue cada tick y la puerta ya enclavada no vuelve a cerrarse. La prueba
reforzada de óptica y retención verificó 68/68 en cuatro configuraciones
(30 y 60 imágenes/s, normal y espejo compacto), incluyendo los márgenes
del espejo frente al cuerpo de Diego y la losa en ambos sentidos durante
su ciclo completo.

`capture_ruins_v2_relays.gd` con contactos reales de agacharse en cada
pedal: **30 capturas / 0 fallos**, 1280×720, 1200×540 y 640×360,
salud 3/3, todas las recepciones correctas, ambos portones abiertos.
La secuencia de pies y encuadre se mantiene; el espejo y las marcas
se leen incluso con Diego de pie. Comparativas sin recortar el juego:
[3-2 normal](heliostatos/altura-entrada-1280x720-3-2-rele-01-listo.webp),
[3-2 compacto](heliostatos/altura-entrada-640x360-3-2-rele-01-listo.webp),
[3-3 normal](heliostatos/altura-entrada-1280x720-3-3-rele-03-cargado.webp),
[3-3 compacto](heliostatos/altura-entrada-640x360-3-3-rele-03-cargado.webp).
