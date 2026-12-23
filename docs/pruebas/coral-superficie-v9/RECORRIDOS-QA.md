# Costa de Coral V9 · Validación de recorridos mixtos

## Método

El banco `tools/tests/test_coral_v9_route.gd` instancia el selector de aventuras y comprueba el identificador de escena que abre cada botón. A continuación usa esa misma escena desde aparición con progreso y colección temporales. Antes de empezar, el banco comprueba la longitud/origen/meta, las tres piezas de llave y portón cerrado, los dos faroles jugables, el secreto de la ruta original y la identidad de la colección. Se recupera un ID verdaderamente existente en la referencia anterior y se comprueba que la escena no vuelve a mostrarlo. No se inyectan llaves ni victoria.

La medición se toma del reloj de la etapa que se incrementa en pasos físicos de Godot. Cada intervalo de juego corresponde a **superficie** (incluidos caminar, salto, plataformas, vadeo y espera útil de una máquina móvil) o **nado** (el modo de natación real de Diego en un volumen de Coral). Se registra por separado el nado superficial y el buceo con la cápsula completa bajo el plano físico de agua, a partir de la altura actual de la cápsula, no de la coordenada horizontal, del dibujo o de una suposición sobre velocidad. Se informa también la proporción solo durante movimiento del cuerpo; no se añade espera artificial para ajustar el reparto.

Una transición se cuenta como ciclo entero únicamente al observar una entrada estable de al menos 0,35 s, profundidad de cuerpo completo y posterior regreso estable con un apoyo físico. Los contactos instantáneos con olas, brechas o superficies no se contabilizan como inmersiones completas. Los contadores se congelan en pausa y, si ocurre una derrota, se descarta la parcela temporal desde el último farol real y se anota ese tiempo por separado. El héroe vuelve por el menú real de pérdida y debe quedar en su posición de reaparición. El reloj original de la etapa **no se modifica**. La medida del reparto corresponde al recorrido activo hasta la llegada a la consola del portón; la animación terminal de introducción de llaves y las pocas imágenes de arranque no forman parte del reparto. El resultado final del portón se verifica igualmente. Se conserva el tiempo total de etapa en el registro para distinguirlo del recorrido medido.

En campaña la fauna mantiene su IA, colisiones y daño. Las rutas se recorren mediante la interfaz PlayerInput (dirección, salto y brazada); el piloto instrumental utiliza las marcas de terreno/llaves, normales observadas y consultas de cápsula para elegir un camino realmente abierto. Si un punto de autoría queda detrás de roca, elige otro carril navegable de esa misma abertura, sin alterar posición, velocidad, colisión ni salud. Los elevadores se esperan, abordan y abandonan físicamente con salto hasta el muelle; no se coloca el héroe en el punto alto. Sólo se preparan posiciones iniciales en **sondas táctiles focales independientes**, fuera de las estadísticas de campaña.

El detector de solapamiento contra el terreno usa la cápsula real reducida 2 px de radio/4 px de altura para admitir el margen de contacto. Las caras unidireccionales se contabilizan por separado; los sólidos no se excluyen. Se revisan también pasos máximos del pie, ausencia de nado fuera del agua, tiempos de pausa, faroles y llegada al portón. Un único paso de descenso voluntario desde balsa se distingue del nado seco: sólo si los pies están a ≤8 px sobre el plano, la cubierta física todavía se registra en `_swim_ferry`, el cuerpo desciende, no hay rig de nado visible ni golpe ofensivo, y el siguiente paso vivo demuestra que los pies ya han cruzado el agua. Se mide ese paso aún como superficie. Cualquier persistencia fuera del agua falla la comprobación. El banco pulsa e inserta las tres llaves con la lógica normal de la puerta y avanza físicamente hasta victoria. Se comprueba el progreso y la colección reabriendo el almacenamiento.

## Comandos reproducibles (Godot 4.7.2)

```sh
godot --headless --path . --fixed-fps 60 \
  --script tools/tests/test_coral_v9_route.gd -- --ticks=60
CORAL_ROUTE_COMPACT=1 godot --headless --path . --fixed-fps 30 \
  --script tools/tests/test_coral_v9_route.gd -- --ticks=30
```

Para un diagnóstico de una sola aventura se puede fijar `SUPER_DIEGO_TEST_CORAL_OCEAN=1`, `2` o `3`. El banco compacto añade contactos `InputEventScreenTouch` / `InputEventScreenDrag` reales con esquema clásico en espejo, entrada por playa, brazada diagonal con dos dedos y verificación de pausa/reanudación y liberación del mando. No añade pruebas completas automáticas a la compilación Android; los dos recorridos son parte de la validación manual.

## Incidencias resueltas durante QA

