# Perfil A/B de rendimiento en el mismo encuadre

Godot 4.7.2 estable, GL Compatibility Mesa llvmpipe 25.0.7/LLVM 19.1.7, Linux x86_64, ventana 1280×720, límite 60 FPS sin fixed-fps, VSync no disponible. Se ejecutaron 60 muestras por mundo en sus primeras fases, con la misma cota/posición de Diego en la meta y centro/escala de cámara de la base. El perfil congela únicamente el proceso de encuadre del nodo principal para comparar el mismo encuadre; la física y el render siguen activos. Otras pruebas de lógica se ejecutaban en la misma máquina, por lo que la latencia y las cargas fluctúan; no equivale a medida móvil ni promete 60 FPS físicos.

| Mundo | Llamadas dibujo mediana A→B | MiB textura activa A→B | ms cuadro mediana A→B | ms p95 A→B | FPS media A→B | FPS mínimo muestra A→B | Carga ms A→B |
|---|---:|---:|---:|---:|---:|---:|---:|
| 1 | 134 → 124 | 251.16 → 265.45 | 18.3 → 18.2 | 28.4 → 28.2 | 49.2 → 49.8 | 13.0 → 19.9 | 2437.5 → 1865.1 |
| 2 | 159 → 150 | 258.17 → 260.42 | 16.7 → 16.2 | 20.4 → 23.1 | 60.1 → 56.7 | 45.3 → 24.2 | 294.7 → 310.2 |
| 3 | 145 → 135 | 261.07 → 263.32 | 16.2 → 16.1 | 21.4 → 20.6 | 60.5 → 59.8 | 35.5 → 37.9 | 620.1 → 654.5 |
| 4 | 308 → 298 | 251.42 → 253.67 | 16.6 → 16.0 | 19.9 → 24.2 | 59.9 → 58.3 | 43.6 → 18.3 | 146.1 → 165.2 |
| 5 | 120 → 111 | 251.42 → 253.67 | 16.7 → 16.3 | 20.1 → 20.0 | 60.0 → 59.9 | 46.6 → 45.4 | 349.7 → 329.2 |
| 6 | 120 → 112 | 251.34 → 255.67 | 16.6 → 16.7 | 18.5 → 19.3 | 57.4 → 60.1 | 13.1 → 41.0 | 269.6 → 276.8 |
| 7 | 277 → 268 | 257.57 → 259.82 | 16.4 → 16.6 | 20.0 → 19.8 | 59.8 → 59.3 | 42.0 → 42.1 | 340.4 → 358.6 |
| 8 | 123 → 112 | 257.44 → 261.78 | 16.4 → 16.5 | 27.3 → 19.6 | 57.6 → 59.8 | 25.0 → 42.3 | 303.5 → 261.8 |

**Resultado reproducible del render:** llamadas medianas agregadas 1386 → 1310 (-5.5 %), ocho encuadres exactamente iguales; la memoria activa aumenta especialmente en la fase con atlas de bisagra. Tras ocho retiros, 2 nodos, 0 huérfanos en ambas versiones; memoria de textura global caliente 241.006 → 241.172 MiB. La comprobación de retorno UI repitió los ocho cambios y la segunda ronda permaneció estable; consultar [retorno al mapa](retorno-mapa.md). No extrapolar un diagnóstico software a modelos de móvil.

Registros [base](profile-ab-base.log) y [candidato](profile-ab-candidate.log); herramienta `tools/tests/profile_exit_gate_assets.gd` con `GATE_PROFILE_SAME_CAMERA=1`.
