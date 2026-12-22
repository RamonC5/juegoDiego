# Bosque Esmeralda · decisiones en el sendero principal

Referencia medida: `3ba37222d58ad880b1bc4e6bffd726f70719c8a5`, escenas reales del selector, Godot 4.7.2 Compatibility. Las coordenadas de la tabla son del juego después de compactar, no las del recurso original.

## Diagnóstico antes de cambiar

En 1-1 había **9 portones y 17 dianas de portón** después de compactar; en 1-2 y 1-3 había **15 y 30** en cada fase. No se cuentan las dianas de los puentes ni la fruta. Las dos últimas aventuras incluso compartían las posiciones de los quince cierres, las llaves, los faroles y la meta. Las ramas, la fruta y la sombra de la revisión anterior funcionaban, pero se podían omitir justo antes de volver a la secuencia de disparos. La racha que se mide abajo son portones consecutivos del mismo tipo, no segundos ni un porcentaje de variedad.

| Aventura | Qué sustituye en la ruta habitual | Decisión y salida |
|---|---|---|
| 1-1 | `raices_04` (x24090) y `raices_06` (x32090) | Desde suelo firme, saltar a la raíz baja (x23970–24120, y517) o aplicar la recuperación aprendida en el prólogo a la rama x23804/y529 y alcanzar la copa y339. Tras el barranco ya no se interponen dos lanzamientos entre la subida y la llave 2. |
| 1-2 | `copas_porton_01` (x9390), `copas_porton_07` (x33480) y `copas_porton_11` (x52680) | El tronco bajo Bananeco admite agacharse por x8030–8194, saltar por arriba a pie o enlazar la fruta y esperar sobre el tronco seguro con Ramón. Más adelante, la liana x30340, y89, carga durante 0,21 s el puente de autoría; la antigua piña de **ese puente** sigue disponible. El tramo de llegada al farol mantiene plataformas y patrullas sin otra cerradura de dos marcas. |
| 1-3 | `raices_porton_02` (x14190), `raices_porton_07` (x33480) y `raices_porton_12` (x57480) | Saltar a la red desde el sendero (raíz x12010–12200) o ganar cota para tomar la liana después de leer la sombra de Plumín. Después del barranco siguiente, pasar por los escalones altos o leer a Trompiz; no es necesario vencerlo. Tras el segundo guardado hay un tramo sin doble lanzamiento y sin espera añadida. |

En total no se recrean **16 dianas de portón** y sus puestos de piña; las definiciones y sus identificadores históricos siguen presentes. Quedan 7/12/12 portones de marcas, repartidos en rachas de **como máximo cuatro** en cada aventura. Las dianas de puentes, la montura y el escenario de los secretos no se alteran. No se han movido llaves, faroles, claros ni piezas recogibles. Las salidas siguen exigiendo tres llaves; el farol previo rearma el puente de la liana y el posterior mantiene abierto lo resuelto. Las tres rutas vuelven al mismo sendero y ninguno de los cambios desplaza el guardado existente.

La cobertura deja 73 px reales entre techo y suelo, frente a la cápsula de 98 px de pie y 58 px agachado; no modifica el personaje. Las ramas, corteza, nudos y copa reutilizan las ilustraciones de la revisión del Bosque. Plumín conserva su aviso sobre la rama visible y no ataca a Diego desde fuera de cámara. El contrapeso solo contabiliza estar agarrado a esa liana; el mero acercamiento o soltar antes no abre el puente.

## Capturas desde la cámara de juego

- 1-1: [ventana de la rama](bosque/1-1-rama-timing.jpg) y [contacto en la copa](bosque/1-1-copa-alta.jpg).
- 1-2: [cruzar agachado bajo el tronco](bosque/1-2-bajo-el-tronco.jpg) y [el puente abierto por la liana](bosque/1-2-puente-tensado.jpg). Contrapeso en tres momentos: [antes](bosque/1-2-contrapeso-reposo.jpg), [agarre](bosque/1-2-contrapeso-agarrado.jpg) y [pisada](bosque/1-2-contrapeso-paso.jpg).
- 1-3: [contacto con la red al llegar desde abajo](bosque/1-3-cruce-por-la-red.jpg).

