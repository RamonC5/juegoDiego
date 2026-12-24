# Cuevas de Cristal · Bifurcaciones físicas
Base de campaña `a888b5c`. Godot 4.7.2 Linux Compatibility. El árbol de la copia de referencia `4bd6ffe` es idéntico al de esa base (`git diff 4bd6ffe a888b5c` vacío). Cambios candidatos: tres cámaras extendidas, además de las seis ya implementadas en las tres fases.

## Pruebas focales

El recorrido real abre cada aventura desde el selector, coloca a Diego únicamente en el suelo de entrada al tramo (muestra focal), usa pulsaciones/arrastres de pantalla, confirma el collider de cada repisa, embarca en la geoda por contacto y sale a la reunión en suelo. También regresa por la opción inferior, verifica pausa del transporte y puerta cerrada en ausencia de llaves. Audio silenciado desde el inicio. No se atraviesa el tramo mediante teletransporte.

| Perfil | Comprobaciones | Fauna |
|---|---:|---|
| 60 pasos físicos, 1200×540 | 74/74 | Aislada |
| 30 pasos físicos, 1200×540 | 74/74 | Aislada |
| 60 pasos físicos, 640×360 espejo | 74/74 | Aislada |
| 30 pasos físicos, 640×360 espejo | 74/74 | Aislada |
| 60 pasos físicos, 1200×540 | 77/77 | Viva, sin modificar máscaras, curas o inmunidad |

En la primera ejecución 5-3 quedó con el pie todavía apoyado en el canto de la última repisa al alcanzar la reunión. Se adelantó el final de la repisa, con margen real para el volumen corporal; la misma prueba alcanza ahora suelo y vuelve. No se modificó el collider de Diego ni se añadió un teletransporte. Todos los cruces de las nuevas ramas conservan la vida del personaje.

Repetir con:

```sh
CRISTAL_FORK_TICKS=60 godot --headless --audio-driver Dummy --path . --fixed-fps 60 --script tools/tests/test_crystal_campaign_forks.gd
CRISTAL_FORK_TICKS=30 CRISTAL_TOUCH_COMPACT=1 CRISTAL_TOUCH_MIRROR=1 godot --headless --audio-driver Dummy --path . --fixed-fps 30 --script tools/tests/test_crystal_campaign_forks.gd
CRISTAL_FORK_TICKS=60 CRISTAL_FORK_LIVE=1 godot --headless --audio-driver Dummy --path . --fixed-fps 60 --script tools/tests/test_crystal_campaign_forks.gd
```

## Regresión de la campaña

- `test_crystal_route_variation.gd`: 109/109 comprobaciones, 60 pasos físicos. Conserva las seis cámaras anteriores (ambas ramas, retorno, cristal con ID histórico y recogida por contacto).
- `test_world_05_routes.gd`: 142/142 comprobaciones, 60 pasos físicos, recorrido principal completo con fauna aislada. Tiempos simulados 5-1 175.0 s, 5-2 215.5 s, 5-3 275.5 s. Tres llaves, activación de ambos faroles sin curar, conservación de llaves tras reaparición, mecanismos obligatorios, portón, persistencia de tres victorias y acceso real a Amatista. No son mediciones de una persona ni de rendimiento de dispositivo.
- Manifiestos extraídos de las tres escenas antes/después: mismo conjunto exacto de IDs de coleccionables, tres posiciones de llave, posiciones de faroles, portón, descriptor y ubicación del secreto, y censo de enemigos (11/14/15). Las 74/80/86 piezas opcionales se conservan; los altares y el jefe no se modifican. Las recompensas comunes pueden variar su posición por la nueva geometría, sin nueva pieza ni cambio de ID.

## Arte y cámara

Capturas GL reales con Mesa llvmpipe 4.5: 12 base + 12 candidata, 1280×720 y 640×360 espejo, puntos altos y bajos idénticos. Conservamos seis parejas representativas, a tamaño original, sin alterar el HUD. Revisadas las llegadas a las plataformas altas, las vetas ancladas y las dos alturas visibles desde abajo. La notificación narrativa de Tuti y el aviso inicial de colección son preexistentes; en compacto pueden ocultar momentáneamente parte de la cornisa extrema (no el cuerpo de Diego). No se introduce ningún nuevo aviso en las bifurcaciones ni se cambia el sistema narrativo.

| Fase | Comparación alta (1280×720) | Comparación inferior (640×360) |
|---|---|---|
| 5-1 | [Cornisa de amatista](5-1-1280-alto-AB.webp) | [Dos alturas](5-1-640-bajo-AB.webp) |
| 5-2 | [Geoda diagonal](5-2-1280-alto-AB.webp) | [Cauce y veta](5-2-640-bajo-AB.webp) |
| 5-3 | [Geoda horizontal](5-3-1280-alto-AB.webp) | [Cámara inferior](5-3-640-bajo-AB.webp) |

Para regenerar los encuadres con Godot no headless: `godot --path . --rendering-method gl_compatibility --fixed-fps 60 --script tools/tests/capture_crystal_campaign_forks.gd -- /ruta/resultados`. Ejecutar también el script desde la copia de base.

Se reutilizan los materiales originales 0.45 y los adornos facetados del propio bioma. No hay arte ajeno ni ilustraciones recién generadas, y no se modifica el audio. Pendiente la partida completa con fauna viva por las nuevas ramas, la experiencia humana en dispositivo Android/Windows y la medición de rendimiento real; los pasos fijos validan estabilidad física, no FPS.
