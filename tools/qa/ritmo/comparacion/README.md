# Sonda de ritmo, lectura y rendimiento · Super Diego

Herramientas de QA; no se exportan con el juego. Ejecuta los ejemplos desde `tools/qa/ritmo/comparacion` o copia la carpeta fuera de ambos proyectos. Los scripts solo resuelven desde `res://` las escenas/driver del proyecto que se les pasa. Las salidas siempre van a la carpeta explícita, con configuración de partida temporal e independiente. No ejecutarlos sobre una partida de jugador. No hacen commit, push ni descargas.

## Preparación

- Dos copias importadas con la misma versión de Godot que declara `.godot-version`. Base de esta auditoría: PR #12 `3ba37222d58ad880b1bc4e6bffd726f70719c8a5`. Usar SHA exacto para la corrección ensayada, no «la rama» si aún recibe cambios.
- `GODOT_BIN` opcional cuando Godot no está en PATH; Python 3 para los informes; shell Bash, `timeout`, `sha256sum` y `realpath` en Linux. Para imagen/perf, `xvfb-run` con `xauth`, o un display propio existente (`RITMO_DISPLAY_EXISTENTE=1`). En un sandbox que bloquea Unix se puede usar `RITMO_X_TCP=1` y `XVFB_BIN` (ruta a un Xvfb instalado o extraído). La alternativa TCP usa cookie Xauthority propia y cliente en 127.0.0.1. No compartir Xvfb entre series simultáneas. Configure otro display con `RITMO_DISPLAY` si hay colisión.
- Importar ambos proyectos antes de medir. Los runners no importan durante los pases:

```bash
"$GODOT_BIN" --headless --editor --path "$BASE" --import
"$GODOT_BIN" --headless --editor --path "$CANDIDATA" --import
```

## 1. Escenas presentes y juego realmente observado

```bash
./mapa.sh "$BASE" "$OUT/base" --all
./mapa.sh "$CANDIDATA" "$OUT/candidata" --all
./rutas_observadas.sh "$BASE" "$OUT/rutas-base" '30 60'
./rutas_observadas.sh "$CANDIDATA" "$OUT/rutas-candidata" '30 60'
python analizar_ritmo.py --mapa-base "$OUT/base/escenas.jsonl" \
  --mapa-candidato "$OUT/candidata/escenas.jsonl" --trazas-base "$OUT/rutas-base" \
  --trazas-candidato "$OUT/rutas-candidata" > "$OUT/ritmo.md"
```

`mapa` abre las escenas por el catálogo real, extrae llaves, faroles y claros, IDs persistentes, secretos, inventario de fauna, tamaños de contacto/pisotón y geometría de pasos. Presencia no significa obligación, paso posible ni diversión. Un portón cuyo ID se conserva, pero que está abierto desde el inicio y sin capa de colisión, **no** es un portón resuelto. Las rachas de la tabla son rachas de la receta de portones/estaciones, no índices de entretenimiento ni una estimación 80/20.

`rutas_observadas` monta observadores pasivos sobre los drivers físicos originales de Bosque, Hielo y Volcán del checkout. Registra sucesos realmente emitidos, contactos de pies, cambios de circuito, ruta y tiempos simulados. Separo transiciones de escena y reintentos; solo califico «pasada completa» una instancia con señal de meta. Una repisa presente sin contacto, un ramal que el driver no tomó o fauna aislada no acreditan una alternativa. Las opciones no visitadas se reportan como tales, no como inaccesibles. Comparar cifras entre tasas con igual configuración y protocolo; el cronómetro incluye los reintentos que hace cada driver y no predice la primera partida de un jugador. Si el nivel cambia sus requisitos, **adaptar el driver para jugar su nueva opción**, no desactivar el obstáculo para mantener verde el test de referencia.

