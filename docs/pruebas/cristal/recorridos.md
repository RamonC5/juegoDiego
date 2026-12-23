# Cuevas de Cristal · seis recorridos físicos y mandos reales

Encargo [05-cristal](../../specs/gameplay/05-cristal.md), base
`3a6d527d8252974ddca93929a2e1a76c778f3629` (main, comprobado con
git fetch). Se complementan las placas, la geoda, los puentes y las
dos cubiertas sincronizadas del núcleo sin añadir otro peaje.
Seis escaleras/copias se sustituyen sobre la geometría **ya compactada**;
no se cambia la longitud, claves, claros, guardados ni las salas secretas.
No se añaden controles ni nuevos secretos.

## Trazado de autoría

| Aventura · sitio | Banco inferior | Elección y retorno |
| --- | --- | --- |
| 5-1 · Mica hendida | suelo firme y680, x16345–16865 | cornisas y515→445→470→540; dos peldaños y636 recuperan ambas orillas y600 |
| 5-1 · Arco de amatista | hueco real de 64 px x31030–31455 | avanzar agachado o acceder por peldaños a corona y350 y bajar |
| 5-2 · Estratos gemelos | dos bancos sólidos y522/y510 | saltos alternos y447/y392; se puede bajar al suelo entre bancos |
| 5-2 · Ascenso diagonal | camino común y600 | embarcar en la geoda existente x33915,y540; su nuevo destino x34510,y390 desembarca en repisa. Mismo ID `cuevas_02_lift11`; la espera es opcional |
| 5-3 · Tridente de cuarzo | tres cuerpos anclados al suelo | pilares y509→425→492; las dos bases y542/y532 permiten ensayar de nuevo |
| 5-3 · Coda de cornisas | paso seguro hasta la salida | ascender por y522→432→350, bajar por y435→515; termina en suelo firme antes de la meta |

Metadata `crystal_route_variation` y los cuerpos de
`crystal_route_stage.gd` se instalan sólo en las tres escenas reales.
El arte de rutas consulta los mismos rectángulos; no crea colisiones.
La cámara consulta apoyos, no la altura del adorno. Los rectángulos
retirados se verifican antes de sustituir cada sitio.

## Recompensas

Se traslada por fase un cristal histórico, sin cambiar el recurso
de origen ni el ID de colección. Las otras dos piezas de recorrido y
todos los secretos/tótems conservan sus posiciones e identificadores.

| ID histórico | Nueva posición | Apoyo |
| --- | --- | --- |
| world_05_level_01/crystal/34900/468 | (31245,301) | corona de amatista y350 |
| world_05_level_02/crystal/38035/380 | (34815,341) | repisa del transporte y390 |
| world_05_level_03/crystal/47170/266 | (15238,167) | banco alto del eco y216, tras elegir y encadenar la bifurcación |

Sonda del árbol `54fc6c3`: la gema común de 5-1 a (31220,300)
quedaba a 25.02 px del cristal; otras dos gemas comunes de 5-3 a
(15201,167) y (15283,167) quedaban a 37 y 45 px. Se han separado
**después de la distribución del roster**, preservando exactamente
sus tres IDs y el estado de cada pieza ya recogida:
`leaf/34680/551`→(31077,301), `leaf/15140/551`→(14320,448) y
`leaf/15330/551`→(15430,448). Los dos últimos son saltos
desde el suelo en la aproximación y salida, fuera del haz.
Se comprobó ningún otro premio a menos de 100 px de los tres destinos
antes de recolocar. La prueba focal exige separación ≥70 del cristal
reubicado y manifiesto 74/80/86 piezas. Ningún nuevo ID.

## Pruebas observadas

Godot 4.7.2, Linux, headless, cadencias de simulación 30/60. Los
tiempos **no** son FPS ni duración de primera partida humana.
La ruta geométrica aísla contactos de fauna y comprueba los seis
pasos diferenciados, colisión individual, llaves, faroles sin cura,
reaparición de ambos, pausa de una onda, retorno y Amatista desde el
selector tras recargar victorias. La variante alta falla deliberadamente
la última nota sin abrir la geoda, pisa el atril y resuelve de nuevo;
en 5-3 dirige abajo→arriba el eco, aterriza sobre la primera geoda,
camina a la segunda y se deja transportar hasta la galería.

- Antes de modificar el núcleo de los ecos, 127/127 verificaciones
  continuas a 60 sobre la geometría nueva y 93/93 focales a 30 y 60.
- Core integrado `0551796`: 127/127 principal 60 y 134/134 alta 30,
  incluida bifurcación y recogida del tercer cristal por contacto.
  Ampliación del arnés de aserciones: 142/142 principal 30 y 155/155 alta 60.
