# Portada de Super Diego V1 · comprobación del 24/12/2026

Base: `d9ff56f80cf376bd9ff784c73aed817b86aca671` (APK #442); [spec](../../specs/ui/portada-super-diego-v1.md).

## Comparación real
Capturas de Godot 4.7.2 Compatibility (OpenGL), en el mismo estado/dispositivo lógico y reloj, no maquetas. Retrato original con proporción intacta, apoyado en hierba real del bosque, farol y arco propios; espacios de lectura diferenciados.

| Tamaño | Antes | Nueva portada |
| --- | --- | --- |
| 1280 × 720 | [captura](antes-1280.webp) | [captura](despues-1280x720.webp) |
| 640 × 360 | [captura](antes-640.webp) | [captura](despues-640x360.webp) |
| 1440 × 648 | — | [captura](despues-1440x648.webp) |
| 1024 × 768 | — | [captura](despues-1024x768.webp) |

En 640 × 360, Jugar antes empezaba en y=397 (fuera de pantalla); ahora en y=181,76 y mide 293,12 × 52. Los tres botones y los textos quedan dentro del área segura. Las cuatro capturas nuevas se generaron sin errores de script. Coste gráfico de menú estático: 64 llamadas de dibujo observadas, frente a 38 (1280) o 31 (640) en el avance anterior; no implica una medición de FPS en móvil. El avance decorativo no procesa mientras está oculta la escena de ocho mundos.

## Pruebas focales
- `test_title_v1.gd`: **116/116** a 30 y **116/116** a 60 FPS fijos; cuatro tamaños, área segura, foco, icono/texto, retoque no deformado, alcance, toque auténtico, reposo sin bloquear, preferencia persistente, 8 mundos y vuelta.
- `test_entrance.gd`: **3935/3935** a 60; regresión de entrada y mapa.
- `test_entrance_film.gd` (Compatibility): **21/21**; decodificación real, carga paralela, salto temprano, replay, pausa, nuevo arranque, reducción de movimiento, fallback, reintento.
- Modos CI: 15 pasos automáticos de construcción/integridad y 64 de validación solo manual, Windows manual. El APK comprobará que incluye el retrato importado y ambos scripts nuevos.
- No se ejecutó la suite completa, de acuerdo con la preferencia del usuario. No se ha probado aún el APK en un teléfono físico.
- Generación de nueva ilustración no disponible por cuota 429: se reutiliza el retrato original aprobado y recursos del bosque, sin sustituir el arte por figuras geométricas. No se han añadido música ni voces.
