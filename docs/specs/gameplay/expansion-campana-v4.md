# V4 · Más aventura, no más relleno

Aprobación de encargo: 24/12/2026, 17:55 CET. Base de comparación de main: `afe39f6c59c2a3c0260117502900d80831cceba8`. Cada una de las ocho fichas concretas debe existir antes de iniciar la implementación. Reservar un mínimo de 30 minutos de estudio previo de referencias, escenas, cinemática real, restricciones de diseño y tiempos base.

## Investigación y decisión de diseño

- [Nintendo, creación de cursos de Super Mario Maker 2](https://supermariomaker.nintendo.com/es/make/): soportes móviles, trayectorias, interruptores físicos, pendientes, control de agua y temáticas. Interesa la diferencia entre combinar mecanismos y repetir el mismo salto.
- [Nintendo, Ask the Developer: Wonder, capítulo 1](https://www.nintendo.com/en-gb/News/2023/October/Ask-the-Developer-Vol-11-Super-Mario-Bros-Wonder-Chapter-1-2460393.html) y [capítulo 3](https://www.nintendo.com/us/whatsnew/ask-the-developer-vol-11-super-mario-bros-wonder-part-3/): una sorpresa identificable por curso, probar ideas y permitir diferentes capacidades de juego.
- Cada ficha concreta documenta ejemplos específicos del entorno de Mario. Extraemos principios de ritmo, control, riesgo y variedad; no se copiará el aspecto, música, mapa, personajes ni sucesión exacta de ningún curso.

El jugador debe tener algo distinto que resolver, no recorrer el mismo suelo más tiempo. Una nueva sección después del recorrido histórico permite conservar las tres llaves, unir las rutas y continuar al único portón. El antiguo límite se elimina físicamente; el portón anterior no queda como falsa meta.

## Duración

Añadir **120 segundos de juego activo por cada aventura**, no 120 segundos de reloj impuestos. 24 aventuras × 120 s = 48 minutos de campaña adicional de referencia. Los tiempos dependen de la habilidad, caminos y reintentos; criterio técnico inicial de 105–135 s adicionales en un recorrido razonable con controles reales. Medir a 30/60 pasos por segundo; no confundir segundos simulados con tiempo humano. No alargar por bajar la velocidad global, llenar de suelo plano, repetir saltos, bloquear la salida por un temporizador ni exigir esperar inmóvil. El tramo incorporará de 5 a 8 situaciones que cambian el verbo, la altura, la decisión, el ritmo o el riesgo con apoyos y amenazas reales. Si una pasada queda fuera del intervalo, medir y ajustar el mapa; reportar las excepciones con precisión.

## Contrato de integración

- Solo las tres aventuras de cada mundo; prólogo, ocho jefes, escenas de práctica y secretos intactos. Diseño según [PROMPT_REMASTER_DEFINITIVA](../../PROMPT_REMASTER_DEFINITIVA.md), reglas de escena, arte original 0.45 y [V2](bifurcaciones-independientes-v2.md)/[V3](entradas-rutas-independientes-v3.md) de entradas y ocultación. Mantener bifurcaciones antiguas independientes, sus enemigos y sus salidas; no reintroducir una plataforma paralela visible como falso camino.
- Cada módulo de autoría instala su propio terreno, navegación, arte y fauna. Inventario de capítulos con nombre, inicio, fin, apoyos y objetivos comprobables. Reutilizar nativos cuando proceda y crear variaciones físicas que no sean solo texto o decoración. Ningún hueco se rellena automáticamente con colisión invisible.
- Persisten los tres IDs/posiciones de llaves, cristales, fragmentos, tótems, logros y secretos. Conteos opcionales 74/80/86, nunca >100 por aventura. Redistribuir unas pocas piezas ordinarias con el mismo ID a saltos o maniobras opcionales; no cambiar premios de rutas ni secretos. No aumentar recompensa por caminar.
- Exactamente dos faroles temáticos, sin curación y con claro ancho: recolocar los mismos slots hacia aprox. 1/3 y 2/3 del recorrido completo, conservando los tres claros históricos como refugios. Selección determinista de claros físicos protegidos con espacio de reaparición. El portón se traslada hasta el nuevo final, exige insertar las tres llaves y atravesarlo. La vuelta sigue siendo posible.
- Mantener 3/4/5 especies propias de cada bioma, persecución reactiva, alturas asequibles de los voladores y duración V8 de ataques. Añadir encuentros separados y necesarios, no utilizar otros biomas ni multiplicar amenazas en un único aterrizaje. Enemigos no deben atacar desde fuera de cámara ni entrar en refugios.
- El HUD debe reconstruir los cuatro anclajes y los segmentos originales y nuevos del corredor, sin cambiar la física. Cámara sigue posición y sentido reales; techo y destino legibles a 640×360. Guardado y selector siguen funcionando sin reiniciar partida. Las marcas de tiempo históricas son de una ruta distinta: no borrar datos ni medallas; separar las marcas nuevas de las históricas.
- Mantener controles clásicos, salto/impulso y acción independientes, espejo y pausa. Puzles legibles por forma/posición/movimiento, no depender de audio ni texto de trayectoria. Arte raster de bioma, apoyos coincidentes con la colisión, mecanismos con base visible, sin figuras de prueba. Desactivar actualizaciones costosas fuera del área activa.
- No ejecutar todas las suites automáticamente al publicar; APK permanece en su workflow. Pruebas focales locales de esta intervención, no anunciar un test completo que no se realizó.

## Matriz de verificación

1. Cargar escenas reales de las 24 aventuras: un portón, dos sensores en suelo protegido, tres llaves con mismos IDs, misma colección por ID, roster y jefes intactos; límites de cámara y del jugador coherentes.
2. Recorrer extensión sin colocar al jugador entre capítulos, usando mandos existentes; separar recorrido completo con fauna viva de ensayo aislado. Registrar tiempo por capítulo, evolución de salud, pausas, apoyos reales, reversibilidad y variantes táctiles.
3. Probar cada mecanismo en sesión independiente: contacto, respuesta, colisión, pérdida/recuperación, salida accesible, pausa y reintento. Comparar 30/60 y compacto/espejo, sin falsear que un recorrido aislado equivale a partida normal.
4. Capturar escenas representativas con GL, contraste y reducción de movimiento. Revisar arte, silueta y geometría (no solo número de plataformas).
5. Verificar que cambiar de nivel, recorrer los antiguos caminos, perder una vida, volver al farol e insertar las tres llaves no rompen misión ni los antiguos guardados. Confirmar commit, enlace y APK separadamente.

## Fichas por mundo

1. [Bosque Esmeralda](01-bosque-expansion-v4.md)
2. [Costa de Coral](02-coral-expansion-v4.md)
3. [Ruinas del Sol](03-ruinas-expansion-v4.md)
4. [Cumbres de Hielo](04-hielo-expansion-v4.md)
5. [Cuevas de Cristal](05-cristal-expansion-v4.md)
6. [Pantano de Raíces](06-pantano-expansion-v4.md)
7. [Islas del Cielo](07-cielo-expansion-v4.md)
8. [Volcán de Obsidiana](08-volcan-expansion-v4.md)

## Auditoría de compatibilidad previa

Sonda de escenas reales a 60 Hz en 640×360: las 24 tienen la pared invisible derecha en `x=width` y un apoyo visible que alcanza exactamente ese punto, a y=600. Se puede trasladar pared y portón conservando el tramo anterior, sin reconstruir terrenos ni usar teletransporte. Registro de dimensiones base, opcionales y fauna viva:

| Mundo | Anchos 1/2/3 (px) | Piezas por fase | Enemigos normales (incluye plazas V2, no depredadores adicionales de Coral) |
|---|---|---|---|
| 1 | 41050 / 72090 / 72090 | 74/80/86 | 49/71/71 |
| 2 | 63855 / 53020 / 53195 | 74/80/86 | 53/46/43 |
| 3 | 47585 / 47325 / 47250 | 74/80/86 | 27/21/22 |
| 4 | 24490 / 26510 / 27830 | 74/80/86 | 14/17/18 |
| 5 | 43595 / 48335 / 51140 | 74/80/86 | 14/17/18 |
| 6 | 35505 / 37725 / 39300 | 74/80/86 | 28/32/29 |
| 7 | 41370 / 43915 / 47350 | 74/80/86 | 22/22/26 |
| 8 | 33860 / 34652 / 36503 | 74/80/86 | 15/16/14 |

El modelo de HUD carga JSON con cuatro anclajes exactos y cortes consecutivos. Debe actualizarse a partir de los nuevos capítulos y dos claros; conservar nombres/segmentos previos y no introducir discrepancia con la física. Los ID de las piezas se asignan al instanciar y su manifest ya existe, por lo que desplazar solo nodos de colección ordinarios no modifica inventario ni progreso registrado. En hielo hay pocas piezas etiquetadas «salto»; permitir piezas ordinarias «derrape» nunca las premiadas por mecanismo, paso alto, espolón o bifurcación. La pared derecha y el sensor/aditamento de portón se trasladan juntos; actualizar los límites de recuperación de objetos. La cámara nueva se inicializa después de instalar la extensión; no cambiar su suavizado ni volver a depender del cambio instantáneo de sentido. Los nuevos enemigos se añaden al final del registro de slots, con apoyo real y refugios actualizados; los perfiles antiguos permanecen sin recalcularse. El control de actividad existente recorta coleccionables fuera de 1900 px; no introducir centenares de callbacks por frame en nodos lejanos.

### Desacoplamiento del HUD y las marcas

El runtime no vuelve a compactar ni repoblar fauna histórica después de añadir estos capítulos. Actualiza solamente el recurso local del nivel (duplicado para no contaminar los recursos cacheados), la pared final, el portón, los cuatro anclajes del corredor y la extensión de las cotas de recuperación de objetos. Las posiciones de farol se reflejan a la vez en sensor, imagen, posición de reaparición y mapa de progreso. Verificar banco con pie y margen de reaparición +55 px. Incorporar los claros elegidos a los refugios de todos los enemigos, incluidas las criaturas especiales con su propio hábitat. Registrar los nuevos objetos por su mismo índice en definición e instancia.

Para el grafo de orientación, conservar todos los cortes antiguos (salvo fin anterior, que ahora es una unión), añadidos de capítulos con nombre y posición y cortes de los dos nuevos slots. Reasignar section 0/1/2 según los anclajes y links consecutivos reversibles; comprobar continuidad y conservar los hitos antiguos. Las pruebas que comparan una antigua coordenada fija o digest del recorrido no constituyen una prueba de expansión; contrastar invariantes de misión y demostrar el recorrido real ampliado. No habilitar un modo de juego que oculte el tramo nuevo.

El registro de contrarreloj guarda un solo mejor tiempo por ID de aventura. La expansión cambia el circuito y hace injusta la comparación; conservar el dato de la edición anterior como marca histórica y comenzar una nueva marca por edición de recorrido, sin borrar medalla, victorias, colección ni perfil. El récord anterior no deberá impedir que una nueva marca sea reconocida.

### Coste previo (sonda diagnóstica, no Android)

En GL Compatibility / Mesa llvmpipe 1280×720, 90 muestras por escena final antigua de 7-1 y 8-1: Cielo mediana 251 llamadas de dibujo, 18,44 ms/p95 28,10 ms; Volcán 116 llamadas, 21,28 ms/p95 29,27 ms. Los dos árboles vuelven a 2 nodos, cero huérfanos al retirar escena. El entorno de software no es un teléfono; repetir bajo condiciones comparables para detectar regresión, no afirmar 60 FPS móviles. La duración simulada usa mandos físicos y no depende de este tiempo de render.

### Resultados del estudio por bioma

- Bosque: medición de brazos históricos 203–328 px/s según combate/altura; salto real simple 124,7–130,3 px de altura y 264 px de carrera, doble 217–228 px / ≈412–418 px. A caballo Ramón mantiene altura y gana tramo horizontal; no se exige montura.
- Coral: 250,62 / 245,13 / 218,37 s con 61,58/55,68/61,94% superficie. Alternar calado, rompientes, nado y superficie, no puentear la progresión con agua simulada. Contrastar los mismos escenarios a 30 compacto espejo.
- Ruinas: 196,53 / 238,78 / 255,22 s. Exige puzle integrado y contrapesos reales, no dianas; una subida de +220 px no puede garantizarse en doble salto a 30 pasos.
- Hielo: 82,25 / 96,85 / 94,88 s con fauna viva, 3 corazones y 82/82; conservar cuatro áreas de nieve, la ampliación da refugios distintos. En salto rápido el límite de alcance difiere del salto lento (169 px aprox.); huecos y recepciones se definen en el peor caso.
- Cristal: 179,1 / 222,8 / 285,5 s en ruta baja; golpe por debajo se detecta por collider y normal, no por una velocidad vertical que ya ha frenado. Resonancia y cristales siempre comprensibles sin sonido.
- Pantano: 127,72 / 142,82 / 148,83 s, 92/92; rodillo de radio100 con giro real mueve un CharacterBody2D ≈105 px/s a 30/60, sin transferir nodos.
- Cielo: 144,8 / 228,7 / 165,5 s con fauna viva, ratio de vuelo 43,5/42,2/44,4%, 82/82. Un curso de vuelo único y destinos anticipados.
- Volcán: 114,6 / 127,6 / 134,2 s, 110/110 sin combate y sin reposicionar al recorrer; puentes 86/86 y lava 66/66. Procedencia y alcance distintos: no comparar tiempo aislado con tiempo de primera partida.

Las ocho fichas propuestas de dinámica pasan el comprobador documental V2; esto no acredita que el nuevo código funcione. La validación funcional, visual y el ajuste temporal deben efectuarse después de terminar el estudio.

### Auditoría de faroles y piezas trasladables

Selección aproximada, a contrastar con cada banco real: 1-1 37%/63%, 1-2 y 1-3 35%/75%; Coral 33–35%/67–71%; Ruinas 35%/65–67%; Hielo 31–33%/66–68%; Cristal 30–36%/64–67%; Pantano 28–32%/69–71%; Cielo/Volcán alrededor de 29–34%/63–73%. Elegir por cercanía al tercio entre lugares seguros verificados, no interpolar una posición si hay un hueco. Mantener el claro de reaparición de Ramón en el suelo, siempre con margen por delante.

En los 24 niveles hay suficientes piezas ordinarias con etiquetas salto/derrape para redistribuir unas pocas sin crear ID. Seleccionar solo estas etiquetas, excluir zonas de secretos y bifurcaciones, cercanía de llaves y claros, premios de mecanismo y los cinco IDs posicionales de la prueba histórica de hielo 4-1. No recolocar las piezas de aprendizaje, llaves, fragmentos o cristal. Las piezas ya tomadas siguen tomadas. Las capturas previas de Cielo/Volcán muestran precisamente el portón y el material anterior; comparar costura y tramo nuevo sin presentar una imagen diagnóstica como recorrido.
