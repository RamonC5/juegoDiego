# Bosque v7 — cota de vuelo de Velaluz

Se comprobaron dos plazas reales de 1-1 con terreno, cámara, daño,
colisión y sensor de pisotón originales. Una única colocación con
cápsula libre y suelo antes de adquirir. Después sólo se aplican
mandos de desplazamiento y doble salto; no se consulta el plan de
ataque para dirigir a Diego, no se invoca derrota manual y no se
cambia la salud ni la inmunidad. Para aislar la observación, las
otras criaturas no procesan. Cadencia fijada por el motor 4.7.2.

| Modo | Plaza Velaluz | Cota inicial Y | Cota más alta Y | Ascenso por paso ROAM/TELL | Desplazamiento horizontal | Ascenso de Diego | Vidas al pisar |
|---|---:|---:|---:|---:|---:|---:|---:|
| normal 60 | 16640 | 497,88 | 497,88 | 0,00 | 72,96 | 227,43 | 3 |
| normal 60 | 10620 | 501,81 | 501,81 | 0,00 | 69,78 | 227,43 | 3 |
| táctil espejo 640×360 30 | 16640 | 497,88 | 497,88 | 0,00 | 74,53 | 215,62 | 3 |
| táctil espejo 640×360 30 | 10620 | 501,81 | 501,81 | 0,00 | 70,78 | 215,62 | 3 |

14/14 comprobaciones en ambos modos. Los cuatro saltos derrotan
a la criatura por contacto físico descendente sin perder corazones.
Durante el ascenso hay 43 muestras con visión en normal 60,
y 21 en compacto 30. El enemigo continúa aproximándose en X
pero no busca repetir el ascenso de Diego.

Reproducir:

    godot --headless --path . --fixed-fps 60 --script tools/tests/test_forest_fauna_v7_air_ceiling.gd -- --fps=60
    godot --headless --path . --fixed-fps 30 --script tools/tests/test_forest_fauna_v7_air_ceiling.gd -- --fps=30 --compacto --espejo

No acredita la campaña completa ni pruebas humanas en teléfono.
