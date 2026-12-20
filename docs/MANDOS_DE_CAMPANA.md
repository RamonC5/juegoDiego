# Mandos de campaña: gestos y cruceta opcional

Desde 0.43, los gestos conservan la dirección analógica a la izquierda, y
Acción a la derecha funciona al soltar un toque corto, incluso fuera del
indicador de Acción. El botón SALTO / BRAZADA ocupa una zona exclusiva en
ese lado. Un deslizamiento, un contacto cancelado o una transición entre
tierra y agua no lanzan por error. Se pueden invertir los lados y volver
a la distribución de 0.36.1 desde Pausa sin borrar ajustes ni partidas.

El modo opcional tiene cruceta visible y dos botones separados. En tierra,
izquierda y derecha mueven, arriba trepa y abajo agacha. Se puede deslizar el
mismo pulgar entre direcciones; una diagonal decidida permite agacharse y
avanzar. Salto responde al tocar, no al soltar. Una pulsación breve da un salto
bajo útil, y mantener el botón aumenta la altura. Para el segundo salto hay que
soltar y volver a pulsar. Acción recoge o lanza independientemente de la
dirección y del salto. En Islas, mantener Salto al salir de la vela señalizada
sigue desplegando la cometa.

En Coral, la misma cruceta adquiere dos ejes continuos. El pulgar que baja por la
playa conserva la dirección al entrar o salir del agua. Salto cambia a Brazada
sin mudarse de sitio. Acción conserva el lanzamiento sumergido donde ya estaba
permitido. No se toca la simulación del agua ni los descansos de Cumbres.

Con la cruceta, la dirección sostenida acelera progresivamente hasta la carrera anterior; al
soltar o invertir, la frenada es más rápida. El control aéreo permite corregir y
conserva mejor el impulso al soltar. Las alturas máximas y el doble salto de la
campaña no se recortan. Los controles de teclado y mando utilizan la misma curva.
Se conservan el margen al abandonar un borde y la pulsación anticipada antes de
aterrizar. La física del hielo, el balanceo y el impulso por rama tienen
prioridad en sus respectivos contextos.

Ajustes persistentes: **intercambiar manos**, **salto alto con una pulsación**,
**tamaño del control** y **gestos clásicos**. Los perfiles de versiones anteriores
conservan teclas y ajustes; no es necesario borrar la partida. Los gestos de 0.35
se prueban como perfil independiente. Perder el foco o entrar en pausa cancela
los contactos, y arrastrar un dedo de dirección hasta Acción no dispara el botón.

Pruebas: `test_visible_campaign_controls.gd` usa las 24 escenas y las entradas
reales del motor (táctil en el lienzo y eventos de mando inyectados). Mide altura
baja y alta, carrera/frenada, acciones independientes y cancelación de contactos,
y verifica movimiento en tierra, playa, océano e hielo. No equivale a una
partida completa observada con un niño. La prueba de Android usa gestos reales sobre el APK instalado y verifica
el salto, el movimiento y la recuperación de postura bajo una plataforma.
La comprobación en un dispositivo físico sigue pendiente.
