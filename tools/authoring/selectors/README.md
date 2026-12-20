# Miniaturas de las fases

Las 32 imágenes son escenas del juego, sin HUD, diálogo ni textos de la
interfaz. Los 8 renglones siguen el orden de campaña. Cada renglón contiene
tres aventuras y el jefe; cada celda mide 384 × 172. Los recortes muestran
elementos reales de cada ruta, sin cambiar el contenido jugable.

Con Godot en Compatibility (pantalla o Xvfb) y Pillow:

```bash
godot --headless --path . --editor --import --quit
SUPER_DIEGO_CARD_FRAMES=/tmp/miniaturas godot --path . --rendering-method gl_compatibility \
  --audio-driver Dummy --fixed-fps 60 --script tools/authoring/selectors/capture_phase_cards.gd
python3 tools/authoring/selectors/build_phase_card_atlas.py /tmp/miniaturas \
  game/assets/textures/world_map/phase_cards_v001.webp
```

Pasar un ID, por ejemplo `-- world_02_level_03`, recaptura solo esa escena.
`tools/tests/test_phase_cards.gd` ejercita los ocho selectores en 16:9 y 4:3.
Para generar capturas de la interfaz, ejecútalo con pantalla y con
`SUPER_DIEGO_CARD_MENU_CAPTURE` apuntando a un directorio ya creado.
