# Bosque Esmeralda · persecución reactiva v4

**Base:** main af227f1eeae420dcd53276200c42d4e3c2598a65, 23/12/2026.
**Motor:** Godot 4.7.2 stable oficial; cadencias fijas de simulación 30/60,
no medición de FPS en un dispositivo. [Contrato específico](../../specs/gameplay/01-bosque-fauna-v2.md) y
[contrato común](../../specs/gameplay/fauna-persecucion-reactiva.md).

## Causa reproducida

Aunque la versión anterior tenía línea de visión, memoria y puntería reactiva,
durante todo RECOVER el cuerpo ejecutaba un retorno automático al origen.
Eso separaba la trayectoria del actor de la situación real de Diego.
La nueva aproximación empieza durante el giro de detección, avanza
con aceleración y frena a distancia útil de su especie. Se conserva
la totalidad del intervalo entre ataques. Tras una pausa física vulnerable
(0,55–0,82 s por talla), las criaturas pueden aproximarse lentamente
durante el resto de la recuperación sin volver a atacar. Velaluz
primero recobra altura en su posición actual y Bananeco permanece dentro
de los extremos y cota de su rama. Si deja de ver a Diego, investiga
el último punto legítimo, agota la memoria y retorna o espera en apoyo
legal. Un nuevo avistamiento no necesita llegar a un extremo de patrulla.
Se conserva la geometría/corte del ataque ya comprometido, los alcances,
la protección de entradas, faroles, portones y transferencias de lianas.
No se modifica el inventario de enemigos, sus cuerpos ni los recursos de nivel.

## Comparación física en escena real

Diego se coloca **una sola vez** sobre suelo verificado y luego usa los
mandos. Se miden coordenadas, velocidad y desplazamiento proyectado
hacia el último objetivo observable durante RECOVER; se excluye el
impulso de una carga/picado ya en STRIKE. No se simulan banderas de
detección ni se fuerzan estados de ataque. Cinco plazas a 60 con entrada
virtual real del controlador:

| Plaza, Diego a izquierda | Base: avance / retirada (px) | v4: avance / retirada (px) |
|---|---:|---:|
| Lengüín 1-1 x8640 | 0 / 0 | 128,6 / 0 |
| Velaluz 1-1 x16640 | 0 / 180,1 | 44,3 / 12,5 |
| Bananeco 1-1 x9430 | 6,0 / 0 | 42,4 / 5,4 |
| Avellanín 1-2 x21100 | 0 / 0 | 124,7 / 0 |
| Trompiz 1-3 x29360 | 0 / 199,1 | 13,0 / 0 |

La retirada menor forma parte del frenado, la distancia útil o el
cambio de sentido del jugador; la métrica exige avance real neto, no un
cambio de mirada. Se repite a ambos lados: Bananeco, por ejemplo, avanza
en el mismo arco autorizado **42 y 67 px**, en dos abordajes distintos
de la copa. Una sola travesía plana por debajo del mono carece de
apoyo y visión continua en esta plaza (raíces/ramas y cambio de cota);
el mono no debe salir de su rama para inventar esa persecución.

En otros cuatro encuentros sobre pasos físicos reales, Diego cambia de
lado con carrera y, cuando hay cuerpo terrestre en el camino, salto
o doble salto real. No se anulan ni pisotón ni daño; la criatura debe
sobrevivir al cambio de lado y mover su cuerpo hacia el nuevo objetivo:

| Especie | Avance en nuevo sentido 30 | Avance en nuevo sentido 60 | 640×360 espejo 30 | 640×360 espejo 60 |
|---|---:|---:|---:|---:|
| Lengüín | 93,8 px | 101,1 px | 38,1 px | 37,2 px |
| Velaluz | 166,3 px | 168,5 px | 166,3 px | 168,5 px |
| Avellanín | 211,5 px | 207,5 px | 190,8 px | 200,2 px |
| Trompiz | 227,9 px | 242,1 px | 202,2 px | 213,3 px |

La prueba nueva sobre la base exacta falla 13 de 86 aserciones a 60.
La corrección las supera sin quitar las aserciones que miden el cuerpo
y su dirección. Un retorno ocasional al origen ya podía coincidir con
Diego: por ello se prueban los dos lados y la inversión, no un ejemplo
aislado. En la plaza adicional Lengüín x8640 se conservan **todos**
los enemigos de la aventura vivos y procesando, sin cambiar máscaras;
se repite la aproximación y recuperación real con las restantes
criaturas presentes.

## Pruebas focales

| Prueba | 30 | 60 |
|---|---:|---:|
| test_forest_fauna_pursuit.gd (1280×720) | 86/86 | 86/86 |
| Mismo test, eventos táctiles y HUD 640×360 espejo | 86/86 | 86/86 |
| test_forest_fauna_v2_decisions.gd, incluidos oclusión, última visión, refugio y fuera de cámara | 334/334 | 334/334 |
| test_forest_fauna_v3_readability.gd, preparación corporal y ataque comprometido | 32/32 | 32/32 |
| test_forest_fauna_v2_vines.gd, ataque y transferencias con todos los enemigos activos | 24/24 | 24/24 |
| test_forest_fauna_v2_crossings.gd, siete barrancos completos con mandos | 43/43 | 43/43 (7/7) |

Además, 86/86 en entrada táctil normal a 1280×720/60. Los siete cruces
de barranco finalizaron con los tres corazones. No se exige que
Diego sea inmortal al perseguirlo en las plazas de combate: los casos
de exposición natural pueden perder un corazón y seguir jugando.
Las pruebas de decisión anteriores conservan la esquiva sin daño.
Los tests de lianas no sólo verifican ausencia de golpes durante el
agarre: exigen que el volador vea realmente al jugador y que pueda
volver a atacar cuando Diego regrese a tierra, sin refugio permanente.
Durante la revisión se detectó una pérdida de visión vertical del ave
cuando cedía el arco de una liana; se corrigió el campo visual aéreo
sin ampliar alcance de picado ni eliminar LOS, y se repitió la prueba
original sin relajarla.

El conductor táctil elige una coordenada realmente libre en la mitad
de movimiento, fuera de los rectángulos de pausa, armario y HUD. Una
coordenada fija sobre el Cuaderno abría la UI a 640×360, bloqueando el
input por pausa normal; esto no era una incapacidad de la IA ni una
pérdida de control en la partida. No se ha cambiado el HUD o los
mandos del usuario para aprobar la prueba. Se sueltan los contactos
y se retiran las escenas con la rutina real de cierre de audio.

Ejemplo reproducible (Godot 4.7.2, desde raíz del proyecto):

    godot --headless --path . --fixed-fps 30 --script tools/tests/test_forest_fauna_pursuit.gd -- --fps=30 --compacto --espejo
    godot --headless --path . --fixed-fps 60 --script tools/tests/test_forest_fauna_pursuit.gd -- --fps=60

La prueba imprime PASO, MEDICION e INVERSION con coordenadas de ambos
cuerpos, acción, percepción, velocidad y corazones, para impedir que
un simple estado CHASE se contabilice como persecución. El código
mantiene muestreo de percepción a 10 Hz, locomoción física con delta,
sin pathfinding general ni consultas de otras especies. El arte,
poses articuladas y origen de ataques aprobados siguen siendo los
existentes. Son comprobaciones en escenas reales del juego mediante
entrada simulada; no equivalen a completar una partida humana en un
teléfono físico ni a certificar rendimiento. Según la orden de Ramón,
las suites completas de GitHub se ejecutan solamente a petición.
