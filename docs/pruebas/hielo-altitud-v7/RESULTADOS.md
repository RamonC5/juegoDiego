# Cumbres de Hielo · volador alcanzable V7

Foco: Estalino, plaza física 4-1 x10974, suelo y600. Motor Godot 4.7.2
headless, misma escena de campaña y misma prueba de contacto físico con
el sensor de pisotón. Se aísla la plaza de otras criaturas, no del terreno.
Tras adquirir visión sobre apoyo real, Diego realiza un doble salto mediante
el control normal o contactos reales en la pantalla emulada; se acerca con
ejes de movimiento y aterriza sobre el Estalino. El rebote y la desactivación
del enemigo se observan externamente; nunca se llama a la derrota ni se
escribe velocidad, posición o estado de ningún enemigo.

| Variante | Comprobaciones | Cota inicial Y | Mínimo Y Estalino | Mínimo Y Diego | Avance lateral acumulado enemigo | Rebote / vida |
|---|---:|---:|---:|---:|---:|---|
| 60 Hz, 1280×720 | 10/10 | 487,771 | 487,771 | 371,134 | 149,44 px | Sí / 3 |
| 30 Hz, 640×360 táctil clásico espejo | 10/10 | 487,771 | 487,771 | 383,460 | 169,89 px | Sí / 3 |

Ambas derrotas se produjeron en el primer doble salto. Y aumenta hacia
abajo: el volador no ganó altura y Diego sí alcanzó la parte superior del
sensor, mientras la criatura siguió moviéndose horizontalmente. Se observó
seguimiento durante 62/31 pasos de física respectivamente. En la primera
prueba táctil, un cambio fuerte de arrastre desplazó el neutro del control
clásico y el conductor quedó sin avance; se corrigió el ensayo levantando y
reapoyando el pulgar con entradas reales cuando difería el eje resultante
(en lugar de modificar la entrada interna). El criterio físico de derrota no
se relajó.

Comandos: `--script tools/tests/test_ice_reactive_pursuit.gd -- --fps=60 --altitude-only`
y `--script tools/tests/test_ice_reactive_pursuit.gd -- --fps=30 --altitude-only --touch --mirror`
con `--fixed-fps` correspondiente. Son pruebas focales, no una partida
completa ni una validación de móvil físico. No se repitió la suite completa.
