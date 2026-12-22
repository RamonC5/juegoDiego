# Bosque Esmeralda · Escalas de los malvados

Base revisada: `888e87ba77b3a83aacb13e901eb02c9dda59d2c8` (fusión de PR #12).
Motor Godot 4.7.2, remaster 0.45. Encargo del 22 de diciembre de 2026:
revisar las dimensiones de los enemigos del bosque, inspirándose en la
variedad de Costa de Coral. Esta parte no cambia las dianas, llaves ni
las soluciones de puentes; esas intervenciones tienen su revisión propia.

## Estudio previo

La primera pasada con las tres aventuras compuestas mostró que las cinco
especies de Bosque usaban alturas de perfil de 39, 47, 49, 54 y 58 px.
Excepto Trompiz de la doble ruta (106 px), los cuerpos tenían una escala
muy próxima. Costa de Coral dispone además de siluetas de depredadores de
106 × 57 (pez espada), 101 × 51 (morena), 80 × 90 (medusa) y 150 × 83
(tiburón), más el Pinzamarea táctico de 106 px de alto. No se copian esos
animales: se toma la relación de tamaños y proporciones como referencia.

Se han aplicado [el encargo de remasterización](../../../PROMPT_REMASTER_DEFINITIVA.md)
y [la spec del Bosque](../../../specs/gameplay/01-bosque.md). La decisión es
variar la silueta y el tamaño físico, sin aumentar la población, la vida o el
daño de todos los actores. El 3/4/5 de especies, el debut, la lectura desde
un claro, los saltos y las alternativas de ruta se conservan.

## Medidas reales

Se mide la altura del perfil (la altura de contacto es ese valor menos
8 px) y la anchura del rectángulo de contacto. Son píxeles lógicos de
Godot, no píxeles de la pantalla de un teléfono.

| Familia | Perfil habitual (alto × ancho de contacto) | Tamaños del Bosque |
| --- | --- | --- |
| Lengüín | 39 × 56 | 39 × 56 y 50 × 68 en suelos seguros |
| Velaluz | 47 × 56 | 58 × 62 en vuelo libre; alas no dañinas |
| Bananeco | 58 × 46 | 58 × 46, 68 × 54 en copas abiertas y 84 × 66 como singular lanzador |
| Avellanín | 54 × 46 | 54 × 46 y 76 × 66 en el claro del sendero |
| Trompiz | 49 × 60 | 49 × 60 en repisas/introducción, 62 × 72 de suelo y el gigante anterior 106 × 98 |

No se escala `CharacterBody2D` mediante el transform. El plan de tamaños
sólo devuelve los nuevos valores al perfil de la plaza real. El cuerpo,
área de contacto, sensor superior, anclaje y escala uniforme del
raster articulado se derivan de ellos en los componentes existentes.
Las colas, alas y apéndices siguen fuera de la zona dañina. Como
control adicional, la caja visible del raster de reposo (alfa > 35)
mide unos 94 × 82 px en Bananeco grande frente a 66 × 76 de contacto;
82 × 74 frente a 66 × 68 en Avellanín grande, y 89 × 47 frente a
68 × 42 en Lengüín mediano. La articulación y la animación conservan
los recursos originales. No hay texturas nuevas ni instancias
adicionales.

| Aventura | Antes, cuerpos por altura | Después, cuerpos por altura | Perfiles redimensionados |
| --- | --- | --- | --- |
| 1-1 | 35 de 39; 8 de 47; 2 de 58 | 30 de 39; 5 de 50; 9 de 58; 1 de 84 | 14 de 45 |
| 1-2 | 25 de 39; 9 de 47; 29 de 54; 3 de 58 | 21 de 39; 4 de 50; 28 de 54; 10 de 58; 2 de 68; 1 de 76 | 16 de 66 |
| 1-3 | 15 de 39; 8 de 47; 23 de 49; 15 de 54; 4 de 58; 1 de 106 | 15 de 39; 16 de 49; 15 de 54; 9 de 58; 7 de 62; 3 de 68; 1 de 106 | 18 de 66 |

La primera enseñanza de Lengüín y la del Bananeco en el rebote de 1-1
permanecen habituales. El ejemplar de 84 px se reserva a la rama existente
en x9430, lejos del inicio y del farol: se puede dejar pasar el plátano
abajo o leer el aviso y desplazarse por la copa. El ejemplar de Avellanín
de 76 px en x21100 de 1-2 es posterior al debut y al primer farol. Está en
suelo firme, bajo la parte intermedia de la copa alta; no ocupa su liana
de entrada ni la bajada de ramas. Ambos conservan ataque, alcance y
velocidad, con su aviso alargado a 1.05/1.02 s respectivamente y más
recuperación. En 1-2 la patrulla del techo (x8040) y la liana se
mantienen; Ramón puede comer al Avellanín grande mediante la misma
Acción. En 1-3 se mantiene el Trompiz 106 × 98 de x32695 y sus
dos itinerarios. Sólo algunas plazas de suelo firme usan Trompiz de 62
px; las repisas estrechas conservan los pequeños.

No se crea un índice ni se elige tamaño al azar. Reaparecer conserva la
plaza y su perfil. Las condiciones de seguridad incluyen el espacio de
patrulla, altura para el salto, llaves, claros y acceso/descenso de los
secretos. La primera verificación física encontró terreno superpuesto en
un Lengüín de x23200 de 1-2: se mantuvo su tamaño de referencia y se
eligió la plaza abierta ya existente de x14870, sin trasladar a nadie.

## Inspección en partida

Las comparativas son capturas de ventanas 960 × 540 con Godot
4.7.2 Compatibility (OpenGL/Mesa llvmpipe), no redibujos. La galería
completa coloca los cuadros al 50 % para mostrarlos juntos; el detalle
recorta los mismos cuadros a tamaño de píxel original, sin ampliar
ni retocar personajes.
El guion abre el nivel real por catálogo, coloca a Diego en el apoyo
identificado y espera la entrada/aviso del actor. Las poses pueden variar
porque el aviso y el cuerpo tienen sus relojes reales: el encuadre y
la plaza de partida son los mismos. Se usa Omitir historia si aparece
la escena del secuestro; no se modifica el prólogo. En las ocho
capturas de cada versión Diego conserva los tres corazones. No son
partidas completas ni certifican lectura en móvil físico.

- [Detalle a 1:1 de seis comparativas](detalle-tallas.webp)
- [1-1 · cuatro escalas](comparativa-01.webp)
- [1-2 y 1-3 · cuatro escalas, gigante anterior conservado](comparativa-02.webp)

## Pruebas

Para reproducir (Godot fijado en `.godot-version`), desde el proyecto:

```sh
for fps in 30 60; do
  godot --headless --path . --audio-driver Dummy --fixed-fps "$fps" \
    --script tools/tests/test_forest_fauna_sizes.gd
  godot --headless --path . --audio-driver Dummy --fixed-fps "$fps" \
    --script tools/tests/test_forest_fauna_sizes.gd -- --margen
  godot --headless --path . --audio-driver Dummy --fixed-fps "$fps" \
    --script tools/tests/test_forest_fauna_mount_size.gd
done
# Con pantalla/reproducción Compatibility, no en headless:
godot --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 30 \
  --path . --script tools/tests/capture_forest_fauna_sizes.gd -- /tmp/capturas-tamanos
```

Resultados en Linux:
- 718/718 comprobaciones a cada tasa con las escenas auténticas:
  composición de las 177 plazas y el gigante conservado, cuerpo y contacto,
  sensor, escala real, núcleo libre de terreno en todos los ampliados,
  soporte, claros y distribución 3/4/5. Cinco encuentros de juego
  (sin otros malvados interviniendo), aviso sin daño, pausa, contrajuego con
  ataque fijado, caída sobre tres sensores de pisotón y restauración.
- 48/48 a cada tasa con `--margen`: 15 encuentros por tasa. Tres saltos
  a 0.40, 0.28 y 0.16 s antes de la ejecución anunciada y tres retardos
  de reacción de 0.20, 0.35 y 0.50 s desde el aviso en los casos de
  retirada. En esos casos y posiciones, los cinco contrajuegos se
  completaron sin daño. Los números son tiempos de la sonda, no
  umbrales de reacción humana ni rendimiento de dispositivo.
- 14/14 a cada tasa con pulsaciones en clásica normal y espejo:
  Ramón monta y come el Avellanín de 76 px, crece sin cambiar cápsula,
  una sola deglución por rival y mismo tamaño al reiniciar.
- 24/24 de presión de Bosque, 176/176 del recorrido de sus tres
  aventuras hasta la meta y Nudor, 62/62 de fauna táctica y 30/30
  del secreto de copa a ambas tasas. Las rutas de geometría aíslan
  fauna; las pruebas de presión verifican los enemigos reales.
- Regresiones a 60 simulados: 6207/6207 fauna de las 24 aventuras,
  389/389 entradas de fauna, 155/155 encuentros de rescate, 22/22 Ramón
  en tronco, 39/39 vuelos, 207/207 banco de ataques y 18/18 montar/comer.
- Contraste de inventario entre base y candidato en las 24 escenas:
  misma especie, índice, posición y patrulla en todas las plazas. Las
  21 aventuras no Bosque tienen también idénticas dimensiones, arte
  y perfil de ataque. El catálogo global conserva las tallas de referencia.
- Sonda de patrulla en las 48 plazas ampliadas, 160 pasos propios por
  plaza (7.680 por versión): cero solapamientos del núcleo con terreno
  y cero pasos por debajo de la cota de apoyo en base y candidato.
  Se mantiene a Diego fuera del alcance del ataque en esta sonda;
  no representa persecución ni una partida. Guion: `tools/qa/ritmo/comparacion/patrullas_fauna_bosque.gd`.

Una comprobación adicional de riesgo, con Diego quieto, reproduce el daño
de lengua, plátano y avellana: un corazón en cada ataque avisado. En una
muestra de 20 posiciones del picado y la embestida, tanto la base como
la nueva talla empujan al jugador sin descontar vida durante esa
embestida (3–6 px más de desplazamiento lateral por la anchura de la
variante). Cerca del barranco este comportamiento ya existía. No se
atribuye a las tallas ni se cambia la regla de combate global en esta
revisión; la esquiva o el salto de esos encuentros sí se verifican.
No se aprueba el juego por contar únicamente ataques de laboratorio.

## Rendimiento local

Se comparó una marcha idéntica próxima a Velaluz, Avellanín y Trompiz
en las escenas reales (dos recorridos por sitio, 960 × 540, reloj real,
sin `--fixed-fps`). En los 36 recorridos se alcanzó el final acordado
sin perder una vida ni cambiar la geometría. La memoria de texturas en
cada escenario coincidió entre versiones, sin nueva textura ni malla.
Las llamadas de dibujo variaron poco entre ensayos por animación/HUD.

| Orden del contraste llvmpipe | Mediana de p95 por pasada (ms) |
| --- | --- |
| A / B / A en los tres sitios | 20,29 / 33,00 / 29,97 |
| B / A / B con dos hilos Mesa acotados y la misma afinidad | 42,21 / 36,20 / 44,26 |

A = base, B = nueva talla. El candidato es más lento en esas medidas
de software, y no se toma sólo la primera medida como referencia:
el segundo control también fluctúa. Para separar el área de los sprites
del avance, la carga, los cambios de ataque y la interfaz, se congeló
la misma escena real y se alternó únicamente la escala del dibujo de
las instancias ya existentes, restaurándola al salir. Esta segunda sonda
no adjudica efectos a la física ni propone una opción de juego.
Se hicieron tres alternancias de 90 cuadros por sitio, dos veces
(fijando los hilos y alternando el orden para que no favorezca al candidato).
Medianas de p95 del área visible antigua/nueva: 32,44/31,57 ms en
orden normal, 30,08/30,35 ms en orden inverso; no se ha aislado una
penalización consistente por el área del raster. No se puede afirmar a
partir de este render por CPU que el juego completo mantenga 60 FPS en móvil.

Guiones del perfil de marcha y del diagnóstico de área:
`tools/qa/ritmo/comparacion/perfil_fauna_bosque.gd` y
`tools/qa/ritmo/comparacion/perfil_area_fauna_bosque.gd`.
Ambos esperan por argumento la ruta de un JSONL; el segundo admite
`--inverso`. Ejecutar con pantalla, `--rendering-method gl_compatibility`
y sin `--fixed-fps`. Los datos anteriores proceden del seguimiento local,
no son benchmarks de teléfono ni Windows nativo.

Falta prueba en un teléfono físico y validación nativa final en las
plataformas de distribución. Las pruebas 30/60 son pasos simulados y
no equivalen a medir 60 cuadros reales por segundo en Android.
