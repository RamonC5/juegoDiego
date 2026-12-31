# Comparativa del render de arena (0.46.1 → 0.46.2)

Godot 4.7.2, Mesa llvmpipe Compatibility, dos hilos, mismo entorno local. 32 procesos separados, orden de base/candidata alternado por mundo y tamaño, 60 presentaciones por proceso (1.920 frames reales, reloj de pared, sin cadencia simulada). Base: árbol exacto de b4af4a6 / #500; candidata: código final de V3. El muestreo se realiza tras 35 presentaciones en la entrada a la arena, **no** mide todos los estados ni toda la pelea con refuerzo vivo. Es una muestra breve y sensible a carga residual del host: no es una certificación de GPU móvil. Memoria estática es la del motor, no el RSS total ni la VRAM del dispositivo.

## 640x360

| Mundo | FPS medio base → V3 | p50 ms base → V3 | p95 ms base → V3 | Δ memoria estática MiB |
|---|---:|---:|---:|---:|
| world_01_boss | 61.76 → 48.67 | 15.81 → 16.75 | 21.98 → 33.27 | +0.82 |
| world_02_boss | 70.10 → 58.46 | 13.51 → 12.56 | 21.23 → 25.38 | +0.03 |
| world_03_boss | 63.33 → 79.14 | 15.77 → 12.98 | 19.94 → 16.82 | +0.78 |
| world_04_boss | 83.95 → 61.86 | 11.67 → 15.81 | 15.63 → 20.91 | +0.76 |
| world_05_boss | 91.67 → 111.55 | 10.55 → 8.77 | 14.79 → 11.79 | +0.76 |
| world_06_boss | 74.21 → 83.31 | 12.80 → 11.48 | 23.41 → 17.38 | +0.73 |
| world_07_boss | 71.69 → 57.15 | 13.93 → 16.20 | 19.29 → 25.32 | +0.53 |
| world_08_boss | 49.18 → 53.03 | 18.09 → 17.24 | 36.96 → 25.23 | +0.56 |

Mediana por mundo: FPS -4.4 %, p95 +2.0 %.

## 1280x720

| Mundo | FPS medio base → V3 | p50 ms base → V3 | p95 ms base → V3 | Δ memoria estática MiB |
|---|---:|---:|---:|---:|
| world_01_boss | 26.02 → 26.35 | 34.65 → 34.75 | 57.08 → 47.20 | +0.82 |
| world_02_boss | 28.80 → 36.48 | 30.72 → 25.97 | 61.91 → 53.64 | +0.03 |
| world_03_boss | 32.30 → 34.36 | 27.26 → 27.38 | 51.03 → 39.15 | +0.77 |
| world_04_boss | 35.54 → 37.32 | 26.97 → 25.12 | 38.58 → 34.75 | +0.77 |
| world_05_boss | 37.24 → 35.15 | 23.74 → 26.81 | 34.00 → 40.46 | +0.77 |
| world_06_boss | 31.38 → 33.55 | 28.10 → 25.72 | 41.37 → 38.58 | +0.73 |
| world_07_boss | 30.75 → 30.39 | 32.08 → 28.38 | 47.85 → 46.74 | +0.55 |
| world_08_boss | 21.57 → 25.71 | 40.29 → 34.92 | 65.39 → 59.72 | +0.56 |

Mediana por mundo: FPS +5.7 %, p95 -9.3 %.

El encuadre más amplio y los nuevos apoyos conservan todo el arte. A tamaño compacto, Bosque, Cielo y Coral requieren observación en un teléfono; sus valores medios de la muestra de software bajan de 60. Volcán también queda por debajo de 60, aunque mejora sobre #500. No rebajar texturas ni quitar geometría sólo para subir la puntuación sintética. La candidata añade menos de 0,85 MiB de memoria estática en estas entradas, y carga los atlas de los ayudantes de forma independiente cuando los llama el jefe.

Datos completos: [JSON](rendimiento-comparado.json). Reproducir con `tools/ci/compare_guardian_v3_renderer.py`, dos checkouts importados y la pantalla GL activa.
