# Cuevas de Cristal · fauna reactiva v5

## V7 — alcance aéreo

Base de la revisión: main `dc6fe60` (V6). Se reduce la separación de
vuelo de Pulsarra y Prismaleta de 105/122 a 55/67 px por encima del
apoyo físico bajo el último punto observado. El techo común corta el
ascenso durante persecución/ataque y la inercia residual; no se cambia
el tamaño ni la tolerancia del sensor de pisotón. La recuperación de
Prismaleta conserva el límite de altura de despegue. El eco de 5-2
atraviesa el vano sin el arco ascendente de 24 px y su percha queda
15 px más baja, para que desde la terraza elevada se pueda alcanzar la
cabeza con un salto completo. La geometría del puente no cambia.

Prueba focal: `tools/tests/test_crystal_air_reachable.gd` carga las
escenas nativas y comprueba saltos y pisotones reales en 5-1, además
del enlace bidireccional del eco, silencioso, con alturas y apoyos
medidos y sin modificar los estados de los enemigos. Resultado final:
**30/30** a 60 Hz, normal 1280×720; **31/31** a 30 Hz, compacto 640×360,
mandos táctiles, espejo y movimiento reducido. Ambos a volumen cero.

| Plaza | Hz | Altura de salto (px) | Ascenso del enemigo (px) | Avance horizontal durante caza (px) | Pisotón / corazones |
|---|---:|---:|---:|---:|---|
| Prismaleta 5-1 #1 | 60 | 130,40 | 0 | 121,43 | real / 3 |
| Pulsarra 5-1 #4 | 60 | 130,40 | 0 | 92,98 | real / 3 |
| Prismaleta 5-1 #1 | 30 | 124,73 | 0 | 128,61 | real / 3 |
| Pulsarra 5-1 #4 | 30 | 124,73 | 0 | 103,79 | real / 3 |

El intento inicial de Pulsarra desde -175 px sí recibió daño por
apurar mal la ventana de salto; se corrigió el punto de inicio del
jugador a -135 px en ambos modos, sin tocar su IA ni inmunidad durante
la maniobra. Verifica una oportunidad aprovechable de pisotón, no una
victoria automática. La Prismaleta de eco #4 de 5-2 pasa de
`(7260.4,400.0)` a `(7260.4,415.0)` sin cambiar patrulla ni índice.
Ambos sentidos cruzan sin subir; se fija la placa elevada por contacto,
la cota de la percha es alcanzable desde la terraza superior y se
recorren los cinco apoyos en ambos sentidos con tres corazones. Se
verifica pausa, rearme y que el puente sigue funcionando si se derrota
la Prismaleta. La prueba compacta registra 1032 eventos táctiles, sin
eje virtual ni acciones virtuales durante el recorrido del eco.
Simulación headless en Godot 4.7.2, no prueba de un teléfono físico.

