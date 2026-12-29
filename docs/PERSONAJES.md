# Personajes de Super Diego

**[Abuela Tuti](../art/characters/tuti/ficha.md)** (`tuti`): guardiana ficticia de los faroles.
Forma parte del inicio jugable y abre el último paso junto a Diego.
[Retrato raster de Tuti](../art/characters/tuti/concept_v002.png).

**Guardianes V2 (29/12):** cada guardián mantiene el atlas raster aprobado durante sus actuaciones; cambian pivotes, gestos y perfiles por ataque, no la identidad del personaje. [Revisión de combate y actuación](specs/gameplay/jefes-finales-revision-v2.md).

**Guardianes de campaña:** [Escaral](jefes/escaral.md), [Ventisquín](jefes/ventisquin.md), [Amatista](jefes/amatista.md), [Manglón](jefes/manglon.md), [Alisol](jefes/alisol.md) y [Calderón](jefes/calderon.md).

**Corazán, guardián del faro**: jefe de Costa de Coral. [Combate](jefes/corazan.md) y [ficha del arte](../art/characters/corazan/character.json).

Catálogo del **protagonista Diego y los malvados** de Juego Diego.

**Contraste cromático V9 (25/12):** la fauna de las ocho mundos usa paletas de material por criatura sobre sus raster originales. Las fichas y referencias de autoría conservan identidad, forma y colores originales; [dirección de color, variantes y pruebas en escena](specs/gameplay/fauna-contraste-ritmo-v9.md). No se modifica la galería histórica ni la apariencia de los guardianes.

**Nimbón** (`nimbon`, variante jugable de `paracaidita` en Islas del Cielo): semilla de nube con cinco láminas propias y articulaciones, tres tallas, preparación, caída con peso y recuperación. [Ficha y concepto](../art/characters/nimbon/ficha.md) · [poses](../art/characters/nimbon/poses_v001.png). Mantiene las 3/4/5 familias de Cielo y la Paracaidita original.

**Campaña 0.24.0:** [40 malvados exclusivos, cinco por mundo](FAUNA_DE_LOS_OCHO_MUNDOS.md).
Los diez antiguos se conservan como material histórico, en el visor y en sus pistas de prueba;
las aventuras publicadas usan solo la fauna exclusiva de su mundo.

**Campaña 0.20.0:** los siete diseños anteriores pasan a ser jugables y se incorporan
[Pinzote](../art/characters/pinzote/ficha.md),
[Chispero](../art/characters/chispero/ficha.md) y
[Briznón](../art/characters/briznon/ficha.md).
[Persecución, movimiento y reparto en las 24 aventuras](MALVADOS_CAMPANA.md).
Las notas siguientes conservan el estado histórico de las versiones anteriores.

El usuario valoró los seis conceptos anteriores y pidió diferenciar sus personalidades. Terrón, Moflete, Nóctilo y Goterón tienen integración jugable; los otros tres conservan su alcance de visor. Se añade **Nóctilo**, un enemigo volador tipo murciélago, con diseño propuesto. Diego se ha creado a partir de la fotografía del usuario y tiene una primera integración jugable con animaciones y controles.

## Animación del reparto · 0.5.3

Los siete diseños tienen movimiento local del raster por malla 2D: brazos y manos donde existen, raíces y gel según su anatomía, ala plegada de Plumín y aleteo armónico de Nóctilo con flexión desfasada de las puntas. Terrón y Moflete lo reproducen en el bosque. Nóctilo vuela con rutas fijas en Bosque 1-2 desde 0.14.0; Goterón patrulla Costa de Coral 2-1; los otros tres tienen integración visual en el visor. No se han creado hojas nuevas. [Técnica, visor y pruebas](ANIMACION_ENEMIGOS.md).

## Ayudante del bosque · Luci (0.8.0)

| Personaje | ID | Rol y mundos | Estado |
| --- | --- | --- | --- |
| [Luci](../art/characters/luci/ficha.md) | `luci` | Acompañante opcional; `world_01` | Diseño propuesto integrado, cuatro poses de aleteo y desbloqueo persistente |

![Luci, luciérnaga verde de abdomen ámbar y alas translúcidas en cuatro poses laterales.](../art/characters/luci/concept_v001.png)

Se despierta con tres fragmentos, acompaña a Diego, señala la entrada secreta y recoge hojas próximas sin atravesar paredes. Puede descansar desde Colección. [Ficha](../art/characters/luci/ficha.md), [prompts](../art/characters/luci/prompts.md), [metadatos](../art/characters/luci/character.json) y [revisión](../art/characters/luci/qa.md). Las prendas de Diego reutilizan sus poses con material propio y tejido raster; [vestuario y recompensas](RECOMPENSAS.md).

