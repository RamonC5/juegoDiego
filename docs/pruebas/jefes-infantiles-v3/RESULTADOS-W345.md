# Escaral, Ventisquín y Amatista · arenas V3

Candidata sobre la jugabilidad de **#500**. Se mantiene una arena por mundo, con tres grados y 3/4/5 impactos reales por victoria. No se toca ninguna de las aventuras de desplazamiento.

## Lo que cambia al jugar

- **Ruinas.** En el primer ciclo se conserva la joroba de arena, su punto de salida y el dintel permanente. Al llamar a Escarabote asoman surcos y polvo en una boca lateral del suelo, no sobre Diego. En ★★★ se puede leer cuál de las dos cornisas descansa todavía en su apoyo. La otra anuncia la fractura y baja realmente 41/44 px hasta una cota que se puede pisar. La cornisa apoyada desvía la salida del jefe; no atraviesa la piedra. El dintel no cae. Siempre queda un camino de suelo. El ancla de rescate no está debajo de la losa.
- **Hielo.** La nieve exterior empieza antes de los dos cortes. Las franjas visibles entre x=24–361 y x=689–1256 son suelo con la tracción normal de Diego. En ★★, Bolín sale de la nieve y se compromete con un carril. En ★★★ se alternan además dos franjas internas de polvo: el patinaje solo cambia al entrar en la parte realmente pintada que ya tiene agarre. No se derrite bajo un pie apoyado ni frena a Diego de golpe; siguen funcionando su velocidad y aceleración. Se conserva la colisión del patinador con el banco de nieve. No se añade daño al aterrizar.
- **Cristal.** La posición de la geoda real levanta una cresta corta sobre las incrustaciones que atraviesa mientras el eco sale. La cresta deja de ser peligrosa cuando vuelve el eco. Prismín abre una única losa enrasada; se ven la junta y su relieve sin reproducir sonido. En ★★★ dos repisas de geoda nacen del suelo: una responde al eco con un recorrido vertical y la otra queda inmóvil. Amatista baja **junto** a esta última, no debajo. Se puede llegar a la corona desde arriba o lanzar desde abajo. La asistencia mantiene las cornisas en reposo. No se cambia el rompecabezas de la aventura ni el estado de sonido del usuario.

Colisiones/materiales: [control por mundo](../../../game/features/bosses/campaign_boss_early.gd), [superficies y señales](../../../game/features/bosses/early_guardian_routes.gd). Los elementos móviles son cuerpos unidireccionales; el canto renderizado usa la misma transformación que el colisionador. Las zonas de tracción no sobreescriben la velocidad. No hay paredes de sustitución ni nueva interfaz para la ruta.

## Partidas de las nueve variantes

Godot 4.7.2, escenas de producción, acciones de pantalla táctil. A 30 Hz se usan controles espejo, movimiento reducido y 640×360; a 60 Hz, lado normal a 1280×720. No se recolocan actores ni se fuerzan estados/hits en las partidas. Los adversarios y ayudas están activos.

| Guardián | ★ 30 / 60 Hz | ★★ 30 / 60 Hz | ★★★ 30 / 60 Hz |
|---|---:|---:|---:|
| Escaral | 36,23 / 34,85 s | 54,17 / 52,53 s | 70,23 / 69,13 s |
| Ventisquín | 38,20 / 38,25 s | 52,93 / 53,07 s | 67,80 / 67,50 s |
| Amatista | 38,87 / 38,88 s | 55,43 / 56,43 s | 69,60 / 69,18 s |

**144/144 comprobaciones en cada frecuencia**: 18 victorias táctiles; las doce de Ruinas y Cristal acabaron con tres corazones. En Hielo el guion de evasión terminó ★ con dos y ★★/★★★ con uno en ambas frecuencias; no equivalen a rutas perfectas. Incluye segmento único, HUD sin número de segmentos, oportunidad, pérdida real por el ataque, repetición sin golpe automático, pausa y reintento local más accesible. Una repetición independiente con entrada **de teclado a 60 Hz: 144/144**. Estos segundos son tiempo de simulación, no medidas de rendimiento del dispositivo. La regresión independiente de relieve, reflexión de los espejos, cápsulas, pendientes y devolución voluntaria del eco de V2 sigue pasando: **19/19** a 30 Hz y **19/19** a 60 Hz.

