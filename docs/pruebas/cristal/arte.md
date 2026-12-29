# Cuevas de Cristal · acabado de resonancia, lectura y alcance visual

**Actualización del atlas:** [Taller de resonancia V3: cuatro piezas originales, comparación en las tres geodas y verificación](arte-v3.md). El bloqueo de cuota que se describe más abajo pertenece a la revisión histórica.

Base `3a6d527d8252974ddca93929a2e1a76c778f3629` (`origin/main`, después de la PR 18). Revisión examinada `2f54e83e48a8b265e2cbdb10c930fd0e8ff4b449`, árbol de producción `game/ = 2c602a19ef9a27b8e4b52137771d6c5ed3eec015`. Las imágenes muestran **escenas reales**, con entradas de prueba, sin cambiar colisiones, inmunidad, fauna ni estado de mecanismos. No son una partida humana completa. Para comparar arte se coloca a Diego al inicio de cada muestra sobre terreno físico y se fija únicamente la cámara; la serie adicional compacta conserva la cámara real.

## Decisiones de diseño y producción

- Material dominante: cuarzo púrpura, engastes originales de oro apagado, oclusión violeta, brillos fríos. Se reservan blancos cálidos para contacto/confirmación/aviso. La partitura única se sostiene en una veta vertical, con separación de gemas coleccionables, y la recepción existe en el plano correcto. No hay diana, nueva tecla ni icono de color indispensable.
- `crystal_resonance_art.gd` es un renderer sin lógica. La misma figura triángulo/rombo/hexágono acompaña emisor, cresta y receptor. El raster de engaste original conserva su proporción; contorno oscuro y claro, marca de confirmación y cruz de error dan información redundante. La señal de retirada no consiste en volver invisible un apoyo: dos chevrones descendentes y una grieta se mantienen mientras haya cuerpo. En 640 px se amplió la señal (±9 px de mundo, hasta 12 de descenso, contorno 5,1 / interior 3).
- Las losas usan `painted_ledge.gd` con el atlas `terrain.webp` (fila de Cristal), mismo corte y escala en ambos ejes. Su arista de contacto coincide con el cuerpo físico. No se pinta una arista horizontal cuando el soporte está desactivado; queda una semilla mineral pequeña. Los glifos duplicados se retiran donde la placa ya identifica el receptor. En movimiento reducido el pulso usa señal discreta con destino reconocible; no depende del timbre.
- Los 16 portones históricos del mundo se retiran mediante una traslación única, sin estirar o hacer desaparecer la hoja antes de liberar su hueco físico. Se mantiene la duración `0,45 s`, sus identificadores y restablecimiento. Las estaciones tienen atriles de cuarzo con pulso desde la nota que se acaba de activar; el último pulso también termina después de abrir la puerta.
- Las geodas móviles señalan la vibración por tres incrustaciones y escalones de carga. El archivo compartido `working_transport.gd` sólo carga el nuevo acabado en aventuras reales de `world_05`; `mineral_route_deck.gd` sólo cuando `amethyst=true`. Si la carga no cambia de escalón visual, la transformación física mueve la pintura retenida sin reconstruirla.
- Seis composiciones diferenciadas (mica hendida, arco de amatista, estratos gemelos, ascenso diagonal, tridente de cuarzo y coda de cornisas) reciben inclusiones dentro de sólidos reales y colgantes al fondo con sus anclajes verificados. El transporte diagonal tiene una veta con dos extremos en el terreno real, en vez de la línea amarilla suelta. Sólo decoraciones de esos tramos y sin cuerpos nuevos. El recorte del fondo elimina la calzada pintada de menú que falseaba el foso; conserva bóveda, cascadas y lago.
- **Producción raster:** se intentó ImageGen para una hoja original con placa, receptor y cubierta facetados con alfa, tomando `world5.webp` sólo como referencia. El servicio devolvió **429 `usage_limit_reached`**; no se usó otra API ni se presentó un bitmap inventado. Se reutilizan las ilustraciones originales 0.45 existentes de `terrain`, `parts`, `fx`, material amatista y motivos `world5`. No hay nuevos sprites de terceros ni recursos de otros juegos. La geometría programática sólo recorta material raster o dibuja señales funcionales, no sustituye un personaje/escena ilustrado.

## Comparativas a cámara y resolución iguales

Las panorámicas de los dos estados se tomaron con Godot 4.7.2 Compatibility / OpenGL Mesa llvmpipe, Linux, Xvfb, sonido silenciado, reloj fijo 30. A 1280×720 se fija `zoom=1`; a 640×360 se fija `zoom=.56` **en ambas revisiones**. No comparamos render anterior zoom1 con zoom nuevo .56. La cámara real de juego se revisa aparte. El [comparador](../../../tools/qa/crystal/compare_visual.py) calcula diferencias con la posición efectiva de los pies (tolerancia .15 px), salud, centro real de cámara y zoom. Se excluye de la métrica emparejada un cambio de altura física. La posición objetivo y la posición alcanzada aparecen en [metricas.json](arte-comparativas/metricas.json).

