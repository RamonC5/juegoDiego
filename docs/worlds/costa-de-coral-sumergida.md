# Costa de Coral bajo el mar

> **Documento histórico:** la [especificación V9](../specs/gameplay/02-coral-aventura-olas-v9.md) aprobada el 23/12/2026 cambia la proporción temporal a 60% superficie / 40% buceo, e incorpora una arena mixta de Corazán. Las descripciones de la versión 0.26 no definen el nuevo recorrido.

La arena ya no une casi toda la Costa. La mayor parte de cada ruta se juega dentro de volúmenes submarinos, no sobre balsas ni por encima de una cubierta seca. Se conservan las playas de entrada y salida, las islas de descanso de los tres faroles, los embarcaderos originales y los tres desvíos opcionales. El combate con [Corazán](../jefes/corazan.md) se juega íntegramente dentro de una cámara submarina al pie del faro.

| Aventura | Qué se juega bajo el agua | Parte del avance horizontal dentro de corredores sellados |
| --- | --- | --- |
| 2-1 · La ruta de la marea | Conchas luminosas marcan pasos anchos por encima de pilares bajos y por debajo de repisas colgantes. La primera balsa conserva su inmersión de ensayo. | 71,9 % |
| 2-2 · Los muelles de la marea | Los muelles son referencias a distintas cotas: el agua empuja en direcciones contrarias en la superficie y a mayor profundidad. Alternar entre los huecos bajos y altos requiere cambiar de capa. | 73,0 % |
| 2-3 · El faro de las mareas | En las zanjas hay que bajar por debajo de una roca profunda y volver a subir al salir. Las conchas ámbar marcan la abertura y la corriente acompaña, sin hacer daño ni imponer aire limitado. | 64,9 % |

Esas proporciones se calculan entre la aparición y la meta compactadas y solo cuentan los volúmenes sellados nuevos: excluyen los canales navegables de antes. No representan la duración de una partida. La geometría física se separa de las siluetas de arrecife y balizas, y las corrientes no superan el empuje del nado.

Las tres llaves conservan ranura y posición; la primera sigue en el canal conocido y las dos siguientes se alcanzan nadando. No se recolocan hojas ni cristales, tampoco los cristales altos. Son tres faroles secos, sin curación. Gruta de conchas, muelle secreto, Cueva de Marea y sus premios y retornos siguen en su geometría aprobada.

## Fauna, controles y combate

Cada especie de Costa conserva su función: Pinzamarea y Erifaro usan el lecho; Rayaleta nada con cambios de profundidad; Tintapop avisa antes de enturbiar su zona; Brincamar conserva el salto sobre la balsa en los canales abiertos y avisa antes de emboscar desde abajo en los corredores profundos.

En los corredores cerrados se puede detener a Diego a media altura. El impulso vertical sigue en el lado de salto, y un toque corto en el lado de movimiento recoge o lanza. La última dirección orienta el lanzamiento. La cámara de Corazán tiene objetos renovables que flotan; una franja anuncia a qué profundidad llegarán la pinza o las ondas de presión. Solo se daña la perla durante una apertura, por un impacto lanzado.

[Fondo del arrecife](../../art/levels/costa_de_coral/abismo_v001.md), sin colisión en los corredores sellados.

## Comprobación

`tools/tests/test_coral_ocean_route.gd` carga las aventuras reales por el selector y lleva a Diego por cada corredor de punta a punta con entradas de juego. Por defecto aísla el combate y resitúa al personaje en la arena entre corredores. Con `SUPER_DIEGO_TEST_CORAL_OCEAN_FULL=1 SUPER_DIEGO_TEST_CORAL_OCEAN=1` recorre 2-1 desde la aparición hasta la victoria persistida, sin resituar a Diego, tras tocar las tres llaves y los tres faroles. Las pruebas de los canales originales cubren aparte la balsa, el buceo táctil y la llave correspondiente. Esto no mide una primera partida ni sustituye una prueba en móvil físico.

## Orillas, brazadas y estructuras del puerto · 0.28.0

- **Arena, vadeo, nado.** En las playas principales el paisaje diurno se funde
  con el fondo submarino, con espuma baja sobre la arena en vez de un corte
  vertical de agua. Diego camina dentro de la parte somera, se frena con la profundidad y
  empieza a nadar al entrar más; al volver, recupera el apoyo antes de pisar
  arena seca. En los canales de balsa, lenguas de arena con la misma silueta y
  colisión descienden físicamente por cada lado. No se toca la cota del centro
  del mar, la cámara cerrada de Corazán ni los descansos secos de los faroles.
- **2-1: pecio y respiraderos.** El casco muestra de dónde sale el cabo
  del ancla. Se rodea el ancla por abajo. En algunos pasos, el agua sale de
  un orificio en el arrecife, primero con burbujas cortas. El pulso ascendente
  puede ayudar a ganar altura; fuera de su columna se puede seguir nadando.
- **2-2: redes lastradas.** Los travesaños sostienen las redes y sus pesos.
  Tras ellas, en el lado protegido del flujo, la corriente es más floja; al
  alejarse vuelve a empujar. Se puede combinar el refugio con el cambio de
  capa y la abertura rodeando la red.
- **2-3: desagües del faro.** Una boca lateral visible en la estructura
  de la esclusa anuncia el pulso con burbujas. El chorro ocupa una franja
  concreta: Diego puede esperar la pausa o nadar a otra profundidad. Ni
  los respiraderos ni las esclusas quitan vidas ni requieren un botón nuevo.
- **Nado articulado.** [Brazadas alternas, patadas y agarre](../BRAZADAS_DE_DIEGO.md),
  con los mismos 360°, colisión, controles y equipo.