## Protagonista Diego

[Animación de nado de Costa de Coral](BRAZADAS_DE_DIEGO.md): brazadas alternas, patada corta, planeo y manos abiertas sin cambiar el vestuario.

La entrada 0.11.0 añade [ocho poses de carrera](../game/assets/textures/characters/diego/intro_run_v001.png) para Diego y reutiliza a Moflete y Nóctilo como actores articulados de la presentación. Esta aparición decorativa de Nóctilo no añade combate en el nivel. [Ficha de Diego](../art/characters/diego/ficha.md) · [Procedencia](../art/entrance/prompts-0.11.0.md) · [Validación](pruebas/entrada-0.11.0.md).

| Personaje | ID | Rol y mundos | Estado |
| --- | --- | --- | --- |
| [Diego](../art/characters/diego/ficha.md) | `diego` | Protagonista compartido; sin mundo exclusivo | Diseño propuesto; 48 poses, 14 estados (incluido agacharse) y controles comprobados en Godot |

![Diego, protagonista de pelo oscuro y gafas negras, con chaleco verde azulado, pañuelo mostaza y botas de aventura.](../art/characters/diego/concept_v001.png)

- [Ficha e imagen](../art/characters/diego/ficha.md), [movimientos y controles](PROTAGONISTA.md).
- [Prompts](../art/characters/diego/prompts.md), [metadatos](../art/characters/diego/character.json) y [revisión](../art/characters/diego/qa.md).
- [Entrenamiento con controles táctiles](../art/characters/diego/preview_gameplay.png) y [opciones](../art/characters/diego/preview_controls.png).

Nombre y vestuario propuestos; se conservan pelo, gafas y rasgos de la referencia. Quedan las pruebas físicas en Android y tablet Windows y la ficha detallada de «opción A».

## Comparación de identidades

| Personaje | Concepto conservado | Personalidad | Silueta | Rostro y gesto |
| --- | --- | --- | --- | --- |
| [Terrón](../art/characters/terron/ficha.md) | Tierra y musgo | dormilón, pesado, testarudo | Cuerpo muy bajo y horizontal, con mayor masa en el lomo trasero y frente hundida. | Ojo ámbar entrecerrado, casi sin blanco, y boca encogida bajo una mejilla pesada. |
| [Moflete](../art/characters/moflete/ficha.md) | Roedor cobrizo | curioso, glotón, inquieto | Roedor erguido de tronco estrecho, mejilla desproporcionada y cola curvada. | Ojo oscuro redondo sin blanco, nariz pequeña y boca abierta de sorpresa. |
| [Goterón](../art/characters/goteron/ficha.md) | Gel turquesa deslizante | despistado, bonachón, desequilibrado | Base de babosa larga y baja con un cuello blando que sube y se vence hacia delante. | Dos ojitos oscuros pequeños y desiguales sobre el lado visible del gel, y sonrisa blanda. |
| [Vainete](../art/characters/vainete/ficha.md) | Vaina vegetal de tres volúmenes | disciplinado, orgulloso, meticuloso | Vaina muy alargada de tres volúmenes suaves y seis raíces finas. | Ojo verde pequeño y almendrado, y dos fibras vegetales caídas como bigote. |
| [Plumín](../art/characters/plumin/ficha.md) | Ave terrestre azul | presumido, fanfarrón, teatral | Pecho amplio, cuello visible y dos patas relativamente largas y delgadas. | Ojo cerrado en arco satisfecho y pico curvo alzado. |
| [Remiendo](../art/characters/remiendo/ficha.md) | Criatura de tela remendada | tímido, torpe, desgarbado | Muñeco de tela alto y ladeado, un hombro más bajo, brazos blandos y pies desiguales. | Botón oscuro pequeño como ojo visible y boca bordada corta y encogida. |
| [Nóctilo](../art/characters/noctilo/ficha.md) | Murciélago volador nuevo | desconfiado, nervioso, sigiloso | Cuerpo suspendido y afinado, alas membranosas angulosas, orejas grandes y patas recogidas. | Mirada ámbar oblicua, hocico corto y orejas orientadas en dos direcciones. |

