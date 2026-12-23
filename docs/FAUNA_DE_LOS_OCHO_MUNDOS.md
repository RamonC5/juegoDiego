# Fauna de los ocho mundos

[Desde la versión 0.27, los cinco se presentan poco a poco entre las tres aventuras.](PROGRESION_DE_MALVADOS.md)

Cinco malvados normales exclusivos de cada mundo, con cinco formas de moverse y cinco ataques distintos por mundo. Los sprites son diseños originales. La fauna mantiene el pisotón y el arrojadizo; los jefes y el progreso de campaña siguen sus reglas anteriores.

Los ataques tienen preparación, compromiso físico y recuperación. Los faroles conservan su zona segura. En Bosque y Ruinas se aplica el [contrato reactivo](specs/gameplay/fauna-persecucion-reactiva.md): persecución continua y acelerada de especies móviles, durante preparación y rearme si siguen viendo a Diego, guardias anclados reactivos y preparación corporal sin indicadores de detección ni predictores de ataque. Los demás mundos conservan sus contratos vigentes hasta revisión específica.

## Bosque Esmeralda

| Malvado (sprite) | Movimiento | Qué anuncia | Cómo esquivarlo |
| --- | --- | --- | --- |
| [Bananeco](../game/assets/textures/characters/bananeco/idle_v001.png) | Se recoloca por su copa o se orienta desde su rama | Alza el plátano y cambia el peso antes de soltarlo. | Cambia de sitio al verlo alzar el brazo o espera bajo la rama. |
| [Lengüín](../game/assets/textures/characters/lenguin/idle_v001.png) | Acecho sobre su apoyo | Se agacha y abre la mandíbula inferior. | Salta sobre la lengua y aprovecha cuando la recoja. |
| [Avellanín](../game/assets/textures/characters/avellanin/idle_v001.png) | Aproximación con pasos cortos | Se para a dos patas y enseña la avellana. | Salta sobre la avellana rodante o déjala pasar antes de acercarte. |
| [Velaluz](../game/assets/textures/characters/velaluz/idle_v001.png) | Vuelo de aproximación | Inclina su cuerpo y cierra las alas antes de picar. | Sal de la diagonal y pisa al volver de su picado. |
| [Trompiz](../game/assets/textures/characters/trompiz/idle_v001.png) | Acecho y embestida | Rasca el suelo con la pezuña y baja el hocico. | Salta la embestida: no gira durante la carrera. |

[Escalas físicas, ejemplares singulares y pruebas a 30/60 del Bosque](pruebas/bosque/tamanos-fauna/README.md).

## Costa de Coral

| Malvado (sprite) | Movimiento | Qué anuncia | Cómo esquivarlo |
| --- | --- | --- | --- |
| [Brincamar](../game/assets/textures/characters/brincamar/idle_v001.png) | Flotación en pulsos | Hace círculos y burbujas antes de saltar junto a la balsa. | Cruza por el otro lado de la balsa o espera a que vuelva al agua. |
| [Pinzamarea](../game/assets/textures/characters/pinzamarea/idle_v001.png) | Pasos laterales a pulsos | Abre mucho la pinza grande antes de cerrarla de golpe. | Retrocede un paso o salta por encima de la pinza. |
| [Tintapop](../game/assets/textures/characters/tintapop/idle_v001.png) | Guardia fija | Alza los brazos y dibuja un círculo de tinta visible. | Nada por encima o espera a que se disipe el pulso. |
| [Rayaleta](../game/assets/textures/characters/rayaleta/idle_v001.png) | Planeo | Inclina la punta de sus aletas y dibuja una estela de espuma antes de bajar. | Espera en la repisa, esquiva la bajada y rebota sobre ella al remontar. |
| [Erifaro](../game/assets/textures/characters/erifaro/idle_v001.png) | Deslizamiento | Se encoge y las púas empiezan a temblar. | Aléjate hasta que retraiga las púas y pisa después. |

## Ruinas del Sol

