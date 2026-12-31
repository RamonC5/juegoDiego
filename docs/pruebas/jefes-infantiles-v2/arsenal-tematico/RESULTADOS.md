# Munición de cada guardián: resultado en juego

En la candidata anterior las **ocho arenas** construían los tres puestos renovables con `ThrowableCatalog.DEFINITIONS[2]` (piña). Los 24 premios apuntaban directamente a sólo seis recursos compartidos con el entrenamiento. Cambiar las imágenes de esos recursos habría afectado al resto de la campaña. Ahora `BossArsenal` crea, por mundo, cuatro definiciones de presentación a partir de sus roles físicos históricos; el catálogo original queda intacto.

| Guardián | Básico (3 puestos) | Aventura 1 · 12 | Aventura 2 · 24 | Aventura 3 · 36 |
|---|---|---|---|---|
| Nudor | Manzana del claro | Bellota dorada | Rodillo de abedul | Vaina enroscada |
| Corazán | Concha de abanico | Ramita de coral | Lámina de nácar | Caracola espiral |
| Escaral | Tablilla del sol | Ánfora de la cisterna | Rueda solar | Resorte de bronce |
| Ventisquín | Bola de nieve | Espiral de escarcha | Trineo de hielo | Canto del glaciar |
| Amatista | Geoda de amatista | Frasco de fluorita | Prisma de cuarzo | Diapasón de cristal |
| Manglón | Semilla de mangle | Flotador de corcho | Rodillo de raíces | Canto de juncos |
| Alisol | Semilla alada | Saquito de vela | Carrete de cometa | Aspas de lona |
| Calderón | Lasca de obsidiana | Piedra pómez | Baldosa de basalto | Nódulo de escoria |

[Los 32 objetos sostenidos por Diego en sus respectivas arenas, fotogramas reales](treinta-y-dos-en-mano.webp) · [Arenas completas](arenas/) · [Maestros, prompts y preparación](../../../../art/objects/arsenal_guardianes_v002/PROCEDENCIA.md).

## Física y progreso
- Las tres fuentes básicas, sus tiempos de reaparición, su posición, la puntería y la física son las anteriores. Cada uno de los 24 premios conserva igualmente su `object_id`, radio, velocidad, gravedad, arco, giro, fricción, rebote o rotura; son **32 diseños, no 32 reglas de física**. La textura del objeto real es la misma que se usa en la ficha. Las ayudas de Nudor y la información del arsenal ya no señalan piñas invisibles.
- Se siguen contando los mismos IDs archivados. No se gastan coleccionables, no hay objeto específico que memorizar ni se exige conseguir premios. No se ha tocado el pisotón/impulso alternativo, el entrenamiento ni las 24 rutas.
- Coste: una única textura de 512×1024, 287 360 bytes WebP; una región en el sprite ya existente, sin añadir nodos o una textura por disparo. Los maestros y las pruebas gráficas no se exportan.
- Control de alfa y legibilidad sin color: `python art/objects/arsenal_guardianes_v002/verificar.py`. Las 32 celdas guardan margen transparente; de 496 pares ningún par tiene la misma silueta a 32 px (máximo solapamiento binario 0,930).

## Verificación
- Godot 4.7.2, `tools/tests/test_arsenal_tematico.gd -- --ticks=30|60` ajusta la frecuencia **física**, además de `--fixed-fps`. [30 Hz: 210/210](combate-30hz.txt) y [60 Hz: 210/210](combate-60hz.txt). Se cargan las ocho escenas reales con una colección v1 previa; para cada objeto: misma física que el rol de origen, recurso visual propio, recogida con Acción en el puesto, estado sostenido, un lanzamiento que colisiona físicamente con su jefe y resta una vida y reposición en el puesto. Los cuatro tiros de Coral se efectúan **bajo el agua**. Se reabre el guardado y se comprueba que conserva todas las entradas previas.
- Son sondas de interacción, **no ocho partidas humanas**: colocan al personaje junto al puesto; no le asignan el objeto ni editan la vida. En Bosque y Coral siguen el encuentro hasta su apertura. En mundos 3–8 separan la maniobra de apertura del ensayo de intersección, y conservan colisión, gravedad, entrada y daño reales. En 3–5 la sonda usa el aterrizaje del propio guardián en una posición de ensayo: antes caminaba varios segundos hasta su posición antigua y disparaba en dirección opuesta al nuevo cierre. La apertura por movimiento y la posibilidad de vencer sin objetos se prueban en las suites individuales del guardián.
- [Regresión histórica: 288/288, 60 Hz](regresion-24-aventuras.txt). Incluye superar las tres puertas de cada mundo por la ruta de pruebas, alcanzar el umbral exacto y no duplicar el último coleccionable, tres fuentes sin premios, tres premios adicionales al reabrir, impactos por cada recompensa y recuperación tras muerte. La prueba ahora verifica también que la primera página del resultado presenta la miniatura y el nombre, y que la paginación escrita sigue disponible.
- Captura GL Compatibility con perfil aislado: `--fixed-fps 60 --script tools/tests/test_arsenal_tematico.gd -- --ticks=60 --photos-only --capture=<directorio>`. A 1280×720/60 y 640×360/30, **218/218 comprobaciones de fotografía en cada pasada** (32 recogidas y cuadros reales más ocho vistas completas por tamaño); el directorio de arenas conserva las 16 vistas completas. La lámina de detalle sólo agrupa recortes centrados en la mano del objeto real; no recoloca sprites. La ayuda circular que rodea a Diego durante la sonda de aproximación es la invulnerabilidad de reaparición, no un efecto añadido al objeto. Prueba física en teléfono/Windows y validación con niños pendientes.
