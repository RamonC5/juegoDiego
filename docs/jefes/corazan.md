# Corazán, guardián del faro

**Concepto validado el 12-12-2026:** «Sí, Corazán». Cangrejo acorazado de coral con una gran pinza y una campana de bronce. Escena aparte después de las tres aventuras de Costa de Coral. El encuentro no necesita llaves, colección ni equipo.

## Combate

| Estado | Señal | Resolución |
| --- | --- | --- |
| Pinza | Alza la pinza durante 1,65 s. La sombra fija debajo del lugar del golpe no persigue a Diego. | Salir de la sombra. El golpe dura 0,42 s y después se abre la perla. |
| Ola | La campana se mueve y suena dos veces. El aviso deja tiempo antes de la ola. | Saltar o subir a una roca. La cresta visible cruza el suelo de derecha a izquierda. Después, se abre la perla. |
| Caparazón abierto | Una segunda pose raster revela la perla; se lee también sin sonido. | Lanzar a la parte frontal del cuerpo. Ventana de 4,3 s y máximo un impacto por apertura. |

Primero se enseña cada aviso por separado y luego se alternan con el mismo ritmo. Cuatro impactos para vencer. Se puede lanzar desde el suelo en la estación cercana, sin exigir un salto preciso. Los dos objetos se reponen; caer o perder reinicia solo la arena. No hay daño de contacto ni por los avisos. El jefe no admite pisotón ni un objeto sostenido.

La victoria se registra como `world_02_boss` con el esquema de progreso existente. Conserva la colección y permite rejugar. Ruinas del Sol no se desbloquea hasta que tenga contenido jugable; no se ha añadido una recompensa que altere la economía.

## Evidencia y límites

- `tools/tests/test_corazan.gd`: selector, pausa, HUD a tamaño reducido, evasiones, daño, reintentos, cuatro lanzamientos reales y victoria única.
- `tools/tests/capture_corazan.gd`: apertura y dos avisos con renderizador Compatibility.
- [Ficha de arte](../../art/characters/corazan/character.json) y [prompt](../../art/characters/corazan/prompts.md). Campana sintetizada para este encuentro y ligada al volumen de música.
- No hay medición de primera partida en Android o Windows físicos.