Sondas locales adicionales. Inyectan eventos táctiles en el viewport real; pueden colocar a Diego en la orilla o refugio solo al inicio de cada prueba. No implican probar hardware Android o iOS. Los dos modos de válvulas distinguen un fixture que reproduce el problema del que aprueba su solución:

```bash
"$GODOT_BIN" --headless --path "$BASE" --fixed-fps 60 \
  --script "$(pwd)/tacto_refugio.gd" -- base forest "$OUT/refugio-base.jsonl"
"$GODOT_BIN" --headless --path "$CANDIDATA" --fixed-fps 60 \
  --script "$(pwd)/tacto_refugio.gd" -- candidato forest "$OUT/refugio-candidata.jsonl"
"$GODOT_BIN" --headless --path "$BASE" --fixed-fps 60 \
  --script "$(pwd)/tacto_valvulas.gd" -- solapamiento "$OUT/valvulas-base.jsonl"
"$GODOT_BIN" --headless --path "$CANDIDATA" --fixed-fps 60 \
  --script "$(pwd)/tacto_valvulas.gd" -- exclusivo "$OUT/valvulas-candidata.jsonl"
```

## 2. Lectura visual a 1280×720 y 960×540

```bash
./renderer.sh "$BASE" "$OUT/base-1280" visual 1280x720
./renderer.sh "$CANDIDATA" "$OUT/candidata-1280" visual 1280x720
./renderer.sh "$BASE" "$OUT/base-960" visual 960x540
./renderer.sh "$CANDIDATA" "$OUT/candidata-960" visual 960x540
python analizar_ritmo.py --lectura "$OUT/base-960" base-960 \
  --lectura "$OUT/candidata-960" candidata-960 >> "$OUT/ritmo.md"
python galeria.py --par '1280×720' "$OUT/base-1280" "$OUT/candidata-1280" \
  --par '960×540' "$OUT/base-960" "$OUT/candidata-960" --salida "$OUT/index.html"
./renderer.sh "$CANDIDATA" "$OUT/trompiz-960" trompiz 960x540
./renderer.sh "$CANDIDATA" "$OUT/respiraderos-960" volcan-lectura 960x540
```

Editar perfiles de sitio `cortes.json`, `marcas.json` o `zonas.json` explícitamente antes de lanzar una serie y conservar esos datos con el informe. Para una escala lógica de 960×540 no se encoge a posteriori una fotografía de 1280: se reduce el viewport del juego y se recalcula la cámara/HUD. El jugador se coloca a pie fijo solo para inspección, **no se usa como prueba de apoyos**, y se conserva la cámara del juego; puede cambiar el centro incluso con los mismos pies cuando el nuevo encuadre forma parte de lo que se prueba. Los cortes base usan los mismos sitios de referencia aunque allí no exista aún el objeto nuevo.

El informe cuantifica margen hasta borde, separación proyectada de alternativas y coincidencias con rectángulos visibles de controles/HUD (perímetro de prueba 12 px; buffer de 8 px en el mando). El rango p90−p10 de píxeles grises informa sobre contraste local, no identifica semánticamente el objeto ni certifica que un niño entienda la señal. Revisar a mano el peligro, lo que se ve antes de comprometerse y la salida, también en gris. Mitad de una maniobra, llegada protegida y salida son muestras distintas. Reloj fijo únicamente para las vistas repetibles (no para FPS). La prueba localizada de Trompiz conserva la ruta de campaña e informa de dianas activas cercanas; no representa entrada completa con otras criaturas activas.

La sonda de respiraderos necesita la revisión con ruedas separadas y doble exhalación. Captura el banco de cuatro mandos, la primera advertencia cuando aún no se ha saltado al refugio y después los dos ciclos desde el refugio, adonde debe aterrizar jugando desde el banco. Un reloj de simulación fijo únicamente reproduce la secuencia; no es FPS medido. Compara los fogonazos y los tubos en color y escala de grises; los datos de margen y las colisiones no sustituyen esa lectura.

## 3. Reloj real y límite de lo afirmable

