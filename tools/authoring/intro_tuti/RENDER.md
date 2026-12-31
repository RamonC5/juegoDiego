# Super Diego y los faroles de Tuti · fuentes de la intro

Film narrativo de 34 s, 640×360, 24 fps. Utiliza únicamente sprites, voces,
fondos y música ya publicados en Super Diego. El cuerpo nadando y planeando
se renderiza desde el rig de Diego del juego; los cabos de la vela se anclan
a las posiciones de ambas palmas. No se usaron fotografías de referencia.

Reproducir con Godot 4.7.2 Compatibility (X11/Xvfb con GLX si no hay pantalla),
FFmpeg con libx264/libtheora/libvorbis, Python 3 con Pillow y NumPy, y las
fuentes DejaVu Sans y Serif conforme a las rutas de Debian:

```bash
repo=/ruta/a/juegoDiego
source="$repo/tools/authoring/intro_tuti"
out=/ruta/a/salida
mkdir -p "$out/poses"
godot --headless --path "$repo" --editor --import --quit
SUPER_DIEGO_POSES="$out/poses" godot --path "$repo" --rendering-method gl_compatibility \
  --audio-driver Dummy --script "$source/render_poses.gd" > "$out/poses.log"
python3 "$source/render_intro.py" "$repo" "$out"
```

El MP4 (H.264 + AAC) es la copia de revisión, y el OGV (Theora + Vorbis)
la versión que se reproduce en el juego. La cadena genera también una hoja
de comprobación de encuadres con los gestos y puntos narrativos principales.
El montaje llega a donde Diego ve a Tuti, pero no muestra cómo la libera.

## Revisión 0.46.3

Diego dice «Tuti» en las dos intervenciones de la película; el puente es exclusivo de Mundo 0. El exportador captura 72 poses de Diego y 38 poses/gestos de Nudor y Calderón, con las mallas del juego actual y puntos de agarre por cuadro. Los guardianes de los planos de secuestro ya no usan ilustraciones antiguas. El título narrativo y la duración de 34 s se conservan; el mismo proceso exporta OGV y MP4 de revisión. [Regeneración y comprobación de la voz](VOZ.md).

## Revisión 0.46.4 · marca compartida

La cartela final consulta las claves `title` y `subtitle` del recurso
`game/features/story/tuti_copy.json`, igual que la portada visible.
Representa las dos líneas completas sin el lema anterior. No modifica
poses, mezcla, focos, subtítulos de conversación ni duración (34 s, 816
fotogramas). El OGV decodificado conserva idénticas muestras PCM que 0.46.3.
El MP4 de comprobación y los fotogramas A/B viven en
[la evidencia de copia V4](../../../docs/pruebas/prologo-faroles-v4/copia/).
