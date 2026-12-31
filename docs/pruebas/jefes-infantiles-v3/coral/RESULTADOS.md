# Corazán V3 · el espigón de bajamar

Se juega al mismo guardián de **Costa de Coral** desde el selector y desde el cierre de aventura. La explanada del faro, dos norayes sólidos, las rampas y los dos rescates laterales son terreno seco. El mar queda en el fondo: no hay piscina, banda de corriente, resolver de brazada ni instrucciones de bucear en el combate. Los saltos y lanzamientos son los mandos normales, no botones nuevos. Las tres aventuras costeras conservan sus propios escenarios de baño.

Las cuatro patas alternan sus grupos por distancia recorrida, con el 67 % del ciclo de cada grupo en apoyo. La pinza rastrea X durante la preparación, se compromete y comprueba su barrido contra la **cara del cuerpo físico**; ni un temporizador ni la proximidad del jugador abren la perla. Hay una exposición por atasco y un impacto por exposición. Se puede pisar la perla desde arriba o recoger y lanzar físicamente un objeto del mundo. En dominio, la argolla recién usada cae contra la piedra; la otra queda erguida. Si Diego insiste en el lado antiguo hay amago y frenada, no otra apertura gratuita.

En ★★ la arena y las conchillas forman un frente bajo que puede saltarse y se deshace al golpear el noray. En ★★★, una concha visible descansa sobre la argolla, avisa y después rueda de vuelta **por el interior** hasta el otro soporte. No continúa por detrás de la roca. El retorno desaparece con la asistencia avanzada. Cáscaro sale de la madriguera durante la recuperación del guardián, con las rampas secas abiertas y sin simultanear la amenaza con la pinza.

## Rutas jugadas con el código de producción

Godot 4.7.2. Las rutas arrancan en la escena normal y no colocan a Diego, no invocan receptores de daño, no cambian la salud ni la máscara y no fuerzan estados. Los tiempos son de **simulación** en esas rutas, no medidas de FPS ni predicciones para un niño. Ambas rutas permiten acabar sin perder un corazón. [Datos completos y fallos históricos identificados](mediciones.json).

| Ruta | ★ | ★★ | ★★★ |
|---|---:|---:|---:|
| Pisotón, 60 Hz, GL 1280×720, dejando pasar a Cáscaro | 31,58 s | 45,40 s | 62,53 s |
| Pisotón, 30 Hz, GL 640×360, pantalla táctil con dos dedos; se pisa al primer Cáscaro | 29,63 s | 43,83 s | 61,17 s |
| Solo conchas recogidas con Acción, 60 Hz | 30,25 s | 43,53 s | 60,08 s |
| Solo conchas recogidas con Acción, 30 Hz | 30,30 s | 43,70 s | 60,63 s |

- **12 victorias**: los tres grados a dos cadencias, tanto por pisotón como por lanzamiento. La ruta pequeña toca la pantalla del juego (★ y ★★★ controles normales, ★★ espejo y movimiento reducido). 3/4/5 segmentos en el HUD, 1/2/3 llamadas genuinas de Cáscaro. En la ruta compacta se derrotó al menos a un ayudante por grado y los demás volvieron a su madriguera.
- En **12.328 pasos de control** de las seis rutas gráficas: **cero pasos de nado** de Diego y **cero pasos sin apoyo** en el sondeo de las patas de Corazán. En la ruta grande: **107/107** checks, en la pequeña **110/110**. Cada ruta de conchas: **27/27**.
- Con los dos colisionadores de noray retirados solo en una prueba negativa, dos cargas no abren la perla y el rival reanuda su ciclo. La sonda adicional de dominio tras un golpe real no permite repetir el escondite agotado: **67/67 a 30 Hz**. Cobertura tras piedra, salto de pinza, daño lateral único, asistencia tras fallos y reintento local en seco: **6/6 a 30 Hz y 6/6 a 60 Hz**.
- Cuatro objetos terrestres reales (concha de abanico, ramita de coral, lámina de nácar y caracola espiral) con sus puestos históricos de premio **12/24/36**, guardado y reposición: **27/27 por cadencia**, tiros de los cuatro con colisión contra el guardián. Los tres básicos permanecen accesibles sin coleccionables. Información de pausa y fichas de munición, dos tamaños de pantalla: **96/96**.
- Regresión de 2-1/2-2/2-3: **157/157** en geometría de surgencias y lecho; **23/23** en nado/brazada y llave; **50/50** en superficie, salida y giro, incluidos el salto y aterrizaje secos del jefe. No se editaron las escenas, fauna, controles de nado ni los datos de las tres aventuras. Esto no es una nueva medición del porcentaje de buceo.
- `test_coral_combat_scope` **no está verde**: **33 de 167** fallos en las instantáneas V9 de campaña. Mismo comando sobre un archivo limpio del commit base `b4af4a6` y la candidata: las 33 etiquetas coinciden, orden incluido. Los dos contratos nuevos del jefe sí pasan. No se retocó la fauna o el agua de campaña ni se relajaron sus aserciones para ocultarlos.

