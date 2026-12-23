# Portones · propiedad de recursos y retornos reales al mapa

Ensayo independiente durante la integración de `codex/gameplay-portones-final-fase` desde main `74d5c7bd60ec57345044012be9d9acd6fbb8deb7`. Godot 4.7.2, Linux; GL Compatibility, Mesa llvmpipe 25.0.7. No es una partida completa, un APK ni una medición de teléfono: las escenas reales se abren desde tarjeta del mapa y se abandonan mediante pausa del teclado y toque del botón «Mapa de mundos». No se invocan setters de llaves, callbacks privados ni se eliminan escenas desde el conductor. Los logs corresponden a la revisión de integración al realizar la prueba, no prometen el estado de un commit futuro.

## Casos y comprobaciones

1-1 madera/bisagra, 2-2 madera/bisagra, 4-2 hierro/elevación, 5-1 cristal/bisagra original, 6-2 madera/bisagra más herraje hierro, 7-3 hierro/bisagra, 8-1 hierro/elevación y 1-2 hierro/elevación. En GL repetimos exactamente los ocho en el mismo orden para separar calentamiento inicial de crecimiento acumulativo. Cada entrada comprueba el identificador de escena/puerta y la presencia **solo del atlas de bisagra requerido**; al volver, WeakRef de escena, etapa, puerta, arte y cada textura exclusiva muertas, `ResourceLoader.has_cached=false` de los siete raster de portones y del perfil `.tres`; 52 nodos de mapa constantes y cero huérfanos. Los recursos comunes previos del escenario, mapa o scripts pueden permanecer en caché; no se exige borrar texturas compartidas del resto del juego.

| Entorno | Retornos | Comprobaciones | Texturas mapa (MiB), primera ronda | Segunda ronda (ocho muestras) | Vídeo estable (MiB) |
|---|---:|---:|---:|---:|---:|
| Headless 60 | 8 | 185/185 | 0 (sin renderer) | — | 0 |
| GL 640×360 fijo60 | 16 | 369/369 | 229,291→277,555 | 277,554921 cada vuelta | 287,375047 |
| GL 1280×720 fijo60 | 16 | 369/369 | 234,565→282,453 | 282,453359 cada vuelta | 292,273484 |

La primera visita calienta escenarios, scripts y recursos compartidos. GPU/texturas se estabilizan **exactamente** entre las ocho repeticiones siguientes de cada tamaño. RAM estática segunda ronda 640 93,130→93,098 MiB, 1280 92,412→92,380 MiB. No hubo error del motor ni GDScript en estos viajes; único aviso GL: cambio de V-Sync no soportado por el renderer de software. No extrapolar a hardware, ni usar `--fixed-fps` como medición de FPS reales.

[Log headless60](retorno-mapa-headless60.log) · [Log GL 640](retorno-mapa-gl640.log) · [Log GL 1280](retorno-mapa-gl1280.log).

El conductor reproducible ahora verifica explícitamente que `EXIT_GATE_MAP_PROFILE_ROOT` coincide con el padre absoluto del perfil `user://` y que no existe guardado previo. Ejemplo focal CI Linux:

```bash
export XDG_DATA_HOME="$(mktemp -d)"
EXIT_GATE_MAP_PROFILE_ROOT="$XDG_DATA_HOME" godot --headless --audio-driver Dummy --path . --fixed-fps 60 --script tools/tests/test_exit_gate_map_release.gd
```

Para GL, preparar un perfil nuevo **por cada ejecución**, `GATE_MAP_REPEAT=1`, `GATE_MAP_COMPACT=1` para 640×360 (omitir o `0` para 1280×720), `LIBGL_ALWAYS_SOFTWARE=1`, con pantalla virtual Xvfb y `--rendering-method gl_compatibility --audio-driver Dummy`. En Windows emplear `%APPDATA%` temporal vacío como `EXIT_GATE_MAP_PROFILE_ROOT`; la comprobación normaliza separadores y mayúsculas.

## Auditoría estática de autoría y exportación

- 24 perfiles `.tres`, 142 referencias a props repartidas en 32 texturas. Revisión de PNG/WebP original: dimensiones, rectángulos dentro del atlas, límites de alfa medidos y archivos `.import` correctos. Las propiedades altura/mecanismo/hoja/herraje/placa/máscaras coinciden con las maquetas aprobadas.
- Atlas rígidos CC0: 17 poses de madera + 17 de hierro, almohadillado alfa de 2 px y límites de cada pose correctos; hojas cerradas y herrajes convertidos sin pérdida de contenido visible respecto a PNG de autoría. Sus tamaños sin compresión RGBA serían 9,03 y 8,57 MiB respectivamente; el perfil activo solo carga el suyo cuando corresponde. No afirmar memoria del dispositivo a partir de este cálculo.
- 33/33 SHA256 de producción y 176/176 SHA256 de las maquetas/base verificados. Las imágenes/GLB de autoría y scripts de render están fuera del APK por `all_resources` + exclusión `art/*` y `.gdignore`. El comprobador `tools/ci/check_apk_exit_gates.py` debe ejecutarse sobre el paquete APK real del commit final; esta revisión independiente no lo ha probado sobre APK firmado.
