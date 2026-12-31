# Prólogo de Tuti · 0.46.3

Base #501, commit `34e7fae`, candidata de la PR #27. [Spec](../../specs/gameplay/prologo-tuti-guardianes-v3.md). La petición modifica el prólogo narrativo y la película de carga; no regenera mundos ni cambia la jugabilidad de los ocho jefes. No se fusiona a main.

- Diego dice **«Tuti»** al preguntar por los faroles, al cruzar el puente y al verla en la jaula. Tres OGG retocados mediante el mismo Piper/Sharvard ficticio, manteniendo el resto de cada interpretación y la duración de las muestras; las cinco voces restantes conservan bytes exactos. [Verificación de audio y autoría](../../../tools/authoring/intro_tuti/VOZ.md).
- Los ocho guardianes usan la malla/poses del juego actual. Seis terrestres pisan el perfil; Amatista y Alisol vuelan; las cuerdas acompañan los puntos de agarre. Se conserva puerta, carga, secuestro, reaparición de Tuti y los controles; Calderón también actualizado en la versión abreviada del Bosque. El ancho 4:3 queda resuelto sin alterar el recorrido o la cámara móvil 16:9.
- La película de carga de 34 s se renderizó de nuevo (816 fotogramas, 640×360, 24 FPS, Theora + Vorbis, 4.998.734 bytes). Decodificación íntegra sin errores. [Hoja de fotogramas reales](pelicula-capturas.jpg). Se comprobó de modo independiente que los vocativos de la mezcla de voz a 0,40 s y 29,89 s corresponden a los audios nuevos, no a los anteriores: correlaciones 0,994/0,995 frente a 0,079/0,063 de la versión antigua; [medidas](voz-mezclada.json). La escucha física sigue pendiente.

## Pruebas focales

| Prueba | Resultado |
| --- | --- |
| Diálogo/voz y subtítulo desde el código real | 37/37 a 30 y 60 Hz. |
| Escena del secuestro, ocho identidades, apoyos y agarres | 50/50 a 30 Hz 640×360, 50/50 a 60 Hz 1280×720 y 50/50 a 60 Hz 960×720; [cinco capturas reales](../prologo-guardianes-v3/RESULTADOS.md). |
| Prólogo de principio a fin, tres faroles, secuestro, pista, entrada al Bosque | 36/36 a 30 y 60 Hz físicos con entradas táctiles reales. |
| Marcador narrativo y selector del Mundo 0 | 7/7 y 164/164 a ambas frecuencias. |
| Marcha de Tuti | Cero fallos a ambas frecuencias. |
| Regresión de historia, inicio abreviado y rescate final | 56/56 a 30 y 60 Hz, incluida identidad del Calderón vigente. |
| Película GL real / carga y reproducción / salto / pausa / fin natural / movimiento reducido | 22/22, incluyendo reproducción completa hasta portada. |

Godot 4.7.2. Las capturas son de Compatibility en Mesa llvmpipe y las entradas se reproducen por pruebas; no equivalen a observación de niños, ni certifican FPS o calidad de voz de un dispositivo Android físico. Los binarios y ejecución final de CI se registrarán en la PR.

**Exportación previa de datos Android:** arranque 260/260 desde carpeta vacía y texto/cola/OGG 37/37 sobre el mismo paquete; los bytes OGV coinciden con la película reconstruida. Ambos conjuntos sin fallos. La APK instalable y el ejecutable Windows corresponden después al commit que pasa GitHub Actions.
