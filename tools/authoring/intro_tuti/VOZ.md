# El nombre de Tuti · voz y continuidad del prólogo

Diego llama a su abuela **Tuti** al preguntar por los faroles, al llegar al puente y al verla en la jaula. Desde 0.46.4 la identificación y la narración muestran exclusivamente «Tuti»; V3 todavía permitía la identificación anterior. Las ocho pistas de 0.46.3 permanecen sin cambios al aplicar V4. Las otras cinco interpretaciones (incluido «¡Sí! Yo enciendo el primero.») son los OGG originales, sin recodificar. No hay un sintetizador en ejecución ni se necesita conexión para oír el cambio.

## Autoría

Las tres retomas son del mismo [modelo de voz sintética en castellano Sharvard medium es_ES](https://huggingface.co/rhasspy/piper-voices/tree/f91ed70ea42ea6cd64ed84e69e1d005dade0b9d7/es/es_ES/sharvard/medium); se mantiene la [atribución original](../../../docs/worlds/prologo-el-farol-de-tuti.md#voces). No se emplearon muestras de voz de personas de la familia. Se sintetizó el vocativo con el contexto de la frase de Diego, registro masculino del modelo ajustado al tono de Diego (≈1,15×). Se sustituyó solo «Abuela» **dentro de la pausa natural original**: después se oye su misma interpretación, con la mezcla igualada. Así no se alteran los gestos ni se retrasan las respuestas de Tuti.

| ID sin cambios | Texto audible y subtítulo | Muestras a 22.050 Hz | Duración | LUFS-I final | Pico real |
|---|---|---:|---:|---:|---:|
| `diego_inicio` | Tuti, ¿por qué encendemos los faroles? | 44.800 | 2,032 s | –19,7 | –2,1 dBTP |
| `diego_puente` | ¡Tuti, desde aquí se ve el último! | 41.269 | 1,872 s | –19,8 | –3,5 dBTP |
| `diego_rescate` | ¡Tuti! ¡Voy a sacarte de ahí! | 34.428 | 1,561 s | –19,7 | –3,2 dBTP |

Las tres pistas históricas medían –19,9 LUFS-I. Mismo número de muestras, Vorbis mono, tasa nominal 50 kb/s. El vídeo de carga contiene el inicio a 0,40 s y el rescate a 29,89 s; el puente es exclusivo del prólogo jugable.

## Regenerar y comprobar

El modelo ONNX y su JSON no se distribuyen en la APK ni en el repositorio. La herramienta verifica las huellas SHA-256 de los dos ficheros de la revisión indicada; lee las interpretaciones iniciales del commit `7254dd3855f9c8976db9c4207cb3747741b0ae5e` y genera la salida **solo** en el directorio indicado. Requiere ese historial (no un clon superficial sin él).

```sh
# Entorno de autoría usado: Python 3.12, piper-tts 1.3.0, onnxruntime 1.32.0, FFmpeg 7.1.6.
python tools/authoring/intro_tuti/retake_vocatives.py \
  --model "$VOCES/es_ES-sharvard-medium.onnx" \
  --config "$VOCES/es_ES-sharvard-medium.onnx.json" --out "$SALIDA"
# Comprobar el audio efectivamente presente en el proyecto y en la película exportada:
python tools/authoring/intro_tuti/check_vocatives.py \
  --movie game/assets/video/intro-diego-tuti.ogv
# Puede añadirse --movie una segunda vez para verificar también el MP4 de revisión.
```

## Verificación realizada

- Dos generaciones independientes en el entorno indicado dieron tres OGG idénticos **byte por byte**. En las tres tomas, la correlación con la antigua es inferior a 0,021 en el vocativo y superior a 0,993 en el resto; las otras cinco pistas son idénticas.
- Transcripción independiente de las pistas decodificadas con Whisper *small* multilingüe (CPU, `es`, beam 4, sin VAD). Con un vocabulario contextual de cuatro nombres («Diego, Tuti, Calderón y Ramón», **sin** facilitar frases), transcribió «Tuti» en los tres clips nuevos y «Abuela»/«Avuela» en los tres antiguos. Sin ese contexto el reconocedor omitió o confundió el nombre en algunas tomas; no es una prueba de escucha humana.
- Se contrastó en cada archivo el **vocativo** aislado con la mezcla definitiva: correlación con «Tuti» en inicio/rescate **0,995 / 0,993 en OGV** y **0,996 / 0,995 en MP4**. Con el antiguo «Abuela» da ≤0,127 en los mismos puntos. El comprobador rechazó la película anterior, aunque sus subtítulos externos ya estuviesen corregidos.
- En Godot 4.7.2, `test_prologue_tuti_dialogue_v3.gd` pasó 37/37 a 30 Hz y 37/37 a 60 Hz: ocho recursos importados, turno de puente, captura que reproduce la pista de rescate y cola que se detiene al salir. Esta verificación no sustituye una escucha en un teléfono físico.
