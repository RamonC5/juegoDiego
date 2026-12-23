# Relés solares y portones históricos · segunda revisión

## Por qué cambiarlos

La inspección de las 14 estaciones históricas en las tres escenas reales de `f2a25b4` (Godot 4.7.2, capa física de entorno 1) encontró **6/14 rayos dibujados a través de piedra** desde el espejo al portón distante, a 672–1567 px. 3-1: 1/4; 3-2: 2/5; 3-3: 3/5. El salto activaba incluso la estación obstruida. Las nueve hojas de portón podían quitar el cuerpo completo al iniciar la animación, no al aparecer el hueco. En ensayo independiente la hoja solo subía 2,013 px de sus 1280 cuando la forma ya estaba deshabilitada. No se afirma que un jugador en recorrido normal alcance el portón durante ese intervalo, sí que el estado físico no correspondía al dibujo.

## Decisión de diseño

Los 14 pedales conservan aterrizaje, índices y misma colisión del personaje. El relieve de la placa muestra el salto/aterrizaje y no añade botón. En vez de un rayo remoto gigantesco, cada heliostato tiene emisor, espejo y receptor local anclados al banco real. Optica física traza fuente→espejo, refleja según la normal angular, chequea piedra, y solo tras un giro de 0,17 s y 0,10 s de luz estable concede el ID histórico. El círculo/triángulo/rombo de cada relé corresponde a la marca del portón; la transmisión se entiende por el conducto hacia el sustrato, no por una línea atravesando montículos. La vista del próximo giro es discontinua con contorno contrastado; no es luz real. Si la geometría corta el rayo, no se activa la marca y el pedestal permite otro intento tras 0,65 s. La placa de presión y los promontorios no son nuevos colliders.

Los portones de las tres aventuras trasladan forma y hoja de arenisca juntas en 0,48 s y desactivan la forma solo al terminar. El borde inferior que deja hueco es idéntico al de la forma; no se mueve lateralmente hacia Diego. Marcas de una/dos estaciones visibles también abiertas. La restauración por farol rearma el dibujo y la colisión conjuntamente, sin modificar IDs o formato de guardado.

## Evidencia visual focal (primera pasada v2)

Las imágenes de base y revisión se capturan en la primera estación de 3-3, x1220/y437, mismo tamaño y cámara, al llegar y tras aterrizaje táctil. Son cuadros de Godot Compatibility con el fondo real de juego, no ilustraciones de maqueta. La cámara apunta a (1220,197) en reposo y aproximadamente (1220,196.934) tras el salto en base y candidato. Las capturas son de la pasada focal de relés antes de integrar la nueva composición de capítulos; se añadirán comparativas del árbol integrado por separado.

- [Base antes](heliostatos/base-ready-1280.webp) · [revisión antes](heliostatos/revision-ready-1280.webp).
- [Base activada](heliostatos/base-lit-1280.webp) · [revisión activada](heliostatos/revision-lit-1280.webp).
- [Lectura compacta](heliostatos/revision-ready-640.webp) · [gris](heliostatos/revision-ready-640-gris.webp) · [luz estable compacta](heliostatos/revision-lit-640.webp) · [gris](heliostatos/revision-lit-640-gris.webp).

La revisión elevó la lente respecto a la primera prueba local: el haz se lee por encima de la cabeza, los pedestales pisan el apoyo de la plataforma, los símbolos no dependen del color. La ilustración raster original se mantiene sin deformación; el relieve y la luz se componen a escala de juego. Vista de 640×360 verificada. No se infiere rendimiento de hardware de estas capturas.

## Pruebas

`test_ruins_heliostat_relays.gd` ejercita las 14 estaciones y 9 portones, con salto de pantalla real en disposición normal/espejo, está de pie sin activar, predicción, obstrucción con piedra real (no flag), reintento sin gasto, las dos marcas, muestreo monotónico de dibujo/forma, pausa durante ascenso y recuperación por primer farol. Se aísla fauna en este ensayo focal; rutas vivas y combate se prueban aparte. Se conserva la prueba histórica `test_world_03_routes.gd` con espera acotada tras activar para que compruebe el fin real de la animación, en lugar de exigir colisión instantáneamente retirada.

```bash
for fps in 30 60; do
  for compact in 0 1; do
    RUINAS_RELAY_COMPACT=$compact godot --headless --audio-driver Dummy --path . --fixed-fps "$fps" \
      --script tools/tests/test_ruins_heliostat_relays.gd
  done
  godot --headless --audio-driver Dummy --path . --fixed-fps "$fps" --script tools/tests/test_world_03_routes.gd
done
# Captura visual, requiere pantalla
godot --audio-driver Dummy --rendering-method gl_compatibility --resolution 1280x720 --fixed-fps 60 \
  --path . --script tools/tests/capture_ruins_heliostat_relays.gd -- /ruta/capturas 1280 720
```

La primera prueba histórica tras cambiar la forma confirmó los 14 aterrizajes correctos pero falló las nueve comprobaciones de deshabilitación inmediata. Esperar la animación, conservando las aserciones, las recuperó. La prueba `test_biome_solhielo` a 30 daba tres fallos ajenos en nieve de 4-1/4-2/4-3, reproducidos con las mismas posiciones exactas tanto en base como candidato; a 60 superó 113/113. No se alteró Hielo para ocultarlos.