Referencia negativa: main `1abda893` (#434), árbol `7ca08793`.
Candidato: revisión de W5 que opta al motor reactivo del contrato v5,
sin cambios de geometría, imágenes, índices de plaza ni jefes.
Godot 4.7.2 Linux x86_64; simulación headless, no prueba humana ni teléfono físico.

## Medición antes/después, escenas reales

Mismas plazas, todos los demás enemigos activos, Diego colocado sobre
superficie real para iniciar el ensayo. No se escriben coordenadas de enemigos,
estados, máscaras, temporizadores ni salud durante las maniobras. La partida
se reinicia entre ensayos, sin inmunidad añadida. Eje al 100%, 210 px/s de marcha
y 330 px/s de carrera realmente medidos. 50 ticks de preparación = 0,833 s
a 60 Hz. `probe_crystal_reactive_baseline.gd` se ejecuta en el árbol de
referencia, independiente de propiedades nuevas: **10/10 TELL = 0 px, 0 px/s**.
La matriz candidata incluye estos casos y exige movimiento real.

| Especie / plaza | Pico patrulla horizontal real (px/s) | Antes TELL marcha/carrera (px) | Ahora TELL marcha/carrera (px) | Pico TELL marcha/carrera (px/s) |
|---|---:|---:|---:|---:|
| Geodín 5-1 #2 | 112,7 | 0 / 0 | 159,3 / 181,6 | 298,9 / 305,0 |
| Prismaleta 5-1 #1 | 25,1 (*) | 0 / 0 | 165,3 / 216,6 | 256,6 / 320,0 |
| Pulsarra 5-1 #4 | 6,8 | 0 / 0 | 137,5 / 154,1 | 248,0 / 248,0 |
| Resonajo 5-2 #6 | 80,0 | 0 / 0 | 158,8 / 179,7 | 270,0 / 270,0 |
| Esquirlín 5-3 #4 | 73,9 | 0 / 0 | 156,2 / 172,4 | 285,0 / 285,0 |

(*) Prismaleta #1 emerge de una veta; su patrulla se mide además en #3,
una plaza nativa sin animación de entrada, para no contar un enemigo aún
oculto como velocidad cero. La comparación TELL antes/después usa #1.

- **Caza real:** 0,833 s de visión en los diez ensayos; el origen de la
  futura acometida cambia con Diego. Apoyos reales y ninguna mordida,
  rayo, esquirla, arco o círculo antes de emitir. Correr 1,05 s más allá
  de la medición lleva a Diego ~595 px desde su punto inicial, con
  tres corazones intactos en las cinco especies. Geodín, Prismaleta y
  Resonajo efectivamente ejecutan un golpe; Pulsarra y Esquirlín siguen
  intentando aproximarse, sin forzar un ataque fuera de alcance.
- **Inversión:** Prismaleta pasa de mirar a derecha a perseguir a izquierda
  después de atravesar Diego por debajo; 51,5 px hacia izquierda todavía
  en TELL a 60 Hz, con 3 corazones.
- **Pérdida de LOS:** Prismaleta #3 (5-1) ve al jugador hasta que la piedra
  de las repisas interviene. Ejemplo a 60 Hz: criatura (18701,590), Diego
  (18875,600), último centro observado (18842,556). Se conserva esa
  observación mientras hay memoria; no se actualiza atravesando piedra,
  no daña y retoma descanso/búsqueda. Mover la cámara temporalmente
  tampoco borra la caza físicamente legítima; no autoriza daño invisible.
- **Compromiso:** sin trayectorias precalculadas en TELL. El itinerario de
  la embestida surge de origen y apoyos actuales y queda estable
  durante STRIKE. Resonajo mantiene dos velocidades y emisiones
  espaciadas, no se reorienta mágicamente. Pulsarra emite onda desde su
  posición al actuar; escapar de la onda ya emitida supera 110 px y
  conserva tres corazones. Se prueba además contacto estacionario real
  separado para las cinco especies: todas quitan exactamente un corazón
  cuando Diego no esquiva, a 30 y 60 Hz. Pausa y recuperación conservan
  el reloj y limpian los efectos.
- **Eco 5-2:** Prismaleta de la onda inferior es una plaza guionada ligada
  al puente real, no una caza ordinaria. Ida y vuelta físicas con toda la
  fauna activa, receptor elevado fijado
  por pisada, dos notas sin duplicar el cruce, pausa y restablecimiento
  sin solicitud de vuelo residual. El carril se comprueba al salir,
  no se anuncia por una interfaz.

## Correcciones reveladas por la ruta viva

1. Pulsarra descendía al mismo espacio que la cápsula de Diego y podía
   bloquear el pasillo. Ahora conserva altura/espacio de salida por debajo
   y se acerca en X para que el pulso siga teniendo alcance efectivo.
2. Prismaleta mantiene altura de planeo y pequeña separación horizontal,
   por tanto puede cambiar de lado en plena preparación sin retroceder
   indefinidamente ante la llegada de Diego.
3. En las losas de las estaciones y peldaños de mecanismos obligatorios
   la fauna que perseguía hasta detenerse encima podía bloquear el
   contacto físico requerido. Se reservan los volúmenes del puzle
   calculados desde los apoyos y las losas originales (cacheados una vez).
   No hay inmunidad de jugador: se restringen nuevas persecuciones y
   entrada del cuerpo, no el daño físico de proyectiles ya emitidos.
   Los pasillos de combate y los peligros de escenario quedan activos.

## Matriz focal

| Prueba | Física | Vista / entrada | Resultado |
|---|---:|---|---:|
| `test_crystal_reactive_pursuit.gd` | 30 | 1280×720 | 155/155 |
| `test_crystal_reactive_pursuit.gd` | 60 | 1280×720 | 155/155 |
| `test_crystal_reactive_pursuit.gd` | 30 | 640×360, espejo, movimiento reducido, eco táctil | 156/156 |
| `test_crystal_reactive_pursuit.gd` | 60 | 640×360, espejo, movimiento reducido, eco táctil | 156/156 |
| `test_crystal_fauna_safety.gd` | 60 | 1280×720 | 148/148 |
| `test_crystal_fauna_safety.gd` | 30 | 640×360, espejo táctil y reducido | 149/149 |
| `test_crystal_touch_routes.gd` | 60 | 1200×540, clásico, Master silenciado | 142/142 |
| `test_crystal_touch_routes.gd` | 60 | 640×360, clásico espejo, Master silenciado | 142/142 |

La ruta de campaña, con las 40 plazas y colisiones activas, verifica las
tres llaves y dos faroles por fase, secuencias por contacto, recepción de
puentes, variantes de ruta, portones, persistencia y acceso a la arena
(sin simular la victoria del jefe). Resultado normal:

| Aventura | Tiempo simulado (s) | Corazones al llegar | Golpes reales | Evasiones del conductor | Eventos táctiles automatizados |
|---|---:|---:|---:|---:|---:|
| 5-1 | 174,1 | 3 | 0 | 6 | 25.098 |
| 5-2 | 215,0 | 1 | 2 | 10 | 29.902 |
| 5-3 | 275,5 | 3 | 0 | 10 | 35.013 |

En la pasada compacta espejo los tiempos y vidas finales son idénticos
(25.086, 29.878 y 34.965 eventos táctiles respectivamente).
No se cura ni altera máscaras; la inmunidad de 1,2 s que aparece en 5-2
es la normal tras recibir un golpe, no una protección de ensayo. Esta es
una ruta de pruebas automatizada, no una medición de duración humana ni
la garantía de dificultad exacta de un niño de diez años.

## Reproducción

```bash
# En checkout del candidato (Godot 4.7.2):
for hz in 30 60; do
  godot --headless --path . --fixed-fps "$hz" \
    --script res://tools/tests/test_crystal_reactive_pursuit.gd -- --ticks="$hz"
  CRYSTAL_FAUNA_COMPACT=1 CRYSTAL_FAUNA_TOUCH=1 CRYSTAL_FAUNA_MIRROR=1 CRYSTAL_FAUNA_REDUCED=1 \
    godot --headless --path . --fixed-fps "$hz" \
    --script res://tools/tests/test_crystal_reactive_pursuit.gd -- --ticks="$hz"
done
godot --headless --path . --fixed-fps 60 \
  --script res://tools/tests/test_crystal_fauna_safety.gd -- --ticks=60
CRYSTAL_FAUNA_COMPACT=1 CRYSTAL_FAUNA_TOUCH=1 CRYSTAL_FAUNA_MIRROR=1 CRYSTAL_FAUNA_REDUCED=1 \
  godot --headless --path . --fixed-fps 30 \
  --script res://tools/tests/test_crystal_fauna_safety.gd -- --ticks=30
godot --headless --path . --fixed-fps 60 --script res://tools/tests/test_crystal_touch_routes.gd
CRISTAL_TOUCH_COMPACT=1 CRISTAL_TOUCH_MIRROR=1 \
  godot --headless --path . --fixed-fps 60 --script res://tools/tests/test_crystal_touch_routes.gd
# Compárese con el checkout exacto #434 usando el script absoluto de la sonda:
godot --headless --path /checkout/referencia --fixed-fps 60 \
  --script /checkout/candidato/tools/tests/probe_crystal_reactive_baseline.gd
```

La prueba v5 y la de seguridad fijan explícitamente
`Engine.physics_ticks_per_second` desde `--ticks`; no se confunde el
límite de render con frecuencia de física. La ruta completa se ejecutó
a física y render 60. No se ejecutó CI completa ni se publicó una APK
en esta revisión aislada. Quedan prueba humana, GPU de móvil real y
valoración visual subjetiva; el arte existente de la remasterización
se conserva y no se declaran capturas comparativas inexistentes.
# V6 — tiempo de carga reducido

Referencia exacta: `138ee908ee65ed58661276640d34cc982eee27a9`.
Prueba física focal `tools/tests/test_crystal_shortened_windup.gd`, con
la escena nativa, 60 Hz, 1280×720, sin escribir salud/estados de IA.
Resultado verificado: **32/32**. Tiempo de salida medido desde el primer
TELL observado, en segundos (incluye el paso de física):

| Plaza | Duración configurada | Tiempo físico |
|---|---:|---:|
| Geodín 5-1 #2 | 0,6468 | 0,650 |
| Prismaleta 5-1 #1 | 0,6930 | 0,700 |
| Pulsarra 5-1 #4 | 0,6468 | 0,650 |
| Geodín mediano 5-1 #5 | 0,7458 | 0,750 |
| Resonajo 5-2 #6 | 0,6468 | 0,650 |
| Geodín gigante 5-2 #1 | 0,7200 | 0,733 |
| Prismaleta de eco 5-2 #4 | 0,7986 | 0,783* |
| Esquirlín 5-3 #4 | 0,6468 | 0,650 |

* El pulso de contacto se procesa un tick antes de observar TELL; la
duración completa sigue siendo 0,7986 s. Todos salen realmente a STRIKE,
sin daño antes de la suelta y sin perder visión (excepto el eco ambiental).
En los siete ejemplares normales, quedarse quieto permite contacto
dañino real de un corazón; el eco completa el vuelo sin quitar vida al
jugador que espera a salvo en la recepción. No es una prueba humana
ni de teléfono físico. La matriz A/B 30/60 normal/compacta y las
regresiones de persecución y seguridad se interrumpieron tras quedar
detenidas en el arranque del motor por saturación del entorno compartido;
no se contabilizan como pruebas pasadas ni como fallos de juego.
Por verificar: esas variantes, la ruta física bidireccional del eco
completa y las regresiones de movimiento/escape con los tiempos nuevos.
