# Segunda revisión de Ruinas · lectura del salto, pausa y mandos

Base: `f2a25b494c92c7a5039e77f40be47e929ac3af1d` (PR 16 fusionada).
Se conserva la [primera auditoría de cámara](camara.md). Para comparar los
recorridos nuevos se utiliza además `1273ae7326d45c0d33bfc355fab8a58347498c6e`
(relés, física y rutas ya integrados, **antes** de anticipar sus apoyos),
contra `e044f08` / `ef17716c3e6a8d07b17198efe31c59489b7ec589`.
La extensión compacta al resto de la aventura es
`3aff34c1ad9ce780f3c3f878ef952db78cbb7247` / `b11750c`.
Godot 4.7.2 oficial. Compatibility real con llvmpipe en las capturas.
Son árboles de producción de esta revisión, no APK de estreno.

## Antes de cambiar

- La escena emitía instrucciones, pero `_show_hint` las ocultaba durante
  juego (regla de no pintar rótulos en escenario) y la ayuda general en
  pausa no decía si Diego debía **aterrizar, agacharse y soltar o mantener
  el peso**. En 640×360 lógico, quedaba bajo tres filas de botones.
- **Aterrizaje ciego aun con el mismo salto físico.** En 1200×540,
  saliendo de los retos 3-2/3-3 por el apoyo y378, el siguiente y452 se
  proyectaba a **546,38**, fuera de la pantalla. En 1273ae7, un salto de
  heliostato de 130,4px dejaba el pedal fuera en 34/44 cuadros observados;
  en contrafuerte faltaba el destino en 52/74 y en desembarco en 35/44.
- **Caída recuperable que no se veía.** En vigía el siguiente apoyo
  quedaba en y551,66; en patio el fondo y688 se proyectaba a y558,70, en
  cantera el rescate y668 a y701,26, en gradas el apoyo a y564,86.
  Todas a 1200×540. La primera corrección de cantera aún quedaba corta
  en espejo reducido/teclado rápido: y567,5 / 553,4. Esperar al borde
  para iniciar el encuadre no garantizaba lectura previa.
- **Interferencia real de la tarjeta de colección.** En 640×360 la
  introducción medía 217,6×100, de y100 a y200. El comienzo común del
  gesto en x166,4 o x473,6, y172,8 se probó con eventos de pantalla.
  Según la mano elegida, el arrastre no agachaba o el toque de Acción
  abría Colección accidentalmente. La corrección inicialmente se limitó
  a cámaras ópticas; al repetirla en los tres arranques y los seis
  nuevos sitios (normal y espejo, 18 casos) la tarjeta derecha seguía
  interceptando uno de los pulgares en los **18**: prueba exterior
  anterior 76/175.

## Decisión UX e integración

No se cambia un mando, una tecla, el espejo ni el salto variable
predeterminado. La guía **sólo se consulta en pausa**: una o dos frases
cortas antes de la rejilla, Continuar visible y el resto de acciones y
ajustes en el mismo scroll. Distingue saltar al pedal, agacharse y
soltar, observar la sombra, mantener el contrapeso, elegir ruta y esperar
la pesa opcional. Lee el estado de la sala sin decir el índice de una
orientación correcta. Si Arcilón anuncia polvo alto o raso, o el
escarabajo de galería avisa, la pista interpreta ese aviso real; no
anticipa un ataque futuro ni escribe texto encima de Diego.

La cámara X conserva la velocidad física y el amortiguador compartido;
**no hace zoom al saltar, girar ni resolver**. La escala se fija por
lienzo: 1.0 en 1280×720, 0.88 en 1200×540 y 0.52 en 640×360. La cámara
Y consulta puntos de luz, pedales y apoyos con colisión; las bandejas y
losas conservan su cota actual. En el heliostato mantiene el pedal hasta
aterrizar. En los seis sitios nuevos lee las formas reales de
`ForestPlatform`/`ForestMovingPlatform`, y anticipa su próxima cara.
Muestra cornisa y rescate con tiempo, incluso con el pulgar suelto.
Desde repisa y235 son legibles los dos descensos a y440/y523 (caída
derecha 288px). El cristal y su apoyo se ven antes de decidir el doble
salto. La pesa sólo encuadra sus tres puntos de aviso si Diego elige la
ruta elevada; la inferior no la arma ni fuerza su encuadre. Ningún
dibujo de amenaza se convierte en un apoyo.