Compartir texturas, luz y acabado mantiene la coherencia artística. La identidad se diferencia también sin depender del color, mediante el contorno, la cara y la actuación. Los mundos siguen sin asignar; se mantienen los ocho mundos, los niveles rejugables y Android y Windows. La especificación completa de «opción A» sigue pendiente de incorporarse.

## Terrón · dormilón, pesado, testarudo

El que tarda en arrancar y después sigue a lo suyo. Cuerpo muy bajo y horizontal, con mayor masa en el lomo trasero y frente hundida. Peso hundido entre dos apoyos de raíz ensanchados y mentón bajo.

![Terrón dormilón: bloque bajo y asimétrico de tierra y musgo, ojo pequeño entrecerrado y dos apoyos planos.](../art/characters/terron/concept_v003.png)

- [Ficha, personalidad y comportamiento](../art/characters/terron/ficha.md).
- [Nueva imagen de concepto](../art/characters/terron/concept_v003.png) y [versión anterior](../art/characters/terron/concept_v002.png).
- [Metadatos](../art/characters/terron/character.json), [prompts](../art/characters/terron/prompts.md) y [revisión](../art/characters/terron/qa.md).

## Moflete · curioso, glotón, inquieto

Primero olfatea; después descubre que iba demasiado deprisa. Roedor erguido de tronco estrecho, mejilla desproporcionada y cola curvada. Dos patas traseras alargadas en puntillas y manos pequeñas cerca de las mejillas.

![Moflete curioso: roedor cobrizo de cuerpo erguido y estrecho, grandes mejillas crema, ojo pequeño y patas en puntillas.](../art/characters/moflete/concept_v004.png)

- [Ficha, personalidad y comportamiento](../art/characters/moflete/ficha.md).
- [Nueva imagen de concepto](../art/characters/moflete/concept_v004.png) y [versión anterior](../art/characters/moflete/concept_v003.png).
- [Metadatos](../art/characters/moflete/character.json), [prompts](../art/characters/moflete/prompts.md) y [revisión](../art/characters/moflete/qa.md).

## Goterón · despistado, bonachón, desequilibrado

| Personaje | ID | Rol y mundos | Estado |
| --- | --- | --- | --- |
| [Goterón](../art/characters/goteron/ficha.md) | `goteron` | Enemigo normal terrestre; `world_02` | Patrulla jugable en Costa de Coral 2-1, animación de gel y derrota por pisotón o arrojadizo |


Su cuerpo ya ha girado cuando se da cuenta de por dónde iba. Base de babosa larga y baja con un cuello blando que sube y se vence hacia delante. Cabeza redondeada caída hacia delante; base continua y cola pegada al suelo.

![Goterón despistado: base alargada de gel turquesa, cuello blando vencido, dos ojos pequeños desiguales y sonrisa.](../art/characters/goteron/concept_v004.png)

- [Ficha, personalidad y comportamiento](../art/characters/goteron/ficha.md).
- [Nueva imagen de concepto](../art/characters/goteron/concept_v004.png) y [versión anterior](../art/characters/goteron/concept_v003.png).
- [Metadatos](../art/characters/goteron/character.json), [prompts](../art/characters/goteron/prompts.md) y [revisión](../art/characters/goteron/qa.md).

## Vainete · disciplinado, orgulloso, meticuloso

Marca el paso aunque nadie lo esté siguiendo. Vaina muy alargada de tres volúmenes suaves y seis raíces finas. Cuerpo horizontal recto; una raíz delantera levantada en un paso medido.

![Vainete disciplinado: vaina verde larga de tres segmentos, raíces finas, bigote vegetal caído y una pata delantera levantada.](../art/characters/vainete/concept_v002.png)

- [Ficha, personalidad y comportamiento](../art/characters/vainete/ficha.md).
- [Nueva imagen de concepto](../art/characters/vainete/concept_v002.png) y [versión anterior](../art/characters/vainete/concept_v001.png).
- [Metadatos](../art/characters/vainete/character.json), [prompts](../art/characters/vainete/prompts.md) y [revisión](../art/characters/vainete/qa.md).

## Plumín · presumido, fanfarrón, teatral

Se pavonea incluso cuando tiene que dar un rodeo. Pecho amplio, cuello visible y dos patas relativamente largas y delgadas. Pecho hacia delante, una rodilla levantada y ala pequeña apoyada en el costado.

![Plumín presumido: ave azul de pecho marfil erguido, cabeza pequeña, pico alzado y patas finas en paso teatral.](../art/characters/plumin/concept_v003.png)