48/48 muestras de la base y 48/48 del candidato; tres aventuras, dos tamaños, cero fallos de guardado de imagen. El recuento de llamadas de dibujo es mediana de 5 cuadros consecutivos, no FPS de un dispositivo. **No se afirma una mejora universal**: los seis tramos nuevos y las placas/ondas añaden dibujo; se eliminaron comandos redundantes por glifo, dobles partituras y dovelas de portón. En particular el rectángulo de la geoda no se estira ni flota cuando cambia su colisión.

| Ventana | Muestras emparejadas con pies y centro iguales | Medianas por muestra: base / candidata | Mediana de diferencias emparejadas | Rango de diferencias |
| --- | ---: | ---: | ---: | ---: |
| 1280×720 | 20 | 187 / 155 | +8 | −106 a +41 |
| 640×360 a zoom .56 | 14 | 196,5 / 168,5 | −26,5 | −101 a +24 |

No se calcula un porcentaje a partir de las dos medianas globales. La mediana de diferencias por **par** es la magnitud útil: diferente distribución de llamadas entre mecanismos. Detalle de las estaciones fundamentales con pie/centro iguales:

| Ventana | Aventura | Geoda en reposo | Portón cerrado | Foso sin apoyo activo |
| --- | --- | ---: | ---: | ---: |
| 1280×720 | 5-1 | 196→209 | 194→161 | 177→149 |
| 1280×720 | 5-2 | 206→222 | 214→187 | 180→142 |
| 1280×720 | 5-3 | 201→220 | 223→190 | 261→155 |
| 640×360 | 5-1 | 188→204 | 183→153 | 170→142 |
| 640×360 | 5-2 | 201→225 | 209→184 | 175→142 |
| 640×360 | 5-3 | 196→220 | 215→187 | 253→152 |

En la primera integración la partitura de la geoda estaba duplicada y el glifo de la placa coincidía con otro de la recepción. Se separó el premio y se usó un único letrero alto, glifo engastado en soporte y lotes de triángulos con UV del atlas original para símbolos, facetas y trazos. La antigua hoja de 16 dovelas, sin deformar la pintura, pasa a un lote de mineral y otro de juntas, más el emblema. No se recortan pistas útiles para reducir el coste. La cámara de los dos estados iniciales no era idéntica (por ello no se usa su pico de llamadas como un resultado comparable).

## Paneles inspeccionados

La etiqueta registra la base/candidata, la resolución del original y si los pies conservan su cota. Las tomas de ruta donde cambia el apoyo muestran esa diferencia, no una comparación de rendimiento en la misma situación.

| Aventura | Tema | Antes/después |
| --- | --- | --- |
| 5-1 | Primer eco desde placa, figura repetida | [Geoda y partitura](arte-comparativas/5-1-geoda.webp) |
| 5-2 | Pulso real desde una cota elevada | [Geoda y recepción](arte-comparativas/5-2-geoda.webp) |
| 5-3 | Secuencia de varias figuras, lectura sin color | [Geoda y partitura](arte-comparativas/5-3-geoda.webp) |
| 5-1 | Foso abierto, sin falso pavimento de fondo | [Foso a 640](arte-comparativas/5-1-foso.webp) |
| 5-2 | Hoja físicamente cerrada, canales de apoyo | [Portón](arte-comparativas/5-2-porton.webp) |
| 5-1 | Grieta, cornisas y regreso por abajo | [Mica hendida](arte-comparativas/5-1-mica.webp) |
| 5-1 | Corona y paso inferior del arco | [Arco de amatista](arte-comparativas/5-1-arco.webp) |
| 5-2 | Elección de altura y descansos | [Estratos gemelos](arte-comparativas/5-2-estratos.webp) |
| 5-2 | Llegada del transporte diagonal a una cota real | [Ascenso diagonal](arte-comparativas/5-2-ascenso.webp) |
| 5-3 | Tres crestas sólidas y retorno bajo | [Tridente de cuarzo](arte-comparativas/5-3-tridente.webp) |
| 5-3 | Ascenso y bajada variable hacia la salida | [Coda de cornisas](arte-comparativas/5-3-coda.webp) |

## Lectura en ventana real compacta

21/21 capturas adicionales del candidato en 640×360 con la cámara **real de juego** y movimiento reducido/espejo, no el encuadre fijo. [Tres geodas en color y escala de grises](arte-comparativas/geodas-color-gris-640.webp): triángulo, rombo y hexágono mantienen su silueta y borde, la repetición de figura no depende del timbre ni de una franja de color. La escala de grises es una conversión de la evidencia de pantalla, no una partida humana adicional simulada.

