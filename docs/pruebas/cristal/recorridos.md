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

## Viaje renderizado completo sin sonido, monocromo y pantalla compacta

Producción exacta `2c602a19ef9a27b8e4b52137771d6c5ed3eec015` (árbol
`game/` del commit de integración `2f54e83`). Godot 4.7.2 Compatibility
GL, Mesa llvmpipe en Xvfb, 640×360. Desde selector con fauna, sin
recolocar a Diego ni manipular vida, colisión o estados de enemigo.
`CRISTAL_TRAVEL_GRAY=1` aplica una capa de **prueba** no interactiva y
Master está silenciado; no cambia el render de producción. Todos los
píxeles de las ocho capturas tienen R=G=B exactamente. El conductor
no interpreta la imagen como una persona: acredita escena, física,
entrada y render monocromo sin sonido, no jugabilidad validada por
un niño o en hardware Android.

**167/167 comprobaciones, exit 0** (tres cierres añadidos a las 164 de
la ruta táctica). Pulgar espejo mantenido ocho ticks, salto descentrado,
última placa errónea y repetición real, selección baja→alta, contacto
con cristal y gemas históricas, tres llaves, dos faroles, pausa y
recarga/conclusión de cada nivel. Las tres fases conservan **3/3
corazones**, 0 golpes, 0 curas, 0 inmunidad añadida. No se repite por
respawn en esta pasada viva; eso se verifica en la aislada. Inicio y
fin de ejecución: 08:54:05–09:01:06 UTC, 23-12-2026.

![Ocho capturas de la partida real monocroma](viaje/640-gris-recorrido.webp)

| Fase | Segundos simulados | Frames / moviendo / pausa | Draw calls moviendo (mediana/p95/máx.) | GPU al cerrar (MiB) |
| --- | ---: | ---: | ---: | ---: |
| 5-1 | 189,17 | 5686 / 4138 / 20 | 127 / 173 / 208 | 255,23 |
| 5-2 | 252,82 | 7595 / 4753 / 20 | 136 / 189 / 230 | 255,20 |
| 5-3 | 328,00 | 9851 / 5554 / 20 | 134 / 192 / 222 | 255,25 |

23.132 frames dibujados, 14.445 avanzando (>100 px/s sin pausa), 60
pausados. Cero discontinuidades >128 px entre frames. Se liberan las
referencias débiles a escena, Diego, cámara, vista previa y apoyos
(0/6, 0/7 y 0/9 retenidas). Tras cada cierre hay 4 nodos (los mismos
4 iniciales), 0 huérfanos y 390 recursos cacheados, sin crecimiento de
recursos entre fases. Memoria estática tras cierre 80,32/80,46/80,61 MiB.
La caché inicial contiene 210 recursos y 122 MiB de texturas; la primera
entrada carga recursos del mundo. Texturas después de cerrar
246,94/246,85/246,85 MiB, se mantienen cacheadas, **no** afirmar que se
vacíen ni que eso equivalga a memoria de un móvil. El monitor de los
CanvasItem de mecanismos e hijos registró 3355 llamadas de dibujo,
23 lejos del margen de cámara (0,69%, se incluyen cambios puntuales y
alta/baja iniciales). Godot reutiliza la arquitectura retenida y no
redibuja los fondos estáticos por tick. No apareció `p_elem->_root` ni
error de script: única advertencia de entorno al inicio fue caché de
shaders no disponible.

La mediana/p95 de milisegundos entre frames de movimiento en el host
compartido por software: 20,12/42,74; 14,92/33,46; 12,65/21,18. Estos
valores describen **esa ejecución**, no son FPS del teléfono ni
comparación A/B por igual hardware. Los perfiles focales A/B se
comparan aparte con cámara/encuadre idénticos. En el viaje completo
la geometría y los inputs cambian entre base y candidato, no se
atribuyen diferencias de duración a rendimiento de renderer.

