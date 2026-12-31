# Mundo 0 · recorridos y faroles V4

Referencia del estudio: APK #502 (`ebd92624a1a832280e82ddbefe2580f8c6ae7179`). Implementación desde `f70bd61358164bc3cb25a8ac48bc4db23378cc62`, candidata PR #27. [Spec aprobada](../../../specs/gameplay/prologo-y-portada-faroles-tuti-v4.md). No se altera ni se fusiona el combate de los ocho mundos.

## Qué ocurre al jugar

- La mecha del primer farol comparte apoyo y bisagra medidos con el arte. Confluyen un toque nuevo de Acción o ayuda de Tuti en el lado de la portilla. La hoja ilustrada gira alrededor de su remache (cuerpo/máscara y hoja separados), aparece la llama y Diego conserva una pequeña luz de viaje unida a su cinturón. Mantener Acción nacida lejos no activa el mecanismo al llegar. Volver atrás no repite eventos.
- Segundo farol: un pedal en la cubierta recibe apoyo del pie de Diego en dos ticks físicos consecutivos; el disco orienta un haz desde su eje real hasta el farol al otro lado. Si Diego salta el pedal, Tuti llega al apoyo y lo pisa. El puente ya era sólido y lo sigue siendo; el reflejo no crea plataformas invisibles. El cauce usa el acabado de agua ilustrado ya incluido en el juego y las raíces existentes, en lugar de la antigua superficie plana. Se apartó un árbol que obstaculizaba el haz sin cambiar pendientes ni cuerpos sólidos.
- Tercer farol: la pantalla sobre su propio tornillo responde al viento; al pasar por sotavento, Tuti resguarda la mecha y anuda la cinta ilustrada al asa. El nudo parte de la mano y termina en el anclaje real. El gesto de la cara expuesta no causa daño ni apaga los anteriores. La ayuda mantiene expedito el sendero.
- Dos variantes elevadas con seis y cinco repisas nacidas de raíces, dos miradores (reflejo y viento), además de la senda baja continua. Los apoyos se alcanzan por Salto normal, no teletransporte. Las vistas responden a la llegada; Tuti indica otros dos lugares en el sendero con gestos breves. No hay tesoro obligatorio, nueva llave, cuarto farol de guardado ni espera por lectura. Se conserva modo invertido/reducido, acción y salto independientes.
- Ocho guardianes articulados trasladan la jaula y Tuti deja otra cinta. La tarjeta final conserva el nombre Tuti y muestra la misma forma de señal, con salida real a Bosque 1-1 y Volver al mapa. En compacto se redujo la tarjeta para que no cubra el botón de regreso. La cámara preserva visibilidad de los mecanismos mientras Diego sigue bajo control; al saltar el pedal, la anticipación gradual no invierte el avance y tiene un encuadre específico de cruceta zurda.

## Evidencias reales de ejecución (no bocetos)

| Momento | 640×360 lógico, 30 Hz | 1280×720, 60 Hz | 960×720, 60 Hz |
|---|---|---|---|
| Portilla disponible | [Antes del toque](accion-portilla-antes-640.webp) | [Tuti y la hoja](farol-1-gesto-1280.webp) | |
| Portilla por Acción | [Gesto](accion-portilla-gesto-640.webp), [consecuencia](farol-1-consecuencia-640.webp) | | |
| Pedal / reflector | [Peso](farol-2-gesto-640.webp), [salto y ayuda](pedal-asistido-640.webp) | [Haz y farol](farol-2-consecuencia-1280.webp) | [Salto y ayuda](pedal-asistido-960.webp) |
| Sotavento | [Mecha y manos](farol-3-gesto-640.webp), [cinta anclada](viento-cinta-640.webp) | [Consecuencia](farol-3-consecuencia-1280.webp) | |
| Alternativas elevadas | [Primer mirador](ruta-alta-puente-640.webp), [segundo mirador](ruta-alta-viento-640.webp) | | |
| Ruptura y objetivo | [Tarjeta final, botón libre](04-rescata-a-tuti-640.webp) | [Ocho guardianes](03-calderon-1280.webp) | [Salida y mapa](04-rescata-a-tuti-960.webp) |

## Pruebas y correcciones

