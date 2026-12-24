# Cumbres de Hielo · Bifurcaciones V7 — validación focal

Base `a888b5cda98320cb51771cfc34748ab7e3c86765`; [spec](../../specs/gameplay/04-hielo-bifurcaciones.md). Godot 4.7.2 Linux. La entrada es una instancia del boot real `game/boot/campaign/world_04/level_01.tscn`, 02 y 03. No es una maqueta. Se coloca al jugador en la orilla común de cada tramo para focalizar el ensayo, nunca dentro de la trayectoria.

## Alternativas, contacto y misión

| Aventura | Decisiones nuevas | Pista baja | Espolones altos |
| --- | ---: | --- | --- |
| 4-1 | 2 | Arrastre táctil mantenido, sin saltar al estrato alto | 3 y 3 estratos; contacto de pie, hielo activo y retorno |
| 4-2 | 2 | Arrastre táctil mantenido, sin activar nuevos apoyos | 2 y 3 estratos; contacto de pie, hielo activo y retorno |
| 4-3 | 2 | Arrastre táctil; el valle no activa el derrumbe | 3 y 2 estratos; contacto, fractura, pausa y reconstrucción |

El ensayo alto usa acciones/entrada horizontal del controlador real (no setters de posición intermedios); una pulsación de salto o doble salto según altura, y dirección física para elegir el apoyo. Bajo utiliza `InputEventScreenTouch` y `InputEventScreenDrag` de la interfaz táctil clásica con acción separada. Se aísla exclusivamente la colisión de fauna para medir geometría y la física del propio terreno; no se sustituye el hielo, los carámbanos, el controlador ni los saltos. En ambos itinerarios el jugador vuelve a la pista común y conserva sus corazones. Se prueba además contacto real con la repisa fracturable de 4-3: no se arma desde abajo, el reloj se detiene durante pausa, la colisión desaparece tras el aviso y reaparecer por el sistema de etapa restaura el apoyo. Algún primer contacto al límite de una repisa hizo que un intento anterior a 30 Hz rozase y ralentizase el canto; el acceso se rebajó y el intervalo se corrigió antes de las mediciones finales.

| Ejecución | Aserciones |
| --- | ---: |
| 60 Hz 1280×720 | 46/46 |
| 30 Hz 1280×720 | 46/46 |
| 60 Hz 640×360 espejo | 46/46 |
| 30 Hz 640×360 espejo | 46/46 |
| Total | **184/184** |

El ensayo conserva tres llaves, dos faroles jugables, tres claros físicos, cuatro zonas de nieve y 74/80/86 piezas opcionales. Se recoloca una única pieza `derrape` de cada ventana por su propio ID, después de la distribución histórica, sin sustituir el resto de premios. El test detectó una regresión inicial de distribución del copo de la cresta de 4-1 al reservar los nuevos premios en la selección general. Se corrigió; el ensayo histórico de ritmo vuelve a ser verde. El fondo no incorpora nuevas zonas de frenado ni cambia la posición del suelo.

## Regresiones observadas

- `test_ice_descents.gd`: 19/19.
- `test_ice_banked_routes.gd`: 37/37.
- `test_ice_rhythm_replacements.gd`: 38/38.
- `test_ice_campaign_acceptance.gd`: 106/106 a 60 Hz. Recorrido principal íntegro, tres llaves, ambos guardados probados, puerta atravesada, persistencia y acceso a Ventisquín. Fauna aislada. Duraciones simuladas 83.05/92.33/95.53 s y pico sobre pista 636.5/636.5/620 px/s.
- `test_ice_live_route_v5.gd`: 82/82 a 60 Hz. Regresión del recorrido principal con fauna viva y evasión por controles, no prueba de todas las ramas altas con fauna.

Comandos desde la raíz, con el binario Godot de proyecto y un perfil aislado:

```sh
godot --headless --path . --fixed-fps 60 --script tools/tests/test_ice_forks_v7.gd -- --ticks=60
godot --headless --path . --fixed-fps 30 --script tools/tests/test_ice_forks_v7.gd -- --ticks=30
godot --headless --path . --fixed-fps 60 --script tools/tests/test_ice_forks_v7.gd -- --ticks=60 --compact --mirror
godot --headless --path . --fixed-fps 30 --script tools/tests/test_ice_forks_v7.gd -- --ticks=30 --compact --mirror
godot --headless --path . --fixed-fps 60 --script tools/tests/test_ice_descents.gd
godot --headless --path . --fixed-fps 60 --script tools/tests/test_ice_banked_routes.gd
godot --headless --path . --fixed-fps 60 --script tools/tests/test_ice_rhythm_replacements.gd
godot --headless --path . --fixed-fps 60 --script tools/tests/test_ice_campaign_acceptance.gd
godot --headless --path . --fixed-fps 60 --script tools/tests/test_ice_live_route_v5.gd
```

No se confunde la tasa del simulador con FPS medidos en dispositivos. Quedan fuera de esta prueba focal las partidas completas por todas las combinaciones de bifurcaciones con fauna viva, el rendimiento medido en teléfono real y la verificación Windows. Se ha reutilizado arte ilustrado original (material glaciar de remasterización, perfiles con trazo de contacto y astillas), sin importar imágenes ajenas.


## Comparativa visual real

Render GL Compatibility bajo Xvfb (software), mismos pies de Diego a X3380+120, X3900+120, X4240+120 y Y600, perfil de colección equivalente. Se espera a que caduque la señal inicial de historia. La copia de comparación `4bd6ffe` tiene los archivos de Hielo, su terreno, sus escenas y el controlador de presentación idénticos a `a888b5c` (diff vacío en las rutas pertinentes). Candidata: raíces de la gruta original, borde irregular y textura glaciar sobre la colisión, apoyo superior y pista inferior en el encuadre. En una primera revisión real se detectaron los pilares demasiado simples y se sustituyeron por raíces raster del mundo, evitando bordes de recorte rectos. Se comprobó una primera bifurcación por aventura en ambos formatos; en compacto se ven los dos primeros apoyos elevados y la salida baja sin sumar tutoriales.

| Fase | Antes normal | Después normal | Antes compacto | Después compacto |
| --- | --- | --- | --- | --- |
| 4-1 | [base](4-1-antes-normal.jpg) | [actual](4-1-despues-normal.jpg) | [base](4-1-antes-compact.jpg) | [actual](4-1-despues-compact.jpg) |
| 4-2 | [base](4-2-antes-normal.jpg) | [actual](4-2-despues-normal.jpg) | [base](4-2-antes-compact.jpg) | [actual](4-2-despues-compact.jpg) |
| 4-3 | [base](4-3-antes-normal.jpg) | [actual](4-3-despues-normal.jpg) | [base](4-3-antes-compact.jpg) | [actual](4-3-despues-compact.jpg) |
