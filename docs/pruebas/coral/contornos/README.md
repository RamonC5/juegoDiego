# Costa de Coral · contornos de gruta, muelle y Cueva de Marea

Base: `546ace43c25d95c13f095580cc038e40a30bd00b`. Incidencia del 23/12/2026.
Revisión junto con la [corrección del calado del nado](../superficie/README.md).
Se contrastaron `docs/specs/gameplay/02-coral.md`, las reglas de diseño 0.45 y los
recorridos actuales. No se añade ni se cambia un secreto, premio, llave,
farol, enemigo, tramo de misión o control; se mejora su forma y material.

## Cambios visibles y físicos

- **2-1**: se elimina el rectángulo azul plano de la Gruta de las Conchas.
  Caliza cálida con bordes convexos erosionados, repisas de arrecife original
  y profundidad oscura detrás. Conserva la abertura agachada y su techo.
- **2-2**: el muelle conserva las cotas y las repisas; madera pintada de
  Coral, tornapuntas, soportes que llegan al suelo y roca erosionada. Se
  elimina el fondo rectangular y la apariencia de musgo del bosque.
- **2-3**: Cueva de Marea, repisas y rampa con piedra texturizada en lugar
  del triángulo plano. Once bordes de las zanjas redondeados con collider
  convexo coincidente. La junta superior de rampa y orilla se mantiene
  continua. Una revisión intermedia mostró que un bisel en esa junta podía
  bloquear a Diego a 60; se eliminó exclusivamente ese bisel y se repitió
  la salida a 30 y 60 (32/32 ambas). No se relaja ninguna aserción.

Solo se emplean materiales raster originales de Coral. El contorno de cada
cuerpo sólido queda dentro de su rectángulo de autoría; la imagen y la forma
física son el mismo polígono. Las repisas unilaterales conservan el contacto
superior original; sus bordes inferiores son ilustración, no paredes. Fondo
decorativo sin colisión. Sin redibujo/creación de máscaras cada fotograma.

## Capturas reproducibles

**24/24 pares** con posición física de Diego, salud, cámara y zoom idénticos:
3 aventuras × entrada/interior/salida/refugio × 1280×720 y 640×360. La cámara
se fija únicamente para la comparativa; no se modifica en el juego. La
prueba gráfica usa render Compatibility / llvmpipe y audio silenciado;
la versión gris es conversión de las capturas, no otra prueba de juego.

- [Los tres escondites en 640](640-secretos.webp).
- [Refugios en 1280](1280-refugios.webp).
- [Refugios en escala de grises](640-refugios-gris.webp).
- [Condiciones y llamadas de dibujo por captura](comparativa.json).

Llamadas de dibujo en sitios de secretos: media 65,17 → 70,56; en los
refugios: 416,67 → 414,33. Rango de todas las muestras 50–523 → 57–523.
Se trata de capturas focales con render software, no de medición de FPS en
móvil ni de mejora universal de rendimiento.

## Comprobaciones físicas y alcance

- `test_coral_contour_contract.gd`: **159/159 a 30 y a 60**. Diez sólidos
  de secretos, doce repisas y once bordes redondeados: vértices visuales
  iguales al collider, dentro del rectángulo histórico, triangulación y
  contacto de suelo comprobado con rayos reales. Se conserva el apoyo central.
- `test_coral_surface_integrity.gd`: **53/53 a ambas cadencias** en la revisión
  integrada, orillas 76/76 y tacto continuo 93/93. Corazán no cambia su cámara.
- Las seis fichas `--actual` de Coral correctas. [Alcance](alcance.json):
  se instancian 32 escenas de la campaña con el inventario de `test_crystal_revision_scope.gd`
  en modo captura antes/después (222/222 cada captura); **29/32 idénticas**.
  Las únicas diferencias son los hashes de geometría estática y plataformas
  de los tres niveles de Coral; posiciones y tipos de colección, misión,
  faroles, fauna, tuning, IDs, ocho jefes y otros 21 niveles intactos.

```bash
for fps in 30 60; do
  CORAL_SURFACE_RATE=$fps godot --headless --fixed-fps "$fps" --script tools/tests/test_coral_surface_integrity.gd
  godot --headless --fixed-fps "$fps" --script tools/tests/test_coral_contour_contract.gd
  godot --headless --fixed-fps "$fps" --script tools/tests/test_coral_level_03.gd
  godot --headless --fixed-fps "$fps" --script tools/tests/test_coral_crossing.gd
done
godot --rendering-method gl_compatibility --fixed-fps 60 --script tools/tests/capture_coral_organic_shore.gd -- /tmp/coral-capturas
godot --headless --fixed-fps 60 --script tools/tests/test_crystal_revision_scope.gd -- --capture-reference=/tmp/coral-alcance.json
```

La suite amplia de 2-1 a 30 tiene una aserción de pinza en tierra que ya fallaba
exactamente igual en base, a x510,5249; 60 pasa. El test de Corazán a 30 falla
sus dos lanzamientos consecutivos igual en base, 60 pasa. No se afirma
prueba humana ni teléfono físico. El APK definitivo se valida por GitHub Actions.

### Integración final

Travesía completa de las tres aventuras con fauna viva, pausa durante ataque,
llaves y faroles, derrota real/recuperación en 2-3, meta y acceso a Corazán:
**119/119 a 30 y 119/119 a 60** sobre la integración final. A 30 los tiempos
simulados fueron 311,52 / 271,02 / 306,18 s (base 304,50 / 268,52 / 299,37 s).
A 60, 311,52 / 271,50 / 306,18 s. Salen con dos corazones y todas las llaves.
No se cambia distancia; los segundos corresponden al conductor automatizado.
Ruta oceánica 59/59 a cada cadencia; 2-2 31/31, 2-3 32/32 ambas. A 60, 2-1
32/32, Corazán 55/55, objetos7/7, orientación210/210, ruta táctil48/48,
depredadores83/83, cambio de fase169/169 (0 huérfanos) y cámara134/134.
Exportación local del **paquete de datos** Android exit code 0, 100.850.262
bytes con scripts compilados, shader de caliza y sin documentación; diagnósticos
locales de escritura del caché/editor al cerrar, no error de compilación.
No es un APK instalable; validación Android en CI pendiente.

### Diagnóstico del Action #402

El Action #402 no llegó a compilar el APK: la suite histórica
`test_coral_ocean_fauna.gd` dio 428 comprobaciones, un fallo en Erifaro 2-3.
El encuentro iniciaba por teletransporte a `home + (-54,-8)`, dentro del
escalón del arrecife. En la geometría antigua la cápsula era expulsada a
(6419,82;1588,85), con línea de visión libre; en la redondeada quedó a
(6394,06;1629,11), tras el borde, línea de visión **bloqueada** y salud 3/3.
Durante los 90 ticks no hubo aviso ni daño, comportamiento correcto para
un enemigo que no puede atacar a través de roca. No se toca IA, área de
ataque, calado, terreno ni duración del aviso para hacer pasar una prueba.

La sonda ahora nace a `home + (54,-65)`, por encima y al lado libre de su
mismo arrecife, dentro del alcance del erizo. Se añade una aserción de
cápsula libre de terreno y raycast sin obstáculo antes de exigir el aviso.
Conserva las aserciones de aviso, dirección fijada, ataque y esquiva sin
daño. Resultado: **433/433 a 30 y 60** sobre main 8e15489; la misma prueba
actualizada también **433/433 a 60** sobre el árbol base exacto 546ace4.
La corrección del fixture no modifica ningún archivo de producción.