| Ruta / entorno | Resultado |
|---|---:|
| Física real, viewport lógico compacto, 30 Hz | 59/59 |
| Física real, viewport lógico compacto, 60 Hz | 59/59 |
| GL 640×360 a 30 Hz, ruta completa y activa | 59/59 |
| GL 1280×720 a 60 Hz, ruta completa y activa | 59/59 |
| GL 960×720 a 60 Hz, ruta completa y activa | 59/59 |
| Tacto invertido, sonido silenciado, movimiento reducido, 640×360 y física 30/60 | 59/59 por frecuencia |
| GL 640×360, 30 Hz, con modo zurdo, reducido y silencio en ruta activa | 59/59 |

`tools/tests/test_tuti_prologue.gd` instancia la escena real y envía `InputEventScreenTouch`, drag, teclado/mando de producción y pulsaciones de botones, con perfil de prueba aislado. Recorre entero el prólogo directo, las variantes altas con apoyos/alturas verificadas, retorna tras encender la primera luz y cruza el pedal de un salto; comprueba el movimiento de Tuti y sus contactos reales, el silencio (bus maestro silenciado), la secuencia de voces por ID, la pausa de aplicación durante diálogo y captura, ayuda, omisión, entrada al Bosque, retorno y guardados byte a byte. En la ruta directa 64,50 s a 30 Hz y 64,48 s a 60 Hz de marcha simulada, sin contar captura ni las pausas de los ensayos. La ruta de decisiones automatizada alcanza el tercer farol en 68,30/68,03 s (recorre ambos miradores y vuelve al primero, antes del claro). La intención editorial es 2–3 minutos de descubrimiento si se exploran gestos y pistas: **no se ha medido ese tiempo en un niño**, y no se introdujo una espera mínima ni obstáculos de relleno para obtenerlo.

Durante revisión visual de la primera candidata local se corrigieron intersecciones reales: el reflector podía quedar bajo los mandos al activarlo Tuti después del salto, un tronco interrumpía su haz, y la tarjeta compacta cubría «Volver al mapa». El ajuste de anticipación del puente se verifica ahora en la trayectoria, no solo en una captura. En el régimen compacto tras salto/asistencia, los centros del plato y mecha son aproximadamente (183,248)/(494,262) en modo diestro y (154,248)/(464,262) en zurdo (a 30 Hz); ambos fuera de zonas táctiles con tolerancia de 6 unidades. La cámara no retrocede en el mismo segmento con dirección sostenida. La rama zurda final únicamente cambia ese ajuste de encuadre, por lo que las escenas diestras conservan todas las capturas anteriores. Ver [pedal asistido con la cruceta a la derecha](pedal-asistido-zurdo-640.webp) y [cinta con movimiento reducido y controles invertidos](viento-cinta-zurdo-640.webp).

Godot 4.7.2, GL Compatibility OpenGL 4.5 Mesa llvmpipe 25.0.7. Capturas del render real mediante `RenderingServer.force_draw`; la simulación se acelera con `--fixed-fps` y se desactiva el bucle de render automático en este ensayo. Estas imágenes y frecuencias comprueban física y composición, no FPS sostenidos de un teléfono. Tampoco certifican escucha/lector físico ni comprensión infantil. Empaquetado y CI de candidatura bajo seguimiento separado.

### Reproducir

Perfil/XDG aislado por ejecución. Para cada frecuencia:

```bash
godot --headless --path . --audio-driver Dummy --fixed-fps 30 \
  --script res://tools/tests/test_tuti_prologue.gd -- --hz=30 --compact
godot --headless --path . --audio-driver Dummy --fixed-fps 60 \
  --script res://tools/tests/test_tuti_prologue.gd -- --hz=60 --compact --mirrored --reduced
```

Para capturas, indicar directorio existente en `SUPER_DIEGO_PROLOGUE_CAPTURE`, usar pantalla GL protegida, no `--headless`, y añadir `--rendering-method gl_compatibility --disable-vsync --disable-render-loop`. Sin `--compact` se prueba 1280×720; `--4x3` usa 960×720. El guion produce 17 PNG reales por tamaño; aquí se conservan una selección WebP. No se generaron capturas mediante un motor ajeno a la escena del juego.
