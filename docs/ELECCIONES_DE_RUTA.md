# Dinamismo: una elección en cada aventura

Estudio de la campaña 0.17.1. Los mundos ya enseñan recursos distintos (dianas, lianas, plataformas, balsas y repisas), pero un mecanismo obligatorio repetido o un banco largo de suelo presentan una sola forma de avanzar. Acortar distancia atenúa el problema, no crea una decisión. Para el perfil objetivo de 10 años se conserva un camino legible y se ofrece encima una variación breve aprovechando controles conocidos. El suelo queda abierto y al equivocarse se desciende al mismo recorrido. En algunos tramos la vía elevada permite evitar una patrulla; en otros da un espacio para practicar sin riesgo de caída. No hay cronómetro, incentivo obligatorio, señal flotante, llave extra ni premio de colección nuevo.

| Mundo | Primera aventura | Segunda aventura | Tercera aventura |
| --- | --- | --- | --- |
| Bosque Esmeralda | Seta y una copa baja | Copa de entrada, rebote y copa alta | Tronco diagonal entre repisas |
| Costa de Coral | Balsa de ensayo sobre tierra | Subida en elevador entre muelles bajos | Balsa y escalones de salida |
| Ruinas del Sol | Terrazas con descansillo | Tres huecos amplios de arenisca | Losa que asciende al otro banco |
| Cumbres de Hielo | Ascensor con salida lateral | Escalones a tres alturas | Ascensor entre bancos de distinta altura |
| Cuevas de Cristal | Rebote en diana y aterrizaje ancho | Diana antes de dos repisas ascendentes | Pasos antes y después de un elevador |
| Pantano de Raíces | Viaje de raíz ascendente con embarque desde repisa | Tronco largo con dos salidas | Pilotes ascendentes y regreso escalonado |
| Islas del Cielo | Tablas de entrada y salida con cubierta móvil | Cubierta que sube un desnivel corto | Cubierta con escalones finales altos |
| Volcán de Obsidiana | Losa inclinada entre bancos de basalto | Losa y dos balcones de salida | Cuatro bloques, escalonados con rellano de regreso |

Son variantes visibles sobre bancadas continuas de suelo y no zonas secretas. Se implantan al cargar la aventura corta, usando coordenadas de autoría que se trasladan junto con el tramo, sin añadir longitud. No alteran llaves, faroles, progreso, coleccionables, enemigos, ventanas de reacción, jefes o controles. El apoyo superior puede ignorarse y practicarse en ambos sentidos.

Verificación enfocada: `godot --headless --fixed-fps 60 --path . --script tools/tests/test_route_choices.gd` abre destinos reales del selector y comprueba el cruce inferior con movimiento de Diego y el apoyo, salto, rebote o transporte opcional. Para aislar la elección reposiciona al personaje y desactiva colisiones enemigas. No es una partida íntegra ni una prueba observada con niños o en un dispositivo real; falta observar qué alternativas elige el perfil objetivo y si logra descubrirlas sin guía.
