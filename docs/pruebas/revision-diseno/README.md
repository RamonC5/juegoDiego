# Revisión de Bosque, Cumbres de Hielo y Volcán · Super Diego 0.45

## Qué se contrasta

Esta revisión corrige el resultado de las PR [#10](https://github.com/RamonC5/juegoDiego/pull/10),
[#11](https://github.com/RamonC5/juegoDiego/pull/11) y [#12](https://github.com/RamonC5/juegoDiego/pull/12).
Base de comparación: entrega conjunta `cae751f6b42859ccd6e62c500e2ace98408cbc2e`;
referencia histórica previa a las tres intervenciones: `d68cad0d97270d28cd43a792654fa6fb2aa6c0f4`.
Se conserva el juego de la remasterización 0.45 sin revertir campaña, perfiles, historia, controles ni acceso libre.
La revisión de criterios abarca las [ocho fichas de jugabilidad](../../specs/gameplay) y
la [dirección de remasterización](../../PROMPT_REMASTER_DEFINITIVA.md), en particular §§4, 6, 8, 9, 13, 15, 16, 19, 20 y 21.
No se reimplementan ni se declaran validadas visualmente las otras cinco campañas.

| Encuentro | Defecto que la regresión física no detectaba | Aceptación de la revisión |
| --- | --- | --- |
| 1-1 | No quedaba clara la relación entre el apoyo, la rama que se recupera y la copa de llegada. | Se ven raíz, apoyo y destino; la señal cambia de forma mientras se abre la ventana. |
| 1-2 | Rama tensada, fruto y descanso parecían piezas separadas. | Desde la montura se distingue qué libera la rama, dónde esperar y por dónde bajar. |
| 1-3 | La sombra se dibujaba fuera de vista al decidir desde la rama alta, y el anclaje de la liana se leía como una barra flotante. | Sombra antes del vuelo en el encuadre real, amarre visible y red de rescate alineada con el apoyo. |
| 4-1 | El zigzag regular y los segmentos repetidos no distinguían bien hielo de nieve ni salto de frenada. | Borde de contacto inequívoco, nieve con volumen y salida alta/baja reconocibles. |
| 4-2 | Bloques oscuros grandes y vetas planas se superponían al fondo y competían con el carámbano. | Refugio integrado en la pared, aviso en la zona jugable y caída legible también sin color. |
| 4-3 | Rieles finos y círculos daban apariencia de prototipo; difícil leer dónde esperar y qué se rompe. | Embarque, soporte, desprendimiento y carril de rescate diferenciados y a la vista. |
| 8-1 | El bastidor tenía perfiles sin cimiento y parecía flotante; no indicaba reserva de inclinación. | Anclaje al terreno, superficie exacta y signo utilizable antes de que baje la punta. |
| 8-2 | El pistón y sus indicadores parecían elementos duplicados o superpuestos. | Vapor situado en el cilindro, aviso temporal y repisa de rescate distintos. |
| 8-3 | Las repisas sumergidas aparentaban tener apoyo, y no era inequívoco qué eslabón se rompía. | Estado no transitable claramente sumergido; fallo de forma y movimiento, descanso y salida legibles. |
| 1-1, 4-1 y 8-1 | El aviso de colección podía quedar detrás del recuadro de Tuti. | El aviso introductorio espera a Tuti y recupera su tiempo. Un logro real usa una zona propia y sigue siendo pulsable. |

## Validación

El contador de aprobados no acredita por sí solo ni la comprensión del recorrido ni la calidad gráfica.
La comparación fija mundo, escena, coordenadas, escala y encuadre. Las capturas son de inspección y no sustituyen
una partida con controles normales. Las pruebas a 30/60 son de simulación. La medición de rendimiento requiere
reloj real y renderer; que pase Godot Compatibility en Linux no equivale a certificar un móvil físico.
Los otros mundos se comprueban mediante regresiones de contrato; no se atribuye el objetivo 80/20 a contar scripts o metros.

### Resultados sobre el candidato

| Mundo | Mecánica específica, a 30 y 60 FPS simulados | Recorrido de las tres fases, a ambas tasas |
| --- | ---: | ---: |
| Bosque | 50/50 | 184/184 |
| Hielo | 37/37 | 105/105 |
| Volcán | 86/86 | 108/108 |

Se usó Godot 4.7.2. Los recorridos manejan a Diego con órdenes de juego y aíslan el combate.
Verifican llaves, faroles y salida, con pruebas específicas para reintentos, fallos de salto y avisos.
La batería integrada pasó sus 26 ejecuciones locales, incluidas rutas representativas de los otros
cinco mundos, controles, transportes, recogida y fauna de las 24 aventuras.
Pasaron las 47 fichas v2 con `--actual` y los 24 unitarios del comprobador.
La sonda transversal de gestos Ruinas/Hielo a 30 FPS reproduce los mismos tres fallos y posiciones
que la base; la de elecciones reproduce los mismos dos fallos de Coral 2-3.
A 60 FPS, su tasa estándar en CI, pasan las 113 y 218 comprobaciones, respectivamente.
Las pruebas de Windows nativo y de instalación y navegación con el APK en emulador
se repiten en la PR; no se atribuyen al candidato resultados de builds anteriores.

### Avisos de interfaz

`tools/tests/test_revision_notice_priority.gd` activa la historia con las entradas del jugador al salir del inicio
en 1-1, 4-1 y 8-1. Prueba superposición, pausa, prioridad y recuperación de la notificación de colección
en dos tamaños. La comprobación inicial de concurrencia, pausa y reanudación detectó **13 fallos de 36**
en la entrega anterior. Al añadir comprobaciones de HUD compacto y desbloqueo auténtico, el candidato
pasó **48/48 a 30 y 60 FPS**. En tamaño estrecho queda el identificador de fase, no una frase cortada.
El aviso introductorio de colección espera a la señal de Tuti; un premio realmente ganado abre otra
zona sin taparla y sigue siendo pulsable. Las 65 comprobaciones de colección pasan a ambas tasas.
El cambio no altera diálogos, duración de la señal, indicaciones en pausa ni condiciones de guardado.

[Antes: Hielo 4-1 a 960 × 450](hud-hielo-antes.jpg) · [Después, mismo encuadre](hud-hielo-despues.jpg).

### Qué cambió en esta segunda pasada

- **Bosque:** el brote y la madera comparten raíz en vez de parecer un resorte que flota. La fruta señala su propia rama y no la diana baja. Con la cámara normal, no hace falta ver la red para leer la sombra: también cae sobre la rama desde la que se decide. La red lleva amarres visibles y sus cantos corresponden al apoyo real.
- **Hielo:** la orilla de frenada y la pista se distinguen por material y silueta. Se sustituyó la masa opaca del refugio por una cornisa glaciar con un carámbano visible. El transbordador se apoya en una estructura ilustrada; la cámara baja suavemente **solo** junto a las cornisas de 4-3, sin zoom, para incluir el primer apoyo de rescate y la cesta. El ajuste de movimiento reducido conserva una señal física de impulso sin la estela ornamental.
- **Volcán:** el bastidor transmite visualmente la carga al terreno. El tablero, los descansos fríos y el pistón tienen cantos diferentes; los eslabones mantienen escala y la abrazadera abierta indica qué lado se carga sin depender del naranja. Las piezas sumergidas no aparentan tener colisión. La sonda de 8-1/8-2 mide **17 ms → 200 ms** entre el aviso y el comienzo de la deriva en la configuración ensayada; no cambia el par, el agarre crítico ni la velocidad de Diego.

Arte nuevo: diez WebP de campaña para madera, anclajes, poses de Plumín, cornisa, carámbano, cesta y torre.
Se reutilizaron texturas de la propia remasterización que ya daban profundidad —incluidos los materiales de fundición—.
Los marcos y sombras que informan colisiones no sustituyen a los rasters del mundo.

### Evidencia visual

Las láminas muestran las tres fases por mundo: arriba la entrega anterior y abajo el candidato.
[Comparación Bosque](comparativa-01.jpg) · [Comparación Hielo](comparativa-04.jpg) ·
[Comparación Volcán](comparativa-08.jpg) · [Avisos en gris](avisos-gris.jpg).

[Referencia en tres tiempos: 0.45, entrega anterior y revisión](referencia-045.jpg).
En los tres puntos de la lámina coinciden coordenadas de Diego, cámara y resolución en los tres árboles.
La referencia histórica sirve para contrastar composición y material, no para exigir el mismo terreno
cuando las nuevas mecánicas necesitan bordes y apoyos distintos.

Se revisaron 63 encuadres por versión y 18 tomas de avisos; 61 encuadres conservan la misma posición
de cámara, y los otros dos muestran el cambio deliberado de 4-3. Las posiciones de inspección y sus
estados físicos se mantienen. En 8-3, el encuadre general fija una coordenada y no representa
el apoyo de Diego; la secuencia de aviso por separado muestra el puente después del drenaje.
Para reproducir las dos tomas, usa Godot 4.7.2 y la misma sonda `tools/tests/capture_revision_diego.gd`
en ambos árboles, con imagen visible en Compatibility. Para avisos activos, añade `--avisos`
después de la ruta de salida; para medir, usa `--perf` y omite `--fixed-fps`.

- [Bosque 1-3: aviso del ave antes y después](bosque-avisos.jpg).
- Hielo: [acabado y refugios](../hielo/revision-diseno.webp), [lectura en gris a 640 px](../hielo/revision-640-gris.webp).
- Volcán: [aviso y salida del vapor en 8-2](../volcan/revision-8-2-vapor.jpg), [apertura del anclaje en gris en 8-3](../volcan/revision-8-3-anclaje-gris.jpg).

### Coste de dibujar el nuevo arte

La primera pasada se descartó: la mediana del p95 de las nueve fases subía de **35,41 a 39,06 ms**.
La pista de Hielo se dividió en sectores que dejan de dibujarse fuera de pantalla, con las mismas texturas
y colisiones. Cada cruce del Volcán usa un atlas estático distinto, generado en autoría, no al cargar
la fase. Cadenas en movimiento, rotura, tableros, vapor y colisiones siguen siendo dinámicos.

La nueva prueba A2/B2/A3 dio una mediana p95 de **35,41 / 35,80 / 36,24 ms**.
En 4-3 se pasó de **712 a 270** llamadas de dibujo; en 8-3, de **245 a 213**.
No todo aguanta igual: el p95 de 1-2 quedó en **52,19 ms** frente a **46,40–49,79** y el de
8-1 en **38,00 ms** frente a **31,25–33,96**. El peor pico de texturas sube **18,1 MiB**
en el renderer probado. [Mediciones por fase y metodología](perfiles.md).
Se considera un candidato para validar, no evidencia de 60 FPS ni garantía de rendimiento en Android.

### Límites a conservar al evaluar

El nuevo encuentro en el Bosque no exige un salto perfecto: la ruta baja sigue siendo válida y conserva
sus llaves. Los recorridos más largos mantienen algunos portones y puzzles reiterados de la base;
no son una nueva campaña de 24 fases ni demuestran que se haya alcanzado un 80/20.
La marca de autoría de **9,2–10,94 minutos** en 1-1 sigue vigente; los 260,48 s simulados sin combate
son un recorrido condicionado, no una partida de una persona. Verificar en un móvil físico y con una
primera partida sigue siendo necesario antes de declarar alcanzados la fluidez y el ritmo objetivo.
