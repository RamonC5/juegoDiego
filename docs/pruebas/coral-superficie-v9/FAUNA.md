# Costa de Coral V9 · Encuentros entre orilla y arrecife

La nueva ruta dedica la mayor parte del tiempo a caminar y saltar. No se
traslada una raya del océano al aire ni se deja una pinza flotando: el
emplazamiento se consulta contra las colisiones físicas de la aventura ya
construida y las envolventes de los transportes en movimiento.

## Censo, hábitat y ritmo

Se preservan las especies ordinarias, su tamaño, repertorio y censo de V8.
El Brincamar de rompiente tiene una columna de agua/salida propia incluso
si el volumen general es profundo; nunca emerge a través de una roca.
Rayaleta conserva nado y carga diagonal; Tintapop ancla sus tentáculos a
un sustrato real. Pinzamarea y Erifaro usan terreno con normal válida,
patas apoyadas, persecución y giro durante la preparación. En una
ladera descendente el erizo puede rodar después de comprometer su golpe,
y frenar al acabarse el apoyo. La pinza gigante de 106 px conserva su
plaza sumergida en 2-2. El recién llegado empieza después del 20 % de
cada avance y supera numéricamente a las especies veteranas.

| Aventura | Pinza / pez / raya / erizo / tinta | Superficie / inmersión / rompiente | Depredadores V8 → V9 | Refugios |
|---|---|---|---|---:|
| 2-1 | 33 / 8 / 8 / 0 / 0 | 27 / 16 / 6 | 13 espadas → 8 espadas | 5 |
| 2-2 | 14 / 4 / 4 / 20 / 0 | 27 / 12 / 3 | 7 morenas, 8 medusas, 2 espadas → 5 morenas, 5 medusas, 2 espadas | 4 |
| 2-3 | 8 / 4 / 5 / 10 / 12 | 14 / 22 / 3 | 4 tiburones, 3 morenas, 3 medusas, 1 espada → 4 tiburones, 2 morenas, 2 medusas, 1 espada | 4 |

Los primeros recorridos completos con el censo anterior encontraron
repeticiones demasiado próximas (tres impactos de espada en una misma
cala en unos 17 s). Por eso se reduce exclusivamente la repetición de
depredadores especiales dentro de menos tiempo de buceo, no su velocidad,
daño, anatomía, preparación, carga ni ventana de ataque. Se redistribuyen
primero en calas diferentes, como máximo dos del mismo tipo por volumen.
Los depredadores próximos que ya preparan/ejecutan un ataque conservan
su turno; los otros mantienen persecución y estado físico. Nunca se
desactiva una familia durante un recorrido de campaña.

## Pruebas focales locales en Godot 4.7.2

- `test_coral_v9_fauna.gd` revisa todas las viviendas de fauna de las tres
  escenas reales: censo completo, apoyo seco/húmedo, cápsulas sin solaparse
  con terreno, 3/4/5 especies, nuevo ataque no antes del 20 % contando su
  alcance, más de un canal de rompiente, pinza gigante y predadores
  dentro de su dominio verdadero. A 60 Hz y 30 Hz compacto: **650/650** en cada modalidad.
- `test_coral_v9_fauna_motion.gd` a 60 Hz con entradas táctiles de
  catálogo: **132/132**; sustituye estaciones antiguas V8 por plazas
  físicas V9, conserva las aserciones de brazada, defensa, caza durante
  preparación, patrulla y cambio de profundidad. A 30 Hz compacto con mandos en espejo, también **132/132**; el banco
  de superficie y pendiente aporta 20 de esas comprobaciones.
- `test_coral_v9_predator_contract.gd` a 60 y 30 Hz compacto: **56/56** en cada modalidad. Trece refugios
  utilizables, cuerpo real de Diego en el agua y cubierto por la zona segura
  espacial, con tres corazones. No se observó un ataque desde el interior
  de los refugios en ese banco (las nuevas guardias se separan de las
  zonas de descanso). Un espada fija estocada, pausa cuerpo/gesto,
  pierde encuadre y no daña. Las ventanas naturales de morena/medusa
  alternaron 57 muestras cada una a 60 Hz y 28 a 30 Hz, sin solapamiento. El tiburón de
  x5180 alcanza físicamente su formación rompible x5485, sin que Diego
  pierda vida. En las tres aventuras, ida y vuelta de un canal real
  a favor y contra corriente, sin daño ni trasladar el cuerpo.
- `test_coral_v9_predator_combat.gd` a 60 y 30 Hz compacto: **44/44** en cada modalidad, incluidos derrota
  real por brazada de espada/morena/medusa al esquivar la defensa,
  tiburón repelido sin eliminar ni abrir su roca, campana que bloquea,
  rearme de tiburón tras daño real y salida que evita segundo golpe.
  En caza diagonal el tiburón subió 34,34 px con velocidad física máxima
  208,12 px/s (componente vertical 132,72); el nuevo banco mide vector
  de velocidad y subida por separado, no confunde la proyección vertical
  del corredor antiguo con toda la velocidad de persecución. La carga
  mantiene rumbo fijo al emitir. El rearme no anticipa el siguiente golpe.
  En compacto, el primer banco de la roca arrancaba detrás de ella
  fuera de la visión inicial: se sustituyó por aproximación visible a
  165 px, cebo nadando hacia la formación y huida al comprometer la
  carga. Así se comprueba la persecución física y la ruptura sin forzar
  cámara ni estado del enemigo.

| Encuentro vivo | 60 Hz | 30 Hz compacto |
|---|---|---|
| Brincamar 2-1, lámina y = 618 | ápice pie 568,87; regresa; 3 corazones | 567,22; regresa; 3 corazones |
| Brincamar 2-2 | 569,13; regresa; 3 corazones | 569,38; regresa; 3 corazones |
| Brincamar 2-3 | 568,97; regresa; 3 corazones | 569,07; regresa; 3 corazones |
| Erifaro en ladera de superficie 2-2 | rueda 33,31 px, frena y no penetra; 3 corazones | 35,22 px, físicamente libre; 3 corazones |
| Pinzamarea de superficie | ve, corre, prepara y fija la pinza; salto tardío pierde un corazón | 95,74 px de persecución; mismo resultado |
| Espada V9 | carga fija, cambia de nivel y esquiva; tres corazones | 317,23 px de caza/estocada; cápsula libre; tres corazones |

Estos bancos sitúan inicialmente a Diego en una plaza libre y aíslan las
otras amenazas; no escriben el reloj, las coordenadas, máscara, vista,
salud ni acción del enemigo examinado. En Brincamar se espera el transporte
real, se comprueba que lleva a Diego, el animal supera realmente la
lámina y vuelve a entrar en agua tras soltar el arco. Se evita asignar
cotas de vuelo falsas, o aceptar un ataque desde debajo de la cubierta
si no ha emergido. Pausa y recuperación se verifican por estados reales.
El banco de los refugios prueba su ocupación física y ausencia de daño,
no certifica todas las interacciones humanas.

La secuencia completa de 3 llaves, faroles y portón con todo el censo
activo corresponde al informe de recorridos V9, no a estas sondas.
El viejo banco de agua continua exigía que todas las especies
apareciesen en cada cuarto sumergido y usaba X históricas, incompatibles
con las playas/acantilados V9. Se conserva como evidencia V8; los
contratos de física y combate se vuelven a ejercer aquí, con los
nuevos hábitats. No se afirma prueba humana o de teléfono físico.
