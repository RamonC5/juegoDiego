# Ruinas del Sol · revisión de dirección artística y render

## Diagnóstico y límites de la intervención

Base visual `37de1a9b0786ac1c31ff861bfd52c5fd540f4552`, Godot 4.7.2. Área: las tres aventuras del mundo 3. Se contrastaron AGENTS.md, especificación 03, `docs/PROMPT_REMASTER_DEFINITIVA.md` (material original, alfa, articulaciones físicas, señales de forma, rendimiento y comparativa), `docs/REMASTER.md`, `docs/remaster/escenarios.md`, `docs/remaster/mecanismos.md`, arquitectura y ritmo.

La base mezclaba espejos parecidos a remaches, líneas de haz sin volumen, puertas con muchas hiladas y llamadas de dibujo, arena que reutilizaba el material de nieve del atlas, carteles de flechas flotantes, tallas comprimidas cerca del techo y soportes largos con textura estirada. Los cuatro frescos de arenisca ya estaban pintados y eran de calidad suficiente; parte de la dificultad era separar ese plano del primer plano físico en lugar de reemplazarlo por formas simples.

La tentativa de generar una panorámica original de galería con ImageGen no se obtuvo: el servicio integrado indicó HTTP 429, cuota semanal agotada. Se mantiene la mejor ilustración disponible del propio juego. La composición, materiales, formas y animaciones se revisan sobre los atlas 0.45, sin archivos de terceros ni redibujar los retratos. No se afirma que exista un nuevo raster generado.

## Acabado por aventura

| Fase | Arquitectura y luz | Mecanismo y estados |
| --- | --- | --- |
| 3-1 | Patio esculpido de piedra al amanecer; arco de entrada con jambas, relieves y hornacinas. Fresco solar alado y ventanas alternados, continuidad texturada de muros superior/inferior. | Espejo raster original 180×180, marco de bronce con normal del plano, pedestal y símbolo gemelo. Polvo iluminado agrupado dentro del recorrido físico; rayos que fallan se disipan dentro de la cámara. Receptor y hoja de puerta de piedra anclados; relevo posterior de la galería. |
| 3-2 | Cámara de arena en luz cálida mate; frescos de relojes, nicho cóncavo tallado en sombra. | Dos reflectores sobre ménsulas y bandejas de fondo, conductos verticales unidos al muro, derrame de grano cálido (no la nieve azul del atlas). Sombra previa por forma, caída y montón de arena compartido exactamente con la oclusión óptica. El paso físico y refugio mantienen su cota. |
| 3-3 | Galería de contrapesos en oclusión más violeta/fría y fresco de engranajes; relieves y ventana alternos. | Lente suspendida en guía fija de bronce, poleas y cuerda conectadas a la argolla del contrapeso, arco de carga y pestillo. Los símbolos triángulo/rombo diferencian ambos haces y receptores incluso sin color. Hoja de puerta que se desplaza, no se deforma. |

El raster de espejo se conserva con aspecto y alfa original; la orientación la aporta el propio marco axial y el haz físico. Los haces se limitan exactamente a los segmentos del trazado y su polvo, halo y núcleo se dibujan en una única malla. La previsualización punteada no es un rayo que pueda activar un receptor. Al formar el montón de arena, los siete vértices del contorno se calculan una sola vez, usados tanto por la intersección óptica como por el render. El montaje de arena empieza sobre su pie, sin auto-intersección. Las pruebas incluyen 99 coberturas entre 0,02 y 1,00; se identificó y corrigió un fallo inicial de triangulación.

El interior conserva proporción de las franjas del fresco. La parte superior de la fachada ya no comprime el disco solar; las hiladas se repiten con su escala. Se elimina la estela casi negra de tres chevrones (un dibujo decorativo, nunca collider) que se confundía con un control. Las repisas de arenisca largas se reparten en sillares con UV proporcionales, sin vetas horizontales estiradas. Las ménsulas y respiraderos del fondo no tienen colisión. Los heliostatos históricos de **las aventuras reales de Ruinas** mantienen IDs y condición de activación por aterrizaje; sólo adoptan el espejo, símbolo, material, polvo y hoja de puerta agrupados. No se modifica la práctica ni la arena de Escaral por esta parte del trabajo.

El modo de movimiento reducido congela el reloj ornamental del polvo; los cambios reales de arena, luz, ascenso y puerta siguen expresando el estado de juego. Pausar la escena para los mecanismos y sus efectos. Las pruebas de cámara, fauna, controles táctiles y resolución completa están en las otras suites del proyecto; este documento no las sustituye.