En toda aventura W3 de altura lógica menor de 440, la tarjeta de
colección es aviso **informativo** compacto, no zona de entrada. Reduce
el ejemplo a 58px, conserva nombre y texto íntegros para accesibilidad
(`LIVE_POLITE`), y no abre Colección cuando un gesto empieza encima.
El botón superior y el menú de pausa conservan los accesos inequívocos.
Un error de guardado nunca se acorta. Al ampliar restituye el botón
interactivo y el texto visible original. No cambia la interfaz de otros
mundos ni la arena de Escaral.

## Resultado local y falsación

| Prueba | 30 imágenes/s | 60 imágenes/s |
| --- | ---: | ---: |
| `test_ruins_route_camera_v2` con `RUINS_ROUTE_CAMERA_ALL=1`: 14 heliostatos, seis lugares, pesa, percha, 27 combinaciones (e044) | 1405/1405 | 1405/1405 |
| `test_ruins_notice_touch_v2`: aviso, premio, error, 18 focos exteriores, ambas manos y resize con toque real (3aff) | 247/247 | 247/247 |
| `test_ruins_readability_v2`: pistas, giro corto, derrame, peso soltado y descenso (árbol previo a la percha) | 793/793 | 793/793 |
| `test_ruins_tactical_pause_v2`: avisos naturales Arcilón/escarabajo y pausa táctil normal/espejo | 97/97 | 97/97 |
| `test_ruins_camera_controls` normal y 1200×540 (e044) | 263/263 | 263/263 |
| idem, `RUINS_CAMERA_TINY=1` (e044) | 188/188 | 188/188 |
| `test_ruins_resize_compact` (e044) | 36/36 | 36/36 |

Las matrices de cámara/avisos correspondientes no acumularon huérfanos.
Las ejecuciones GL focales de encuadre dieron 25/25 (3-1 1200),
47/47 (3-2 1200 con pesa) y 57/57 (3-3 640 con percha); el
aviso final en 640/resize dio 219/219 incluyendo capturas, sin
error de script.
Sin soltar la orientación por código, la prueba de bandeja usa sus
colisiones actuales y no la y fija anterior. Los descensos exigen
cara/cuerpo real de destino, normal de suelo y apoyo dentro del
rectángulo, y energía intacta, no centrar el pie en un píxel arbitrario.
Se usan eventos de pantalla reales y salto variable. No se asigna
estado ni reloj a la pesa.

**Regresión externa:** en el checkpoint Windows anterior #387 la prueba
de ruta a 30 dio **850/856**, seis fallos: tres intentos con teclado
habían llegado físicamente a la repisa del contrafuerte (x40013,77
y445,93, pero el centro elegido por el test estaba más lejos) y tres
focos de cantera aún dejaban oculto su rescate. Se documentan, no se
cuentan como aprobados. `e044f08` comprueba el contacto con el collider
real del contrafuerte y presenta el fondo de cantera incluso con el
pulgar suelto; las regresiones puntuales y la nueva matriz exhaustiva
local de arriba están limpias. La reejecución Windows del árbol
definitivo es independiente de esta constatación.

En 1200×540 los apoyos y452 pasan a y508,64 visible, patio y688 a
y508,64 y cantera y668 a y508,64 en los controles problemáticos.
Los tres heliostatos focales pasan de 10/44 a 44/44 cuadros con destino
legible, contrafuerte de 22/74 a 74/74 y losa de 9/44 a 44/44.
En 640×360 reducido/espejo, la percha muestra el desembarco a y294,96 y
el peldaño derecho a y336,56 antes de dejar el apoyo. Diego baja
físicamente a cada uno; no se ha movido un peldaño desde la cámara o la
prueba.

## Lectura del suelo durante combate y losas