### Otro camino genuino: lanzar, pisar un refuerzo y saltar a la corona

En **seis partidas adicionales ★★★** Diego recoge una Tablilla del sol, Bola de nieve o Geoda de amatista con **Acción** y se coloca en el suelo para el primer lanzamiento. Se comprueba no solo la pulsación: el arrojadizo debe comunicar colisión con ese jefe y la apertura haber aceptado el tiro. Los otros cuatro segmentos se ganan por aterrizaje real sobre la corona, cuyo sensor debe emitir exactamente cuatro contactos. En **cada partida** aparecen tres ayudantes: uno termina con pisotón y dos completan su retirada. Se comprueba por la salud a su entrada/salida que al menos una retirada fue sin recibir daño; retirarse no equivale por sí solo a una esquiva limpia. El jefe no pierde un segmento por pisar al ayudante. En Cristal, recoger el primer proyectil en el puesto derecho permite no cruzar el eco llevando la geoda desde el extremo izquierdo. En los tres mundos, la ruta alternativa de esperar y esquivar también gana.

| Ruta combinada | 30 Hz · tiempo / corazones | 60 Hz · tiempo / corazones |
|---|---:|---:|
| Escaral | 66,5 s / 3 | 66,3 s / 3 |
| Ventisquín | 67,5 s / 2 | 67,3 s / 2 |
| Amatista | 65,6 s / 3 | 65,2 s / 3 |

**28/28 comprobaciones a 30 Hz y 28/28 a 60 Hz**, incluyendo las tres victorias por frecuencia y las siguientes sondas de física separadas. Aislamos y fijamos el estado inicial *solo de las sondas*, no de las victorias:

- Rayos físicos comprueban las alturas anterior/nueva de los apoyos (W3 y W5), la otra cara estable, ausencia de un piso invisible, alternancia y relajación con ayuda.
- W4: ensayo en ambas direcciones con entrada desde la pista a **550 px/s**, mantener el eje **0,55 s** y soltarlo. La reducción a 330 px/s al salir del hielo se produce con la aceleración normal. A 30 Hz: reacción 201,5–201,7 px + frenada 17,3; margen hasta el labio, 119,0 izq./350,2 der. A 60 Hz: 195,2 + 20,0; margen, 122,8 / 353,8. La cápsula ocupa 38 px: ambos lados conservan un margen superior a un cuerpo después de frenar. El piso rescatable no interviene en ese cálculo.

### Evidencia gráfica y reproducción

[36 capturas del juego](capturas-w345), seis momentos por jefe, tanto en 640×360 / 30 Hz como en 1280×720 / 60 Hz: invocación, avance del ayudante, elección del soporte, apertura, pisotón del ayudante y contragolpe al guardián. Son fotogramas de las partidas táctiles, no ilustraciones del documento. GL Compatibility con Mesa llvmpipe y una pantalla virtual local. Directorio excluido del proyecto exportado.

Desde un checkout importado con Godot 4.7.2 (`godot` designa el ejecutable):

```sh
godot --headless --path . --fixed-fps 30 -s tools/tests/test_infantil_345.gd -- --physics30 --mirror --compact
godot --headless --path . --fixed-fps 60 -s tools/tests/test_infantil_345.gd
godot --headless --path . --fixed-fps 60 -s tools/tests/test_infantil_345.gd -- --keys
godot --headless --path . --fixed-fps 30 -s tools/tests/test_early_guardian_routes_v3.gd -- --physics30 --mirror --compact
godot --headless --path . --fixed-fps 60 -s tools/tests/test_early_guardian_routes_v3.gd
# Con pantalla real/virtual y GL: ejemplo para ver solo las partidas y guardar sus capturas.
EARLY_ROUTES_CAPTURE=/tmp/fotos-w345 godot --path . --rendering-method gl_compatibility --resolution 1280x720 --fixed-fps 60 -s tools/tests/test_early_guardian_routes_v3.gd -- --play-only
```

Límites: las rutas usan entradas automáticas con conocimiento de la escena. El campo visual de un niño de 5–10 años, la comodidad táctil en un teléfono físico y los FPS de ese aparato requieren comprobación personal. La matriz común de los labios y la exportación se documentan aparte.
