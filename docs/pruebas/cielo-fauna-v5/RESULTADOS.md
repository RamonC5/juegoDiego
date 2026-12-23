# Cielo · revisión de fauna reactiva v5

Referencia anterior #434, commit main 1abda893 (mismo árbol 4754aad).
Cambios de este ámbito: [spec](../../specs/gameplay/07-cielo-fauna-v5.md),
`sky_enemy.gd`, extensión del fixture focal de velas y nueva prueba
`test_sky_reactive_pursuit.gd`. La composición, censo e IDs no cambian.
Se conserva el guardia especial de la vela como evento ambiental.

## Método

Godot 4.7.2 Linux x86_64, headless, física a 30/60 con
`Engine.physics_ticks_per_second` y `--fixed-fps` correspondiente.
Viewport 1280×720 y 640×360. La prueba usa las escenas auténticas
de 7-1/2/3 y las plazas indicadas. En las sondas focales de prueba
se aísla a otros enemigos para no confundir sus golpes con el del
participante; no se cambia al enemigo medido ni su apoyo, sus máscaras,
su temporizador ni su destino. En aire se estabiliza sólo el punto de
partida de Diego y a continuación se activa su física y sus controles
normales. En la escena final de 7-3 queda toda la fauna activa, con
entrada táctil clásica real y espejo en formato compacto.

La cámara recortada y los dos lados de una aguja de autoría se contrastan
como sondas de percepción, no como recorrido orgánico completo. Se
comprobó el límite de banco mediante una posición abierta del jugador
fuera del labio, manteniendo el actor sobre su suelo. La maniobra de
salto sobre Nubalto a resolución compacta puede perder la legibilidad
de cuerpo, por lo que su golpe no debe salir: se mantiene la visión física
y rectifica el giro tras el cruce. Normal: giro dentro del TELL.
La prueba de rearme continúa con locomoción real tras el ataque;
en 30 compacto se recibió un golpe legítimo (2 corazones restantes),
no una inmunidad de ensayo. Las dos esquivas de curvas aéreas conservaron
tres corazones y desviación máxima de 0,00 px.

## Diagnóstico medido y contraste

Desplazamiento horizontal hacia Diego **durante TELL**, velocidad máxima
horizontal real medida entre pasos, en la misma plaza de fauna a 60 Hz
y 1280×720. Entrada al 100%, marcha (M, 210 px/s) y carrera (C, 330 px/s).
No se mide progreso por flags ni por velocidad teórica. Los valores
se redondean a unidad.

| Animal/plaza | Patrulla máx. observada (px/s) | Antes #434 TELL M/C (px) | Después TELL M/C (px) | Después máx. M/C (px/s) |
|---|---:|---:|---:|---:|
| Nubalto 7-1 #1 | 109 | 11 / 11 | 183 / 213 | 350 / 350 |
| Cometín 7-1 #12 | 16 | 0 / 0 | 185 / 217 | 341 / 354 |
| Paracaidita 7-1 #18 | 76 | 0 / 0 | 158 / 187 | 267 / 345 |
| Giravela 7-2 #6 | 120 | 0 / 0 | 225 / 279 | 380 / 380 |
| Trompaviento 7-3 #15 | 85 | 0 / 0 | 212 / 225 | 305 / 305 |

El máximo de patrulla de Cometín corresponde a la ventana sinusoidal
medida en su plaza; su velocidad configurada original es 114 px/s.
Incluso frente a este máximo configurado la caza real lo supera.
En todos los ejemplos el jugador alcanzó exactamente 210/330 px/s
según el modo y conservó tres corazones durante el gesto.
Baseline #434: 30 comprobaciones, 20 fallos (las 10 mediciones de
persecución y las 10 comprobaciones de objetivo adaptable/no predictor).
Candidata: 45 comprobaciones sin fallo en cada combinación de Hz y viewport
(180/180). Los diez perfiles ya superan v5 en las cuatro condiciones.

## Pruebas focales