- La sonda inicial detectó un punto de autoría submarino bajo una repisa real. Se hornearon rutas de cápsula y alternativas para los perfiles V9, y se utilizó paso físico, nunca desplazamiento de posición.
- Tras recuperar el papel terrestre de plataformas elevadas, el piloto inicial intentaba avanzar directamente contra viejas estructuras verticales. Se probaron sus elevadores existentes, por ejemplo el `coral_02_platform_08` que elevó realmente a Diego más de 310 px y permitió aterrizar en el muelle a y≈210. No se quitó la estructura ni se activó doble salto artificial.
- El primer test de la reaparición detectó una nueva pendiente que invadía el claro del segundo farol de 2-1. La autoría reservó de nuevo el espacio de los tres claros físicos; se comprobó aparte el apoyo de las nueve plazas reales desde el punto de reaparición y los seis faroles jugables.
- La densidad inicial de depredadores especiales era excesiva al acortar las zonas de agua. El nuevo reparto de plazas y separación de ataques se validan por separado en la revisión de fauna; los recorridos siguen usando daño efectivo.

## Resultados finales

**158/158 comprobaciones válidas**: 67 a 60 Hz normal y 91 a 30 Hz en 640 × 360. Las tres aventuras completadas a ambas tasas; las tres dentro de la tolerancia de 55–65 % de tiempo en superficie. Datos exactos en [METRICAS-RUTAS.json](METRICAS-RUTAS.json). Los resultados reúnen ejecuciones independientes de las escenas ya definitivas (2-1/2-2 no se alteraron al corregir exclusivamente las cubiertas del pecio de 2-3); no se presentan las pasadas intermedias como si fueran una única ejecución final.

| Fase | Hz | Superficie | Nado | Cuerpo totalmente sumergido (% del tiempo total) | Tiempo principal | Ciclos | Elevadores | Reintentos | Corazones al salir | Muestras físicas / penetraciones |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 2-1 | 60 | 62,58% | 37,42% | 31,45% | 251,87 s | 6 | 0 | 1 | 1 | 15.112 / 0 |
| 2-1 | 30 | 63,14% | 36,86% | 30,73% | 248,97 s | 6 | 0 | 1 | 2 | 7.469 / 0 |
| 2-2 | 60 | 56,26% | 43,74% | 39,22% | 245,15 s | 6 | 2 | 0 | 2 | 14.709 / 0 |
| 2-2 | 30 | 57,17% | 42,83% | 38,22% | 245,17 s | 6 | 2 | 0 | 3 | 7.355 / 0 |
| 2-3 | 60 | 63,31% | 36,69% | 34,14% | 225,75 s | 4 | 3 | 0 | 2 | 13.545 / 0 |
| 2-3 | 30 | 64,40% | 35,60% | 33,00% | 225,83 s | 4 | 3 | 0 | 2 | 6.775 / 0 |

**64.965 muestras de cápsula física, cero penetraciones en sólidos y cero pasos de nado seco no válidos.** Se contabilizaron por separado los contactos unidireccionales legítimos. Paso máximo del pie de aproximadamente 15,98 px a 60 Hz y 31,95 px a 30 Hz. Las tres llaves, los dos faroles jugables, el portón físico, la colección y el progreso se verificaron en cada una de las seis partidas. El banco verificó también la carga de Corazán desde el catálogo real tras la última aventura (su combate tiene su propia prueba). Se conserva la fauna normal y el contrato de ataques de V5; se valida separadamente la distribución revisada de depredadores especiales.

No se cuenta el tiempo de intento fallido de 2-1: 4,63 s a 60 Hz y 48,37 s a 30 Hz. Se observaron dos reintentos reales en total, uno a cada tasa en esa aventura; 2-2 y 2-3 se completaron sin derrotas en las cuatro partidas finales. Los resultados incluyen las siete comprobaciones táctiles independientes por cada fase compacta: una presión mantenida en playa, inmersión real, brazada diagonal con dos dedos y espejo, pausa, reanudación, vuelta a la orilla y liberación sin Acción accidental. En 2-1 se observó exactamente una entrada voluntaria desde la balsa a 30 Hz: pies 1,775 px sobre el plano, descenso 38,746 px/s y rig de nado oculto, seguido de pies 0,806 px dentro del plano en el siguiente paso. No hubo nado seco sostenido; se contó ese fotograma inicial como superficie.

La última anomalía de suelo reproducida en 2-3 era un contacto de esquina de la cubierta del pecio en x≈46.555: 16 muestras consecutivas de intersección de cápsula y un desplazamiento máximo de 34,73 px a 60 Hz. Se sustituyeron las aristas cuadradas de las cubiertas planas de los pecios de 2-3 por perfiles físicos convexos biselados y dibujo coherente, sin tocar las cubiertas inclinadas de 2-2. El recorrido final por el mismo pecio registró **0** intersecciones tanto a 60 como a 30 Hz, con llegada real a portón y mejor salud final en la pasada de 60 Hz. La corrección fue resultado de la prueba, no una excepción a su aserción.

La prueba no representa una partida de una persona de diez años ni un teléfono físico. Se verifican el motor, entradas de juego y escenas completas bajo la frecuencia de simulación indicada, no una garantía de rendimiento gráfico en hardware Android. La suite completa de Actions se mantiene manual; este resultado es de la batería focal local.