## Cómo repetir

Desde el checkout con Godot 4.7.2 importado:

```bash
GODOT=/ruta/a/Godot_v4.7.2-stable_linux.x86_64
"$GODOT" --headless --path . --editor --import --quit
for fps in 30 60; do
  "$GODOT" --headless --audio-driver Dummy --path . --fixed-fps "$fps" \
    --script tools/tests/test_ruins_presentation.gd
done
# Con servidor X11 virtual autenticado o dispositivo de ventana:
"$GODOT" --audio-driver Dummy --path . --rendering-method gl_compatibility \
  --fixed-fps 60 --script tools/tests/capture_ruins_art.gd -- /tmp/ruinas-arte
"$GODOT" --audio-driver Dummy --path . --rendering-method gl_compatibility \
  --fixed-fps 60 --script tools/tests/profile_ruins_art_assets.gd -- require_lazy_relief
```

La primera prueba de presentación comprueba geometría del montón, marcas gemelas, motivo dominante/alternancia, fondo continuo sin colisión, congelación del polvo, ciclo de arena funcional y liberación de recursos, además de exclusión del jefe y W5/6/7. La captura usa las escenas reales, posiciona a Diego junto a puntos equivalentes y deja actuar al juego; prueba el gesto de agacharse y el estado del mecanismo, no inyecta la victoria. Los encuadres son evidencia de composición, no partidas completas. La comparación emplea la misma entrada de cada aventura, el primer espejo en 3-1, la sala central en 3-2 y la última en 3-3. La interacción posterior se hace sobre el mando que corresponda a la versión anterior o nueva; no son las mismas mecánicas. Las capturas con solución completa y fauna real se documentan aparte.

La medida de draw calls usa el contador del motor y medianas de 32 cuadros renderizados realmente, con GL Compatibility Mesa llvmpipe. La cámara nueva anticipa luz/suelo y cambia lo que se ve (sobre todo 640×360); el recuento no equivale a comparar el mismo número de objetos en pantalla. El reloj fijo se usa para reproducibilidad, no como prueba de FPS. Los tiempos P95 de software están sujetos a CPU compartida con otras suites y no se extrapolan a GPU Android.

## Recursos y salida de escena

Comparación real de GL Compatibility a 1280×720, secuencia W1 → W5 → W7 → W3 → W3 → W1 → W5 → W7. Se entra en la sala central de Ruinas y se deja renderizar. Base `37de1a9`, candidato `1f9be0e` con carga perezosa (antes del último agrupado de ménsulas, que no cambia recursos). Cada salida volvió a 2 nodos en el test, cero huérfanos y **PERFIL ARTE RUINAS: 0 fallos** en ambos. El candidato se ejecutó adicionalmente con `require_lazy_relief`: durante W3 hay caché para fresco, espejo y relieve, después de salir no queda ninguno. El relieve precargado quedó retenido en la base hasta terminar el proceso; se soluciona al asociarlo a la instancia real de pirámide.

| MiB de textura (monitor Godot) | Base | Candidato |
| --- | ---: | ---: |
| W1 · primer acceso | 248,95 | 248,95 |
| W5 · primer acceso | 249,21 | 249,21 |
| W7 · primer acceso | 255,37 | 255,37 |
| W3 · sala con óptica | 258,83 | 260,87 |
| W1 · después de W3 | 258,55 | 255,03 |
| W5 · después de W3 | 252,85 | 249,34 |
| W7 · después de W3 | 258,88 | 255,37 |
| Coste de texturas estabilizado al liberar tras W3 | 240,33 | 236,81 |

Se ganan referencias y geometría en Ruinas (+2,04 MiB durante la sala nueva); al abandonar el mundo se evita la retención del relieve original (-3,52 MiB estabilizados en este ensayo). Estas cifras no representan memoria total del proceso Android. No se cargan los tres raster exclusivos en otras aventuras. El shader y las texturas compartidas del resto de campaña conservan su carga anterior.

## Resultados de presentación

`test_ruins_presentation.gd` pasó **133/133** a 30 y 60 imágenes/s en `1f9be0e`, con verificación estricta de carga/liberación del relieve incluida. La presentación no asigna física, vidas ni avance.

