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

## Revisión sobre producción congelada, ventana más gruesa

El guion bruto de cinco ticks en espejo del checkpoint `b8155d4`
recibió tres golpes naturales al avanzar sin leer los avisos de 3-2
(hizo las 3 llaves y 2 faroles, pero perdió el último corazón; 130
aserciones, 3 rojas). No suprimimos aquel registro ni rebajamos las
exigencias: se comprueba por separado la estrategia que aprovecha las
señales de combate del propio juego. La dificultad no cambia.
También se detectó una reacción del conductor que volvía hacia atrás
después de esquivar al escarabajo; el contacto de su cuerpo es real.
El nuevo guion lee el aviso y continúa al refugio, evitando retomar un
punto intermedio ya cruzado. Las esquivas no dependen de invulnerabilidad
añadida, teletransporte ni entradas virtuales.

Producción exacta `9783722`, árbol de `game/`
`4c02b98b6e9336b177a382d6794d7c631ddfc4fa`, ensayo conjunto
`22bdf89` con conductor de contrajuego **ocho ticks físicos**.

| Aventura y modo | Tiempo simulado | Salud/golpes | Evaluaciones/reposiciones | Saltos descentrados |
| --- | ---: | --- | --- | ---: |
| 3-1 normal 60 | 194,28 s | 3/0 | 9635/377 | 49 |
| 3-2 normal 60 | 234,03 s | 3/0 | 9604/410 | 59 |
| 3-3 normal 60 | 257,15 s | 3/0 | 10008/465 | 63 |
| 3-1 espejo alternativo 30 | 197,55 s | 3/0 | 9294/324 | 44 |
| 3-2 espejo alternativo 30 | 230,85 s | 3/0 | 9517/371 | 54 |
| 3-3 espejo alternativo 30 | 259,98 s | 3/0 | 10138/487 | 62 |

**140/140 normal + 144/144 espejo, 284/284**. Cada pasada continua
incluye las tres victorias, nueve llaves, seis faroles, pausa y premios
por contacto, persistencia al recargar y entrada al Escaral real
sin simular su victoria. No hubo golpes ni inmunidad en ninguna de las
seis aventuras. La elección alternativa puede omitir el cristal nuevo
y aun así obtiene los tres objetivos necesarios. Tras el ascenso de 3-3
se practica el salto deliberado al sol voluntario y el retorno al apoyo.
Las correcciones de prueba se explican con trazas de contacto y suelo,
no con cambios en la física.

```bash
RUINAS_CAUTIOUS=1 RUINAS_COARSE_TICKS=8 RUINAS_TOUCH_MIRROR=0 RUINAS_ALTERNATE=0 godot --headless --audio-driver Dummy --path . --fixed-fps 60 --script tools/tests/test_ruins_coarse_touch_journeys.gd
RUINAS_CAUTIOUS=1 RUINAS_COARSE_TICKS=8 RUINAS_TOUCH_MIRROR=1 RUINAS_ALTERNATE=1 godot --headless --audio-driver Dummy --path . --fixed-fps 30 --script tools/tests/test_ruins_coarse_touch_journeys.gd
```

Esto contrasta la posibilidad de reconocer un reto justo y practicarlo
con movimientos menos frecuentes, no una partida de una persona.

**Contraste bruto sobre la misma producción congelada**, guion normal
sin contrajuego específico (`f1a988f`): principal 60 **135/135**
(196,67/233,77/257,53 s; salud 1/1/2, impactos 2/2/1), alternativo
espejo 30 **139/139** (200,05/241,70/263,30 s; salud 2/1/2,
impactos 1/2/1), ambos desde spawn, sin inmunidad añadida y con los
mismos objetivos reales. Los controles sostienen el recorrido aun
cuando el conductor no lee los avisos; la estrategia prudente
demuestra el contrajuego que proporciona más margen, no una
reducción del daño ni una desaparición de los malvados.
