# Tuti · nombre, objetivos, voces y película

**Candidata 0.46.4.** Base exacta de esta edición:
`f70bd61358164bc3cb25a8ac48bc4db23378cc62` (especificaciones V4 sobre
la candidata #502). Alcance: apartado de continuidad editorial y audiovisual
de [la spec](../../../specs/gameplay/prologo-y-portada-faroles-tuti-v4.md).

## Qué se ha cambiado

- Fuente común UTF-8: `game/features/story/tuti_copy.json`. Sus cinco claves
  son **Tuti**, **SUPER DIEGO**, **y los faroles de Tuti**, **Rescata a Tuti**
  y **¡Rescata a Tuti!**. Ambos perfiles de exportación incluyen ese JSON
  explícitamente. Se leyó mediante `preload(...).data` en Godot 4.7.2.
- El secuestro emite `order`, `promise`, `trail` por ID, no por el texto
  mostrado. Los tres turnos hablados de Tuti y sus nombres accesibles
  se resuelven desde la misma entrada. Una etiqueta o un evento no
  reconocido no activa la voz.
- Objetivo de fase, pausa (aventura y guardián), mapa, desenlace y
  descripción del guardián conservan sus estados/contadores. El recorrido
  de Pantano 6-3 conserva `pantano_v4_3_vivero-abuela` y la celda
  `pantano_v4_3_vivero-abuela_1`, pero publica «Vivero de Tuti».
- La búsqueda insensible a mayúsculas en scripts y recursos de datos de
  `game/` encuentra **dos** usos antiguos: ambos son el mismo ID interno
  de Pantano. No quedan identificaciones del personaje con ese texto.
  Los informes históricos y casos negativos no son recursos de presentación.
- Las ocho voces y las quince pistas de música OGG siguen siendo
  **byte por byte las de la base**. No fue necesaria otra síntesis de voz.
  Véase [VOZ](../../../../tools/authoring/intro_tuti/VOZ.md) para el origen
  autorizado y la transcripción independiente de las retomas V3.

## Pruebas sobre las escenas reales

Godot 4.7.2; perfiles temporales aislados y física realmente configurada
a 30 o 60 Hz. No se declaran partidas de usuarios físicos.

| Prueba | 30 Hz | 60 Hz | Alcance |
|---|---:|---:|---|
| `test_prologue_tuti_dialogue_v3.gd` | 43/43 | 43/43 | Dos respuestas y pista final de Tuti, los ocho OGG, turnos estables, rechazo de cuatro eventos inválidos, limpieza de cola. |
| `test_tuti_copy_v4.gd` | 40/40 | 40/40 | JUGAR → mapa real sin modo revisión, cuatro estados de perfil persistente, pausa de Pantano 6-3 y Nudor, ID y consumidor real de región. |
| `test_tuti_objectives.gd` | 376/376 | 376/376 | Las 24 aventuras de la campaña, objetivos y pausas, portones físicos de tres llaves, conservación del tutorial de Ramón. |
| Sección `_ending()` de `test_tuti_story.gd` | 17/17 | 17/17 | Abrir final desde mapa, mandos táctiles, abrir dos válvulas, dos parlamentos visibles y nombres accesibles de Tuti, abrazo/créditos, guardar y reintentar sin duplicar. |

El ensayo del Pantano selecciona un tramo real del corredor ya construido
y comprueba `sample().region_name`; no se presenta esa comprobación
como una partida completa de 6-3. El ensayo del desenlace usa un perfil
de prueba en el que los ocho jefes se registran vencidos para llegar a la
escena del rescate. El nombre accesible de una banda de historia se verifica
por su propiedad pública; todavía falta probar TalkBack/Narrador físico.

```sh
godot --headless --audio-driver Dummy --fixed-fps 30 \
  --script tools/tests/test_tuti_copy_v4.gd -- --ticks=30
godot --headless --audio-driver Dummy --fixed-fps 60 \
  --script tools/tests/test_prologue_tuti_dialogue_v3.gd -- --ticks=60
# El test completo del desenlace se conserva y amplía en test_tuti_story.gd.
```

## Película renderizada y decodificada

Reutiliza las mismas 110 poses de autoría (72 de Diego, 38 gestos de Nudor
y Calderón) de #502, cuyos rigs/fuentes no han cambiado en este trabajo.
Se regeneró el montaje entero desde `render_intro.py` usando el JSON
canónico, no superponiendo texto al reproductor. Se mantuvieron el tempo
narrativo, encuadres, música y pistas habladas.

[Fotograma base a 32,6 s](pelicula-32.6-base.png) ·
[Fotograma V4 a 32,6 s](pelicula-32.6.png) ·
[MP4 de revisión completa](intro-diego-tuti.mp4).

| Archivo | Resolución | Fotogramas | Duración | Formato |
|---|---|---:|---:|---|
| OGV del juego | 640×360 | 816 | 34,000 s | Theora/Vorbis |
| MP4 de comprobación | 640×360 | 816 | 34,000 s | H.264/AAC |

Tesseract aplicado a fotogramas decodificados de ambos archivos a 32,10,
32,60 y 33,05 s extrajo el título y el subtítulo canónicos completos.
Aplicado al rótulo antiguo a 32,60 s reconoció la denominación anterior.
Se eliminaron signos de OCR espurios de bordes antes de comparar el texto,
sin cambiar mayúsculas/minúsculas ni normalizar palabras.

El PCM decodificado del OGV (48 kHz, estéreo, s16le) es **idéntico al de
#502, los 6.528.000 bytes**:
`f9f1223bef93147027d2e4e7d75ecca312a9382b844c39311e7f3166bae2b519`.
La identidad incluye música, diálogos ya corregidos y efectos, no solo
metadatos de duración. La huella independiente de las voces V3
(`check_vocatives.py`) también identifica las nuevas marcas de Tuti
correctas en ambos formatos; correlación ≥0,993 frente a ≤0,127 del
vocativo antiguo. Es evidencia instrumental y no una escucha humana.

SHA256 de los archivos renderizados:

- OGV: `4cc856d152c440524e69a28ffb75b2a4879423371f9444db95002b3a87d2ba45`.
- MP4: `73741c6df497e01dd7d9fb6f1aac554c440611bffb2a3d3a9fd618667e5b2b34`.

Comprobador offline reproducible (Git con padre exacto, ffmpeg/ffprobe,
Tesseract): `python tools/authoring/intro_tuti/check_copy_v4.py`.
Lee el recurso, verifica las 23 pistas OGG, los dos formatos, los 816
fotogramas, OCR positivo y negativo, y compara el PCM completo.

## Verificación del paquete final

Exportación de recursos **Windows** (`game-final.zip`, 128.924.210 bytes):
SHA256 `feb8873d5b32c1d4b42cdff49223b22e03702bd1f2cbedae819138197dcd4669`.
Ejecutado con Godot 4.7.2 usando `--main-pack` desde una carpeta vacía,
sin acceso a los archivos fuente del proyecto ni un perfil previo.
Los dos scripts de prueba se invocaron desde fuera del paquete. En el
de copia se incluyó únicamente el auxiliar de limpieza de audio de prueba
para no introducir archivos de autoría en el juego.

| Ensayo sobre el ZIP final | 30 Hz | 60 Hz |
|---|---:|---:|
| Copia Tuti V4 (mapa, pausa y Pantano) | 40/40 | 40/40 |
| Diálogo Tuti V3 (recurso y cola por ID V4) | 43/43 | 43/43 |

**166/166 comprobaciones superadas sobre el paquete final.** Se extrajo
el JSON incluido y coincidió con las cinco claves exactas. Ninguna
ruta `docs/` ni `tools/` forma parte del ZIP. Se compararon los ocho
recursos de voz ya importados (`.oggvorbisstr`) con los de la
exportación de #502: los ocho son idénticos byte a byte. El OGV extraído
del ZIP final coincide con el OGV aprobado de esta revisión; volvió a
superar OCR en las tres marcas, los 816 fotogramas y la comparación
integral del PCM con la candidata anterior. Esta verificación es del
paquete de recursos definitivo ejecutado en el motor local, no una
instalación de la APK en un móvil ni ejecución del EXE en Windows.

## Límite

Las pruebas de este apartado son comprobaciones automáticas con escenas
reales y decodificación de medios, no escucha ni lectura asistida humana.
La exportación final Android/Windows y sus verificaciones se consolidan
en el informe principal. Los fotogramas enlazados son imágenes extraídas
de la película, no maquetas ni capturas de un teléfono.