## Retención y alcance de otros mundos

La atlas de capítulos (`world5.webp`, 1152×1152 RGBA) se carga **sólo por escena**. El primer diagnóstico encontró +6,75 MiB retenidos por `preload` en un helper estático; se sustituyó por referencia local ligada a cada panel de escena. En las seis salidas de 3 aventuras × 2 tamaños la sonda GL informa `cacheAtlas=false`, `huérfanos=0`. Memoria de texturas tras cada escena: 236,728→236,687→236,687 MiB (1280) y 231,872 MiB estable (640). Las texturas en escena siguen coincidiendo con la base en los puntos emparejados. Esto respalda la liberación de ese recurso, no certifica el uso de RAM total de un teléfono.

Se tomaron tres puntos físicos del transporte compartido en 2-2, 3-2 y 6-2 con misma escena, cámara, zoom, pie, posición, ciclo y semilla de la prueba. **Las tres capturas PNG completas son byte a byte idénticas** entre base y candidato (SHA-256 y 0 píxeles diferentes, incluidos encuadre y actor). Llamadas de dibujo 217 / 150 / 166, exactamente iguales. Los SHA, posición y memoria constan en [metricas.json](arte-comparativas/metricas.json). La prueba de alcance confirma que esas escenas no cargan el renderer nuevo. Esto no sustituye las pruebas completas de los otros siete mundos.

## Reproducción

Con Godot versión 4.7.2 y directorios XDG temporales (nunca datos del usuario):

```bash
# Linux con renderizador de software y Xvfb; ejecutar en cada checkout A/B.
CRYSTAL_VISUAL_FIXED=1 LIBGL_ALWAYS_SOFTWARE=1 xvfb-run -a "$GODOT_BIN" \
  --path . --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 30 \
  --disable-vsync --script res://tools/tests/capture_crystal_visual.gd -- "$OUT"
CRYSTAL_VISUAL_SCOPE=1 LIBGL_ALWAYS_SOFTWARE=1 xvfb-run -a "$GODOT_BIN" \
  --path . --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 30 \
  --disable-vsync --script res://tools/tests/capture_crystal_visual.gd -- "$OUT/scope"
CRYSTAL_VISUAL_COMPACT=1 LIBGL_ALWAYS_SOFTWARE=1 xvfb-run -a "$GODOT_BIN" \
  --path . --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 30 \
  --disable-vsync --script res://tools/tests/capture_crystal_visual.gd -- "$OUT/real640"
python3 tools/qa/crystal/compare_visual.py "$BASE_OUT" "$NEW_OUT" "$PANELS" \
  --base-sha 3a6d527d8252974ddca93929a2e1a76c778f3629 \
  --candidate-sha 2f54e83e48a8b265e2cbdb10c930fd0e8ff4b449
```

La prueba de cierre `test_crystal_visual_contract.gd` usa la entrada pública del portón para falsar su forma, la raya de colisión, pausa, monotonía, restitución y rearme durante tween. En la estación sólo mide el reloj de dibujo de la última nota; las rutas reales ensayan las pisadas de esas estaciones. No se confunde esta prueba focal con una partida humana o con una comprobación de FPS físico.

**Resultado exacto `2f54e83`:** 154/154 comprobaciones a 30 con GL X11 Compatibility, 154/154 a 60 headless; 16 portones, cierre físico por raya, pausa, restauración, rearme durante tween, dos paneles de ruta por aventura, anclajes y descarga de atlas. La geoda `cuevas_02_lift11` recorrió 303,988 px durante los 90 ticks de la sonda GL sin carga ni redibujado (`draw` = 0); a 60 headless recorrió 447,176 px y también 0 redibujos. La textura del mundo quedó sin cache en las tres salidas. Como control de compatibilidad previo, el arte y la sincronización de portones sobre la mecánica histórica (`b763e14`) pasaron 98/98 de `test_world_05_routes` a ambas cadencias; no confundimos ese punto anterior con las pruebas de recorrido final.

```bash
# Prueba focal del contrato (también se ejecutó con GL y Xvfb a30).
for fps in 30 60; do
  "$GODOT_BIN" --headless --audio-driver Dummy --path . --fixed-fps "$fps" \
    --script res://tools/tests/test_crystal_visual_contract.gd
done
```

[Extracto de los resultados exactos](arte-comparativas/resultados.txt) (sin errores de script/GL, aparte del aviso VSync de llvmpipe). No se afirma que `--fixed-fps` mida rendimiento de Android o un PC físico. La validación en GitHub Actions y la experiencia humana se documentan aparte.
