# Integración de los portones con fauna v3, avance ilustrado y APK rápido

Bases revisadas: rama de portones 7e5c66b9 y main a499424b.
Se conservaron los 24 portones físicos, el guía de la primera aventura,
los ocho diseños del HUD, la fauna v3 y la cámara de ambos desarrollos.
El panel de pausa describe llaves recogidas e insertadas por separado.
En vista compacta se refuerza la legibilidad de las llaves y el contador
del portón sin modificar los colisionadores ni el umbral de las pruebas.

La huella de fauna del bosque se actualiza exclusivamente por la revisión v3
y los ocho límites territoriales ya aprobados. El probe independiente de main
verifica 61 comprobaciones antes de actualizar la referencia:
los otros 21 niveles y los presupuestos de fauna no cambian.

## Verificación focal local, no suite completa

| Contrato | 30 Hz | 60 Hz |
|---|---:|---:|
| HUD y portones físicos | 288/288 | 288/288 |
| Avance dentro de fase | 440/440 | 440/440 |
| Ámbito fauna del bosque | 719/719 | 719/719 |
| Lectura fauna v3 | 32/32 | 32/32 |
| Inversión de cámara | 134/134 | 134/134 |
| Tuti, objetivos y tutorial | 376/376 | 376/376 |
| Cámara y lectura de portones | 963/963 | 963/963 |

30 capturas de ejecución GL: cinco estados en 1-1, 5-3 y 8-3,
en modo normal y compacto monocromo, espejo y sin sonido; sin fallos
del capturador. Véase [mosaico compacto](fusion/coexistencia.webp).
No equivale a una prueba en un teléfono físico.
El workflow conserva APK firmado automático y suites completas solo
por despacho manual con full_validation=true; contrato estático correcto.
