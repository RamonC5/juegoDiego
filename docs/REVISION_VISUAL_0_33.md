# Restauración del acabado visual · Super Diego 0.33.0

Se comparó el último estado anterior al 18 de diciembre, `83d88ac`,
con `5fdccf2` (0.32.0). El intervalo incorporó 48 imágenes:
43 sprites de enemigos, un atlas de terreno, dos materiales de Coral
y dos atlas de señalización. Se revisó también el dibujo procedural de
mecanismos, ataques, posturas de nado y agua que no aparece en ese inventario.
El estándar se tomó del propio juego, no de otro título: los props y la
tierra del Bosque original, Terrón, Moflete, Nóctilo, Goterón y los motivos
de concha y arena de la primera Costa de Coral. El acabado se decidió
comparando recursos y escenas reales a escala jugable.

| Familia | Revisión | Se conserva |
|---|---|---|
| 43 criaturas | Pintura de superficie, sombras menos planas, textura de pelaje, caparazón, tejido, madera y mineral. Los extremos de saturación reciben menos brillo, sin oscurecer especies por igual. | Los 40 papeles exclusivos y las tres variantes de compatibilidad; mismas dimensiones en píxeles y canal alfa idéntico, pivotes, UV, colisiones y combate. |
| Señales | Se recuperan el farol y el tótem originales del Bosque y la concha original de Coral. Nuevos materiales de madera, piedra tallada, hielo, cristal y obsidiana en los otros escenarios. | Dos guardados interiores por aventura; el tótem sigue identificando el mismo secreto, no una llave. |
| Suelos y mecanismos | Los estratos continúan por debajo de la superficie; se retiran los rellenos planos y se pintan hielo, poleas, placas, espejos, puentes y transportes. | Apoyos, cuatro claros de nieve y momento de activación en cada mecanismo. |
| Costa de Coral | Fondo y estratos en continuidad, rocas y objetos de puerto pintados, reflejos menos repetidos y contornos menos artificiales. | Talud, física, cotas y línea fija y=618. |
| Diego y efectos | Luz acuática suave y profundidad discreta de los miembros de atrás sobre el mismo raster de Diego. Destellos de fauna y Corazán con profundidad y espuma menos plana. | Vestuario, anatomía, silueta, controles, direcciones y anticipación de ataques. |

Las revisiones raster se produjeron con **ImageGen integrado** a partir
de imágenes del repositorio. La guía para fauna fue «repintar solo el
interior; respetar especies, perspectiva, postura, contorno y extremo
de cada miembro; fur/wood/stone/fabric con sombra blanda y luz cálida
superior izquierda; sin contorno duro, brillo plástico, fondos ni
partes adicionales». Dos atlas de señalización usaron la guía «luz
modesta encastrada en una estructura real; material y silueta del propio
mundo, no un mismo orbe ni una medalla; escarcha sin vegetación en Hielo».
El registro `art/levels/biomes/revision_fauna_033.json` guarda la
verificación numérica de las máscaras de cada sprite publicable.
`tools/authoring/refine_fauna_surfaces.py` alinea las hojas revisadas con
la máscara existente; el script no se exporta ni añade dependencias al juego.

- [Terreno y mecanismos](ARTE-MECANISMOS.md)
- [Costa y arrecife](../art/levels/costa_de_coral/restauracion_oceano_v002.md)
- [Original de Bosque en una escena real](../art/levels/bosque_esmeralda/preview_keys_platform.png)

## Encargos de las hojas raster

Todas fueron generadas con ImageGen integrado. Se suministraron como referencias el atlas original de props, el tótem inicial y una captura jugable de Bosque para las señales. Para fauna: el atlas de referencias de las cinco criaturas del mundo, las poses originales de Terrón/Moflete/Nóctilo/Goterón/Remiendo y la misma referencia jugable. La hoja adicional era de Pinzote, Chispero y Briznón. Los demás referentes de Coral y mecanismos están registrados en sus fichas enlazadas.

### Fauna: restricciones exactas y grupos

