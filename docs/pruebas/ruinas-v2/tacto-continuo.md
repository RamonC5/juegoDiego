# Recorrido vivo con gestos mantenidos, no correcciones al píxel

La prueba completa histórica con entrada táctil es imprescindible, pero
un conductor que vuelve a colocar el dedo cada tick no representa bien
una pulsación mantenida. Se ensaya un conductor adicional, no se sustituye
la prueba anterior ni se baja su umbral de >1000 eventos reales.

`test_ruins_coarse_touch_journeys.gd` discretiza la magnitud horizontal
en quintos, mantiene el dedo al conservar dirección/postura, espera al
menos cinco ticks físicos entre cambios normales de magnitud (libera sin
espera al soltar/invertir/cambiar postura), y des-centra las pulsaciones de
Salto por cuatro offsets de hasta 12 px. Todos los contactos pasan por
el HUD clásico, normal o espejo; no asigna eje/acciones virtuales,
posición, salud, invulnerabilidad, llaves ni estados de mecanismo.
Las pruebas de ruta, recogida, pausa, faroles y guardado son las mismas
del recorrido vivo. La cámara no cambia el valor de entrada.

## Primer ensayo sobre checkpoint integrado 5dd0ee6

| Aventura y modo | Comprobaciones | Tiempo simulado | Salud/golpes | Evaluaciones de control/reposiciones reales | Saltos descentrados |
| --- | ---: | ---: | --- | --- | ---: |
| 3-1 normal 60 | 40/40 | 193,57 s | 2/1 | 9756/382 | 51 |
| 3-2 normal 60 | 45/45 | 233,75 s | 1/2 | 9799/408 | 68 |
| 3-3 normal 60 | 47/47 | 255,97 s | 3/0 | 10006/474 | 62 |
| 3-1 espejo alternativo 30 | 42/42 | 199,60 s | 2/1 | 9568/333 | 46 |
| 3-2 espejo alternativo 30 | 46/46 | 241,70 s | 1/2 | 9933/378 | 63 |
| 3-3 espejo alternativo 30 | 48/48 | 259,05 s | 3/0 | 10140/493 | 61 |

Total 268/268, todas las escenas desde spawn hasta victoria, 3 llaves,
2 faroles, colección de ruta principal y persistencia real (las
alternativas omiten cristal nuevo). Daño real, inmunidad máxima 1,2 s
por golpe, cero añadido por el arnés; 3-2 sigue siendo la escena más
exigente, por lo que también se verifica un recorrido prudente aparte.
Las pruebas por fase no afirman acceso a Escaral: la ejecución conjunta
y la prueba normal histórica comprueban el acceso. El checkpoint se
reverifica tras la integración de cambios de fauna, arte y cámara.

```bash
RUINAS_TOUCH_MIRROR=0 RUINAS_ALTERNATE=0 godot --headless --audio-driver Dummy --path . --fixed-fps 60 --script tools/tests/test_ruins_coarse_touch_journeys.gd
RUINAS_TOUCH_MIRROR=1 RUINAS_ALTERNATE=1 godot --headless --audio-driver Dummy --path . --fixed-fps 30 --script tools/tests/test_ruins_coarse_touch_journeys.gd
# Sonda de tolerancia más espaciada, para investigar no imponer aprobación:
RUINAS_COARSE_TICKS=8 RUINAS_SUITE=2 godot --headless --audio-driver Dummy --path . --fixed-fps 60 --script tools/tests/test_ruins_coarse_touch_journeys.gd
```

Esto mide un conductor sintético que mantiene más tiempo sus gestos,
no una persona, un promedio humano ni FPS en hardware real.
