# Costa de Coral · catálogo de fauna normal y combate V5

Referencia negativa: `de3f192`, versión publicada #435. El alcance
incluye exclusivamente las cinco especies del catálogo y la pinza
gigante de la fase 2. Los cuatro encuentros adicionales y Corazán
se verifican separadamente. No se modifican plazas, tallas aprobadas,
daño, premios, llaves, máscaras generales o niveles.

## Resultado de implementación

- Brincamar y Rayaleta persiguen a Diego en su volumen y cota reales,
  con aceleración, corriente, orientación y recuperación física; la
  salida del agua del Brincamar superficial conserva la balsa.
- Pinzamarea y Erifaro siguen únicamente sobre su apoyo real; Tintapop
  permanece anclado, cambia orientación y no se desliza por el arrecife.
- TELL conserva el gesto corporal móvil, no una trayectoria fijada o
  señal de detección. El compromiso nace al ejecutar el golpe. La
  nube emitida de Tintapop usa su radio físico y motivos de tinta del
  atlas original, sin dibujar un impacto futuro. La defensa física se
  recorta por LOS, no por una aproximación visual de la traza.
- Impulso de delfín del jugador: sonda sin mutación sobre la forma
  física, sólo el primer contacto válido en el mismo medio y con LOS
  seleccionado por el escenario. Derrota por ventana válida conserva
  la misma señal y conteo, no añade HP por talla. Púas y pinzas activas
  bloquean; la carga de peces se esquiva o castiga en su recuperación.
- Coordinación local con depredadores de ruta sin cancelar persecución
  cuando el turno ofensivo está ocupado. Rayaleta conserva separación
  lateral de 96 px y vertical por encima/por debajo del torso (105/85),
  dejando una columna navegable hasta que emite su carga. No se elimina
  la colisión del cuerpo.
- Reserva física de zambullida en canales abiertos: 250 px del centro
  del pez a ambos extremos cuando la plaza lo permite; 210 y 200 en
  las entradas 2-1 y 2-2 respectivamente, respetando los hogares reales.
  Se aplica al paseo, persecución y salto. Antes la criatura bloqueaba
  el calado del jugador impidiéndole siquiera iniciar la maniobra de
  combate. El pez sigue saltando y aparece por encima de cubierta; el
  pisotón seco sólo se habilita tras salir realmente de ella.

## Evidencia local, Godot 4.7.2

Comparación negativa sobre la referencia: el desplazamiento físico
durante la preparación era 2,51 px Pinzamarea normal, 0 Brincamar,
0 Rayaleta, 0 Tintapop anclado, 9,33 pinza gigante; el banco de Erifaro
no llegó a preparar por su posición. El botón direccional de brazada
anterior no derrotó a ninguno de los seis ejemplares probados.

Medición de patrulla sin información del jugador (px/s, pico físico):

| Especie | 30 físico | 60 físico |
|---|---:|---:|
| Pinzamarea | 121 | 121 |
| Brincamar | 49 | 49 |
| Rayaleta | 86 | 86 |
| Erifaro | 110 | 110 |
| Tintapop, anclado | 0 | 0 |
| Pinzamarea gigante | 121 | 121 |

Las 18 comprobaciones del banco de patrulla pasaron a cada tasa.
En persecución se utiliza mando de nado al máximo, no un eje lento;
la corriente hace variar la velocidad observada respecto a mundo
(170 a 313 px/s en el banco horizontal). A 30 real compacto:
Pinzamarea avanzó 98,6 px durante TELL a 205 px/s; Brincamar
90,5 px, pico 228; Rayaleta 79,4 px, pico 211; Erifaro 103,1 px
a 180; pinza gigante 68,9 px a 170. Tintapop permaneció físicamente
anclado y corrigió el blanco 91,3 px.

