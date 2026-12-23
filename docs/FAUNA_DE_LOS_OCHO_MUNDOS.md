# Fauna de los ocho mundos

[Desde la versión 0.27, los cinco se presentan poco a poco entre las tres aventuras.](PROGRESION_DE_MALVADOS.md)

Cinco malvados normales exclusivos de cada mundo, con cinco formas de moverse y cinco ataques distintos por mundo. Los sprites son diseños originales. La fauna mantiene el pisotón y el arrojadizo; los jefes y el progreso de campaña siguen sus reglas anteriores.

Los ataques tienen preparación, compromiso físico y recuperación. Los faroles conservan su zona segura. En Bosque, Ruinas, Hielo, Cristal, Pantano, Cielo y Volcán se aplica el [contrato reactivo](specs/gameplay/fauna-persecucion-reactiva.md): persecución continua y acelerada de especies móviles, durante preparación y rearme si siguen viendo a Diego, guardias anclados reactivos y preparación corporal sin indicadores de detección ni predictores de ataque. Costa de Coral conserva su contrato acuático vigente hasta revisión específica. Los cinco últimos biomas tienen [especificaciones independientes](specs/gameplay/fauna-persecucion-reactiva.md).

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
| [Patifilo](../game/assets/textures/characters/patifilo/idle_v001.png) | Patina y acelera sobre su pista | Patina hacia Diego e inclina el pico antes de soltar una ráfaga recta. | Salta sobre la ráfaga; el aterrizaje junto a su lomo permite un pisotón. |
| [Copalud](../game/assets/textures/characters/copalud/idle_v001.png) | Brincos de persecución | Mientras se acerca a saltitos, prepara dos bolitas y las lanza hacia Diego al soltar. | Muévete antes de que suelte el par y aprovéchalo cuando vuelva al suelo. |
| [Balumba](../game/assets/textures/characters/balumba/idle_v001.png) | Impulsos y acecho sobre nieve/hielo | Se acerca por impulsos, gira la coraza hacia Diego y abre tres trozos de hielo al soltar. | Sal por arriba o retrocede fuera del abanico; luego puedes pisar su lomo. |
| [Estalino](../game/assets/textures/characters/estalino/idle_v001.png) | Planeo y recolocación aérea | Planea hacia Diego, ajusta altura y se deja caer cuando tiene una trayectoria física. | Sigue avanzando o cambia de altura al comenzar su descenso; recuperará altura tras el ataque. |
| [Ventón](../game/assets/textures/characters/venton/idle_v001.png) | Acecho pesado y apoyo real | Avanza con sus puños preparados y golpea el suelo al alcanzar su distancia. | Salta el golpe y aprovecha la recuperación. |

## Cuevas de Cristal

| Malvado (sprite) | Movimiento | Qué anuncia | Cómo esquivarlo |
| --- | --- | --- | --- |
| [Geodín](../game/assets/textures/characters/geodin/idle_v001.png) | Deslizamiento y embestida | Se orienta hacia Diego, tensa el caparazón y toma impulso. | Salta por encima al embestir o retrocede cuando arranque. |
| [Pulsarra](../game/assets/textures/characters/pulsarra/idle_v001.png) | Aleteo y separación táctica | Se acerca y tensa sus lengüetas antes de emitir un pulso real. | Evita la onda al emitirse o usa la piedra como refugio. |
| [Prismaleta](../game/assets/textures/characters/prismaleta/idle_v001.png) | Planeo y picado; eco ligado al mecanismo | Inclina su cuerpo y alas mientras se aproxima antes de picar. | Cambia de lado al plegar las alas y picar. |
| [Resonajo](../game/assets/textures/characters/resonajo/idle_v001.png) | Brincos tras Diego | Avanza preparando el cuerpo; suelta dos esquirlas separadas, una baja y otra alta. | Levanta los pies o retrocede fuera de ambas curvas. Sólo salen dos esquirlas. |
| [Esquirlín](../game/assets/textures/characters/esquirlin/idle_v001.png) | Pasos laterales rápidos | Avanza, alza la pinza frontal y la extiende al actuar. | Da un paso atrás o salta detrás de la pinza. |

## Pantano de Raíces

