# Perfil intermedio · ritmo y cámara

Base `3ba3722`, candidata `f6bfd79`. Godot 4.7.2 Compatibility / Mesa llvmpipe
en Linux x86_64 (AMD EPYC 9V74, 2 hilos de dibujado, 1280 × 720, sin reloj
fijo). Pasadas A1 → B → A2 en la misma máquina, sin otras pruebas pesadas;
27/27 perfiles estáticos y 36/36 de marcha, huellas idénticas antes y después.
No se incluyen aquí cambios posteriores de aviso glacial, válvulas o respiraderos.

Ninguno de los 6130 intervalos quedó en 16,67 ms o menos en este renderer
por software. El 1-2 en marcha mejora respecto a ambas referencias; el
1-3 fijo y la marcha de 8-1 quedan como puntos de diagnóstico, no como
prueba de que el jugador vea una caída en móvil ni de que el coste quede
resuelto globalmente.

## Rendimiento de reloj real, A1 → B → A2

La FPS media y el p95 se calculan sobre cuadros reales y no equivalen a 30/60 de física. Una sonda de marcha compara suelos comunes, no los finales de ruta con distinta solución.

| Fase | p95 A1 / B / A2 ms | FPS media A1 / B / A2 | Drawcalls A1 / B / A2 | Texturas pico MiB |
|---|---:|---:|---:|---:|
| 1-1 | 37.61 / 38.43 / 43.00 | 33.63 / 31.14 / 28.57 | 87.9 / 99.7 / 87.9 | 255.0 / 255.0 / 255.0 |
| 1-2 | 50.20 / 51.11 / 57.90 | 24.55 / 25.11 / 21.29 | 134.0 / 133.2 / 134.0 | 264.9 / 264.9 / 264.9 |
| 1-3 | 43.17 / 52.39 / 46.25 | 28.35 / 24.66 / 27.46 | 120.0 / 122.0 / 120.0 | 267.6 / 267.6 / 267.6 |
| 4-1 | 31.01 / 30.47 / 34.19 | 41.25 / 41.10 / 36.46 | 403.0 / 347.0 / 403.0 | 267.9 / 267.9 / 267.9 |
| 4-2 | 32.07 / 30.64 / 28.58 | 40.87 / 42.46 / 42.57 | 339.0 / 372.0 / 339.0 | 267.9 / 267.9 / 267.9 |
| 4-3 | 36.00 / 34.37 / 27.93 | 35.33 / 39.09 / 42.48 | 461.2 / 503.2 / 461.3 | 267.9 / 267.9 / 267.9 |
| 8-1 | 33.79 / 32.73 / 32.06 | 34.51 / 39.56 / 38.21 | 285.9 / 245.8 / 282.4 | 273.8 / 273.8 / 273.8 |
| 8-2 | 31.55 / 28.50 / 29.59 | 38.71 / 44.95 / 42.24 | 264.5 / 204.6 / 262.9 | 273.1 / 273.1 / 273.1 |
| 8-3 | 34.30 / 33.67 / 38.20 | 36.43 / 39.00 / 35.57 | 412.8 / 323.1 / 413.4 | 278.0 / 278.0 / 278.0 |

- A1 estático: mediana de p95 por sitio 34.30 ms; FPS media mediana 35.33; pico RSS de la sesión 577.4 MiB.

- B estático: mediana de p95 por sitio 33.67 ms; FPS media mediana 39.09; pico RSS de la sesión 580.4 MiB.

- A2 estático: mediana de p95 por sitio 34.19 ms; FPS media mediana 36.46; pico RSS de la sesión 584.7 MiB.

| Fase | p95 marcha A1 / B / A2 (mediana de intentos) | FPS media mediana | s simulados medianos | drawcalls medianas |
|---|---:|---:|---:|---:|
| 1-2 | 68.57 / 44.63 / 50.57 | 23.70 / 26.62 / 24.59 | 3.85 / 3.85 / 3.87 | 111.90 / 111.20 / 111.80 |
| 8-1 | 33.62 / 35.75 / 34.02 | 38.07 / 34.66 / 38.44 | 1.97 / 1.98 / 1.97 | 265.30 / 229.90 / 264.40 |
| 8-2 | 33.35 / 30.90 / 30.65 | 38.51 / 40.54 / 39.48 | 1.98 / 1.98 / 2.00 | 253.00 / 193.00 / 252.30 |
| 8-3 | 33.93 / 33.48 / 32.78 | 38.27 / 37.96 / 37.54 | 1.93 / 1.92 / 1.92 | 397.50 / 302.80 / 396.80 |