| Malvado (sprite) | Movimiento | Qué anuncia | Cómo esquivarlo |
| --- | --- | --- | --- |
| [Arcilón](../game/assets/textures/characters/arcilon/idle_v001.png) | Pasos de aproximación o puesto anclado | Inclina la vasija y orienta el pico antes de soplar. | Retrocede y salta cuando el polvo cae por delante de la vasija. |
| [Tablizo](../game/assets/textures/characters/tablizo/idle_v001.png) | Vuelo y recolocación | Tensa la tela y orienta su ranura antes de emitir. | Cambia de cota o ponte a cubierto: el rayo no corrige el rumbo. |
| [Dunizco](../game/assets/textures/characters/dunizco/idle_v001.png) | Rastreo y salto | Flexiona las patas y baja las orejas antes de despegar. | Salta por encima en su caída; no lo persigas durante el salto. |
| [Pilastrón](../game/assets/textures/characters/pilastron/idle_v001.png) | Pasos pesados y aproximación | Afirma los pies y alza los puños; la onda nace del impacto. | Salta la onda; tras el golpe, la corona es un apoyo claro para el pisotón. |
| [Solrueda](../game/assets/textures/characters/solrueda/idle_v001.png) | Rodadura y persecución limitada | Inclina el anillo y toma impulso. | Salta perpendicular a la carrera; cuando frena queda a ras de suelo. |

## Cumbres de Hielo

| Malvado (sprite) | Movimiento | Qué anuncia | Cómo esquivarlo |
| --- | --- | --- | --- |
| [Patifilo](../game/assets/textures/characters/patifilo/idle_v001.png) | Deslizamiento | Se inclina con el pico al frente antes de enviar una ráfaga recta. | Salta sobre la ráfaga; el aterrizaje junto a su lomo permite un pisotón. |
| [Copalud](../game/assets/textures/characters/copalud/idle_v001.png) | Brincos cortos | Se detiene al caer y marca el punto al que lanzará dos bolitas. | Muévete antes de que suelte el par y aprovéchalo cuando vuelva al suelo. |
| [Balumba](../game/assets/textures/characters/balumba/idle_v001.png) | Avance por impulsos | Deja de rodar y marca a Diego antes de abrir un abanico de tres trozos de hielo. | Sal por arriba o retrocede fuera del abanico; luego puedes pisar su lomo. |
| [Estalino](../game/assets/textures/characters/estalino/idle_v001.png) | Planeo | Se queda suspendido; una raya vertical marca la columna donde caerá. | Sal de la columna hacia un lado. El planeador tardará en recuperar su altura. |
| [Ventón](../game/assets/textures/characters/venton/idle_v001.png) | Avance sigiloso | Se agacha sobre sus puños y dibuja el borde de un golpe corto. | Sal fuera del borde corto; puedes pisar sobre la melena durante la pausa. |

## Cuevas de Cristal

| Malvado (sprite) | Movimiento | Qué anuncia | Cómo esquivarlo |
| --- | --- | --- | --- |
| [Geodín](../game/assets/textures/characters/geodin/idle_v001.png) | Deslizamiento | Se tensa y marca en el suelo la línea de su embestida. | Salta por encima; su corona vuelve a quedar quieta al frenar. |
| [Pulsarra](../game/assets/textures/characters/pulsarra/idle_v001.png) | Aleteo suspendido | Las lengüetas se tensan y aparece el círculo de resonancia. | Aléjate del círculo y vuelve cuando se desvanezca. |
| [Prismaleta](../game/assets/textures/characters/prismaleta/idle_v001.png) | Planeo | Frena y señala su trayectoria de picado con una diagonal. | No sigas la diagonal; cambia de lado cuando planee de nuevo. |
| [Resonajo](../game/assets/textures/characters/resonajo/idle_v001.png) | Brincos cortos | Se agazapa y marca la zona que recibirán dos botes de cristal. | Cambia de dirección tras fijarse los arcos y pisa después del segundo disparo. |
| [Esquirlín](../game/assets/textures/characters/esquirlin/idle_v001.png) | Pasos laterales a pulsos | Levanta la pinza frontal y anuncia solo el lado que mira. | Da un paso atrás o salta detrás de la pinza. |

## Pantano de Raíces