La optimización de coste final se comprobó también con un diagnóstico aislado del nodo de mampostería en la **misma escena y cámara** de 3-2. Antes de agrupar los soportes, placas, remaches y conductos, mediana 365 llamadas; con el mueble oculto, 248. Tras agrupación de hardware en tres mallas texturizadas y de color, escena completa 271 y sin mobiliario 248. Se conservó su silueta y los puntos de contacto, se eliminaron 94 llamadas y no se cambió una colisión. La comparación de cuadros del jugador sigue abajo.

## Capturas y contadores del árbol de producción final

`be3a694addb24d27a8000b43ed0c3e89ce457164`: **27/27 capturas GL Compatibility sin fallos de captura ni errores de script/triangulación registrados**, a 1280×720, 1200×540 y 640×360. Todas con 3 vidas sin asignar inmunidad de prueba ni ocultar fauna. En 1200×540 se revisaron las figuras y los soportes también en gris; la solución no depende de distinguir el color. En el encuadre 640×360 junto al suelo, el HUD lateral deja visibles a Diego, controles, selector, reflectores y receptor; el emisor más alto de 3-2 puede quedar bajo la banda superior desde esa posición. Al acercarse al nicho elevado la cámara de recorrido permite observar el circuito completo, como en la prueba de controles/cámara. No se afirma que todas las fuentes sean visibles simultáneamente en cada toma de suelo. La flecha temporal del arrastre de agacharse es feedback táctil real, desaparece al soltar.

| Punto | Base 1280×720 | Nuevo 1280×720 | Base 1200×540 | Nuevo 1200×540 | Base 640×360 | Nuevo 640×360 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 3-1 entrada | 278 | 228 | 273 | 227 | 151 | 224 |
| 3-1 espejo | 361 | 308 | 359 | 310 | 197 | 307 |
| 3-1 giro | 321 | 308 | 316 | 310 | 155 | 304 |
| 3-2 entrada | 303 | 284 | 301 | 283 | 217 | 283 |
| 3-2 entrada sala | 228 | 271 | 226 | 273 | 107 | 267 |
| 3-2 mecanismo | 250 | 271 | 248 | 273 | 128 | 270 |
| 3-3 entrada | 339 | 324 | 284 | 330 | 223 | 323 |
| 3-3 entrada sala | 283 | 221 | 278 | 220 | 188 | 220 |
| 3-3 mecanismo | 290 | 234 | 288 | 233 | 200 | 233 |

En 1280×720 bajan las llamadas del espejo 3-1 (361→308), entrada 3-3 (339→324), cámara 3-3 (283→221) y mecanismo de 3-3 (290→234). La decisión 3-2 introduce reflectores, ménsulas, rayos y un nicho reales: el momento del mecanismo pasa de 250 a 271 (+8,4%), después de corregir el coste inicial de los soportes. En 640×360 la cámara nueva enseña un volumen mucho más amplio del acertijo que la antigua y aparecen más elementos; se refleja el aumento, no se oculta ni se atribuye únicamente a un shader.

En el render final P95 real por cuadro osciló entre 54.06 y 253.13 ms de software en estas capturas bajo ejecución concurrente de otras suites. No se usa para inferir FPS de GPU o un teléfono Android, ni se promete 60 FPS estables por haber fijado 60 simulados. Las medidas directas de comandos de dibujo y liberación de recursos son independientes de ese ruido de tiempo. La validación en emulador Android y Windows se documenta en sus workflows; queda pendiente la sesión en dispositivo físico.

### Evidencia

Izquierda: base 37de1a9. Derecha: be3a694. Desde arriba: primera acción del espejo, decisión de arena y cámara final de contrapesos. Posiciones equivalentes de la cámara jugable, estados de controles propios de cada versión.

![Comparativa antes y después](arte/antes-despues.webp)

1280 y 1200 de comparación equivalen a una entrada focal, no a abrir puertas mediante inyección de estado. Estas tomas 1200×540 incluyen versión en color y escala de grises para comprobar jerarquía, marcas y soportes.

![Móvil y escala de grises](arte/movil-y-gris.webp)

640×360: lectura compacta en movimiento, incluida la limitación del emisor superior descrita desde el suelo en 3-2.

![Lectura móvil 640×360](arte/movil-640.webp)

Las ocho [capturas de recorrido con maniobras reales](recorridos.md) muestran además la puerta abierta por reflejo, aviso y obstrucción de arena desde el nicho, recuperación, los dos haces fijados y la llave después del ascenso. Complementan las capturas comparativas de este documento.
