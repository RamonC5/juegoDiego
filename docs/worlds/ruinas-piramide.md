# Ruinas del Sol · Tres aventuras dentro de la pirámide

## Revisión actual de la especificación 03

Véase [Ruinas · exploración, luz y mecanismos antiguos](../pruebas/ruinas/README.md). La primera puerta y las cuatro galerías de 3-1 leen la reflexión real y anticipan el tramo antes de desplegar sus apoyos. La cámara central de 3-2 sustituye la duna repetida por dos reflectores, derrame alterno, nicho y galería exterior; la cámara final de 3-3 sustituye el segundo relevo repetido por una lente elevada mediante contrapeso, dos haces y fijación antes del ascenso. Se mantienen los otros dos encuentros de arena y los otros dos de peso como aprendizaje y práctica. No cambian llaves, faroles, secretos ni controles.

## Antecedente de la versión anterior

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

## Lectura y acción sin repetir salas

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

## Verificación

`test_solar_pyramid_routes.gd` comprueba las escenas del selector, la colisión
de los pasos y el regreso, el lado clásico e invertido de la pantalla, el rearme
y la recogida de las tres llaves. `test_world_03_traverse.gd` recorre las tres
aventuras desde la aparición hasta guardar la victoria sin recolocaciones
(`RUINAS_SUITE=1/2/3`). El recorrido sintético aísla combate y no es una
partida de primera vez ni una medición en teléfono físico.
