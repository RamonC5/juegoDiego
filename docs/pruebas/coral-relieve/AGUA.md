# Costa de Coral — lecho, agua y plataformas emergidas

Prueba focal sobre las tres escenas reales de aventura del candidato, con
Godot 4.7.2, en referencia a main `fd09cbb`. Los enemigos habituales y
predadores se desactivan **sólo en el ensayo** para separar geometría y
control del combate. No se altera la cápsula, los colliders o las fuerzas
físicas. La preparación de la plaza sitúa a Diego sobre un apoyo real o
sumergido por encima del lecho; desde ahí usa entradas virtuales normales
que recorre `DiegoPlayer`. No se asignan posiciones durante los recorridos.

## Contrato físico

- `CoralWater.floor_y()` conserva la envolvente exterior y el límite de
  caída. `floor_y_at(x)` lee los segmentos de lecho físico continuos en
  coordenadas mundiales; no representa techos o arcos superpuestos.
- `surface_landings` registra sólo labios emergidos físicos; `surface_walkable`
  no cambia la altura del agua ni concede suelo ficticio. El salto se
  permite con una brazada voluntaria somera cerca de un labio; el cuerpo
  emerge y vuelve a gravedad/controles terrestres sólo al salir del agua
  o apoyar físicamente. No existe ayuda que lo saque del mar sin botón.
- La brazada ofensiva comprueba que el pie esté en la columna con lecho
  real, conservando el compromiso y las colisiones V5. El talud se resuelve
  con `move_and_slide`, no mediante ajuste vertical instantáneo por X.
- El vadeo gradual se conserva en las orillas; un relieve somero ofrece
  vadeo cuando hay apoyo real, no en pleno mar flotando. Las corrientes
  dejan de actuar dentro del lecho. Corazán y otros medios no registran
  perfiles ni apoyos nuevos.

## Medición comparativa entre tasas de física

En ambas tasas, el rayo vertical recorre ±10 px alrededor de puntos medios
de los segmentos, en las tres escenas integradas; la tolerancia de borde
es 3 px. El perfil denso no se confunde con rectángulos independientes.
Las dos cotas nadadas se eligen con barrido de cápsula despejado; desde
142 px por encima, Diego bucea con el mando hasta que la colisión registra
normal de apoyo. No atraviesa el suelo ni pierde el estado de nado.

| Aventura | Rayos coincidentes a 30 y 60 Hz | Desnivel del perfil | Pies altos/bajos al contacto 60 Hz | Pies altos/bajos al contacto 30 Hz |
|---|---:|---:|---:|---:|
| 2-1 | 565/565 | 221,12 px | 1097,115 / 1318,306 | 1097,108 / 1318,314 |
| 2-2 | 371/371 | 321,67 px | 1207,291 / 1528,597 | 1207,290 / 1528,615 |
| 2-3 | 326/326 | 263,12 px | 1322,537 / 1585,643 | 1322,557 / 1585,617 |

## Recorrido continuo de apoyo emergido y agua

Diego empieza con los pies apoyados en la roca o el muelle registrado.
Camina al agua, desciende a 110 px, mantiene arriba hasta el calado real
sin pulsar brazada (no sale), pulsa voluntariamente brazada junto al
labio, pasa a controles terrestres y usa doble salto para aterrizar.
No se cambia la posición entre esos pasos. La comprobación de apoyo final
es `is_on_floor()` más la recepción registrada, no una animación.

| Aventura | Física | Pies al apoyo inicial | Pies al nado | Pies flotando | Pies al apoyo final |
|---|---:|---:|---:|---:|---:|
| 2-1 | 60 Hz | 611,860 | 728,082 | 702,000 | 609,108 |
| 2-1 | 30 Hz | 611,860 | 728,913 | 702,000 | 609,133 |
| 2-2 | 60 Hz | 612,258 | 729,075 | 702,000 | 608,712 |
| 2-2 | 30 Hz | 612,255 | 729,893 | 702,000 | 608,777 |

En los cuatro recorridos, el agua permaneció en `Y=618,0` y no se detectó
un solo paso de nado por encima de esa superficie. Terminaron con tres
vidas. La salida emerge por movimiento voluntario y colisión real, no por
recolocación, pese a usar el mismo canal sellado de las aventuras.

**Resultado:** 28/28 comprobaciones a 60 Hz, 1280×720; 28/28 a 30 Hz,
640×360. Comando `--script tools/tests/test_coral_relief_swim.gd -- --fps=60`
y `--script tools/tests/test_coral_relief_swim.gd -- --fps=30 --compact`,
con `--fixed-fps` correspondiente. El primer ensayo seleccionaba segmentos
largos inexistentes en la curva suavizada; se corrigió el selector a
intervalos reales y se mantuvo el criterio de contacto/penetración.

Alcance de evidencia: entradas virtuales que usa el controlador, no toque
físico, rendimiento de móvil ni prueba completa de aventura. La tasa fija
no demuestra cadencia de render; las pruebas de orilla táctil, combate,
llaves y ruta con fauna activa deben interpretarse por separado. Sin
afirmar una validación de Corazán: no se modificó su escena ni se activó
relieve nuevo en ella.
