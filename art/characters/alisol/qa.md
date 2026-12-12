# Verificación del atlas 1

- Se inspeccionó la placa original: dos cuerpos a igual escala, talones alineados y un ala sin unión a las poses. El broche solo resulta visible en la segunda pose.
- `validate_sprite.py --frame-width 512 --frame-height 512 --frames 3`: correcto. PNG RGBA de 1536 × 512, márgenes mínimos por celda de 19, 19 y 18 px. Preparación técnica: eliminación del alfa residual 1–7 antes de reescalar; sin redibujar el búho.
- Godot 4.7.2 importó el atlas y arrancó la escena de Alisol en modo headless durante 120 fotogramas, sin fallos de carga o de script. Al cerrar notificó cuatro instancias y dos recursos aún en uso.
- No se declara revisado un ciclo del rig ni probados dispositivos físicos o duración de combate.