Reproducción desde directorio recién creado y proyecto importado (en
Linux, sustituir `godot` por el ejecutable oficial y elegir DISPLAY de
Xvfb habilitado si no hay pantalla):

```bash
P="$(mktemp -d)"
mkdir -p "$P"/{home,cache,data,config}
HOME="$P/home" XDG_CACHE_HOME="$P/cache" XDG_CONFIG_HOME="$P/config" \
XDG_DATA_HOME="$P/data" CRISTAL_TRAVEL_PROFILE_ROOT="$P/data" \
CRISTAL_TRAVEL_GRAY=1 CRISTAL_ALTERNATE=1 CRISTAL_TOUCH_COMPACT=1 \
CRISTAL_TOUCH_MIRROR=1 CRISTAL_COARSE_TICKS=8 \
  godot --rendering-method gl_compatibility --audio-driver Dummy \
  --resolution 640x360 --fixed-fps 30 -s tools/tests/study_crystal_live_travel.gd
```

El CSV por frame y las ocho imágenes PNG originales se crean en el
`user://` de la ejecución temporal (SaltoHeroes). El perfil rechaza
headless, archivos de partida existentes y un directorio ya medido.
La imagen de documentación es una plancha WebP sin pérdida, con
etiquetas externas a los ocho frames, sin retoque de los frames.

Validación headless en el mismo árbol `2c602a1`: focal 109/109 a 30 y
60; ruta principal aislada 30 142/142 (190,1/238,4/309,3 s simulados),
ruta alternativa aislada 60 161/161 (174,9/228,2/296,6 s). Ambas con
recuperación desde **cada** farol conservando llaves. Ruta normal táctil
viva 60 142/142 (170,4/211,1/272,1 s), ruta alta viva a 30 compacta
espejo con pulgar mantenido 164/164 (189,2/252,8/328,0 s), todas con
3/3 corazones, 0 golpes/curas/inmunidad añadida. Coinciden con el
árbol de juego que se verificó durante las pruebas de integración.

### Contexto del ritmo anterior

Se ejecutó también **sin modificar** el conductor histórico
`tools/tests/test_world_05_routes.gd` en el checkout importado del
SHA base `3a6d527d8252974ddca93929a2e1a76c778f3629`, con perfiles
nuevos independientes, a 30 y 60 y contactos de fauna aislados.
Ambas ejecuciones 98/98. El candidato conserva el ancho del mundo,
pero la prueba incorpora más decisiones, pausa activa, comprobación
física/calces de placas y reaparición de cada farol. No es el mismo
programa de entrada ni una cronometración de primera partida.

| Simulación / conductor | 5-1 | 5-2 | 5-3 |
| --- | ---: | ---: | ---: |
| Base 30 / histórico | 166,7 s | 212,9 s | 272,6 s |
| Base 60 / histórico | 149,9 s | 199,8 s | 240,5 s |
| Candidato 30 / principal, aislado y ampliado | 190,1 s | 238,4 s | 309,3 s |
| Candidato 60 / principal, aislado y ampliado | 171,6 s | 212,5 s | 272,2 s |
| Candidato 30 / alto, aislado y ampliado | 192,5 s | 253,7 s | 341,9 s |
| Candidato 60 / alto, aislado y ampliado | 174,9 s | 228,2 s | 296,6 s |

La matriz completa de rutas aisladas finaliza 142/142 principal
a ambas cadencias y 161/161 en la alta a ambas cadencias, con
reaparición desde los dos faroles en cada pasada.

Los tiempos se mantienen en escala de varios minutos y la alternativa
incluye premio no obligatorio y repetición deliberada de pista. No se
atribuye el aumento al coste gráfico ni se afirma un aumento/decremento
de duración humana. Las llaves, faroles y ancho de cada aventura
siguen fijados por sus recursos históricos.

## Teclado físico, decisiones y peligro justo