- `--headless --path . --fixed-fps 60 --script tools/tests/test_sky_reactive_pursuit.gd -- --ticks=60`
  y equivalente a 30; ambas con/sin `SUPER_DIEGO_SKY_FAUNA_COMPACT=1`.
- `--headless --path . --fixed-fps 60 --script tools/tests/test_sky_fauna_crossings.gd -- --ticks=60`:
  215/215. A 30, formato 1200×540 del fixture original: 237/237.
  Incluye mismo censo, patrulla original despejada, tamaños, tres
  guardias, tensión/centro de cubierta seguro, pausa, tacto y gracia.
- `test_sky_gusts.gd` (60): 34/34. Ciclos de vela, ráfagas y sotavento.
- `test_sky_route_shelters.gd` (60): 23/23. Balcón de precisión y refugios
  de las tres aventuras; esta última aísla la fauna para medir mecanismos.
- Baseline: misma sonda de persecución con `--baseline` en el checkout
  anterior, 60 Hz, sin las pruebas nuevas que necesitan estado v5.
  El resultado negativo distingue explícitamente el fallo anterior.

No se ejecutó la suite completa conforme al pedido de Ramón. No se
realizó medición de FPS real, captura gráfica comparativa, recorrido
humano completo, exportación Android ni prueba física en teléfono
en este ámbito. Los rasters, articulaciones existentes y sensores de talla
se conservan; el cambio principal es de movimiento, dirección,
compromiso y eliminación del predictor. La integración, compilación y
publicación se validan en el trabajo conjunto.

## Auditoría posterior · ruta continua con fauna íntegra

Se repitió el conductor de `test_world_07_routes.gd` con fauna íntegra.
La sonda se incorpora como prueba manual reproducible:
`--headless --path . --fixed-fps 60 --script tools/tests/test_sky_live_route_v5.gd -- --ticks=60`.
Por defecto ejecuta las tres aventuras; añadir `--phase=1`, `--phase=2` o
`--phase=3` después del separador para probar sólo una. El conductor
está calibrado a 60 Hz. La prueba focal v5 mantiene la matriz 30/60.
Condiciones: sin desactivar enemigos, sin quitar la máscara de Diego ni
su sensor de pisotón, sin forzar muerte/curación en faroles, sin modificar
los corazones iniciales, invulnerabilidad, relojes ni posiciones de
fauna. Los saltos en la isla se solicitan con el control normal cuando
hay una criatura visible por delante a menos de 154 px (y el objetivo
está a más de 40 px); las travesías siguen el pilotaje original.
En 7-3, soltar la cometa brevemente al ver un cuerpo aéreo cruzando
por delante (hasta 140 px, separación vertical del cuerpo presente)
permite pasar por debajo y reabrir cuando se despeja. Este gesto no
consulta la detección, estado ofensivo, ruta futura, salud ni temporizador
del enemigo.

| Aventura · 60 Hz | Travesías | Tiempo simulado | Comprobaciones | Salud final |
|---|---:|---:|---:|---:|
| 7-1 | 15/15 | 139,2 s | 26/26 | 3/3 |
| 7-2 | 15/15 | 222,1 s | 26/26 | 3/3 |
| 7-3 | 16/16 | 163,2 s | 27/27 | 3/3 |

7-2 conservó las tres velas físicas: 69 pasos de contacto sobre la
cubierta en cada estación, una ráfaga y lanzamiento hacia derecha.
7-3 se había detenido en la segunda travesía al mantener
cometa y horizontal contra el cuerpo de una criatura visible
(x3599, y380, sin daño). Soltando y reabriendo el vuelo atravesó
toda la aventura sin cambiar la física. Es una decisión de maniobra
y no un bloqueo inevitable. Resultado: 46 cruces, seis faroles,
nueve llaves y tres portones, 79/79 comprobaciones. Se pausó en
pleno vuelo y se verificó progreso persistido de las tres aventuras.
Sin simular victoria de jefe ni resolver los secretos. Sigue siendo
automatización física a entrada real, **no** una prueba humana;
el tiempo simulado no mide rendimiento del dispositivo.