> Style transfer on an existing sprite atlas for a 2D game. Image 1 is the source to preserve: same five subjects, exact 3 columns by 2 rows (bottom-right empty); identical camera/profile, gaze, pose, silhouettes, key anatomy, hue families, limb endpoints, feet and spacing. Image 2 is the real original quality standard; material depth, finely rendered fur/wood/stone/fabric, soft self-shadow, gentle warm light from upper left and cool local reflected shadow, slightly roughened edges, no graphite outline. Image 3 shows baseline environment. Repaint ONLY the interior surface treatment of each creature: cloth grain, fine fur in the direction of growth, tiny scalation or shell segmentation appropriate to material, mineral microfacets and wear, softer broader specular and darker iris with controlled little catchlight. Keep four legs/wings/objects exactly where they are, do not add background, shadows, props, bodies, eyes, wings, extra limbs, text, frame divisions, or ornamental borders. Do not shift colors wholesale: local highlights should vary by material; preserve gameplay silhouette. Make sprites look hand-painted with original warm/cool contrast, not flat cell shading, varnished toys or generic 3D render. Transparent alpha, precise mirrored lighting sense, same scale per cell and anchor 90% down each cell. Keep even clear gutters.

1. Bosque Esmeralda: lizard, monkey, moth, squirrel, boar
2. Costa de Coral: crab, striped fish, ray, sea urchin, octopus
3. Ruinas del Sol: animated jar, ceremonial kite, carved jackal, sandstone sentinel, sun wheel
4. Cumbres de Hielo: penguin, squirrel with huge tail, ice golem, icy ray, shaggy mountain monster
5. Cuevas de Cristal: gem shell tortoise, layered jelly, crystal butterfly, pink cricket, scorpion
6. Pantano de Raíces: toad, root walker, lily-wing bug, blue amphibian, shelled crab
7. Islas del Cielo: kite ray, cloud hare, small sail turtle, pneumatic trumpeter, parachute creature
8. Volcán de Obsidiana: rock armadillo, bronze furnace automaton, obsidian rhino, ember-tailed lizard, ash moth

### Faroles

> Switch from the giant glowing amber orb of a toy collectible to modest navigation lanterns at the top third of weathered fixtures, light confined to real faceted glass, warm-gold family as a subtle unifier; light casing, materials and silhouettes unique. Row 1: (1) mossy asymmetrical branch-and-caged amber flame matching original forest reference; (2) bronze ship lantern with soft pink shell inset fixed into salty white wood/beach post, coral beige and turquoise detail; (3) chipped sun-baked carved sandstone standing brazier, light behind horizontal old grille; (4) non-vegetal frost-silver rock and sky-blue ice post with inset pale amber glass shielded by a delicate drift of snow, no wood, plants, leaves or roots. Row 2: (5) weathered slate violet geode with set-in warm faceted quartz shard, dark violet shadows; (6) rain-dark mangrove roots and braided sling around a weathered copper oil lamp with a small flame; (7) cloud-worn ivory limestone stele, little turquoise metal caged wick and authentic light cloth streamer; (8) lava-cooled broken black obsidian with small visible ember window hidden deep in jagged rocks, dark textured solid base. Painterly granular texture and clearly distinct silhouettes.

### Tótems

> These are hand-hewn environmental totems with each world's symbol cut into its own material, not a row of glossy round medallions. No circles uniformly applied, no torches, lightbulbs, yellow orbs or key icons. Row 1: (1) slim expressive carved woodland trunk, rough brown bark and mottled fern as in original; (2) natural calcite shell stack with engraved shell spiral and subtle weathered coral base; (3) asymmetrical sand-eroded Egyptian-inspired obelisk with sun rays carved into broad surface and missing edges; (4) narrow glacial ice monolith with translucent uneven striations, one frosted snowflake cut into the ice, snow at foot, NO plants, wood, greenery. Row 2: (5) amethyst crystal shard group with crystal fingerprint-shaped three faceted engravings in slate, purple refracted seam rather than lamp; (6) tangled woody brown mangrove roots skewed to one side with a pale water-drop carving and barely wet moss; (7) cream eroded high cliff limestone column with distinct slender feather carved as stone relief and small teal cord loosely around; (8) broken charcoal column of obsidian strata, vein naturally forms a low narrow fire motif, sable highlights and burnt rusty orange local light only. Upper-left directional warm light and soft reflected color in shadow. Maintain clearly separated silhouette from lanterns.

