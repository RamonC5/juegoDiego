# Costa de Coral bajo el mar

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
