# Costa de Coral V9 · autoría de costa y ensenadas

Base: main `72fd00616ccdef8354930c0565f606fa6b9ed0f3` (APK #439). Revisión aprobada por Ramón el 23/12/2026: 60% de tiempo activo de superficie, 40% de buceo, alternancia en cada aventura y combate mixto con Corazán. El reparto por extensión en X **no equivale al reparto por tiempo**. Las ensenadas profundas y las pozas saltables de la costa se cuentan de forma distinta; el tiempo se verifica con la entrada real del jugador, no con el diseño nominal.

## Terreno físico

- `coral_surface_layout.gd` contiene las franjas explícitas por aventura, antes de compactar. Se cruza una sola vez por RoutePacing. Las ensenadas se recortan a los intervalos seguros de la autoría anterior: se preservan exactamente las tres áreas de descanso, las llaves, el borde de meta y el secreto de cada aventura.
- Se retiraron los tramos planos originales en las parcelas secas y en las pozas nuevas. Las laderas redondeadas y las mesetas/escalones de roca son superficies físicas, con perfil común para colisión y malla raster del terreno. La madera de los malecones es una cubierta sobre piedra, no un macizo suspendido. Las isletas de las pozas tienen cuerpo sólido con materiales de cada capítulo y una recuperación por agua y rampas en ambas orillas.
- La superficie marina permanece horizontal y a Y=618. Los diez límites de las ensenadas de 2-1, los diez de 2-2 y los seis de 2-3 tienen las playas físicas continuas; Diego puede salir por la pendiente en ambos sentidos. El interior de las ensenadas sigue bajo el agua, con terreno local, V5 de impulso, corrientes y refugios. Las pozas de salto son mar abierto, no cámaras selladas; sus isletas no bloquean la ruta inferior.
- Los viejos huecos de salto, ahora fuera de las ensenadas, reciben agua física recuperable si no son los secretos aprobados. No quedan pozos gráficos sin medio jugable. Las plataformas y balsas existentes conservan sus IDs y el transportista antiguo fuera de V9.
- El trazado de los recorridos no se ha alargado: ancho de autoría, origen/meta y compactación histórica intactos. Se mantienen los tres antiguos claros y exactamente dos faroles funcionales. Se conservan las 3 llaves de cada aventura, la colección de IDs, los secretos/tótems y el portón.

## Inventario real por escena

| Fase | Ensenadas profundas | Longitud profunda / longitud ruta | Laderas y macizos secos | Pozas de salto nuevas | Pozas o canales totales | Parcelas de relieve bajo el agua | Pecios |
|---|---:|---:|---:|---:|---:|---:|---:|
| 2-1 | 5 | 24,59% | 8 | 5 | 12 | 4 | 1 |
| 2-2 | 5 | 30,40% | 5 | 4 | 9 | 5 | 3 (incl. carga) |
| 2-3 | 3 | 25,68% | 5 | 2 | 10 | 4 | 2 |

Intervalos de las ensenadas en X compactada (entrada/salida):
- 2-1: 5950–9350, 19100–21155, 26105–29755, 41255–46155, 55055–56655.
- 2-2: 7600–11200, 16590–20700, 25330–27650, 39720–43690, 49720–51720.
- 2-3: 3850–7540, 20440–26900, 45635–49045.

Las llaves conservan X e identidad. El agua o tierra que ahora habitan gobierna la única traslación Y:
- 2-1: (10445,893), (28350,825), (53550,279).
- 2-2: (15790,913), (26220,839), (44240,163).
- 2-3: (9250,920), (26210,882), (40905,137).

En 2-1 reaparecen dunas de espuma, escalones/niveles de mineral y plataformas de coral. 2-2 introduce malecones con tablones reales, muelles y tres pecios de autoría con cubierta inclinada, incluida la bodega con rueda y carga. 2-3 conserva las zanjas de depredadores dentro de las nuevas ensenadas y crea laderas más altas de acantilado y escolleras; remonta al faro desde agua profunda.

## Navegación y diagnóstico

Búsqueda offline sobre perfiles y apoyos de escena real con Godot 4.7.2, sin incorporar búsqueda de caminos al cliente. Se guardan 13 rutas principales y 11 alternativas (4/5/2). Cada alternativa pasó la comprobación de cápsula en los segmentos y mantuvo separación media ≥110 px con respecto a la principal, en al menos cuatro de siete cortes. Dos parcelas breves de 2-3 no ofrecían la separación requerida y no se inventó un corredor.

Las marcas de autoría `coral_v9_route` están en coordenadas mundiales de pie, registran aproximación a la bahía, zambullida, pasos libres, ascenso, llaves, faroles y llegada. No pilotan a Diego durante una partida. La prueba jugable recorre las escenas con controles físicos y avanza sólo cuando el cuerpo llega a las marcas. El cálculo de geometría no demuestra por sí solo ni la victoria ni el tiempo 60/40; las medidas de recorrido se registran aparte.

## Recuperación en las pozas y acabado

Las 11 pozas de salto de nueva autoría tienen taludes de 55–82 px de ancho, manteniendo el contorno físico y pintado de la arena. El descanso elevado conserva al menos una columna real de agua a ambos lados: se puede recuperar un salto corto sin empotrar a Diego bajo el apoyo. La última poza de 2-2 deja un banco de recepción de 240 px después de la balsa (en vez de 60 px). Los canales abiertos V9 utilizan el mismo fondo marino raster pintado que las ensenadas, y las columnas de coral tienen alfa, escala uniforme, anclaje en el lecho y se dibujan detrás del sólido.

Resultado final: 11/11 pozas, 8.352 consultas físicas de cápsula, cero fallos. Prueba focal de columnas: `godot --headless --path . --script tools/tests/probe_coral_v9_pool_columns.gd --fixed-fps 60`. Comprueba muestras de la cápsula física real a ambos lados de cada apoyo, a distintas profundidades, sin eliminar terreno ni forzar controles. No sustituye a la prueba de salida real por brazada.

Los tres claros de cada aventura mantienen suelo a Y=600 y una reserva de ±340 px. La ladera no puede ocupar la posición histórica de reaparición (farol + 55 px). Comprobación focal de los nueve claros (seis faroles y tres reservas): 45 rayos a suelo físico y seis pasos del Diego real en cada reaparición; 9/9, diferencia 0,0 px, apoyo real. Reproducir con `godot --headless --path . --script tools/tests/probe_coral_v9_flat_faroles.gd --fixed-fps 60`.

Las columnas altas heredadas de los pasos de zanja y arrecife conservan posición y collider; el tramo central de su raster se repite a escala isotrópica en V9 (textura de roca, cuerda o red), en vez de estirarse verticalmente a toda la altura. La cabeza y el cimiento originales se conservan. Es un cambio exclusivamente visual.

## Canto de los pecios de 2-3

La primera travesía completa detectó 16 muestras consecutivas de intersección real de cápsula en el segundo pecio de 2-3, alrededor de (46613–46637,1047), al ascender en diagonal. Una consulta estática reprodujo el tablón responsable: Deck en (46555,1014), cara derecha x46628–46803, y942–980. El deslizador devolvía cuatro contactos horizontales repetidos contra la esquina inferior rectangular durante varios fotogramas.

La corrección se limita a los dos pecios planos de 2-3 V9: quedan sus centros, cota superior, abertura de la escotilla, corrientes, apoyos y premios. Sus tablones ahora tienen caras convexas biseladas de 24 px en el intradós y 6 px en la coronación. El material original de hierro/madera y su ribete usan exactamente el mismo polígono; el fragmento posterior conserva su proporción y no cubre el hueco añadido. Los pecios inclinados de 2-2 no cambian.

Prueba focal aislada de la fauna: `godot --headless --path . --script tools/tests/probe_coral_v9_wreck_corner.gd --fixed-fps 60 -- --ticks=60` (también 30/30). 25 arranques locales válidos por tasa, dos segundos de nado diagonal real por cada uno, contacto físico con Deck y cero muestras sólidas a ambas tasas. La versión rectangular previa también superó esos 25 arranques genéricos a 60; por eso esta sonda no sustituye a la repetición completa exacta del recorrido que detectó el defecto.
