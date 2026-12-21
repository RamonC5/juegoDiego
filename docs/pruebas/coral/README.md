# Costa de Coral · encuentros submarinos

Base de `codex/gameplay-coral` en `origin/main` al iniciar la tarea, `a28a9dd13e999b5662a91a8b0ad5725c68e942b4`. Godot 4.7.2, Linux x86_64. Se verificó el ZIP del motor con `tools/godot-linux-x86_64.sha512`.

## Recorrido con los enemigos activos

| Aventura | Encuentros de ruta | Refugios | Conchas movidas | 30 FPS | 60 FPS | Llaves | Faroles activados | Salud al terminar |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 2-1 | 13 | 5 | 3 | 304,50 s | 304,50 s | 3 | 2 | 2 |
| 2-2 | 17 | 4 | 7 | 268,52 s | 268,52 s | 3 | 2 | 2 |
| 2-3 | 11 | 4 | 8 | 299,37 s | 299,37 s | 3 | 2 | 1 |

La travesía automatizada usa las escenas reales y envía movimiento, brazadas y saltos por los controles virtuales. Cada ruta empieza en la aparición normal. Los tiempos se leen del reloj de la aventura con física normal y fotogramas simulados. Excluyen pausas. Un jugador que explore o aprenda los controles tardará un tiempo diferente. Las fichas conservan los presupuestos de diseño.

En las tres aventuras se congelaron el reloj, las posiciones y los ataques al pausar. Se verificaron la meta con las tres llaves, la colección y las victorias al recargar, y la apertura y carga de la arena de Corazán. En 2-3 se incluye una derrota ante el último tiburón y el reintento desde el segundo farol con las tres llaves. Para comprobar ambos guardados de cada fase por separado, otra instancia empieza cerca de cada farol con dos corazones, cruza el sensor, comprueba que no cura, provoca la derrota y pulsa continuar.

## Qué mirar al jugar

### 2-1 · Trayectoria fija

Las dos conchas y las burbujas delimitan la zona protegida. Tras la señal del pez espada, cambiar de profundidad deja libre su trayectoria. El canal de la primera llave permite repetir el cruce al volver.

![Diego a cubierto ante la estela del pez espada](sword.jpg)

### 2-2 · Ventanas del pecio

La morena adelanta la mandíbula y la medusa abre la campana. Cada una tiene su turno en el ciclo de cinco segundos. La rueda queda protegida y se mantiene el paso inferior y la subida a superficie.

![Diego sale del pecio mientras la medusa abre la campana](jelly.jpg)

### 2-3 · Persecución por la zanja

Las dos persecuciones centrales tienen un refugio intermedio. Hay un ensayo anterior y un último cruce después del segundo farol. Los cuatro chorros permiten ganar altura. Solo el tiburón rompe el arrecife agrietado. La roca no bloquea la vuelta de Diego si falla la maniobra.

![Tiburón al alcance de las aletas de Diego junto al chorro y al arrecife agrietado](shark.jpg)

## Reproducción

Desde la raíz del proyecto con Godot 4.7.2 en PATH.

```bash
godot --headless --import
for fps in 30 60; do
  godot --headless --fixed-fps "$fps" --script tools/tests/test_coral_predators.gd
  godot --headless --fixed-fps "$fps" --script tools/tests/test_coral_crossing.gd
done
python3 .agents/skills/crear-dinamicas-salto-heroes/scripts/validar_dinamicas.py --actual docs/dinamicas/*coral.json docs/niveles/world_02_level_0*.json
python3 -m unittest discover -s .agents/skills/crear-dinamicas-salto-heroes/scripts -p 'test_*.py'
python3 -m unittest discover -s tools/ci -p 'test_android_readiness.py'
```

Por tasa se superaron las 119 comprobaciones de travesía y las 83 de encuentros. La prueba localizada sitúa a Diego en cada zona y aísla a los depredadores de la fauna anterior. Para comprobar el impacto lo mantiene quieto. Para esquivar, vuelve a activar la física y envía dirección de nado. Comprueba los cuatro daños y esquivas, rumbo fijo, carga fuera de cámara, vuelta con llave, alternancia de ventanas, protección, retirada al salir del agua, choque y regreso contra corriente. Las capturas son de encuentros preparados en las escenas reales con Mesa llvmpipe y Compatibility. El entorno Wayland virtual registró avisos de señal 11 al inicializar el renderizado aunque se guardaron las tres imágenes. Las pruebas sin pantalla finalizaron sin esos avisos.

Las 15 suites siguientes sumaron 1638 comprobaciones sin fallos a 60 FPS.

```bash
for suite in coral_aquatic_items coral_ferry_fauna coral_level_01 coral_level_02 coral_level_03 \
  coral_natural_shore coral_ocean_fauna coral_ocean_route coral_rhythm coral_swim \
  coral_swim_guidance coral_wrecks touch_coral_shore campaign_dynamics_contract boss_arsenal; do
  godot --headless --fixed-fps 60 --script "tools/tests/test_${suite}.gd"
done
```

Se validaron las seis fichas v2 y pasaron los 24 tests del comprobador y los 17 de preparación de Android. El ensayo táctil incluye mitades invertidas. Quedan pendientes el uso en Android y Windows reales, la lectura de los avisos en pantallas pequeñas y una primera partida con un jugador de diez años.