Las alternativas visibles solo se recolocan si sus carriles quedan demasiado cerca de la nueva orilla;
no se movieron llaves, faroles, secretos ni premios. Las pruebas separan la
travesía física, el movimiento a poca profundidad y el funcionamiento de
cada corriente. No se mide la duración humana ni se da por probado un
teléfono físico.

## Costa 0.30.0 · arena a fondo, no una pared

Las 44 orillas de los corredores principales tienen pendiente física que
sustituye el tramo plano. Diego apoya los pies al bajar: arena seca, agua
poco profunda, agua a las rodillas y, por último, nado. En la otra dirección
recupera el apoyo y vuelve a caminar. La espuma del primer plano sigue una
cota horizontal y tapa solo la parte sumergida junto a la arena. La pendiente
se dibuja con el mismo contorno redondeado que usa la colisión, una textura
HD de sedimento de Coral y luz submarina que continúa sobre el fondo. Solo
colisiona la superficie de arena: las divisiones internas de un polígono
relleno podían atrapar a Diego en una unión al subir andando. No se retocan
faroles, llaves, premios ni el acceso a secretos.

El nado distingue extensión y agarre, tracción, empuje y recobro de los
brazos. La cabeza tiene su apoyo propio y la patada parte de la cadera.
Cuando Diego se relaja, el esfuerzo disminuye y aparece el planeo. Sigue
conservando los controles 360°, el vestuario y la opción de llevar un objeto.
La referencia de movimiento se explica en [Brazadas de Diego](../BRAZADAS_DE_DIEGO.md).

La comprobación toca ambos lados de los primeros corredores de las tres
aventuras con un solo dedo, tanto andando como corriendo. Comprueba el
apoyo a distintas profundidades antes del nado y el retorno a tierra. [El capturador](../../tools/tests/capture_natural_coral_shore.gd)
dibuja la entrada, giro y retorno seguidos en la aventura 2-1. Graba a 30 fps
con el renderizador Compatibility y un perfil aislado; es una captura del
motor de escritorio, no una sesión con un teléfono físico.

## 0.31.1 · Orilla y encuadre continuos

La transición anterior tenía dos problemas distintos: la arena bajaba y
volvía a su cota seca dentro del mar, y el atlas submarino se recortaba en
el borde vertical de cada volumen. Ahora los taludes de los tres niveles
conectan la arena seca (y=600) con el lecho (y=735), siempre descendiendo
hacia mar abierto. Las zanjas más profundas y las aperturas del arrecife
siguen disponibles. Se elimina el empuje ascendente fijo de la orilla
este; la ayuda para recuperar el fondo al salir depende del rumbo de Diego.

La espuma somera comparte la cota del vadeo (y=618). Mientras Diego entra,
el encuadre panorámico va sumergiéndose y la lámina horizontal ocupa una
parte creciente de la pantalla. El fondo se dibuja también detrás de la
arena cercana para que no se vea un corte vertical donde termina el área
jugable. El encuadre no amplía el volumen físico de nado ni los chorros de
las rocas. En la salida el proceso se invierte, sin salto de cámara.

La prueba táctil toma muestras de la cámara original (sin sustituir su
posición), en ambas orillas de la primera ensenada de cada aventura,
andando y corriendo. Comprueba bajada física, continuidad del gesto,
progresión de la proporción de agua y recuperación de tierra sin salto.
También verifica que todos los perfiles de playa comparten un descenso
continuo. El canal de balsa, los secretos, las llaves, los faroles y
Corazán mantienen sus reglas.

## 0.31.2 · Diego se sumerge, no sube el mar

La transición de cámara de la 0.31.1 levantaba la lámina visual aunque
Diego no se hubiese hundido. Se elimina ese efecto: en las tres fases la
superficie oceánica comparte la cota fija y=618 con la espuma de la orilla.
El talud conecta físicamente con los arrecifes, situados ahora bajo esa
cota. El encuadre conserva visible la línea durante el vadeo y sigue el
descenso real de Diego al bucear. Los canales de balsa, el jefe y los
secretos conservan su emplazamiento. Las llaves mantienen ID de nivel y
ranura, y los coleccionables mantienen las coordenadas de su ID original.

## 80/20 · Una travesía submarina, no plataformas bajo un filtro

El trazado de Coral ya era el más diferenciado. Se conservan las playas
físicas, las balsas cruzables a nado, ambos guardados secos, las tres llaves,
los secretos y la cámara de Corazán. En las zonas amplias se sustituyen
trayectos largos sin decisión por arrecifes navegables (16→19 pasos en 2-1,
12→14 en 2-2 y 15 en 2-3). Los originales siguen en su sitio. No crece la
distancia entre aparición y meta ni se modifica el volumen de agua.

- **2-1**: navegar arriba y abajo alrededor de pilares y repisas. Las
  conchas señalan el hueco; una corriente suave dibuja su aproximación.
- **2-2**: los estratos se separan al pasar por el arrecife, con corrientes
  opuestas y remansos junto a la roca, además de las costillas del pecio.
  Se gana terreno al escoger el estrato y se puede retroceder.
- **2-3**: la corriente local aparece en pulsos claros del lado alto de la
  abertura. En vez de esperar a la calma, el jugador puede descender y
  atravesar por debajo. Mantiene las zanjas y sus conchas ámbar.

Los peces y las señales son exclusivos de Costa. Las corrientes no golpean,
no consumen aire, no llevan automáticamente a Diego y no se aplican cerca
de un bajío. Las partículas se dibujan solamente en la vista, siguiendo el
estrato y el sentido de cada flujo. Se conservan los mismos mandos y las
brazadas existentes. La cifra de cobertura horizontal mide geometría, no
tiempo humano ni cumplimiento de un porcentaje global de jugabilidad.
