# Presupuesto visual · 0.36.3

## Cambios
- Costa de Coral limita el dibujo a la vista real de la cámara más un margen. La profundidad, la cota, el empuje y el reloj de las corrientes no dependen del recorte. Se reutilizan las muestras fijas de la espuma.
- Fondos y lianas mueven el mismo dibujo en vez de reconstruirlo cada cuadro. Los fondos conservan el mosaico espejado y las motas; el agarre de lianas sigue gobernado por la misma física.
- La fauna actualiza el reloj de pose y toda la simulación. Solo calcula la pose raster si se acerca a la cámara y reconstruye los avisos si hay uno activo, sin recortar ataques ni trayectorias.
- La cámara fija de los jefes fija primero el encuadre y luego comunica ese encuadre al fondo. En seis casos panorámicos se detectó una discrepancia antes del cambio.
- Los textos y posiciones de los avisos de ruta se conservan; las coordenadas compactadas se calculan una sola vez por escena. No cambia el formato ni la escritura de los guardados.

## Medición
En Godot 4.7.2 Compatibility, 800×450 con Mesa/llvmpipe y los niveles reales, se movió la vista sobre dos posiciones de Costa 2-3. La mediana de llamadas de dibujo bajó de 289 a 205 en la entrada (−29%) y de 235 a 170 al bucear (−28%). Los tiempos de cuadro en escritorio varían entre corridas y no son una medida de FPS del teléfono. En cinco recorridos de fauna, la misma traza física pasó de 5 670 a 2 064 poses calculadas y de 5 670 a 143 invalidaciones de dibujo de ataques; no cambiaron las trazas de posición, velocidad ni ataques. El ahorro de trabajo no demuestra por sí solo el origen del síntoma en un dispositivo.

Para reproducir el muestreo gráfico, con una pantalla activa y datos aislados:

```bash
XDG_DATA_HOME="$(mktemp -d)" godot --rendering-method gl_compatibility \
  --disable-vsync --fixed-fps 60 --path . --script tools/tests/study_frame_budget.gd
```

En cinco desplazamientos del fondo raster a 1280×720, la comparación de antes y después no encontró ningún canal de color con una diferencia mayor que 2/255. La comparación aisló el fondo con la misma fase de motas.
La regresión `test_render_retention` comprueba encuadre, zoom, continuidad de corrientes, lianas y fondo. `test_boss_framing` y `test_fauna_visual_budget` cubren la sincronización de cámara y los avisos/poses. No se han reducido resolución, texturas, número de enemigos ni mecánicas. Verificación física de Android pendiente.
