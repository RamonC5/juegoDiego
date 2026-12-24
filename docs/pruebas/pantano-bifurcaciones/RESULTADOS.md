# Pantano · evidencia de rutas alternativas (24-12-2026)

[Spec propia](../../specs/gameplay/06-pantano-bifurcaciones.md) · [contrato común](../../specs/gameplay/bifurcaciones-campana.md). Base `a888b5c`. Solo las tres fases del Pantano; no se ha modificado la IA, el contrapeso, la marea, los controles comunes ni Manglón. No se ha generado música ni se depende del sonido.

## Resultado de implementación

- Se añaden seis decisiones auténticas (dos por fase) sobre los seis cauces ordinarios de la tabla de la spec. Las raíces altas tienen seis cuerpos estáticos unilaterales por sendero, cada borde visible coincide con el cuerpo físico. Entrada/salida están ancladas en las riberas; las cuatro raíces del cauce son escalonadas con alturas/ancho distintos, con raíz ilustrada que se pierde en el agua. No son plataformas de otro bioma. El arte reutiliza `swamp_water_art.gd` y el atlas de raíces/musgo de 0.45 (no se ha generado raster nuevo). `campaign_forks_v1` identifica las dos alternativas reversibles y su reencuentro en cada bifurcación.
- Navegar por la parte de abajo sigue dependiendo del peso real de Diego sobre el tronco: pasos hacia la punta/popas, inmersión, inversión y atraque. Se mantienen los elementos de misión ya existentes, incluyendo amarre de llave, marea y compuerta del raudal/remanso, fuera de los nuevos pasos. La rama alta no duplica ni atraviesa ninguna llave o farol.
- Dos premios por bifurcación reorientan piezas ordinarias existentes: junto a la copa y sobre el cauce, accesibles por contacto durante saltos y navegación respectivamente. Se verifican tanto adquisición como persistencia. Se comparó el roster ordenado de IDs de las escenas antiguas y nuevas: **240/240 exactamente iguales**, SHA-256 del listado `2ce8eed2fd1c03fd6cb55ba6e2885038a11b89cb5f57dc5543b80d51e4cefb9a` en ambas versiones (74/80/86 piezas).
- La cámara compacta conserva la anticipación al agua durante la navegación y ahora toma también los bordes físicos anteriores/siguientes de la copa: en la primera medición de 640×360 había cuatro próximos apoyos con centro bajo la zona visible (4/60). Se añadió una reserva vertical amortiguada para el siguiente descenso, con límite de seguridad para cabeza/HUD y sin alterar posición horizontal, zoom ni lógica de física. En el ensayo final de 30 Hz los 60 centros quedaron dentro del área medida de la pantalla en ambas direcciones.

## Pruebas observadas (Godot 4.7.2, Linux)

| Ensayo | Resultado |
|---|---:|
| `test_swamp_campaign_forks.gd`, 1280×720, 30 Hz de física y render | 225/225 |
| Id., 1280×720, 60 Hz | 225/225 |
| Id., 640×360 clásico espejado, 30 Hz | 225/225 |
| Id., 640×360 clásico espejado, 60 Hz | 225/225 |
| `test_swamp_journey_routes.gd`, 60 FPS estándar, camino de balsa | 92/92 |
| `test_swamp_canopy_journey.gd`, 60 FPS estándar, camino de raíces | 128/128 |
| `test_swamp_camera_preview.gd`, 60 FPS estándar | 29/29 |
| `PANTANO_ROUTE_ALTERNATE=1 test_swamp_canopy_journey.gd`, 60 FPS estándar, raíces y marea/remanso alternativos de 6-2 y 6-3 | 94/94 |

Prueba focal abre la escena auténtica, prepara el inicio **solo antes de cada bifurcación** en su ribera común mediante reaparición de ensayo, y desde allí no mueve ni cambia estados de Diego. En cada cruce de ida/vuelta utiliza `InputEventScreenTouch`/`InputEventScreenDrag` enviados al viewport. Comprueba los seis contactos de suelo de cada rama alta, navegación sobre la balsa real, dirección inversa, mismo reencuentro, colección por contacto, la próxima raíz en pantalla, vida intacta, puertas cerradas y ausencia de activación accidental de Acción. Se aísla fauna exclusivamente para medir la geometría y el acceso; no se afirma que estas pruebas acrediten los ataques activos. La versión normal de navegación completa y la de raíces ejercitan el catálogo, las llaves, faroles, pausa y portón; recargan guardados y abren Manglón sin simular su derrota.