| Malvado (sprite) | Movimiento | Qué anuncia | Cómo esquivarlo |
| --- | --- | --- | --- |
| [Lodolapo](../game/assets/textures/characters/lodolapo/idle_v001.png) | Avance por impulsos | Se tensa la papada y una línea baja anticipa la lengua. | Salta sobre la lengua y aprovecha que se la recoge. |
| [Raizanco](../game/assets/textures/characters/raizanco/idle_v001.png) | Pasos de patrulla | Se afianza y marca los dos lados de su pisotón. | Salta mientras pasan las ondas y cae sobre su copa quieta. |
| [Nenúflig](../game/assets/textures/characters/nenuflig/idle_v001.png) | Vuelo en óvalo | Suspende su giro y prepara una ráfaga recta con las alas abiertas. | Abandona esa altura; la ráfaga no gira después de salir. |
| [Turbiona](../game/assets/textures/characters/turbiona/idle_v001.png) | Nado oscilante | Marca una línea sumergida justo antes de acelerar en el agua. | Mantente sobre la balsa; si caes, no cruces su trayectoria marcada. |
| [Cascarisco](../game/assets/textures/characters/cascarisco/idle_v001.png) | Avance sigiloso | Se agazapa y marca dónde lanza su terrón de barro. | Retrocede fuera del arco o salta sobre el terrón. |

## Islas del Cielo

Revisión jugable de aterrizajes, curvas barridas, encuentros de vela y aviso sin daño fuera de cámara: [pruebas de fauna aérea](pruebas/cielo/fauna.md).

| Malvado (sprite) | Movimiento | Qué anuncia | Cómo esquivarlo |
| --- | --- | --- | --- |
| [Cometín](../game/assets/textures/characters/cometin/idle_v001.png) | Planeo | Se ladea, orienta el morro y marca la diagonal del planeo. | Sal de la diagonal; espera al final del planeo para pisarlo o acertarle al pasar. |
| [Nubalto](../game/assets/textures/characters/nubalto/idle_v001.png) | Brincos cortos | Recoge el cuerpo y echa hacia atrás sus largas orejas antes de saltar. | Pasa bajo el arco o salta detrás de su aterrizaje. |
| [Giravela](../game/assets/textures/characters/giravela/idle_v001.png) | Deslizamiento | Clava el pie, inclina la vela y anuncia con una flecha su carrera recta. | Salta la carrera o sube a una terraza; no cambia de dirección a mitad de camino. |
| [Trompaviento](../game/assets/textures/characters/trompaviento/idle_v001.png) | Pasos de patrulla | Hincha el fuelle y apunta la boca; suelta una ráfaga recta fácil de seguir. | Salta por encima de la ráfaga lenta y aprovecha la pausa; el proyectil no sigue a Diego. |
| [Paracaidita](../game/assets/textures/characters/paracaidita/idle_v001.png) | Balanceo | Deja de desplazarse de lado y aparece la columna de caída. | Da un paso al lado de la columna y aprovecha el rebote para pasar o atacar. |

## Volcán de Obsidiana

| Malvado (sprite) | Movimiento | Qué anuncia | Cómo esquivarlo |
| --- | --- | --- | --- |
| [Carbonujo](../game/assets/textures/characters/carbonujo/idle_v001.png) | Avance sigiloso | Encorva sus placas y sacude el suelo antes de soltar dos ondas bajas. | Salta las ondas terrestres; al desplegar las placas puede recibir un pisotón. |
| [Forjillo](../game/assets/textures/characters/forjillo/idle_v001.png) | Pasos laterales a pulsos | Se inclina con el horno de frente; la escoria sale en un arco corto. | Queda fuera de la caída corta o salta el proyectil cuando descienda. |
| [Obsidionte](../game/assets/textures/characters/obsidionte/idle_v001.png) | Pasos de patrulla | Se encoge y marca un círculo antes de erizar las placas de vidrio. | Sal de su círculo y vuelve por arriba o lanza un objeto cuando se relaje. |
| [Magmalandra](../game/assets/textures/characters/magmalandra/idle_v001.png) | Avance por impulsos | Se estira y marca una línea baja justo donde sacará la lengua. | Salta la lengua recta, sin colocarte delante hasta que la recoja. |
| [Cenizal](../game/assets/textures/characters/cenizal/idle_v001.png) | Aleteo suspendido | Se queda quieto, señala su objetivo y suelta un abanico de chispas. | Cambia de altura o queda a su espalda cuando fija la dirección de las chispas. |

## Origen del arte y pruebas

[Bosque y Costa](../art/characters/fauna_bosque_coral.md) · [Ruinas y Hielo](../art/characters/fauna_ruinas_hielo/prompts.md) · [Cristal y Pantano](fauna/cristal-y-pantano.md) · [Cielo](../art/characters/cometin/ficha.md) · [Volcán](../art/characters/carbonujo/ficha.md) · [Pruebas](pruebas/fauna-biomas.md).
