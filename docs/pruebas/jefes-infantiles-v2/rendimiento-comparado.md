# Comparativa de presentación de fotogramas (A/B)

Base: `260b028a5e0498e49d005e308623c0bd73dab310`. Se exportó cada revisión en un EXE Windows x64 con PCK embebida y se montó su propio paquete, sin recursos del checkout. Godot 4.7.2, GL Compatibility de escritorio, Xvfb y **llvmpipe (LLVM 19.1.7, 256 bits)**, limitado a dos hilos de render; no es una medida de un terminal Android ni de una GPU dedicada.

Un proceso y perfil vacío por toma. En cada pareja se alternó el orden base / candidato y se invirtió para una segunda réplica. Se descartaron las primeras 35 presentaciones y se cronometraron las 120 siguientes sin simulación de FPS ni captura durante la muestra (7.680 fotogramas medidos). Las cifras son medianas de dos réplicas independientes, no una garantía poblacional. El número de fotogramas es fijo y la escena es jugable; un combate rediseñado no representa exactamente el mismo patrón visual que el anterior.

## 640x360

| Jefe | FPS base | FPS revisión | Cambio | p95 ms base | p95 ms revisión |
|---|---:|---:|---:|---:|---:|
| Nudor | 57.11 | 54.89 | -3.9% | 22.52 | 26.81 |
| Corazán | 65.81 | 58.66 | -10.9% | 20.75 | 27.76 |
| Escaral | 73.25 | 71.40 | -2.5% | 19.98 | 18.96 |
| Ventisquín | 75.95 | 87.87 | +15.7% | 21.98 | 14.68 |
| Amatista | 77.27 | 83.14 | +7.6% | 17.16 | 16.01 |
| Manglón | 74.87 | 70.01 | -6.5% | 18.00 | 22.84 |
| Alisol | 78.40 | 68.33 | -12.8% | 23.79 | 20.89 |
| Calderón | 54.33 | 51.53 | -5.2% | 25.17 | 25.38 |

Mediana de los cambios relativos entre mundos: **-4.5%**. Candidato ≥60 FPS de media: **5/8**; p95 dentro de 16,67 ms: **2/8**.

## 1280x720

| Jefe | FPS base | FPS revisión | Cambio | p95 ms base | p95 ms revisión |
|---|---:|---:|---:|---:|---:|
| Nudor | 25.07 | 24.84 | -1.0% | 51.32 | 54.12 |
| Corazán | 27.26 | 27.27 | +0.0% | 47.28 | 49.24 |
| Escaral | 28.38 | 28.63 | +0.9% | 45.38 | 43.58 |
| Ventisquín | 32.77 | 32.91 | +0.5% | 36.04 | 36.22 |
| Amatista | 33.70 | 35.19 | +4.4% | 38.93 | 37.35 |
| Manglón | 32.15 | 32.96 | +2.5% | 40.97 | 46.17 |
| Alisol | 33.97 | 34.14 | +0.5% | 36.48 | 38.57 |
| Calderón | 27.26 | 29.82 | +9.4% | 45.98 | 41.37 |

Mediana de los cambios relativos entre mundos: **+0.7%**. Candidato ≥60 FPS de media: **0/8**; p95 dentro de 16,67 ms: **0/8**.

## Alcance

Prueba comparativa de los primeros momentos de cada arena; no certifica el resto de una sesión larga ni estabilidad térmica. Validar personalmente en móvil y Windows con GPU nativa antes de concluir que el objetivo de 60 se cumple. No cambiar calidad de los materiales ni ocultar la interfaz para mejorar artificialmente estas cifras.

Base PE (SHA256): `859099c6236b2569ea6c98f09f3e4b6bf17b317789d33bba0a79f5dfeb2b73f4`.
Candidato PE medido (SHA256): `7ba4cf344a20d6f518a84be401973899efb9f8c80586daa40124d2d1ecb77e82`. Los binarios definitivos de distribución tienen sus propios manifiestos.
