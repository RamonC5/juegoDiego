# Ocho refuerzos de los guardianes · conceptos V3

Cada guardián tiene **un acompañante original de su propio bioma**. La regla visual es la misma en los ocho: Diego puede saltar sobre una parte superior ancha y sin pinchos. La llegada del refuerzo, sus límites jugables y las tres dificultades se definen en la [especificación de arenas y refuerzos](../../../docs/specs/gameplay/jefes-infantiles-v3-reto-arenas.md). Estos dibujos son diseños para revisión: no son sprites exportables, animaciones ya integradas ni capturas del APK.

**Cómo leer las láminas.** Cada cuadrante contiene dos vistas del mismo personaje a igual escala: a la izquierda, un paso o apoyo ordinario; a la derecha, el gesto que anuncia su siguiente acción. No es una pose de derrota ni una invitación a esperar para pisarlo. La cara y las extremidades laterales mantienen el centro del lomo visible. Los nombres se dan aquí, sin rotular sobre el cuerpo.

## Bosque, Coral, Ruinas y Hielo

![Dos poses de Brotecaz, Cáscaro, Escarabote y Bolín, de izquierda a derecha por filas: paso y anticipación](disenos-01-04.webp)

| Ayudante | Silueta, cara y materiales | Qué debe poder leer el jugador sin sonido |
| --- | --- | --- |
| **Brotecaz** · `brotecaz` · Nudor | Copa de bellota dorada sobre campana de corteza oscura. Dos piernas largas de raíz, brazos de ramita y una hoja retrasada. | En el paso eleva un pie y lleva el brazo opuesto adelante. Para actuar flexiona ambos apoyos, baja su centro de gravedad y la hoja queda atrás. La copa, no la hoja ni el tallo ornamental, da el apoyo del pisotón. La madera miel recorta sobre el follaje. |
| **Cáscaro** · `cascaro` · Corazán | Cangrejillo terrestre que cubre su cuerpo bajo una sola concha en abanico marfil, con dos cintas verde petróleo a un lado. Ojos y pinzas pequeñas **bajo** la cresta. | Se ven los pies portantes sobre arena seca. Antes de desplazarse baja la concha y recoge las pinzas, sin ocultar el dorso. No flota, no nada, no obliga a Diego a entrar en el mar. Las pinzas no invaden desde arriba el apoyo de la concha. |
| **Escarabote** · `escarabote` · Escaral | Insecto bajo con dos élitros de arenisca, bandas oscuras de cerámica cobalto, patas articuladas y una pala nasal. No es un bloque suelto del escenario. | La marcha se apoya en patas alternas; la pala baja hasta la arena para anticipar la siguiente acción. El lomo sigue libre y el movimiento de las rodillas distingue al refuerzo de una piedra aun en gris. La pala no es otra zona de aterrizaje. |
| **Bolín** · `bolin` · Ventisquín | Corredor de plumaje azul noche sobre vientre níveo, mejilla cobriza y pies palmeados. Las aletas laterales **solo equilibran**: no son alas funcionales. | Alterna los dos pies en tierra o hielo; baja la cabeza y recoge las aletas al frenar. No vuela ni gana altura al ser perseguido. La coronilla clara y la espalda redondeada ofrecen el apoyo; pico y punta de aleta no. El plumaje oscuro separa su contorno de la nieve. |

## Cristal, Pantano, Cielo y Volcán

![Dos poses de Prismín, Raizón, Nubillo y Escorín, de izquierda a derecha por filas: paso y anticipación](disenos-05-08.webp)

| Ayudante | Silueta, cara y materiales | Qué debe poder leer el jugador sin sonido |
| --- | --- | --- |
| **Prismín** · `prismin` · Amatista | Geoda hueca de lados violetas, pies cortos, ojos discretos y una cavidad turquesa lateral. Las facetas crecen **hacia dentro**: la parte alta es roca lisa, no una hilera de puntas. | Pasa el peso de un pie al otro. Al afirmarse muestra la cavidad girando ligeramente de costado; la forma cambia sin depender de un destello. La roca de arriba recibe el pisotón. Las aristas interiores son decoración, no otra fuente de daño. |
| **Raizón** · `raizon` · Manglón | Montículo de barro violáceo, nariz de nudo de madera, faldón de hojas y **raíces-zanco**. El disco transversal con vetas arriba marca el apoyo. | Levanta una raíz y luego abre y planta el conjunto para frenarse. Las hojas se retrasan respecto al tronco; las piernas no se deducen de una sombra sumergida. El corte claro del disco ha de destacar sobre las ramas del pantano. |
| **Nubillo** · `nubillo` · Alisol | Criatura **terrestre** con vellón de nube bajo y ancho, cara de cordero pizarra, orejas redondas y pezuñas turquesa separadas. No tiene alas, cuernos ni impulso ascendente. | Un pie avanza, al siguiente gesto baja la frente y apoya las pezuñas. La lana no se desprende de sus patas, ni siquiera en corriente. La zona de apoyo es el vellón central, no el pequeño rizo de la cola. Sobre nubes claras conservar contraste en el borde y útiles pies oscuros; no inventar un aro de objetivo. |
| **Escorín** · `escorin` · Calderón | Cuadrúpedo de escoria, patas de piedra pómez, placas de obsidiana y una **banda dorsal lisa de pizarra** bien delimitada entre hombro y grupa. El fulgor solo aparece en grietas de los flancos, nunca sobre la espalda. | Levanta una pata anterior durante la marcha; antes de actuar clava las patas delanteras y baja la cabeza. Diego debe poder distinguir la banda dorsal pisable incluso con el resplandor de la lava o en gris. No hay fuego súbito sobre la zona en la que acaba de aterrizar. |

