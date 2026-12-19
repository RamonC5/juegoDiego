# Cumbres de Hielo · tres tramos que piden decisiones distintas

| Aventura | Lectura principal | Consecuencia |
|---|---|---|
| 4-1 | Aprender el derrape al aire libre, los surcos de despegue y la nieve que frena. | No hay derrumbes. El primer salto de impulso se practica antes de las variantes siguientes. |
| 4-2 | Cruzar la gruta. La sombra ámbar y la grieta guían el salto una vez que el carámbano toca la pista. | Seis caídas ligadas a una aproximación real. Dos de ellas dejan una rampa por la que se sigue patinando. Los otros restos se deshacen sin bloquear el camino. |
| 4-3 | Elegir el carril de una cornisa agrietada o la curva de abajo. | En dos aristas, pisar el hielo alto inicia el crujido; su colisión se mueve con el desprendimiento. Si Diego cae con la cornisa, encuentra peldaños de hielo y puede volver a la pista con sus saltos normales. |

No es un ambiente aleatorio que golpee al entrar en pantalla. El aviso del
carámbano se arma por distancia y rumbo, anticipando la velocidad de carrera.
El volumen que daña coincide con el cuerpo visible en caída y con las esquirlas
de impacto. El cristal bajo sombra nunca empieza a caer sin aviso. Retroceder
lejos o volver por el farol rearma el tramo. En pausa todo se congela.

Se conservan los mandos de dos pulgares y su inversión, el derrape erguido,
los cuatro bancos de nieve (la nieve sí permite parar), los dos faroles,
las tres llaves, el secreto y todas las posiciones de guardado y colección.
No se añaden esperas pasivas, ventanas de QTE, enemigos, coordenadas de
objetos ni un guardado adicional. El camino bajo de las cornisas sigue
funcionando en las dos direcciones.

## Verificación

La suite test_ice_phase_variation.gd carga las escenas reales. Prueba caída
advertida, daño controlado, evasión, rampa con contacto, pausa y rearme por
farol; cornisa alta de ida y vuelta con gestos táctiles, desprendimiento
seguro y salto de regreso desde abajo. La prueba desactiva el contacto con
fauna para medir aisladamente los peligros del terreno. test_world_04.gd,
test_ice_descents.gd y test_ice_banked_routes.gd cubren las rutas completas,
la pista baja bidireccional, los impulsos anteriores, las llaves y la victoria.
Estas verificaciones automatizadas no son una partida en teléfono físico.