La inspección cruzada de los avisos de Pilastrón detectó otro defecto:
durante el salto para esquivar su onda, la cámara seguía a Diego hacia
arriba y dejaba fuera su suelo de regreso, incluidos los pies del
gigante. Se reprodujo en `a1e177b` (árbol integrado de esta revisión,
no en el repositorio inicial), con el enemigo real de 3-2, su doble
onda efectiva y sin invulnerabilidad manual de Diego. En 1200×540,
**34/44** muestras de vuelo ocultaban ambos puntos; corregido en
`cf07ed0`, las 44/44 muestran actor y apoyo, con el mismo ápice de
130,399px, salud 3/3 y X sin desviación en salto vertical. Tampoco se
pierde el encuadre en un giro durante el vuelo. Cruzar un hueco real
se contrasta contra rayos físicos: las cuatro muestras sin cuerpo
bajo los pies carecen de destino de suelo (INF), no se inventa una
superficie bajo Diego.

Una segunda reproducción descubrió el mismo fallo al saltar sobre
la losa histórica `ruinas_01_08_0` de 3-1. Sobre la plataforma
parada de 225px sólo se veían 10/44 muestras en 1200×540, pese a
regresar sobre el mismo collider. `783ecd6` memoriza la referencia
de soporte del cuerpo que realmente transporta al personaje, no
su posición de arranque ni el final del raíl. Se comprueba parada
y subida física de la losa: desde su cota y586, el cuerpo se
desplaza 115,42/111,63px durante el salto (30/60 imágenes/s),
Diego vuelve a la misma cara con 3 vidas y la cámara muestra
22/22 y 44/44 muestras en parada, 21/21 y 41/41 en movimiento.
La cota se contrasta con la transformada de colisión, en una
muestra de cámara **posterior** a su proceso; la sonda no utiliza
una posición de vuelo anticipada o congelada. Al saltar fuera de
la anchura física, no se persigue la losa. En los nueve casos se
restaura el encuadre al recuperar sobre el mismo soporte.
No se modifica el zoom, X, la masa, la velocidad ni el camino
de la losa o de Diego.

| Regresión adicional (a1e177b + cf07ed0 + 783ecd6) | 30 imágenes/s | 60 imágenes/s |
| --- | ---: | ---: |
| `test_ruins_ground_jump_camera_v2` (3 tamaños × 3 modos, combate, inversión, hueco, losa en reposo/movimiento/salida) | 199/199 | 199/199 |
| `test_ruins_camera_controls` (cf07ed0) | 263/263 | 263/263 |
| idem, `RUINS_CAMERA_TINY=1` (cf07ed0) | 188/188 | 188/188 |
| `test_camera_reversal` compartida (cf07ed0) | 134/134 | 134/134 |

![Salto real de combate, antes a1e177b y después cf07ed0; mismo enemigo, mismo momento](camara-v2/salto-firme.webp)

El par de capturas es Compatibility GL 1200×540, mismo instante
del salto para esquivar el ataque, con la misma salud 3/3. Es
una prueba focal: los otros enemigos se aíslan, pero el gigante
anuncia y golpea de verdad; no se atribuye prueba humana ni
rendimiento móvil. El aviso de entrada a Colección sigue siendo
el botón interactivo normal en 1200, según diseño; no tapa al
jugador, gigante ni suelo en la vista corregida.

## Capturas comparables

![Antes/después · el destino del salto al heliostato](camara-v2/heliostato-apice.webp)

![Antes/después · desde la misma cornisa, ver cantera inferior](camara-v2/cantera-rescate.webp)

![Percha opcional · dos destinos de regreso en 640×360](camara-v2/percha-retornos-640.webp)

![Aviso compacto · mismo nicho antes/después, y la cantera exterior](camara-v2/aviso-compacto.webp)

Las capturas de encuadre son de los árboles indicados (1273ae7 y e044), mismo foco
y lienzo, Compatibility GL, no fotografías de teléfono ni partida de
una persona. El aviso compara f2a25b4 con 3aff34c; la tercera vista
muestra el caso exterior, no un supuesto antes/después de la misma
sala. Algunas muestran el escudo transitorio de la recuperación
espacial estándar: los bancos focales preparan la aproximación por la
recuperación real de la escena y aíslan fauna para medir cámara/apoyos.
Los ensayos vivos de fauna y rutas completas están en sus informes.
Las capturas no atribuyen los acabados posteriores de arte al árbol
anterior y tampoco miden FPS de un móvil.

## Reproducción

Importar con Godot 4.7.2, perfil de prueba independiente. El reloj fijo
contrasta cadencia de pruebas, no es una métrica de rendimiento.

