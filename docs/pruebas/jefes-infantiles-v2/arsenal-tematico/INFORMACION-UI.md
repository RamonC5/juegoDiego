# Munición temática en la interfaz real

La información de la arena ahora tiene una primera página ilustrada con el objeto renovable y las tres recompensas del bioma. El icono y nombre proceden de la misma definición que la estación real, no de un catálogo dibujado para la demo. Se ve el estado de cada premio sin gastar coleccionables, y la guía de combate/controles sigue en páginas posteriores. En el resultado de una aventura, Información muestra la ficha correspondiente a esa etapa; entrenamiento, HUD de combate y decisiones de avance intactos. Mandos de navegación de 48+ px.

- [Coral · 640×360](world_02-pausa-640.webp) / [1280×720](world_02-pausa-1280.webp)
- [Ruinas · 640×360](world_03-pausa-640.webp) / [1280×720](world_03-pausa-1280.webp)
- [Volcán · 640×360](world_08-pausa-640.webp) / [1280×720](world_08-pausa-1280.webp)
- [Ficha de resultado 640×360](ruinas-resultado-640.webp) / [1280×720](ruinas-resultado-1280.webp)

Godot 4.7.2, 778/778 comprobaciones por cadencia a 30 y 60: 8 escenas de jefe en 2 resoluciones, cuatro fichas, recursos y nombres, texto dentro de dos líneas y no solapamiento con la navegación; guía anterior continúa accesible y retorno a pausa. Dos sondas del resultado de Ruinas verifican la presentación de una recompensa (no se contabilizan como victorias). GL Compatibility: seis aperturas de pausa y dos resultados renderizados, 316/316 comprobaciones. En el APK físico falta validar la escala en el dispositivo de Ramón.

Repetir: `godot --headless --path . --fixed-fps 30 --script tools/tests/test_guardian_arsenal_ui.gd`; para una captura de juego real, GL Compatibility sin headless, `-- --world=2 --size=640 --capture-dir=res://docs/pruebas/jefes-infantiles-v2/arsenal-tematico`.