- [Ficha, personalidad y comportamiento](../art/characters/plumin/ficha.md).
- [Nueva imagen de concepto](../art/characters/plumin/concept_v003.png) y [versión anterior](../art/characters/plumin/concept_v002.png).
- [Metadatos](../art/characters/plumin/character.json), [prompts](../art/characters/plumin/prompts.md) y [revisión](../art/characters/plumin/qa.md).

## Remiendo · tímido, torpe, desgarbado

Intenta ocupar poco espacio, pero siempre deja un pie por medio. Muñeco de tela alto y ladeado, un hombro más bajo, brazos blandos y pies desiguales. Hombros caídos; una mano de tela sujeta el otro antebrazo y un pie grande apunta hacia dentro.

![Remiendo tímido: muñeco de lona crema alto y ladeado, parche azul verdoso, ojo de botón, brazos blandos y pies desiguales.](../art/characters/remiendo/concept_v004.png)

- [Ficha, personalidad y comportamiento](../art/characters/remiendo/ficha.md).
- [Nueva imagen de concepto](../art/characters/remiendo/concept_v004.png) y [versión anterior](../art/characters/remiendo/concept_v003.png).
- [Metadatos](../art/characters/remiendo/character.json), [prompts](../art/characters/remiendo/prompts.md) y [revisión](../art/characters/remiendo/qa.md).

## Nóctilo · desconfiado, nervioso, sigiloso

| Personaje | ID | Rol y mundos | Estado |
| --- | --- | --- | --- |
| [Nóctilo](../art/characters/noctilo/ficha.md) | `noctilo` | Enemigo normal volador; sin mundo exclusivo | Diseño propuesto, raster articulado y vuelo jugable sin persecución en Bosque 1-2 · 0.14.0 |

Vigila todos los ruidos, incluido su propio eco. El cuerpo suspendido, las alas angulosas con membrana cobriza y las orejas largas lo distinguen del ave terrestre Plumín y del resto del reparto.

![Nóctilo en vuelo de perfil: murciélago de pelaje berenjena, alas cobrizas, orejas grandes y mirada ámbar desconfiada.](../art/characters/noctilo/concept_v002.png)

La patrulla aérea baja, la escucha y el picado con aviso por postura son propuestas de comportamiento. Se mantiene la derrota por pisotón desde arriba. Es una imagen estática: el vuelo, las colisiones y las animaciones aún no están implementados.

- [Ficha e identidad](../art/characters/noctilo/ficha.md).
- [Imagen final](../art/characters/noctilo/concept_v002.png), [encargo](../art/characters/noctilo/brief.yaml) y [metadatos](../art/characters/noctilo/character.json).
- [Prompts y referencias](../art/characters/noctilo/prompts.md), [revisión visual](../art/characters/noctilo/qa.md) e [informe técnico](../art/characters/noctilo/qa-technical.json).

## Cómo mantener el catálogo

Mantener un ID estable por personaje. Guardar ficha, PNG versionado, encargo, prompts, metadatos y revisión en `art/characters/<character_id>/`, conservando las imágenes anteriores. Registrar por separado la aceptación del concepto base y la valoración de cada nueva revisión visual. Comparar el conjunto al diseñar variantes para evitar repetir por defecto cara, proporciones y postura.

Guardar únicamente los recursos de juego preparados en `game/assets/textures/characters/<character_id>/` cuando se encargue su producción. El material de autoría permanece bajo `art/.gdignore`.

## Integración del primer nivel · 0.2.0

**Terrón y Moflete** ya aparecen como enemigos jugables de Bosque Esmeralda 1-1: siete patrullas entre ambos. Se reutilizan los conceptos raster existentes, con animación por transformación de patrulla y aplastamiento. Se eliminan por pisotón y admiten el contrato de objetos lanzados. Las hojas de fotogramas propias de estos enemigos siguen pendientes; Nóctilo se integra en Bosque 1-2 desde 0.14.0; los otros cuatro enemigos continúan como conceptos. Los metadatos y fichas de Terrón y Moflete registran esta integración.

## Movimiento revisado · 0.7.2

