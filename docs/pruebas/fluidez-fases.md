# Tirones al avanzar entre aventuras

## Causa reproducida

Al tocar una hoja se escribe la colección en el paso de física. La 0.30.0
copiaba el diccionario entero para deshacer la inserción si fallaba el
guardado, contaba de nuevo todas las hojas por cada traje, ordenaba las
claves al serializar y volvía a analizar el archivo anterior. Además,
`changed` reconstruía las tarjetas del vestuario incluso mientras estaba
oculto. El coste crecía con el historial acumulado, no solo con el diseño
de la fase actual.

Se mantiene el guardado inmediato, sin cambios de esquema, IDs, firmas
ni desbloqueos. Si falla, se revierte la única inserción y su posible
premio histórico. Antes de reemplazar la copia válida se sigue leyendo el
principal; solo se omite su análisis si el texto sigue siendo el ya
validado. El HUD y los avisos se actualizan en partida; el vestuario se
actualiza al abrirlo y si está visible.

## Mediciones y alcance

Godot 4.7.2, escritorio Linux, perfiles sintéticos independientes. Tiempo
síncrono de recogida y persistencia, 72 muestras para cada tamaño inicial.
Se indica el rango entre dos pasadas de la 0.30.0 y una pasada del cambio
final; la carga de la máquina introduce variación.

| Objetos en el perfil | p95 0.30.0 (rango) | p95 con el cambio |
| ---: | ---: | ---: |
| 0 | 1,49–3,63 ms | 1,26 ms |
| 300 | 4,73–8,23 ms | 2,27 ms |
| 1.200 | 15,58–38,49 ms | 7,49 ms |
| 3.000 | 39,61–106,89 ms | 15,83 ms |

El percentil 95 no es un máximo ni garantiza 60 FPS. Un fotograma a
60 FPS dispone de unos 16,7 ms para todo el trabajo. Para repetir esta
medición de guardado, ejecutar desde el proyecto:

```sh
godot --headless --path . -s res://tools/tests/study_collection_growth.gd
```

La medición crea y borra archivos separados de la partida. Se acompañó de
una prueba en Compatibility de escritorio con pantalla virtual de
640 × 360 y perfil sintético de 1.200 objetos. Abrió Bosque y Costa desde
sus selectores, pulsó «Siguiente aventura» en ambos mundos y volvió a
Bosque 1-1 de control, todo en el mismo proceso. En los tramos iniciales
se introdujo una pulsación y un arrastre mantenido; las victorias se
prepararon mediante las tres llaves y la puerta de la escena, sin simular
una partida humana completa. No se perdió el gesto. Cada escena previa
y su reproductor se liberaron; quedó una voz musical y no hubo nodos
huérfanos en los tramos medidos. Bosque 1-1 tuvo 1.870 nodos tanto al
principio como al rejugarlo.

En esa pasada corta de referencia, un fotograma con recogida llegó a
126 ms, mientras que la mediana por fase sin recogidas estuvo cerca de
17 ms. Son muestras de escritorio con renderizado por software, no una
predicción de FPS en un móvil físico.
Si aún ocurre un tirón fuera de una recogida, conviene identificar la
fase y el punto exacto antes de atribuirlo a la misma causa.

La regresión `test_collection_rewards.gd` comprueba la recuperación ante
un primario corrompido durante la partida, el fallo del temporal, el HUD
y el aviso visibles al recoger, y la actualización de la ropa al abrir
el vestuario.