| Malvado (sprite) | Movimiento | Qué anuncia | Cómo esquivarlo |
| --- | --- | --- | --- |
| [Lodolapo](../game/assets/textures/characters/lodolapo/idle_v001.png) | Acecho de superficie; emergencia en su pozo | Infla la papada y orienta la boca. | Salta su lengua cuando se extienda. |
| [Raizanco](../game/assets/textures/characters/raizanco/idle_v001.png) | Marcha pesada de persecución | Afianza raíces y alza sus apoyos. | Salta las ondas al pisar y aprovecha la recuperación. |
| [Nenúflig](../game/assets/textures/characters/nenuflig/idle_v001.png) | Vuelo de aproximación | Extiende alas de hoja y cambia de orientación. | Cambia de altura al salir la ráfaga. |
| [Turbiona](../game/assets/textures/characters/turbiona/idle_v001.png) | Nado de caza junto a balsa y cauce | La cola se tensa; el agua burbujea sobre su cuerpo. | El tronco protege del torpedo; en 6-3 frena ante el gesto de salto. |
| [Cascarisco](../game/assets/textures/characters/cascarisco/idle_v001.png) | Acecho y recolocación | Levanta las pinzas con barro. | Salta el terrón o cambia de lado después de la suelta. |

## Islas del Cielo

Revisión jugable de aterrizajes, curvas barridas, encuentros de vela y aviso sin daño fuera de cámara: [pruebas de fauna aérea](pruebas/cielo/fauna.md).

| Malvado (sprite) | Movimiento | Qué anuncia | Cómo esquivarlo |
| --- | --- | --- | --- |
| [Cometín](../game/assets/textures/characters/cometin/idle_v001.png) | Planeo y caza; maniobra ligada a vela | Ladea cuerpo y alas mientras se aproxima; fija la diagonal solo al salir. | Esquiva el picado ya iniciado cambiando altura o pasando por detrás. |
| [Nubalto](../game/assets/textures/characters/nubalto/idle_v001.png) | Brincos con aproximación | Recoge el cuerpo y echa hacia atrás sus largas orejas antes de saltar. | Pasa bajo el arco o salta detrás de su aterrizaje. |
| [Giravela](../game/assets/textures/characters/giravela/idle_v001.png) | Deslizamiento con impulso | Inclina su vela y afirma el pie mientras acelera. | Salta la carrera o sube a una terraza; no cambia de dirección a mitad de camino. |
| [Trompaviento](../game/assets/textures/characters/trompaviento/idle_v001.png) | Marcha y orientación del fuelle | Hincha el fuelle y apunta la boca; suelta una ráfaga recta fácil de seguir. | Salta por encima de la ráfaga lenta y aprovecha la pausa; el proyectil no sigue a Diego. |
| [Paracaidita](../game/assets/textures/characters/paracaidita/idle_v001.png) | Balanceo y descenso | Recoge pies y tirantes al recolocarse sobre Diego; pliega la tela al caer. | Sal de debajo antes de la caída; aprovecha que se abre la tela para pasar. |

## Volcán de Obsidiana

| Malvado (sprite) | Movimiento | Qué anuncia | Cómo esquivarlo |
| --- | --- | --- | --- |
| [Carbonujo](../game/assets/textures/characters/carbonujo/idle_v001.png) | Acecho de placas y pasos pesados | Encorva sus placas y sacude el suelo antes de soltar dos ondas bajas. | Salta las ondas terrestres; al desplegar las placas puede recibir un pisotón. |
| [Forjillo](../game/assets/textures/characters/forjillo/idle_v001.png) | Pasos laterales y arco de escoria | Se inclina con el horno de frente; la escoria sale en un arco corto. | Queda fuera de la caída corta o salta el proyectil cuando descienda. |
| [Obsidionte](../game/assets/textures/characters/obsidionte/idle_v001.png) | Marcha sobre apoyo real | Afianza sus patas y eriza las placas de vidrio. | Sal de su alcance y vuelve por arriba o lanza un objeto cuando se relaje. |
| [Magmalandra](../game/assets/textures/characters/magmalandra/idle_v001.png) | Acecho rápido sobre roca | Se acerca, abre la boca y extiende la lengua al actuar. | Salta la lengua recta, sin colocarte delante hasta que la recoja. |
| [Cenizal](../game/assets/textures/characters/cenizal/idle_v001.png) | Vuelo y recolocación | Se orienta mientras vuela y prepara un abanico de chispas. | Cambia de altura o queda a su espalda después de soltar las chispas. |

## Origen del arte y pruebas

[Bosque y Costa](../art/characters/fauna_bosque_coral.md) · [Ruinas y Hielo](../art/characters/fauna_ruinas_hielo/prompts.md) · [Cristal y Pantano](fauna/cristal-y-pantano.md) · [Cielo](../art/characters/cometin/ficha.md) · [Volcán](../art/characters/carbonujo/ficha.md) · [Pruebas](pruebas/fauna-biomas.md).