## Capturas reales (no material conceptual)

[Pinza avisada](capturas/corazan-1-aviso-1280x720.webp) · [Argolla y perla](capturas/corazan-1-perla-1280x720.webp) · [Pisotón](capturas/corazan-1-pisoton-1280x720.webp) · [Frente de conchillas](capturas/corazan-2-onda-1280x720.webp) · [Concha de retorno](capturas/corazan-3-retorno-concha-1280x720.webp) · [Victoria](capturas/corazan-3-victoria-1280x720.webp).

[Señal de Cáscaro](capturas/corazan-2-senala-cascaro-640x360.webp) → [madriguera](capturas/corazan-2-cascaro-boca-640x360.webp) → [emergencia](capturas/corazan-2-cascaro-asoma-640x360.webp) → [preparación](capturas/corazan-2-cascaro-prepara-640x360.webp) → [seguimiento](capturas/corazan-2-cascaro-sigue-640x360.webp) → [carrera](capturas/corazan-2-cascaro-carrera-640x360.webp). [Resultado por pisotón](capturas/corazan-2-cascaro-pisado-640x360.webp) y [resultado si se le deja pasar](capturas/corazan-2-cascaro-salida-640x360.webp), en llamadas distintas de la misma partida. [Perla en pantalla compacta](capturas/corazan-3-perla-640x360.webp).

Rescates comunes en esta escena: [reborde izquierdo](../bordes/compacto/02-izq-ledger.webp) y [derecho](../bordes/compacto/02-der-ledger.webp). Las rutas de físicas, cámara y los otros mundos están en la evidencia conjunta. Estas capturas usan Mesa llvmpipe / GL Compatibility; no acreditan velocidad de GPU móvil, ergonomía en un teléfono físico ni una prueba humana infantil.

## Reproducción

```sh
godot --headless --audio-driver Dummy --fixed-fps 60 --script tools/tests/test_corazan_infantil_v2.gd -- --hz=60 --pisar-cascaro
godot --headless --audio-driver Dummy --fixed-fps 30 --script tools/tests/test_corazan_infantil_v2.gd -- --hz=30 --noray-usado
godot --headless --audio-driver Dummy --fixed-fps 30 --script tools/tests/test_corazan_conchas_v3.gd -- --hz=30
godot --headless --audio-driver Dummy --fixed-fps 60 --script tools/tests/test_arsenal_tematico.gd -- --world=2 --ticks=60
CORAZAN_RATE=30 godot --headless --audio-driver Dummy --fixed-fps 30 --script tools/tests/test_corazan_wave_counter.gd
```

Para las capturas, sustituir headless por GL Compatibility con una pantalla real o Xvfb y añadir `--capturas=/ruta`. En 640×360 se usaron `CORAZAN_COMPACT=1`, `--resolution 640x360`, `--dos-pulgares`, `--pisar-cascaro` y `--manual-render`.
