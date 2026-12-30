# Cuevas de Cristal · el taller de resonancia

**Antes de dibujar.** Partida de referencia: `main` `6e47095b5706af7a739a6a823f9416bc7e41d9b0` (APK #490). La [revisión anterior](arte.md) documentó el bloqueo `429 usage_limit_reached`: a falta de una ilustración dedicada, placas, receptores y cubierta reutilizaban una veta de amatista. En la geoda, al accionar las placas apenas se distinguía qué era una pieza montada y qué era un trozo de roca del fondo. La geometría coincidía con las colisiones, y el jugador ya podía resolver el eco sin oírlo; esos contratos no se rehicieron. Amatista ya disponía de ilustraciones articuladas `acting_v002` y de secuencias visuales variables: no se sustituyeron ni esos dibujos ni el combate. [Dirección de arte y plan previos](../../specs/arte/remaster-ocho-mundos-v3.md).

**Cambio jugable visible, sin cambiar el puzle.** Diego pisa una placa de cuarzo labrada con dos abrazaderas; el eco viaja hasta una figura montada en un alojamiento mineral, no hasta otro objeto coleccionable. La llave sigue dentro de una cámara real, ahora con columnas estriadas cuyos pies llegan al suelo y con dintel facetado. La cámara no cambia de tamaño para enseñar la pintura. En 5‑1 coinciden la pareja de símbolos y el contacto; en 5‑2 las placas separadas en altura muestran su apoyo; en 5‑3 las cuatro señales de la partitura se mantienen separadas de las incrustaciones físicas. En estaciones, puentes y bifurcaciones sólo se usa el engaste donde hay un receptor físico; la cresta viajera no lleva soporte.

[Comparación de las tres geodas, recortes 1:1 de 1280×720](arte-v3/comparativa-taller-1280.webp) · [5‑2 en juego sin recorte](arte-v3/5-2-en-juego.webp) · [Tres capturas reales a 640×360 en color y en luminancia](arte-v3/lectura-640.webp) · [métricas](arte-v3/metricas.json).

## Autoría y uso del atlas

- Cuatro piezas originales nuevas en [el atlas del taller](../../../game/assets/textures/remaster/cristal_v3/taller_resonancia.webp), ImageGen, fondo transparente. Encargo: «Máquina de resonancia de amatista, perfil ortográfico lateral y luz superior izquierda; placa horizontal con biseles y engastes; receptor de cuatro garras con cavidad central mate y **sin** glifo; dintel con núcleo tallado; columna vertical estriada con capitel, veta y pie. Cuarzo violeta, reflejo lavanda, pequeñas vetas cian y bronce apagado. No texto, personajes, suelos/vídeo de fondo, iconos ni diseños de otras franquicias». No se incorporaron recursos de terceros.
- Fuente generada 1283×1226 RGBA, SHA‑256 `bce18bfa501c95839a47103790c986c5f6feb940261ac44b1251f54380a802e9`. Limpieza técnica de motas transparentes, recorte por silueta y escalado uniforme. Entrega WebP sin pérdida de 512×256, 116 570 bytes, SHA‑256 `789c556266c19b2cd7dce5397c583fd9cf52e802e7006ddfae87312efea458c6`.
- [`crystal_craft_art_v3.gd`](../../../game/features/levels/biomes/crystal_craft_art_v3.gd): los perfiles conservan la densidad de textura en ambos ejes; caps y franjas centrales se recortan y despliegan dentro de la **extensión física existente**. El dintel se retira hasta dejar de dibujarse; ni la veta ni los extremos siguen aparentando un muro una vez libre el paso. La textura se carga sólo al dibujar, se comparte y no queda retenida al cerrar el último lienzo.
- [`crystal_resonance_art.gd`](../../../game/features/levels/biomes/crystal_resonance_art.gd) y [`crystal_caves.gd`](../../../game/features/levels/biomes/crystal_caves.gd): se conservan los puntos de contacto, origen/destino del pulso, tres glifos originales, trazo de repetición, grietas y chevrones de retirada, confirmación, error, claves, tiempos y colisiones. Ningún cambio en IA, guardado, cámara ni audio.

## Comprobaciones y límites

- Sonda de arte del proyecto en Godot 4.7.2, GL Compatibility sobre Mesa llvmpipe, reloj fijado a 30, audio silenciado, datos de prueba aislados. **48 capturas de base y 48 finales**: 27 pares 1280×720 y 21 pares 640×360. Salud, pies, centro exacto de la cámara y zoom coinciden en los 48 pares. En compacto se usaron mando táctil en espejo y movimiento reducido. La columna «luminancia» es una conversión de esos mismos fotogramas, no un supuesto ensayo humano ni una segunda partida. Las capturas son de puntos concretos del juego, no acreditan el tiempo que tardaría un niño.
- Al comparar la mediana de cinco cuadros en cada punto, el cambio mediano entre revisiones es **0 llamadas** a 1280 (rango −5…+8) y **+2** a 640 (−2…+8). En el momento de la placa, **+2** en los seis encuadres. El monitor de texturas de la escena completa sube aprox. 2,67 MiB en esas mismas seis muestras de la rama conjunta; no se atribuye toda esa memoria al atlas (0,50 MiB RGBA sin mipmaps). No es una medición de FPS o RAM de un teléfono.
- `test_crystal_craft_v3.gd`: 52/52 en GL a 30 y 52/52 headless a 60; regiones de atlas, alfa, hueco central, guías continuas sin deformación ni residuos, tres siluetas y descarga. `test_crystal_echo_waves.gd`: 204/204 a 30 y 204/204 a 60. `test_crystal_visual_contract.gd`: 154/154 a 30 y 154/154 a 60, incluidos los 16 portones y el aislamiento de los mundos 2/3/6.
- `test_world_05_routes.gd`: **287/287 a 30 Hz y 290/290 a 60 Hz**. Tres rutas principales completas con entrada física y audio silenciado, llaves, faroles, cierres y acceso a la arena de Amatista. La suite aísla los golpes de fauna; no es una pasada de combate ni una victoria simulada sobre la guardiana.
- [Sonda de vida del atlas en escenas reales](../../../tools/qa/crystal/probe_craft_lifetime.gd): **8/8 en GL**. Se observaron **23, 28 y 35 lienzos** compartiendo exactamente **un recurso de GPU** en 5‑1, 5‑2 y 5‑3; el recurso dejó de estar en caché al cerrar cada escena. En 2‑2 no se cargó (0 lienzos, 0 recursos).
- No se ha jugado en un teléfono físico ni se ha probado con un niño. La compilación APK y el resultado del flujo completo se comprueban aparte en la rama conjunta.

Reproducción desde la raíz, con Godot 4.7.2 y XDG de prueba:

```bash
CRYSTAL_VISUAL_FIXED=1 "$GODOT" --path . --rendering-method gl_compatibility \
  --audio-driver Dummy --fixed-fps 30 --disable-vsync \
  --script res://tools/tests/capture_crystal_visual.gd -- "$OUT"
"$GODOT" --path . --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 30 \
  --script res://tools/qa/crystal/probe_craft_lifetime.gd
for fps in 30 60; do
  for suite in test_crystal_craft_v3 test_crystal_echo_waves test_crystal_visual_contract test_world_05_routes; do
    "$GODOT" --headless --path . --audio-driver Dummy --fixed-fps "$fps" \
      --script "res://tools/tests/$suite.gd" || exit 1
  done
done
```
