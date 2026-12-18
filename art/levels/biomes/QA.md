# Atlas de terreno v1

- Original ImageGen: 2172 × 724. El WebP original conserva sin pérdida todos
  los píxeles de la plancha RGB (incluido el margen fucsia usado para recortarla).
- Exportación: 1024 × 288, seis celdas opacas de 512 × 96, WebP sin pérdida.
  Los recortes retiran el margen y preservan el material justo desde la
  superficie. El atlas solo afecta la presentación, no la colisión.
- Comprobación reproducible: `python3 art/levels/biomes/prepare_atlas.py`.
  Valida tamaño, opacidad por modo RGB, ausencia del fucsia de márgenes y
  decodificación WebP sin pérdida.
- Revisión visual: orden, superficies horizontales y dos copias contiguas
  por material a 56 px de alto. Las transiciones de repetición son discretas;
  el material del borde se recorta, no se sintetiza.
- Godot 4.7.2, proyecto aislado y ejecución headless: importó y cargó el
  tamaño y seis recortes de 512 × 96; se verificaron los píxeles superiores
  opacos. No es una prueba de Android ni una captura de niveles integrados.

| Mundo | Origen de la celda | Material | Relleno inferior recomendado |
| --- | --- | --- | --- |
| 03 | (0, 0) | Arenisca con relieves | `#a36122` |
| 04 | (512, 0) | Costra de nieve y hielo azul | `#3495cb` |
| 05 | (0, 96) | Geoda amatista | `#4c3252` |
| 06 | (512, 96) | Madera húmeda y raíces de mangle | `#3f2c13` |
| 07 | (0, 192) | Piedra caliza con hierba fina | `#cec4ad` |
| 08 | (512, 192) | Obsidiana con vetas de brasa | `#1d1715` |