- Árbol integrado `54fc6c3`: 139/139 principal táctil vivo normal
  1200×540 a 60, 170.4/211.1/272.1 s, 3/3 corazones y 5/10/9 evasiones.
  155/155 alta táctil vivo espejo 640×360 a 30, 190.1/252.9/328.1 s,
  3/3 corazones en todas, **0 golpes, 0 curas, 0 inmunidad añadida**:
  no es una simulación sin enemigos. Se usan exclusivamente
  `InputEventScreenTouch` y `InputEventScreenDrag`; se auditan
  eje virtual, máscara y sensor. Los eventos sintéticos se corrigen por
  tick: no representan cantidad de gestos de una persona.
- Tras separar los tres premios comunes, **107/107 a 30 y 60** en
  `test_crystal_route_variation.gd` sobre el mismo núcleo: seis
  sitios, caminos altos/bajos, retorno físico desde la otra orilla,
  cuerpos/collider, bloqueo erguido del arco, mismos IDs y separación
  de los tres cristales reubicados. El regreso de mica alcanza el
  peldaño y la cornisa izquierda, no una cota inventada bajo ella.
- Contrato general 173/173 a 30 y 60 antes de la ampliación óptica,
  mismas 74/80/86 piezas opcionales; fichas v2 correctas en `--actual`.
  La prueba de alcance de campaña comprueba las otras escenas aparte.

Comandos reproducibles desde la raíz, con el perfil XDG de prueba:

```bash
for fps in 30 60; do
  godot --headless --audio-driver Dummy --fixed-fps "$fps" -s tools/tests/test_crystal_route_variation.gd
  godot --headless --audio-driver Dummy --fixed-fps "$fps" -s tools/tests/test_world_05_routes.gd
  CRISTAL_ALTERNATE=1 godot --headless --audio-driver Dummy --fixed-fps "$fps" -s tools/tests/test_world_05_routes.gd
done
godot --headless --audio-driver Dummy --fixed-fps 60 -s tools/tests/test_crystal_touch_routes.gd
CRISTAL_ALTERNATE=1 CRISTAL_TOUCH_COMPACT=1 CRISTAL_TOUCH_MIRROR=1 \
  godot --headless --audio-driver Dummy --fixed-fps 30 -s tools/tests/test_crystal_touch_routes.gd
python3 .agents/skills/crear-dinamicas-salto-heroes/scripts/validar_dinamicas.py \
  --actual docs/dinamicas/cristal_recorridos_v2.json docs/niveles/world_05_level_0*.json
```

El ensayo de juego real se interpreta como entradas y contactos reales
en Godot, no como una evaluación por un niño o móvil físico. Estas
pruebas silencian la mezcla de audio; la lectura gráfica y su comparación
en escala de grises se comprueban independientemente en capturas.

## Pulgar mantenido y recogida de las tres piezas separadas

Se ensayó la ruta alternativa viva a 30 en 640×360 espejo con
contactos mantenidos (`test_crystal_coarse_touch_routes.gd`):
la magnitud se discretiza en quintos y el conductor espera ocho ticks
entre cambios normales de magnitud (libera sin esperar ante cambio de
dirección y postura). Salto con cuatro offsets de hasta doce píxeles
dentro de su área. 158/158, 3/3 corazones, cero golpes/curas/inmunidad,
sin cambiar máscaras. La ejecución conserva la geometría y los
objetivos desde spawn, no recoloca a Diego entre fases:

| Aventura | Tiempo simulado | Evaluaciones de control/reposiciones reales | Saltos descentrados |
| --- | ---: | ---: | ---: |
| 5-1 | 189,2 s | 4567/240 | 40 |
| 5-2 | 252,8 s | 5464/366 | 60 |
| 5-3 | 327,7 s | 6840/643 | 110 |

Sobre la misma producción `54fc6c3` + separación de gemas,
la pasada viva espejo a 30 incorpora las seis aserciones
de posición/ID y recogida/persistencia en los tres premios comunes
separados: **161/161**, 3/3 corazones y cero daño/inmunidad añadida.
5-1 recoge la gema de la corona, 5-3 toca las dos gemas por saltos
o descenso antes y después del eco alto. La recogida es por contacto
físico, se verifica el archivo de colección recargado para cada ID.
No es una evaluación humana de habilidad ni número de gestos.

```bash
CRISTAL_ALTERNATE=1 CRISTAL_TOUCH_COMPACT=1 CRISTAL_TOUCH_MIRROR=1 CRISTAL_COARSE_TICKS=8 \
  godot --headless --audio-driver Dummy --fixed-fps 30 -s tools/tests/test_crystal_coarse_touch_routes.gd
```