```sh
for fps in 30 60; do
  RUINS_ROUTE_CAMERA_ALL=1 godot --headless --audio-driver Dummy --path . --fixed-fps "$fps" --script tools/tests/test_ruins_route_camera_v2.gd
  godot --headless --audio-driver Dummy --path . --fixed-fps "$fps" --script tools/tests/test_ruins_notice_touch_v2.gd
  godot --headless --audio-driver Dummy --path . --fixed-fps "$fps" --script tools/tests/test_ruins_readability_v2.gd
  godot --headless --audio-driver Dummy --path . --fixed-fps "$fps" --script tools/tests/test_ruins_tactical_pause_v2.gd
  godot --headless --audio-driver Dummy --path . --fixed-fps "$fps" --script tools/tests/test_ruins_camera_controls.gd
  RUINS_CAMERA_TINY=1 godot --headless --audio-driver Dummy --path . --fixed-fps "$fps" --script tools/tests/test_ruins_camera_controls.gd
  godot --headless --audio-driver Dummy --path . --fixed-fps "$fps" --script tools/tests/test_ruins_resize_compact.gd
  godot --headless --audio-driver Dummy --path . --fixed-fps "$fps" --script tools/tests/test_ruins_ground_jump_camera_v2.gd
  godot --headless --audio-driver Dummy --path . --fixed-fps "$fps" --script tools/tests/test_camera_reversal.gd
done
```

Para capturar un foco, usar ventana Compatibility (no `--headless`),
por ejemplo `RUINS_ROUTE_VIEW_HEIGHT=540 RUINS_ROUTE_VIEW_MODE=normal
RUINS_ROUTE_VIEW_PHASE=2` y `-- --capturas=/directorio`. Para reproducir
sólo los seis sitios exteriores del aviso y los arranques:
`RUINS_NOTICE_OUTSIDE_ONLY=1`. No se ha comprobado el lector de pantalla
en dispositivo físico ni una partida humana de la edad objetivo.

## Comprobación sobre producción congelada

Árbol de `game/` **4c02b98b6e9336b177a382d6794d7c631ddfc4fa**
(`9783722`, copia de ensayo `d1a6251`; los commits posteriores de
pruebas y documentación no cambian ese árbol).

| Ensayo | 30 imágenes/s | 60 imágenes/s |
| --- | ---: | ---: |
| Rutas, heliostatos y apoyos de retorno, matriz completa de 27 combinaciones | 1405/1405 | 1405/1405 |
| Suelo firme, subida y bajada de losa, borde y salto sobre hueco real | 211/211 | 211/211 |
| Lectura y controles, pausa, incógnitas ópticas, escenas reales | 793/793 | 793/793 |
| Sonda independiente de visibilidad de los cinco premios reubicados | 180/180 | 180/180 |

**4.818 aserciones oficiales**, más 360 observaciones focales
independientes; sin errores, avisos de ejecución ni huérfanos en los
ocho registros. Se prueban las tres resoluciones y controles clásicos
normales/espejo y teclado. La sonda de premios localiza la forma
visible completa (centro ±15 px) antes del salto y verifica que no se
tapa con HUD/botones; los otros ensayos prueban el contacto real.
En 3-3 se abre la cámara de dos haces, toma llave y camina sobre
la repisa y378 para comprobar el nuevo premio (41235,245). El
nicho definitivo (28051,395) permanece visible en ambas ventanas.
Esta sonda focal no sustituye el ensayo de cobro de los cinco IDs ni
la partida continua.

```bash
for fps in 30 60; do
  RUINS_ROUTE_CAMERA_ALL=1 godot --headless --audio-driver Dummy --path . --fixed-fps "$fps" --script tools/tests/test_ruins_route_camera_v2.gd
  godot --headless --audio-driver Dummy --path . --fixed-fps "$fps" --script tools/tests/test_ruins_ground_jump_camera_v2.gd
  godot --headless --audio-driver Dummy --path . --fixed-fps "$fps" --script tools/tests/test_ruins_readability_v2.gd
done
```

La validación de cambios de cámara anterior, `6d9744e`, superó
6.748 verificaciones de un conjunto más amplio (aviso/tacto, resize,
pausa, giro y controles históricos incluidos); no se computan como
pruebas de esta congelación ni como FPS de teléfono.
