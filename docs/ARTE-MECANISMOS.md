# Revisión de terreno y mecanismos pintados

Referencia: terreno raster inicial del Bosque Esmeralda
(`forest_terrain_v001.png`, presente en la base anterior al 18 de diciembre,
`83d88ac58285798715f87267d9b7bc16f8c63c50`) y composición de los 6 biomas
(`biome_terrain_v001.webp`). Se buscó recuperar la textura que se ve en
partida a escala, no cambiar el fondo por decoración más recargada.

- El caparazón raster de plataformas de 94 px continúa con estratos pintados
  sombreados; las uniones horizontales conservan fase. Los bordes inferiores
  de los peldaños visibles se biselan discretamente. El Bosque y la arena de
  Coral siguen usando sus rutas de render previas.
- Los seis mecanismos reutilizan ocho materiales pintados: hielo compacto,
  nieve, bronce, geoda, madera de manglar, lona, obsidiana y hierro azul. La
  textura no oculta los rayos del espejo ni sus pistas; la geoda mantiene
  formas distintas, la placa volcánica aún alterna vapor inocuo y calor, los
  silbidos de viento siguen ascendentes, y los efectos visibles del peso
  permanecen claros.
- La pista no tiene otra colocación de colisiones ni apoyos. Los cuatro
  claros blancos de Cumbres conservan su ubicación, suelo, frenado y número;
  las placas, poleas, rocas, transportes, receptores y secretos tampoco cambian
  posiciones ni condiciones de juego.

## Materiales

Atlas de producción `game/assets/textures/environments/campaign/mechanism_material_v001.webp`:
1.024 × 512 px, ocho celdas iguales, 127.986 bytes. Se generó con image_gen a
partir de imágenes del propio juego, se verificó la cuadrícula y se convirtió
a WebP sin cambiar su composición. No se crearon texturas mediante código.

**Prompt de generación (referencias: atlas de seis biomas y terreno inicial del Bosque):**

> Create one 2D game-ready texture contact sheet, exactly FOUR equal columns and TWO equal rows. Each cell edge-to-edge independent material swatch, orthogonal flat color layer, same painterly, subtle native detail and hand-painted photodetailed shading as the uploaded actual 2D side-scrolling Super Diego terrain strips, no layout borders / no text / no tabletop / no separate objects / no diagrams / no shadows across boundaries. Landscape 2:1, high definition. Slight luminance variation within each texture and soft highlights from upper left exactly like the references. All eight cells must be distinct and aligned on a strict 4×2 grid from pixel to edge. Top row cells left to right: (1) smooth deep teal-blue glacial rink ice, cloudy refraction, very fine hairline diagonal scratches and silver-blue reflections, NO snow and no glacier mountains; (2) white rounded compact snow drifts, pearly blue soft small ridges and fine powder, no ice blue giant cracks; (3) aged golden bronze and brass, hammered brushed patina with subtle olive stain and dark creases, no letters; (4) deep lilac polished crystalline angular facets and violet strata, subtle pale mint reflections. Bottom row left to right: (5) weathered warm mangrove wood planks with deep ochre longitudinal grain and dark cambium (no metal); (6) light parchment cream-colored canvas with soft woven fibers and few shallow ripples, suitable for an adventure sail; (7) cool charcoal black obsidian stone with layered flaky faces and a few thin copper ember veins; (8) mottled slate-blue iron grain, small edge scuffs, softly oxidized; no bolts. These tiles are materials sampled as UVs onto platforms, so no standalone object silhouette or heavy outer rim.
