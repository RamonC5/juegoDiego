# Dos rutas que cambian de regla: Pantano y Volcán

Estas variantes sustituyen las antiguas alternativas elevadas de las seis
aventuras. No añaden recorrido obligatorio, habitaciones secretas, llaves,
botones ni faroles. El suelo sigue transitable de extremo a extremo a paso
normal. Los objetos opcionales conservan el presupuesto de colección y se
escogen del inventario histórico, sin cambiar el esquema guardado.

## 6 · El peso elige el camino

- **6-1:** la plataforma baja permite observar el gozne. Un pie en un extremo
  baja ese lado y levanta el opuesto; sin carga vuelve al centro. La variante
  se enseña en la bancada posterior a la última liana de la primera cadena,
  fuera del arco que capturaba el salto en el desvío anterior.
- **6-2:** el extremo derecho cargado mantiene la inclinación durante 1,5 s
  mientras se cruza hacia la izquierda. Se puede saltar desde la punta alta a
  una repisa de raíces que queda fuera del camino inferior.
- **6-3:** el barril en la estera se recoge y lanza con la acción habitual.
  La cesta recibe el barrido físico, se queda con el barril, baja la punta
  derecha y despliega una pasarela superior. Una vez desplegada se puede
  recorrer el balancín y saltar a ella. Un fallo no quita el acceso principal:
  el objeto vuelve a la estera. Al reaparecer antes del dispositivo vuelve
  a su puesto; después del dispositivo se conserva el contrapeso resuelto.

## 8 · Leer el ciclo de presión

- **8-1:** una entrada fija deja ver una sola cámara, su placa de vapor y
  el manómetro. Mientras sale vapor blanco se carga; el émbolo sube cuando
  se cierra el escape. El ascenso permite saltar a una repisa segura.
- **8-2:** dos cámaras con un desfase explícito. Se puede preparar el segundo
  salto mientras el primer émbolo se extiende y el siguiente aún avisa.
- **8-3:** hay dos alturas y una ventana elevada más corta en el segundo
  émbolo. Las brasas altas se alcanzan al encadenar el salto y la corrección
  aérea existentes. Si se pierde la ventana, el suelo firme inferior sigue
  disponible. La pausa congela todo el ciclo; reaparecer antes lo rearma.

Las tuberías, manómetros, sogas y goznes indican el movimiento con silueta y
animación; no requieren distinguir un color o escuchar el juego. Se reutilizan
los materiales pintados del juego. Las rocas térmicas obligatorias y la
recuperación de puentes, dragas y balsas mantienen sus contratos anteriores.

## Comprobación reproducible

`godot --headless --fixed-fps 60 -s res://tools/tests/test_swamp_volcanic_machines.gd`
usa las seis escenas de producción y eventos táctiles, con enemigos aislados.
Comprueba el paso inferior, el peso sobre el balancín, la captura del barril
y el acceso real a la pasarela alta; comprueba el manómetro, la sincronía de
ambos émbolos y un salto real entre cámaras hasta la altura de las brasas.
La prueba resitúa al comienzo de estas estaciones, no acredita una partida
humana continua ni pruebas físicas en un móvil.
