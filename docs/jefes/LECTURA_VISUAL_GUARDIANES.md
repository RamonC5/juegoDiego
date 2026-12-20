# Lectura visual de los ocho guardianes

Se conserva el atlas de cada jefe. La preparación tensa y baja el apoyo,
el golpe suelta el cuerpo en la dirección del ataque y la abertura deja
más espacio entre la extremidad y el punto vulnerable. Una pequeña arista
de la propia joya, bellota o armadura recoge la luz durante la abertura;
se apaga al cerrar la defensa, incluso si hay un fotograma de mezcla entre
poses.

El realce del borde se recorta al UV de cada pieza del atlas. Amatista
tiene luz suave en las orejas y la membrana para separar su silueta del
cristal. En Calderón la línea cálida se contrapone a una sombra fría, con
una arista clara en la parte alcanzable del corazón. Los perfiles claros
solo requieren una sombra discreta. No hay un contorno añadido a la fauna
normal ni modificación de los sprites del prólogo.

La lectura no depende de colores cambiantes: la secuencia usa silueta,
forma y contraste de claro sobre oscuro, con una arista estable durante
la apertura incluso con movimiento reducido. No se toca la posición o
forma de las colisiones, el tiempo de aviso, la salud, el movimiento de
Diego, ni los lanzamientos permitidos. No se añaden partículas, focos o
texturas.

Pruebas: `test_boss_pose.gd` inspecciona las poses en las ocho arenas,
la posición local de la arista frente al punto débil y el límite UV.
`capture_boss_chains.gd` captura avisos y aperturas de las escenas que
abren desde el mapa. Las capturas son de Godot Compatibility en escritorio,
no acreditan visibilidad o rendimiento en teléfono físico.
