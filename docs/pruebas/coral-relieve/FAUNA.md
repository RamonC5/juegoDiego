# Fauna y depredadores — relieve de Costa de Coral

Base `fd09cbb`, inventario real `tools/tests/fixtures/coral_relief_scope.json`. Alcance limitado a las tres aventuras. No cambia daño, duración de ataques, vida, desbloqueo, control del jugador ni combate de Corazán.

## Colocación y censo

Se consultan los mismos perfiles/polígonos que generan los sólidos, y la máscara física 1, no sus rectángulos envolventes. Las pinzas y erizos conservan la repisa precedente cuando sigue válida; sobre las pendientes nuevas el cuerpo nace por encima de la esquina superior de la huella y se asienta por gravedad. Nativos de agua usan la menor cota de fondo bajo su envergadura, no la envolvente global; las repisas superiores son obstáculos 2D independientes. Se conservan las plazas originales de las balsas y los refugios.

| Aventura | Pinza / pez / raya / erizo / tinta | Depredadores |
|---|---|---|
| 2-1 | 33 / 8 / 8 / 0 / 0 | 13 espadas |
| 2-2 | 14 / 4 / 4 / 20 / 0 | 7 morenas, 8 medusas, 2 espadas |
| 2-3 | 8 / 4 / 5 / 10 / 12 | 4 tiburones, 3 morenas, 3 medusas, 1 espada |

`test_coral_relief_fauna.gd`: 66/66 a 60 Hz 1280×720 y 66/66 a 30 Hz 640×360 en la primera integración. Censo exacto por especie y predador; 17 cuerpos de nadadores y 13 cuerpos de fondo asociados a capítulos, seis apoyos inclinados. Todas esas cápsulas/rectángulos están libres de penetración y en medio válido, con apoyo real si procede. La igualdad de enteros con los valores numéricos de JSON se compara explícitamente, no por identidad de tipo.

## Movimiento y relieve

La normal física restringe el movimiento de fondo a un apoyo transitable; no se obliga al enemigo a andar sobre techos o despeñarse por una cornisa. En pendiente descendente de 10–33° y hacia el objetivo observado, Erifaro puede comprometer un avance rodado corto, de hasta 70 px, durante la primera parte del pulso de púas. Frenar al terminar el apoyo; conservar alcance, daño y recuperación. Su ángulo visual procede del desplazamiento físico alrededor del centro anatómico, con reducción de movimiento accesible; no es una animación que suplante la colisión.

Los predadores conservan sus guaridas y protección de refugio. No se amplían los dos corredores de tiburón de zanja: las paredes antiguas forman un bloque entre y930–1298 en la zona del espolón, y agrandar un límite sin camino real invadiría la separación entre arenas. El candidato para el nuevo relieve es el espada de x8440, cuya ampliación hacia la rompiente sólo se habilita si todo el trayecto conserva hueco anatómico, fondo, agua y protección de refugios. El corredor supera la consulta física y la prueba de estocada descrita abajo.

Estas comprobaciones son locales en Godot, no un pase humano completo, ni teléfono físico ni APK.

## Encuentros físicos focales (Godot 4.7.2)

Se carga la escena real y se coloca únicamente a Diego dentro de una plaza libre comprobada. Las otras criaturas se aíslan en los bancos y nunca se escribe el estado de IA, la posición, el reloj ni la inmunidad del actor examinado. Se mueve a Diego mediante la entrada normal de nado, espera la preparación y esquiva después del compromiso.

| Actor / plaza | 60 Hz movimiento | 30 Hz movimiento | Evidencia |
|---|---:|---:|---|
| Pinzamarea 2-1 x7630, apoyo de ~12,75° | 99,43 px | 97,94 px | Caza y pinza real, 40/20 muestras TELL |
| Erifaro 2-2 x24750, apoyo de ~10,90° | 45,47 px; rodar 33,38 px | 45,86 px; rodar 35,77 px | Giro abajo por la pendiente sólo tras compromiso, 45/23 muestras TELL |
| Rayaleta 2-3 x4158 | 166,48 px | 159,91 px | Caza y carga, 52/26 muestras TELL |

`test_coral_relief_fauna_motion.gd`: 13/13 a 60 y 13/13 a 30. Todos terminan con tres vidas de Diego y sin penetración de la caja real del cuerpo. El umbral del rodar se ajustó a 10° tras medir la pendiente autorada del Erifaro, no para escribir la normal o imponer una trayectoria.

`test_coral_relief_predator_motion.gd` (8/8 a 60 y 8/8 a 30 compacto): mantiene el espada original x8440 y su extensión izquierda hasta x7500. Diego comienza x8190, espera que la cámara y la LOS permitan adquirir al enemigo, nada hacia la rompiente y esquiva en altura al soltar. A 60, el pez alcanza x7767,81; a 30, x7755,62 (dentro del capítulo x5680–7800). La estocada compromete su rumbo al salir, su cápsula no penetra roca, y Diego conserva tres vidas. El primer intento a 30 comenzó demasiado lejos y el depredador no adquirió al jugador por visibilidad; el conductor definitivo espera la adquisición legítima antes de escapar, sin tocar la IA. La validación no certifica el resto de depredadores sobre nuevas pendientes: sus guaridas y corredores históricos se conservaron deliberadamente.
