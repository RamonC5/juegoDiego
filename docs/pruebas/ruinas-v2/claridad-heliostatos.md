# Ruinas v2 · el sol coleccionable no es un receptor óptico

En la tercera integración (`a1e177b`) comprobamos los catorce pedales
históricos, además de los cinco reflectores de entrada ya auditados. En
3-1, a x20290, el sol con ID `world_03_level_01/leaf/21155/392` estaba
en (20350,467), sobre la reflexión durante el giro. El barrido geométrico
de 41 muestras aproximó **0,39 px** de separación; el arnés de luz real
a 60 Hz midió **0,96 px** y falló dos aserciones. No era una mera
cercanía al dibujo: una hoja parecía la medalla que había que encender.

Reservamos al distribuir premios los puntos de fuente, espejo y receptor
y todo su barrido (13 muestras de la normal de cada pedal; separación
angular conservadora inferior a 14,3 px entre rayos contiguos, margen
44 px). No se consulta el servidor de física al construir el catálogo,
ni se modifica el giro, la piedra, el contacto, el salto ni el guardado.
Los cinco relés de entrada de 3-2/3-3 conservan su propio barrido;
en 3-1 se mantiene el criterio de salto junto a la primera cámara.
La selección permanece restringida a las tres aventuras de Ruinas.

Contraste exacto del manifiesto de premios de las tres aventuras antes y
después: **sólo tres posiciones** cambiaron, en el mismo bloque:

| ID histórico (prefijo world_03_level_01/leaf/) | Antes | Después |
| --- | --- | --- |
| 21155/392 | (20350,467) | (20540,453) |
| 22740/551 | (20540,453) | (20825,470) |
| 22930/551 | (20825,470) | (20730,467) |

No hay premio nuevo, ningún ID eliminado, y las posiciones restantes
incluidos cristales y coleccionables de las otras dos fases son idénticas.

La suite `test_ruins_heliostat_relays.gd` agrega distancia de cada
coleccionable al rayo realmente trazado en cada tick de los catorce giros,
incluidas previsiones (no se basa en los datos de planificación del
catálogo). Candidato **148/148** en las cuatro combinaciones (30 y 60 Hz,
normal 1280×720 y espejo 640×360 con movimiento reducido). La separación
mínima real es **103,73 px**, en 1.707 segmentos a 30 y 3.372 a 60.
La misma suite sobre `a1e177b` obtiene 146/148 a 60; las dos aserciones
rojas son precisamente el pedal x20290 y la distancia global.

Prueba reproducible, con perfil temporal e importación previa:

```bash
for fps in 30 60; do
  for compact in 0 1; do
    RUINAS_RELAY_COMPACT="$compact" RUINAS_RELAY_REDUCED="$compact" \
      godot --headless --audio-driver Dummy --path . --fixed-fps "$fps" \
      --script tools/tests/test_ruins_heliostat_relays.gd
  done
done
```

Esto mide geometría, pausa, activación por aterrizaje, colisión y claridad de
luz mediante automatización. No es una partida humana ni rendimiento de un
teléfono.

## Regresión de recogida genérica con portón real

En `a1e177b` (antes de esta corrección) la prueba completa de recogida
a 30 Hz seleccionaba el sol opcional de 3-3 en (2590,467) como tramo
supuestamente libre. El personaje no recogía el sol caminando; detenía
sus pies en x2603,999 por una colisión real con la hoja cerrada a x2623
(normal de contacto -1,0). El mismo salto desde debajo sí recogía el
premio. La aserción genérica exigía superar x2625 caminando, invisible
para sus tres sondas de suelo. Aparece el mismo único fallo en 209
aserciones tanto antes como después de reservar los haces.

El selector de la muestra comprueba ahora también tres rayos
horizontales de entorno a alturas 16/49/78 px, hasta incluir el margen
del personaje. Si existe un portón o pilar, busca una muestra realmente
libre. No reduce la distancia ni modifica las dos aserciones de caminar
sin recoger y recoger saltando; tampoco modifica el juego. La apertura
de ese portón y las pruebas específicas de retorno y llaves se conservan.

El 22/12/2026, el [workflow #387](https://github.com/RamonC5/juegoDiego/actions/runs/51157678927)
del checkpoint intermedio reprodujo en Ubuntu el mismo fallo único de
recogida (208/209, pies x2603,999). El registro muestra la puerta y la
aserción, no un fallo de exportación Android; no se generó APK en ese
run. El nuevo selector se ejecuta en las suites de la campaña, sin
alterar las pruebas específicas de los portones.