### Criterios para la futura producción

- Perfil mirando a la derecha, luz superior izquierda y materiales continuos respecto a la fauna aprobada. Reflejar toda la imagen con el cuerpo, nunca patas o luz por separado. Fijar pivote de apoyo en pies físicos, no en la sombra. Rehacer sombras al integrar; la sombra de estudio de la lámina **no** viaja pegada al actor.
- Mantener la pisada disponible durante los avisos. Ajustar el sensor al volumen superior visible en cada pose; evitar usar un rectángulo de la celda para puntas de hoja, cuernos inexistentes, pinzas, pala, pico o cola. Un descenso desde arriba y un toque lateral son contactos distintos.
- Próxima producción, no realizada aquí: raster de juego con alfa, entradas, zancada, aviso, acción, recepción de pisotón y retirada amable; pies alternos, rodillas y codos independientes, ausencia de desmembramiento o aplastamiento violento. La pareja de poses de esta carpeta **no es un ciclo completo**.
- Validar fondos reales, espejo, bordes y convocatorias; en movimiento reducido conservar la bajada de peso y la silueta, no sustituir el gesto por vibración o cambio de color. La aceptación con niño o teléfono físico sigue pendiente.

### Procedencia y control visual

Dirección y revisión mediante **GPT‑6.2 Astra con esfuerzo máximo**; síntesis de las dos láminas con la herramienta gráfica **ImageGen**. No se ha usado material de terceros. Se consultaron el [contrato de arte](../../../docs/PROMPT_REMASTER_DEFINITIVA.md), el [catálogo](../../../docs/PERSONAJES.md) y, como muestras internas de acabado (no para copiar su silueta), los raster del reparto actual: [Avellanín](../../../game/assets/textures/characters/avellanin/idle_v002.webp), [Pinzamarea](../../../game/assets/textures/characters/pinzamarea/idle_v002.webp), [Geodín](../../../game/assets/textures/characters/geodin/idle_v002.webp) y [Nubalto](../../../game/assets/textures/characters/nubalto/idle_v002.webp). [Encargos exactos](PROMPTS.md).

Los maestros [01–04](maestro-01-04.png) y [05–08](maestro-05-08.png) se conservan sin retocar. Los WebP son conversiones de presentación con igual encuadre y dimensiones (ImageMagick, calidad 91, sin metadatos). Las láminas son **RGB con fondo de estudio**, no recortes RGBA. Se comprobó la lectura de los cuatro archivos, dimensiones **1536 × 1024**, ocho identidades y dos poses enteras por criatura. Inspección visual a resolución original y copia en gris de 640 px de ancho: no se confunden el paso y la anticipación en cada pareja, ni se ha usado el color como única señal. No se han certificado aún legibilidad en nivel real, continuidad del rig, hitboxes ni tiempo de reacción.

| Archivo | SHA-256 |
| --- | --- |
| `disenos-01-04.webp` | `55d11534ca06bdafddd26e59740ee82bab3d54b8a4968de224853cc25c31604f` |
| `disenos-05-08.webp` | `fd177c40d9802e01a4192adac0f2c3aa14130e537a110871e3946b4844bb4782` |
| `maestro-01-04.png` | `48b79e1d6eb29bef281d2200bf051549a97e07043b885e322a2aebe77abce582` |
| `maestro-05-08.png` | `fc8e702b1199a156b50ca7e60efba06ee9fe161b544aea209ba9829030a6b5b6` |

**Producción posterior, rama V3:** los [atlas animados, bocas y cierres con alfa](runtime-v001/README.md) materializan estos conceptos. Las láminas de arriba se conservan como referencia de aprobación; el juego usa las texturas nuevas, no su fondo de estudio.