Las tomas empiezan cerca del encuentro para ver la decisión; todos los apoyos se alcanzan jugando. La toma de la cubierta incluye la estela visual del gesto táctil activo.

## Verificación y límites

| Aventura | Base 30/60 | Candidato, recorrido desde el inicio (30/60 FPS) |
|---|---:|---:|
| 1-1 | 260,48 s | 236,92 s |
| 1-2 | 424,30 s | 391,97 s |
| 1-3 | 460,23 s | 427,25 s |

La aceptación de campaña pasó 176/176 en las dos tasas; la suite focal de cobertura, rama, red y contrapeso pasó 51/51. El ensayo conduce a Diego con controles, aísla combate y prueba cada farol provocando una derrota controlada **después** del contacto. Registra tres llaves reales, no curación, pausa en salto, perfil recargado y llegada a la arena de Nudor sin escribir una victoria. Algunas pruebas focales colocan al personaje antes de la bifurcación y comprueban con colisión los pasos alto y bajo, el modo espejo, el aviso y la carga del puente. El guion del barranco predice el salto desde la fase real de las cuerdas y, si falla, solo usa su recuperación normal; no toca velocidades, colisiones ni el reloj de las lianas reales.

La sonda con fauna local **activa** y sin invulnerabilidad de prueba pasó 24/24 a 30 y 60 FPS. Cruza el techo bajo Bananeco y sujeta la liana junto a Avellanín en marcha y en carrera, con tres desfases de entrada. En seis ensayos bajos se ve el aviso de Trompiz, se salta por delante y se cruza antes de su siguiente ataque sin matarlo. También se pisa el puente de contrapeso en ambos sentidos, conservando el receptor desactivado; la sonda de farol anterior y posterior es independiente. No se toca el reloj ni la vida de la fauna para conseguir los cruces.

Con Ramón montado, el doble salto desde el suelo también alcanza el apoyo superior; la otra vía sigue pasando por la lengua, la rama desplegada, el refugio visible y la copa. El ensayo específico (22/22 a 30 y 60 FPS) comprueba ambas rutas en mando normal y espejo, sin daño ni desmontar. En las llegadas desde abajo se pisa y derrota de verdad a Bananeco; la plaza liberada no interrumpe el refugio y al reintentar desde antes vuelve a detectarse la patrulla repuesta. No se alteró la altura de la cubierta ni el balance del encuentro para resolverlo.

Estos tiempos son **simulados**, no una primera partida humana y no certifican el presupuesto de 9,2–10,94 minutos de 1-1 ni los 18–22 estimados de 1-2/1-3. Sigue pendiente medir duración, lectura y fatiga de los controles en un teléfono físico con el público objetivo. El contraste de peajes tampoco equivale a declarar que el 80 % de la experiencia es distinto.

```bash
python3 .agents/skills/crear-dinamicas-salto-heroes/scripts/validar_dinamicas.py --actual \
  docs/niveles/world_01_level_0{1,2,3}.json \
  docs/dinamicas/{enlazar_alturas_bosque,cobertura_contrapeso_bosque,paso_red_bosque}.json
for fps in 30 60; do
  for suite in test_forest_rhythm_passes test_forest_rhythm_pressure test_forest_ramon_passage test_forest_mechanics_acceptance test_forest_campaign_acceptance; do
    godot --headless --path . --fixed-fps "$fps" --script "tools/tests/$suite.gd"
  done
done
godot --path . --rendering-method gl_compatibility --resolution 1280x720 --fixed-fps 60 \
  --script tools/tests/test_forest_rhythm_passes.gd -- --capturas=/tmp/bosque-ritmo
godot --path . --rendering-method gl_compatibility --resolution 1280x720 --fixed-fps 60 \
  --script tools/tests/test_forest_rhythm_pressure.gd -- --capturas-contrapeso=/tmp/bosque-contrapeso
```
