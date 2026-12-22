# Volcán de Obsidiana · tres decisiones sin otro peaje

Base jugada: entrega revisada de PR #12, `3ba37222d58ad880b1bc4e6bffd726f70719c8a5`.
Contrato: [encargo de ritmo](ENCARGO.md), [8 · Volcán](../../specs/gameplay/08-volcan.md)
y [reglas de diseño](../../worlds/ritmo-entre-fases.md). Las coordenadas de
abajo son las del nivel compacto dentro del juego, no las del generador.

## Auditoría antes de cambiar

| Aventura | Orden de cruces en la versión anterior (X del banco izquierdo) | Mayor racha de repetir rueda/palanca + apoyos | Llaves X | Faroles X |
| --- | --- | ---: | --- | --- |
| 8-1 | 13980, 14934, 22080, 24980 (puente final) | 3 | 7120, 17510, 28220 | 8315, 18915 |
| 8-2 | 2970, 5620, 6608, 19772, 25122 (puente y vapor), 30472 | 4 | 9350, 17602, 28662 | 10555, 19107 |
| 8-3 | 3020, 4042, 11470, 22873, 23895, 26323 (aliviadero y puentes), 32073 | 5 | 9600, 18453, 29753 | 10805, 19708 |

«Racha» cuenta consecutivamente el mismo tipo de decisión entre cruces
de lava. No incluye los desplazamientos, faroles y llaves que se
intercalan. Tampoco cuenta el ensayo opcional en suelo firme como otro
peaje. Las chimeneas de 8-2 añaden altura en algunos circuitos, aunque
en la entrega anterior el cruce empieza con la misma activación.

El recorrido de base confirma las tres salidas sin recolocar a Diego:
**113,5 / 124,1 / 129,1 s simulados** tanto a 30 como a 60 FPS fijos, sin
combate. Esta es evidencia del patrón y del alcance, no del tiempo que
tarda un niño en dispositivo físico. Quedan repisas de llave semejantes
entre fases; este cambio no rediseña toda la campaña ni les cambia IDs.

## Qué sustituye cada aventura

| Aventura | Tramo y función anterior | Criterio nuevo y recuperación | Mayor racha tras la sustitución |
| --- | --- | --- | ---: |
| 8-1 | **14934–15619**, segundo refrigerante seguido antes de la llave de la cornisa. | Bajar caminando a una repisa de basalto frío (centro y final y665) o mantener altura entre las cornisas de y551 e y535. La repisa de abajo recoge una caída y permite un salto normal al banco de salida. Se aprende el rescate que después se usa bajo el puente. | 1 |
| 8-2 | **19772–20532**, otro cruce de dos circuitos después del segundo farol. | Elegir el salto inferior sobre la ranura de vapor o pisar una prensa (bandeja y651, salida y482). La bandeja espera al pasajero: el manómetro y el escape avisan antes de mover el cuerpo. Hay firme para volver abajo y rearme físico en el farol. Se practica el cambio de cota antes del pistón cíclico final. | 3 |
| 8-3 | **23895–24650**, quinta válvula antes del aliviadero final. | Cruzar la cornisa superior con saltos o bajar al brazo ya drenado y pasar agachado bajo su dintel sólido. El techo se comparte entre dibujo y colisión; salir devuelve la postura sin otro gesto. Ambas direcciones dejan volver sin una rueda. La sala de válvula, Obsidionte y anclaje final no cambia. | 4 |

Se conservaron las tres llaves, los dos faroles jugables sin curación y
el tercer claro, los puentes basculantes, su atlas y el encuentro de
peso de 8-3, las fases del jefe, los mandos y los espacios de secretos y
tótems. El relevo ocupa la misma extensión y reutiliza su índice de
cruce: no se añade una llave, un guardado ni una especie. Se conserva
el punto de bono de 8-1 entre cornisas (x15276,5/y447), y la derrota al
caer en la lava sigue consumiendo un corazón según la física original.
Las tres zonas nuevas no ponen proyectiles encima de la única repisa de
recuperación. En los tramos restantes se conservan surtidores y avisos.

Las máscaras de roca, el pistón, los cantos y las superficies reutilizan
el arte original del Volcán. No se añaden rótulos ni iconos al escenario.
En 8-3, las costillas traseras ligan el dintel a los apoyos y la sombra
marca el espacio bajo él, sin dibujar un canto transitable donde no hay
colisión. El cambio del encuentro grande de Carbonujo de 8-2 tiene su
propia verificación transversal; no es una etapa extra de la prensa.

## Reproducir la prueba

```bash
for fps in 30 60; do
  godot --headless --path . --fixed-fps "$fps" --script tools/tests/test_volcan_rhythm.gd
  godot --headless --path . --fixed-fps "$fps" --script tools/tests/test_world_08.gd
  SUPER_DIEGO_VOLCAN_ROUTE=alt godot --headless --path . --fixed-fps "$fps" \
    --script tools/tests/test_world_08.gd
done

# Capturas con el render visible. --reducido es opcional.
godot --path . --rendering-method gl_compatibility --resolution 1280x720 \
  --audio-driver Dummy --fixed-fps 60 --script tools/tests/test_volcan_rhythm.gd \
  -- /tmp/volcan-ritmo --reducido

python3 .agents/skills/crear-dinamicas-salto-heroes/scripts/validar_dinamicas.py \
  --actual docs/dinamicas/{descenso_basaltico_resguardo,prensa_de_embarque,cornisa_sobre_cauce_seco,puentes_basculantes_obsidiana}.json \
  docs/niveles/world_08_level_0*.json
```

