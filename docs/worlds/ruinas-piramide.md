# Ruinas del Sol · Tres aventuras dentro de la pirámide

## Segunda revisión de la especificación 03 · estado vigente

La primera implementación de la especificación (PR #16) creó reflejos reales,
el nicho de reflectores alternantes y el enclavamiento de dos haces. La nueva
revisión parte de ese resultado, no del prototipo anterior. Véase
[encargo y aceptación](../pruebas/ruinas-v2/ENCARGO.md),
[diagnóstico independiente](../pruebas/ruinas/revision2-auditoria-independiente.md),
[mecánica comprobada](../pruebas/ruinas/v2-mecanismos.md) y
[los catorce relés históricos](../pruebas/ruinas-v2/heliostatos.md).

- **3-1 · descubrir.** Prever el siguiente giro antes de accionar, comprobar
  oclusión física sin ajustar visualmente el haz a una recta diferente y
  distinguir las figuras del receptor. El pórtico del vigía ofrece un
  ascenso reversible o paso bajo; el patio hundido permite coronar o
  recuperarse por el suelo y sus peldaños. No se repite una galería de
  tres giros cada vez.
- **3-2 · leer el entorno.** En la primera cámara hay tiempo real para cruzar
  abajo o esperar las terrazas; no se sepulta a quien ocupa el dintel.
  La central alterna reflectores y bandejas de arena móviles según la
  cobertura, incluso después de abrir la puerta. La última permite iniciar
  el derrame desde ambos lados o cruzar abajo y volver por gradas. En la
  cantera se elige cornisa rápida o losa inferior. El contrafuerte y su
  repisa opcional introducen una [pesa solar](../dinamicas/pesa_solar_contrafuerte.json):
  una advertencia visible precede a la única oscilación real; esperar en
  los bordes o continuar por suelo firme evita el golpe.
- **3-3 · preparar y ascender.** En las primeras cámaras de peso se sostiene
  la carga, ambas cotas deben alcanzarse y soltar antes de fijar es reversible.
  En la final se fijan las dos alineaciones físicas y un apoyo auxiliar
  descensor permite ascender directamente desde el contrapeso, sin tener
  que volver a las primeras gradas. Las gradas del templo tienen rescates
  intermedios; la losa final sube al desembarco por su propio carril y
  puede frenarse por peso. La ruta anterior también sigue disponible.
- En toda Ruinas, los pedales históricos mantienen sus IDs y gesto de
  aterrizaje. El reflejo se resuelve en una fuente y receptor locales anclados,
  no mediante líneas largas que atravesaban piedra. Las nueve hojas de portón
  levantan su colisión con el dibujo. Fauna: polvo alto o rasante, ondas
  que viajan realmente y carga de rueda anunciada sin perseguir durante
  la trayectoria. Los apoyos, avisos por forma, pausa contextual y cámara
  anticipan saltos sin cambiar los mandos ni el seguimiento horizontal global.

Se mantienen las 3 llaves, 2 faroles jugables sin curación y 3 claros, los
secretos y tótems aprobados, los límites de colección, la progresión 3/4/5
especies, IDs, Escaral y todas las aventuras ajenas. La lectura de una primera
partida humana en teléfono físico sigue siendo una comprobación distinta.

## Antecedente de la versión anterior (histórico, no contrato vigente)

La entrada sigue en la arena. Dentro, seguir avanzando ya no pide resolver once
versiones de la misma cámara. Las galerías usan el trazado de 0.39: se conservan
los tres huecos de llave, los dos faroles, los secretos, las estaciones históricas
y los IDs de colección. No se añaden botones ni se alarga el mapa.

- **3-1 · Leer reflejos.** Cuatro salas, no once. Un disco enseña a desplegar
  una escalera; en la tercera galería se puede elegir un arco bajo o la ruta de
  la llave, y la última pide un relevo de espejos a dos alturas. El pasaje
  bajo sigue siendo útil para volver y no exige gastar un objeto.
- **3-2 · Leer el suelo.** Tres galerías de lluvia de arena. Los respiraderos
  sueltan una señal corta antes de descargar. La arena deposita terrazas de
  altura creciente; sus cuerpos físicos llevan a la puerta alta. En la
  sala central se puede cruzar por abajo antes de abrir la compuerta, o
  detenerse, agacharse ante la palanca y formar el camino superior. Si el
  paso bajo está ocupado, el cierre espera a que Diego salga. Una duna
  cerrada no bloquea la vuelta por arriba.
- **3-3 · Mover peso.** Las cestas llenas levantan losas de piedra; se ven las
  cuerdas y el nivel de arena. La primera pareja enseña el relevo
  automáticamente. Las otras dos piden subir a la primera losa y volver
  a usar el gesto de agacharse ante la palanca que libera la segunda.
  La galería alta se abre cuando la segunda losa la alcanza, no por una
  espera independiente ni por orientar otro espejo.

Los mecanismos se pausan con el juego. Tras reaparecer, se restauran las
cámaras posteriores al farol sin volver a cerrar lo cruzado antes. Los antiguos
miradores mantienen su cristal opcional y el paso libre por debajo.

## Lectura y acción de la versión anterior (histórico)

- **3-1:** el espejo incide en un relieve solar tallado y revela la
  escalera físicamente de abajo arriba. No hay peldaños invisibles: la
  forma y el borde de un escalón aparecen antes de que pueda apoyarse el pie.
- **3-2:** la palanca central desvía un canal visible a los respiraderos.
  Antes de moverla, el paso bajo permite cruzar y volver. Al moverla, la
  arena construye la ruta elevada y entierra el túnel si está libre.
  Una cornisa fija permite volver a la segunda duna tras fallar un salto,
  sin volver a activar la palanca ni cambiar los faroles de guardado.
- **3-3:** primero se aprende el peso; luego se pasa el relevo sobre una
  losa que sube. La cámara final añade un soporte que se traslada en
  diagonal por su carril y abre la galería al encajar, no al empezar a subir.

## Verificación histórica y continuidad

`test_solar_pyramid_routes.gd` comprueba las escenas del selector, la colisión
de los pasos y el regreso, el lado clásico e invertido de la pantalla, el rearme
y la recogida de las tres llaves. `test_world_03_traverse.gd` recorre las tres
aventuras desde la aparición hasta guardar la victoria sin recolocaciones
(`RUINAS_SUITE=1/2/3`). El recorrido sintético aísla combate y no es una
partida de primera vez ni una medición en teléfono físico.

Para el estado vigente, consultar además las pruebas reales de relés, pesa, rutas, cámara, fauna, pasos bajos y contrapesos en los informes de la segunda revisión.
