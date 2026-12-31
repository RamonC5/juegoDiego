# Arte de los faroles y continuidad visual

**Prólogo V4, 31 de diciembre de 2026.** Nueve piezas nuevas de producción salen de [cuatro ilustraciones originales con transparencia](../../../../art/mechanisms/prologo_faroles_v4/PROCEDENCIA.md). Se mantienen las capas originales de la portada, Diego, Tuti, los ocho guardianes y la madera de Bosque. Los elementos nuevos usan el mismo material pintado del bosque: raíces vistas, madera tallada, herrajes de latón y cerámica verde. El pedaleo, la hoja, la mecha y la cinta no son señales superpuestas al HUD.

![Piezas finales de las tres estaciones y lectura sin color](piezas-y-gris.webp)

## Qué comprueba cada muestra

| Estación | Pieza y gesto | Pivote en píxeles de la textura |
| --- | --- | --- |
| 1 · Portilla | Dos versiones con la misma raíz. La hoja se aparta hacia la derecha y la mecha pasa de apagada a iluminada. | Pie (128,244); hoja en bisagra (154,109); mecha (131,126). |
| 2 · Puente | Raíz y pivote portante, plato de latón y pedal separados. El disco gira sobre el centro **ilustrado** y el pedal sobre su bulón al recibir el peso. | Soporte (128,111), disco (64,64), bisagra del pedal (19,34) y pisada (94,30). La cubierta existe antes de la luz. |
| 3 · Resguardo | Mecha en vaso de cristal, pantalla giratoria sobre remache, asa superior para atar la señal. | Pie (128,244), mecha (129,158), cerámica en (74,176), nudo en el **metal del asa** en (166,52). |
| Cinta · pista que continúa | Un único WebP y un único centro de atado, no seis dibujos parecidos. Sus dos puntas difieren en longitud, dirección, borde y tono. | (48,26), alfa 253/255. La punta marfil baja hasta y≈116; la siena llega a y≈69. La separación se mantiene sin color ni movimiento. |

**Prueba de recursos: 87/87.** [Medidas por pieza](medidas.json) y [manifiesto con cajas, apoyos y SHA-256](../../../../art/mechanisms/prologo_faroles_v4/atlas.json). Las nueve máscaras tienen transparencia real, núcleo opaco y **un solo componente** a alfa ≥64. El borde de los lienzos nunca supera alfa 4/255: no hay rectángulo de fondo ni cortes duros. Las huellas de portilla cerrada/abierta coinciden en el **99,11 % de su unión**. Todos los soportes tienen material visible a un píxel de la línea del suelo. En la tela, 17 cortes horizontales consecutivos conservan dos puntas independientes y las medianas de luminosidad en gris son 166 y 85 sobre 255. Total de producción: **192.222 bytes** WebP sin pérdida; los maestros RGBA ocupan 5.419.148 bytes solo en autoría.

## Evidencia directa en el juego

![Portilla, reflector y resguardo antes y después](escena-estaciones.webp)

![La pista en el último farol, palma, aire, rama, modo reducido y Bosque](escena-senal.webp)

Se usó Godot 4.7.2, GL Compatibility de escritorio (Mesa llvmpipe), con los recorridos y controles del juego, perfil aislado y 30 Hz de física real. Para cada muestra: render normal A, repetición A sin tocar nada, render B ocultando **solo** la textura señalada durante esa fotografía; se vuelve a mostrar en la misma pose, sin añadir ni quitar juego. Las láminas enseñan el render A, **no** el fotomontaje de taller ni un agujero sobre el fotograma. En esta segunda pasada la diferencia identifica una pieza pintada realmente en pantalla, incluso si un Sprite figura visible pero está detrás de un guardián. Si hay varias instancias visibles de una misma pieza, la medición del cuadro suma su contribución (p. ej., la llama y la luz que lleva Diego). Un píxel cuenta cuando el cambio RGB supera 8/255 y el control no explica esa diferencia.

* **24 marcos de recurso × 3 verificaciones = 72/72**: toma presente, masa visible mínima y control A/A estable. [Recuentos y cajas por momento](visibilidad-render.json). La ruta principal se inspeccionó a 640×360 y el primer mojón a 1280×720; no son pantallazos de un teléfono físico.
* En el primer pase se detectó una oclusión: con movimiento reducido la cinta llegó a la rama pero no cambiaba **ningún** píxel. Tras mover el apoyo más atrás y alargar ligeramente la caída, sin ampliar la duración de la escolta, la lectura final en 640×360 es **104 px en mano, 104 durante la caída y 102 al engancharse**. Permanecen 102 px en la rama durante la salida **y también en movimiento reducido**. En el mojón real de 1-1 con historia ya vista el mismo asset aporta 324 px a 1280×720.
* Las muestras de los botones y las caras se revisaron sin quitar los controles de producción. El foco de la portilla se desplazó hacia el centro para que la mano y el resultado no quedaran bajo el pad izquierdo. En el puente se descubrió una segunda oclusión parcial: el disco giraba detrás de la flecha ↑ al ayudar Tuti. El encuadre final mantiene **711 píxeles** de plato en x164–195 y **337 píxeles** de pedal en x192–228, además de la luz de destino en la misma vista compacta. El haz y el giro sirven de indicación conjunta sin crear suelo. La cinta en el farol queda apoyada en el asa, no suspendida de una zona vacía del cristal.
* Los ensayos instrumentados que originan estas imágenes dieron **59/59** para el recorrido jugable, **60/60** para la captura y **63/63** para narrativa/primer mojón. Son pruebas distintas de las 87 de alfa y de las 72 de píxeles. La [verificación de jugabilidad e integración](../RESULTADOS.md) separa las pruebas del juego completo, exportación y limitaciones.

**Límites:** inspección visual en pantalla de escritorio y con reducción/monocromo; no se ha probado aquí en un móvil físico, bajo luz solar, con un niño ni con lector Android. La prueba A/B no mide rendimiento ni sustituye la instalación de APK/EXE.

### Reproducción de la evidencia diferencial

Desde la raíz del proyecto con sesión gráfica, Godot 4.7.2, Pillow/NumPy/SciPy y un directorio temporal nuevo:

```bash
GODOT_47="${GODOT_47:-godot}"
A=art/mechanisms/prologo_faroles_v4
TMP="$(mktemp -d)"
export SUPER_DIEGO_ART_AB="$TMP/frames" SUPER_DIEGO_CAPTURE_ASPECT=mobile
mkdir -p "$SUPER_DIEGO_ART_AB"
for T in test_prologue_capture test_tuti_prologue test_tuti_story; do
  sed "s#@BASE@#res://tools/tests/$T.gd#" "$A/visibility_probe.gd.txt" > "$TMP/$T.gd"
  XDG_DATA_HOME="$(mktemp -d)" "$GODOT_47" --path . \
    --rendering-method gl_compatibility --audio-driver Dummy --resolution 640x360 \
    --fixed-fps 30 --disable-render-loop --script "$TMP/$T.gd" -- --compact --hz=30 --ticks=30
done
python3 "$A/verify.py" "$SUPER_DIEGO_ART_AB"
python3 "$A/sheets.py" "$SUPER_DIEGO_ART_AB"
```