Terrón y Moflete avanzan y frenan progresivamente, sincronizan su zancada con el desplazamiento y alternan apoyo plano y recuperación en arco. Las manos acompañan a los brazos con menor traslación, sin deformar la proporción del cuerpo. Los siete perfiles conservan el PNG, pausa, espejo y anatomía; cinco mantienen su alcance de visor. [Detalles y verificación](ANIMACION_ENEMIGOS.md#marcha-natural-y-anatomía-estable--072).


### Diego: doble salto y lianas (0.7.3)

Nueva [pose de agarre con ambas manos](../art/characters/diego/vine_hang_source_v001.png), con texto alternativo y parámetros en [su ficha](../art/characters/diego/ficha.md). `vine_hang` fija las manos al nudo mientras se balancea; `double_jump` reinicia la animación de impulso. El conjunto suma 49 poses fuente y 16 estados.



## Enemigos finales · ubicación y estado

- Diseños de combate: `docs/jefes/<boss_id>.md`; [Nudor, el Roble Furioso](jefes/nudor.md).
- Arte, fichas, prompts y revisión: `art/characters/<boss_id>/`. Primer concepto: `art/characters/nudor/concept_v001.svg`, contenedor del PNG raster original incrustado sin redibujado. [Ficha de Nudor](../art/characters/nudor/ficha.md).
- Código de combate: `game/features/bosses/`. Texturas finales futuras: `game/assets/textures/characters/<boss_id>/`. Mantener autoría fuera de las exportaciones mediante `art/.gdignore`.
- Jefes dañados exclusivamente mediante objetos lanzados durante la vulnerabilidad; nunca por pisotón, contacto u objeto sostenido.
- Desde 0.15.0, Nudor tiene combate integrado en `game/features/bosses/` y escena `game/boot/forest_boss.tscn`, accesible tras Bosque 1-1, 1-2 y 1-3. Dos poses raster finales en `game/assets/textures/characters/nudor/poses_v001.png`, con malla de brazos y manos, avisos, apertura y derrota. Véanse `docs/jefes/nudor.md` y `docs/pruebas/bosque-1-3-nudor.md` para pruebas y límites (revisión gráfica/dispositivos pendientes).

### Explorador del Bosque (compañero opcional)

Solo aparece en Bosque 1-2. Lleva a Diego a caballito, ayuda a planear
y puede comerse a malvados normales sin alterar colisiones al crecer.
[Montura y pruebas](worlds/bosque-1-2-montura.md) ·
[Ficha y rig](../art/characters/forest_rider/character.json) ·
[Ilustración integrada](../game/assets/textures/characters/forest_rider/idle_v001.png).

## Actuación de la revisión 0.45

[Diego y Tuti](remaster/actores.md) · [Fauna de biomas y galería](remaster/fauna.md) · [Guardianes y fases](remaster/guardianes.md)

## Depredadores de Costa de Coral

[Animación y pruebas de lectura](../art/characters/coral_predators/qa.md) · [Encargo visual común](../art/characters/coral_predators/prompts.md)

| Enemigo | ID | Señal de ataque | Arte |
| --- | --- | --- | --- |
| [Pez espada](../art/characters/coral_sword/ficha.md) | `coral_sword` | Repliega la vela y las aletas | [Pez azul con vela amarilla y estoque recto](../game/assets/textures/characters/coral_sword/idle_v001.png) |
| [Morena](../art/characters/coral_eel/ficha.md) | `coral_eel` | Asoma la cabeza y abre las fauces | [Morena verde moteada con cresta violeta](../game/assets/textures/characters/coral_eel/idle_v001.png) |
| [Medusa](../art/characters/coral_jelly/ficha.md) | `coral_jelly` | Ensancha la campana | [Medusa rosa con manchas turquesa y tentáculos ondulados](../game/assets/textures/characters/coral_jelly/idle_v001.png) |
| [Tiburón](../art/characters/coral_shark/ficha.md) | `coral_shark` | Baja el morro y amplía el coletazo | [Tiburón índigo con rayas coral y cola turquesa](../game/assets/textures/characters/coral_shark/idle_v001.png) |

## Guardianes · poses de fase

Las cuatro celdas de cada fila corresponden a reposo, apertura, cambio físico y desenlace. La animación de ataque emplea además las articulaciones de GuardianAction.
![Poses de nudor](../game/assets/textures/characters/nudor/acting_v002.png)
![Poses de corazan](../game/assets/textures/characters/corazan/acting_v002.png)
![Poses de escaral](../game/assets/textures/characters/escaral/acting_v002.png)
![Poses de ventisquin](../game/assets/textures/characters/ventisquin/acting_v002.png)
![Poses de amatista](../game/assets/textures/characters/amatista/acting_v002.png)
![Poses de manglon](../game/assets/textures/characters/manglon/acting_v002.png)
![Poses de alisol](../game/assets/textures/characters/alisol/acting_v002.png)
![Poses de calderon](../game/assets/textures/characters/calderon/acting_v002.png)