En el mismo árbol de producción `2c602a1`, pasadas completas con la
fauna original viva. `test_crystal_keyboard_routes.gd` sólo utiliza
los `InputEventKey` de `InputMap` (`move_left`, `move_right`, `run`,
`jump`, `crouch`). Se observa por tick que ejes y acciones virtuales
están vacíos y tampoco se activa el táctil. El control es digital,
con pulsaciones de un tick y sueltas reales, no reinterpretación de
un eje analógico inyectado. No se toca producción ni se deshabilitan
colisiones. El modo es altura de salto completa, compatible con la
opción de accesibilidad existente. La cadencia importa: las acciones
se emiten por tick pero no equivalen a los dedos de una persona.

| Ruta / cadencia | Aserciones | 5-1 | 5-2 | 5-3 |
| --- | ---: | ---: | ---: | ---: |
| Principal 60 | 143/143 | 167,6 s; vida 3 | 210,5 s; vida 3 | 261,7 s; vida 2 |
| Alta 30 | 162/162 | 188,5 s; vida 3 | 262,7 s; vida 3 | 327,6 s; vida 2 |

Ambas: 3 llaves/2 faroles por fase, victoria física y persistencia de
los tres niveles, acceso real a Amatista tras recarga (no victoria
simulada), pausa de una onda, ninguna curación añadida ni modificación
de máscaras de cuerpo/pies. En la alta: recoge los cristales extra y
las tres gemas separadas, placa errónea y repetición desde el atril,
rectifica abajo→arriba la bifurcación y embarca en geodas reales.

### Resultado rojo conservado y recuperación

1. Primera pasada digital a 60 sin esperar aviso: 48 comprobaciones
   (47 pasan). En 5-2, salto del apoyo bajo hacia el alto mientras
   Prismaleta cruza en fase STRIKE. En el tick 15 del segundo salto,
   pie (7218,25;482,95), Prismaleta #4 en (7264,62;394,33),
   `remaining=0.727`, un eco, un aviso, `struck=true`. Pierde un
   corazón y retrocede a roca firme y599,93. Es contacto durante
   ataque anunciado, no muerte ni soporte inexistente.
2. El conductor ahora espera la señal visible (acción TELL/STRIKE,
   no toca reloj, enemigo ni puente) sobre roca firme. Espera 108
   ticks a 60 / 50 ticks a 30, conserva los tres corazones. Pisa
   físicamente el apoyo alto y fija el segundo pulso. La salida
   continúa caminando y cayendo en los apoyos contiguos mientras se
   ajustan físicamente, comprobando la altura **actual** del collider;
   no se salta sin motivo hacia la percha.
3. El arnés experimental que exigía una partida absolutamente
   perfecta devolvió 139/140 a 60 y 158/159 en la alta a 30, sólo
   por daño normal en 5-3, pese a que las tres salidas se alcanzaron.
   Eso no es un defecto de guardado, entrada ni eco. Las siguientes
   ejecuciones auditan el daño en vez de eliminarlo: Pulsarra #10,
   STRIKE visible, `struck=true`, 1,317 s después del aviso a 60
   (pie x43272,59 y389,43) y 1,367 s a 30 (x43245,73 y330,23).
   Un golpe, vida final 2, sin curas, invulnerabilidad natural
   máxima 1,2/1,183 s (no añadida por la prueba). El jugador digital
   prosigue al portón y a la meta. El criterio de ruta alcanzable
   admite un error de combate anunciado y recuperable, no exige
   neutralizar toda la fauna. Las pasadas de pantalla incluidas
   arriba mantienen los tres corazones.

```bash
godot --headless --audio-driver Dummy --fixed-fps 60 \
  -s tools/tests/test_crystal_keyboard_routes.gd
CRISTAL_ALTERNATE=1 godot --headless --audio-driver Dummy --fixed-fps 30 \
  -s tools/tests/test_crystal_keyboard_routes.gd
```

Ejecutar en perfiles XDG separados como en las pruebas anteriores.
Ambos son ensayos deterministas de mando y contactos, no sesiones
humanas evaluadas. No se ha modificado la dificultad ni los mandos
para hacer pasar el conductor: cambian únicamente sus decisiones.
