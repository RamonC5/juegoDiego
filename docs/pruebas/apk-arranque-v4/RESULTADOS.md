# Incidencia APK #461: arranque incompleto

24/12/2026. APK #461 (e204c54fb056c7578f271e7488eae5fde7d8d990), informe en móvil: ni música, ni movimiento izquierda/derecha, ni HUD superior. **Causa reproducida**: `game/features/levels/campaign_extension.gd` existía en el directorio de desarrollo, pero no estaba versionado. La carga dinámica en `_ready()` de `main.gd:100` devolvía null antes de crear `LevelMusic`, cámara, controles y HUD. La compilación/firmado pasaron sin ejecutar la escena del paquete.

## Reproducción sin archivos de desarrollo

`git archive HEAD` del árbol publicado (2a1b277269f2556c66586a83d23a1856b5e58356), extracción en directorio nuevo, importación de Godot 4.7.2 y arranque de `res://game/boot/main.tscn`:

```
ERROR: Attempt to open script 'res://game/features/levels/campaign_extension.gd' resulted in error 'File not found'.
SCRIPT ERROR: Attempt to call function 'install' in base 'null instance' on a null instance.
          at: _ready (res://game/boot/main.gd:100)
SCRIPT ERROR: Invalid access to property or key 'position' on a base object of type 'Nil'.
          at: _update_camera (res://game/boot/main.gd:230)
```

## Corrección y prevención

- Versionar el controlador V4 íntegro, sin alterar sus dinámicas, y usar `preload` obligatorio en `main.gd`, para que su ausencia falle ya al importar.
- Añadir verificación de empaquetado del controlador y las ocho ampliaciones en `tools/ci/extract_android_levels.py`.
- Añadir una comprobación corta del arranque del **contenido real del APK** (ZIP de `assets/` sin el prefijo Android; `--main-pack`, directorio de trabajo vacío y perfil aislado). No es la suite completa ni la emulación de Android. No se modifican las reglas de ejecución manual de pruebas completas, ni la música, guardado o controles de juego.

## Validación local

Copia separada de `git archive`, con el controlador y el `preload` corregidos, exportada en modo Android (`--export-pack Android`, ZIP de recursos compilados, script_export_mode=2). Desde un directorio vacío y sin recursos del editor se ejecutó `test_packaged_level_boot.gd` con Godot 4.7.2 Headless/Dummy a 60 ticks simulados. **233/233 comprobaciones**, 24 aventuras y 8 guardianes: música del bioma iniciada, cámara, HUD superior, controles, ampliación y HUD de viaje; movimiento táctil de ida/vuelta en aventuras (en Hielo, avance físico y recepción de la entrada de regreso, respetando la inercia deliberada). No se detectaron errores de runtime. Esto comprueba el inicio de los reproductores, no la escucha humana de audio.

El verificador de recursos pasó contra ese ZIP de Android. Se comprobó además la transformación `assets/` a ZIP montable con un envoltorio sintético: **1561 entradas con CRC idéntico**, sin incluir el manifiesto Android. La nueva CI ejecutará la prueba desde el APK real. No se afirma que el ZIP local sea una APK instalable ni que se haya validado en un teléfono físico. No se ejecutó la suite manual completa.
