# Bosque — preparación ofensiva v6

Comparación con main `138ee908`, misma escena, animal, población focal
aislada, terreno, mandos y presupuesto de salud. Física Godot 4.7.2
a 30/60 Hz, normal y compacto 640×360 con tacto espejo. El conductor
no fuerza la máquina de ataque, las posiciones después de arrancar,
el reloj ni la inmunidad. Mide TELL real hasta STRIKE, espera
recuperación y ejecuta esquiva por mandos.

| Plaza | Base nominal (s) | V6 nominal (s) | Reducción |
|---|---:|---:|---:|
| Lengüín 1-1 x8640 | 0,880 | 0,581 | 34 % |
| Velaluz 1-1 x16640 | 0,950 | 0,627 | 34 % |
| Bananeco adulto 1-1 x9430 | 1,200 | 0,864 | 28 % |
| Avellanín adulto 1-2 x21100 | 1,110 | 0,799 | 28 % |
| Trompiz 1-3 x29360 | 1,020 | 0,673 | 34 % |
| Trompiz gigante 1-3 x32695 | 1,260 | 0,907 | 28 % |
| Lengüín práctica 1-2 x470 | 0,900 | 0,594 | 34 % |

Los siete encuentros verificaron una salida física temprana, gesto
anatómico con pico superior al 99 %, ausencia de compromiso anticipado,
un único ataque, trayectoria no corregida durante STRIKE, recuperación
y esquiva tras compromiso con tres corazones. Los 56 checks focales
válidos pasan en los cuatro modos; referencia 42/56 a 60 Hz
(14 fallos de presupuesto/duración). El prototipo incluía una octava
posición debajo del árbol inicial x1175: no adquiría una oportunidad
de ataque ni en referencia ni en candidato, por lo que se retiró esa
posición de la medición temporal (no de la fauna del juego).
Se conserva la comprobación de Bananeco adulto en rama real.

La suite de persecución V5 a 60 Hz normal antes de ajustar el
instrumento, 99/100. El único fallo fue muestrear la velocidad de
Diego durante retroceso por daño: 230 px/s, no los 210 de marcha;
los criterios de persecución, inversión, visión, ataque comprometido
y territorio pasaron. Esta medición de marcha debe excluir el impulso
de retroceso, pero no relajar el criterio de velocidad enemiga.

Reproducción:

    godot --headless --path . --fixed-fps 30 --script tools/tests/test_forest_fauna_v6_windup.gd -- --fps=30 --compacto --espejo
    godot --headless --path . --fixed-fps 60 --script tools/tests/test_forest_fauna_v6_windup.gd -- --fps=60

No es una evaluación de FPS de un dispositivo ni una prueba humana;
el ritmo de simulación se controla en el ensayo. No se modifican las
protecciones, daño, alcance, física activa, recuperación ni persecución.