El recorrido completo parte del inicio, usa entradas normales a ritmo de
física, no recoloca a Diego y mantiene a la fauna aislada para medir los
cruces. Comprueba las tres llaves, dos guardados sin curación, paso frente
al secreto cerrado, meta persistida y acceso a Calderón. Después ensaya
los reintentos de ambos faroles en la escena recargada. Las sondas
colocan a Diego únicamente en el banco anterior para observar las dos
direcciones, contacto y freno del pistón, techo sólido y entrada táctil
normal e invertida; no lo teletransportan al otro banco.

Pendiente de cronometrar una primera partida en móvil físico. La
duración estimada de las fichas y la simulación rápida son medidas
distintas. El criterio 80/20 no se infiere de estas mediciones.

## Evidencia del candidato

[Seis maniobras en las tres escenas reales](volcan-maniobras.webp):
8-1 abajo y regreso alto; 8-2 vapor de aviso y bandeja arriba; 8-3 por
debajo del techo y desde la cornisa. Cada toma nació de los controles y
la física de la escena, y se redujo a 640 × 360 para la lámina. No son
montajes de geometría ni sustituyen la pasada desde el inicio.

| Ruta automatizada, sin fauna activa | 8-1 | 8-2 | 8-3 |
| --- | ---: | ---: | ---: |
| Base 3ba37222d5 | 113,5 s | 124,1 s | 129,1 s |
| Principal a 30 FPS fijos | 112,0 s | 124,6 s | 129,4 s |
| Alternativa a 30 FPS fijos | 112,9 s | 122,9 s | 130,6 s |

A 30 FPS fijos: **38/38** comprobaciones de interacción, **110/110**
del recorrido principal y **110/110** de la alternativa. La entrada
táctil normal e invertida atraviesa la boca de 8-3 con un dedo y sigue
agachada aunque se suelte abajo; al salir, Diego recupera la postura.
`--actual` devuelve **7/7** fichas sin errores. La lámina y esta tabla no
certifican rendimiento, dificultad humana ni APK en teléfono.

## Segunda pasada: dos cámaras, dos decisiones distintas

En el candidato anterior, un solo toque en el banco intermedio podía
bajar **dos cauces** en 8-2 (centros x=6445 y 6451, radios ±38) y al comienzo
de 8-3 (x=3879 y 3885). El recorrido base activó ambas cámaras de 8-3 en
el mismo paso de física (t=14,15 s; Diego en x≈3898). No era solo un
problema de ritmo: las ruedas sugerían un control por cámara que no se
cumplía al jugar.

- **8-2, x6288–6608**: las cuatro ruedas o palancas quedan en
  x6328, x6408, x6488 y x6568. Cada par mira a su propio cauce; el hueco
  central no activa ninguno, y no cambió el área de interacción global.
  Se puede avanzar y volver por las dos cámaras.
- **8-3, x4042–4797, La doble exhalación**: se sustituye la segunda
  rueda por dos respiraderos alternos, con vapor previo y una repisa
  fría y firme en medio. Es posible encadenar la entrada y ambos saltos
  sin esperar, o parar a salvo entre los chorros y seguir. La rueda
  anterior sigue siendo reversible y solo regula su propio cauce.
  La brasa conserva el ID `world_08_level_03/leaf/4162/525`: caminar por
  debajo no la recoge; se alcanza saltando desde la repisa.

[Cuatro capturas de la segunda pasada](volcan-segunda-pasada.webp):
los mandos de 8-2, la entrada de 8-3 y las dos bolas en vuelo mientras
Diego ocupa el refugio. Son escenas ejecutadas en Godot 4.7.2
Compatibility, con la cámara y los mandos de la partida; no hay
carteles de instrucciones superpuestos al escenario.

| Recorrido simulado, sin fauna activa | 8-1 | 8-2 | 8-3 |
| --- | ---: | ---: | ---: |
| Principal a 30 y 60 FPS fijos | 112,0 s | 124,5 s | 131,6 s |
| Alternativo a 30 y 60 FPS fijos | 112,9 s | 122,8 s | 133,0 s |

A **cada** frecuencia, recorrido completo **110/110**,
alternativo **111/111** y sondas de interacción **62/62**. Las sondas
verifican cada mando en ambos lados del control táctil, el hueco neutro,
el regreso sin daño, la pausa durante las dos bolas, la brasa y el
cruce rápido. Además, a 60 FPS fijos: cauce **66/66**, viento y calor
**74/74**, puentes físicos **86/86**. Las tres fichas modificadas pasan
`--actual`. No es un cronometraje de una persona ni una prueba de Android
físico, y las mediciones de rendimiento del primer candidato no se
atribuyen a esta revisión.

### Lectura independiente a 960 × 540

[Cuatro mandos y dos respiraderos en color y gris](volcan-lectura-960.webp).
El banco conserva dos ruedas interiores y dos palancas exteriores separadas; cada tubo
vuelve a la cámara que gobierna. La sonda independiente de tacto normal y espejo pasó
80/80 a ambas cadencias simuladas. El aviso y el refugio se ven sin quedar bajo los
mandos en el encuadre probado. No equivale al juego en móvil físico.

### Lectura en otros lienzos

La misma sonda jugada de mandos, avisos y refugio pasa **19/19** también en
1200 × 540, 1600 × 720 y 1280 × 960 lógicos en Godot Compatibility. Son
lienzos directos de escritorio: se ensaya lo que se ve antes de elegir,
no la latencia táctil ni el recorte de una muesca de teléfono.

```bash
./tools/qa/ritmo/comparacion/renderer.sh "$PWD" /tmp/volcan-1200 volcan-lectura 1200x540
```
