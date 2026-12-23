# Revisión de preparación de ataques de Pantano (23/12)

Base exacta 138ee908; candidato con escalado común y aplicación al mínimo de torpedo y salto de Turbiona. Sin cambio en velocidades, daño, recuperación, física, gracia de agua ni emergencia ambiental 1,24 s.

## Medición física parcial

Godot 4.7.2, escena publicada, actor aislado, adquisición y golpe provocados por el controlador real del juego; ni estado ni temporizador de ataque escritos por el banco. Comparación de tiempo desde la detección de TELL hasta STRIKE, en segundos de frames físicos. 30 Hz, 640×360 táctil espejo; 60 Hz, 1280×720. Sin afirmar rendimiento en teléfono físico.

| Especie | Nominal base → candidato | Real base → candidato 30 Hz | Real base → candidato 60 Hz |
|---|---:|---:|---:|
| Lodolapo | 0,820 → 0,541 | 0,833 → 0,567 | 0,833 → 0,550 |
| Nenúflig | 0,740 → 0,488 | 0,767 → 0,500 | 0,750 → 0,500 |
| Raizanco | 0,920 → 0,607 | 1,033 → 0,767 | 1,033 → 0,667 |

Los seis primeros casos de Lodolapo/Nenúflig y Raizanco a 60 pasaron presupuesto y salud sin daño previo; Raizanco a 30 no pasó la cota observacional original +0,150 s (diferencia medida de 0,1595 s). El banco ajusta esa cota sólo en un tick para cuantización de muestreo; falta repetir el banco tras ese ajuste. No se elimina requisito de salud, ni se cambian las métricas de persecución y escape. El motor y el terreno permanecen reales.

## Limitación de esta sesión

Los demás casos del banco (Cascarisco y Turbiona), la regresión física de trayectoria y la protección de balsa/fango no se certifican con esta ejecución parcial: en el entorno concurrente un proceso Godot fue terminado por el sistema. Las pruebas focales quedan preparadas, incluyendo comprobaciones de gesto, pausa, trayectoria no comprometida, daño, refugios y escape. No ejecutar la suite completa automáticamente. No se ha generado ni validado APK en esta tarea.