La prueba real de Salto/Brazada direccional derrota a los cinco
ejemplares normales y a la pinza gigante, una sola vez por activación.
El impulso ante Erifaro en preparación da `blocked`, sin derrotarlo
ni perder una vida por pulsar mal; los peces en carga escapan del
contacto cuando están fuera del alcance y no reciben una derrota
gratuita.

El ascenso de Diego por mando táctil alcanza 272 px/s y recorre
144,9 / 142,6 px en 30/60, Brincamar corrige la altura 111,5 / 102,1.
El descenso de Diego alcanza 218 px/s y recorre 121,1 / 119,4 px,
Rayaleta sigue 102,4 / 92,6. No hay colisiones de cuerpo bloqueando
estas maniobras; los corazones quedan intactos.

Las tres entradas abiertas (izquierda 2-1/2-2 y derecha 2-3) mediante
mando táctil alcanzan calado >125 px, vida 3→3, sin cerrar la entrada
por colisión de enemigo. Margen mínimo físico en 60: 210, 200 y
250 px. En la entrada inversa del 2-3 la pendiente sólida requiere
nadar más hacia dentro antes de descender, no desplazar ni eliminar
el pez.

La zanja de 2-3 con todo el censo activo, una sola ubicación de
partida en el acceso (35000,930), maniobra física por (35320,930),
(35525,1230), (35525,1615), (36022,1615), conserva 3 corazones y
no derrota a ningún enemigo. Contacto transitorio máximo con un
cuerpo: 0,20 s a 30 y 0,067 s a 60, sin atasco ni daño. La abertura
inferior real permite pasar bajo Tintapop durante su gesto/recogida
y el techo, sin consultar su blanco ni intervalo privado. Final
(36004,1603) a ambas tasas del banco táctil. Esta comprobación
focal no sustituye un recorrido completo de la campaña.

## Pruebas focales reproducibles

Desde raíz del proyecto con datos de usuario de prueba:

```bash
godot --headless --audio-driver Dummy --path . --fixed-fps 30 --script tools/tests/test_coral_catalogue_combat.gd -- --fps=30 --tactil --compacto
godot --headless --audio-driver Dummy --path . --fixed-fps 60 --script tools/tests/test_coral_catalogue_combat.gd -- --fps=60 --tactil
godot --headless --audio-driver Dummy --path . --fixed-fps 30 --script tools/tests/test_coral_catalogue_combat.gd -- --fps=30 --tactil --compacto --solo-patrulla
godot --headless --audio-driver Dummy --path . --fixed-fps 60 --script tools/tests/test_coral_catalogue_combat.gd -- --fps=60 --tactil --solo-patrulla
godot --headless --audio-driver Dummy --path . --fixed-fps 30 --script tools/tests/test_coral_catalogue_combat.gd -- --fps=30 --tactil --compacto --solo-zanja
godot --headless --audio-driver Dummy --path . --fixed-fps 60 --script tools/tests/test_coral_catalogue_combat.gd -- --fps=60 --tactil --solo-zanja
godot --headless --audio-driver Dummy --path . --fixed-fps 60 --script tools/tests/test_coral_ocean_fauna.gd
godot --headless --audio-driver Dummy --path . --fixed-fps 60 --script tools/tests/test_coral_ferry_fauna.gd
```

- Catálogo: 94 comprobaciones a 30 físico y 94 a 60, sin fallos
  (táctil clásico 640×360 en espejo y 1280×720 respectivamente).
- Patrulla: 18/18 a cada tasa; zanja: 2/2 a cada tasa, toda fauna activa.
- Fauna oceánica histórica: 445/445 a 60; balsa: 18/18 a 60.
  El banco histórico aislado valida compromiso después de TELL y
  trayectoria real, no puntería congelada durante preparación.
- No se ejecutó suite completa ni se probó dispositivo Android físico,
  Windows, rendimiento gráfico a GPU real o experiencia humana de un
  niño. La compilación APK y recorridos completos corresponden a
  integración de campaña.