| Fase | Recorrido continuo antiguo por balsa | Continuo por raíces nuevas |
|---|---:|---:|
| 6-1 | 127.72 s | 132.15 s |
| 6-2 | 142.82 s | 146.47 s |
| 6-3 | 148.83 s | 152.78 s |

Tiempo simulado del conductor automático de prueba, no duración de una partida humana. Ambos caminos verifican 3 llaves, 2 faroles, guardado de victoria y salida física; el trayecto de raíces requiere decidir y encadenar saltos y no evita objetivos.

Comandos para reproducir:

```bash
# Pruebas manuales a petición, no al construir el APK.
for hz in 30 60; do
  for compact in 0 1; do
    PANTANO_FORK_HZ=$hz PANTANO_FORK_COMPACT=$compact godot --headless --path . --fixed-fps "$hz" --script tools/tests/test_swamp_campaign_forks.gd
  done
done
godot --headless --path . --fixed-fps 60 --script tools/tests/test_swamp_journey_routes.gd
godot --headless --path . --fixed-fps 60 --script tools/tests/test_swamp_canopy_journey.gd
godot --headless --path . --fixed-fps 60 --script tools/tests/test_swamp_camera_preview.gd
PANTANO_ROUTE_ALTERNATE=1 godot --headless --path . --fixed-fps 60 --script tools/tests/test_swamp_canopy_journey.gd
```

La variante final 60 compact se interrumpió inicialmente por un error de inferencia de tipos temporal en un archivo compartido en otra intervención paralela y se repitió después de corregirse; el resultado de arriba corresponde a la repetición satisfactoria, no al intento interrumpido.

## Comparación gráfica en escena

Render real Compatibility OpenGL 4.5 (Mesa llvmpipe), con pantalla virtual, 1280×720, misma posición de Diego, escena, tiempo desde reaparición y resolución antes/después. Captura base `4bd6ffe` del checkout V9 anterior: el diff con `a888b5c` no cambia escenas ni scripts de Pantano, `ForestStage`, `CampaignStage` ni compositor de colección/ritmo utilizados. Posiciones X de las tres riberas 10339, 1064, 4589; Y=600. Se mantiene la misma cámara en normal. El código de captura nueva es `tools/tests/capture_swamp_campaign_forks.gd`; se guarda el framebuffer real, sin montaje de ilustraciones. Los PNG se convierten a WebP de evidencia conservando 1280×720. Las dos capturas compactas conservan 640×360.

| Fase | Antes | Después: elección desde la ribera | Diego sobre la copa física |
|---|---|---|---|
| 6-1 | [Antes](arte/6-1-antes.webp) | [Después](arte/6-1-despues.webp) | [Raíz](arte/6-1-copa.webp) |
| 6-2 | [Antes](arte/6-2-antes.webp) | [Después](arte/6-2-despues.webp) | [Raíz](arte/6-2-copa.webp) |
| 6-3 | [Antes](arte/6-3-antes.webp) | [Después](arte/6-3-despues.webp) | [Raíz](arte/6-3-copa.webp) |

También se capturó en 640×360 con manos espejadas después de corregir cámara: [arranque](arte/6-3-ribera-compacta.webp) y [contacto en copa](arte/6-3-copa-compacta.webp). El siguiente apoyo se ve, junto al personaje y HUD, sin reducir zoom.

Las capturas muestran madera y musgo integrados con el mangle, sin una segunda interfaz ni flotantes inventados. Las raíces superiores dejan ver el cauce y el embarque desde el arranque. La balsa y amarre conservan su propio material. Los mensajes de historia/recolección visibles ya existían, no se añade tutorial a la bifurcación.

Para reproducir el después en un entorno con pantalla: `PANTANO_CAPTURE_DIR=/tmp/pantano-forks godot --audio-driver Dummy --path . --rendering-method gl_compatibility --fixed-fps 60 --script tools/tests/capture_swamp_campaign_forks.gd`.

## Límites

- No se ejecutó aquí APK, Windows, Android físico ni prueba con un jugador real de diez años. No se mide FPS físico; la prueba fija el tiempo de simulación. No se verifica rendimiento de un dispositivo físico ni comportamiento completo con enemigos activos. Las rutas adicionales reutilizan los materiales y sistemas del juego; no se presenta arte nuevo encargado a ImageGen.
- Las pruebas añadidas son focales/manuales, no obligan a activar pruebas en cada compilación de APK. Integración y CI común a cargo de la revisión de campaña.