```bash
./serie.sh "$BASE" "$CANDIDATA" "$OUT/perf" ambas
python analizar_ritmo.py --serie "$OUT/perf" >> "$OUT/ritmo.md"
```

`serie` serializa **A1 → B → A2**. Por pase: 9 puntos estabilizados de inspección + 4 recorridos cortos en marcha (3 repeticiones cada ruta). Se puede elegir `perf` (solo puntos) o `marcha`. Identifica huella de runtime; invalida si cambian archivos durante el ensayo. Reservar la CPU: no ejecutar capturas ni pruebas pesadas a la vez. A1/A2 ayudan a detectar deriva del equipo; no suponen que la máquina de nube esté dedicada. Mantener el mismo preset renderer, GPU, resolución, hilo de render y argumentos. Las dos modalidades de FPS usan intervalos reales entre `RenderingServer.frame_post_draw`, solicitan VSync desactivado y `Engine.max_fps = 0`, y rechazan `--fixed-fps` en Linux. No usar `--headless` para perf. En el entorno de software `llvmpipe` esto mide coste local de CPU/dibujo, **no** prueba 60 FPS en un móvil.

La marcha se hace con cuerpo y cámara activos y mando analógico virtual constante, por una zona común acordada: 1-2 agachado en **ambas** versiones (atraviesa la misma x, aunque solo la candidata tenga techo), y aproximaciones neutras de 8-1/8-2/8-3 desde tierra ya firme. El test no confunde la entrada de la táctica nueva (distinta entrada/coste) con una comparación homogénea. Las 3 réplicas por zona verifican suelo, salud, x inicial/final y tiempo simulado. No extrapolar a combate, todo el nivel ni a la animación de lava peor caso. Las cifras de carga son hasta el primer cuadro de una escena, no el inicio en frío de Android con vídeo. Para aprobar rendimiento del jugador: FPS sostenidos, térmica, periféricos y tiempos en un móvil físico, incluyendo reintentos y transiciones, no solo el APK instalado en un emulador.

### Sonda en un solo CanvasItem: dosel de 1-3

```bash
./diagnostico_dosel.sh "$BASE" "$CANDIDATA" "$OUT/dosel"
```

Localiza la instancia del paso de dosel por ID de diseño en la aventura 1-3. Repite el mismo punto con dos controles base, alterna visible/oculto en la candidata, repone la visibilidad al final y reprueba que contactos, transformación y capas de colisión no cambien. Esta intervención del observador no es un cambio del juego ni implica aprobación de ocultar el arte. Sirve para detectar si parte del coste local de dibujo cambia con ese nodo; si la dispersión o la variación de A1/A2 son comparables al efecto, no atribuir causalidad. No stressear otra escena en la misma máquina durante el ensayo.

### Volcán focal: marcha 8-1 y respiraderos 8-3

```bash
./serie_volcan.sh "$BASE" "$CANDIDATA" "$OUT/perf-volcan"
```

Una tanda A1 → B → A2 para 8-1 (tres marchas por pase en los mismos 139 px de orilla a 1280×720) y otra para 8-3 (dos vueltas quietas por pase desde el mismo banco real a 960×540). La referencia puede tener **distinta configuración de cámara, modo de válvula y geometría**, que se registran; por eso el banco compara lo que el motor dibuja desde el mismo lugar, no el coste aislado de un mismo peligro. No cambiar el modo para obtener cifras más cómodas. Después de A2, B juega dos saltos desde el banco hasta el nuevo refugio y mide tres vueltas desde él, con muestras de reposo y de aviso/vuelo por boquilla. La referencia carece de ese refugio: esa parte es diagnóstico absoluto de B, sin delta. El agrupado usa el estado físico en el último cuadro renderizado: una capa que se redibuja a 24 Hz puede mostrar un aviso un cuadro después. No confundir las colas descriptivas por estado con un perfil comparado de GPU ni con FPS en un móvil.
