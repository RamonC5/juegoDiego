# Dos formas de cruzar: aire y roca térmica

## Islas del Cielo (7-1 a 7-3)

En 7-1 y 7-2, el primer antiguo ensayo sobre suelo firme ahora enseña a entrar en una corriente. Las bandas de aire se reconocen por anillos en la boca y cintas que suben. No hace falta esperar una cabina ni tocar otro botón: con el desplazamiento habitual se entra, se asciende y se llega por encima del borde de la cornisa. Se puede salir antes para volver a suelo firme. Los remolinos más altos se inclinan hacia el balcón. Permanecen las bajadas, los cruces horizontales, las llaves existentes y los secretos, sin cambios de posición.

Las corrientes sustituyen 4, 4 y 7 ascensos en 7-1, 7-2 y 7-3, respectivamente (incluidos los ensayos). Conducen directamente a la segunda llave de 7-1; a la primera y tercera de 7-2; y a las tres de 7-3. La física sigue pasando por la colisión, gravedad y dirección de Diego; la corriente sólo modifica la velocidad. [Ficha de dinámica](../dinamicas/corrientes_islas_cielo.json).

En 7-3 la rampa de retorno de la Arcada del observatorio conserva su dibujo, sus extremos y su uso desde el secreto. Su colisión ahora sostiene desde arriba y deja libre el paso principal por debajo en ambos sentidos; la pared del relleno ya no bloquea la última corriente.

## Volcán de Obsidiana (8-1 a 8-3)

La roca de práctica, en suelo firme al principio de 8-1, enseña la secuencia sin hacer daño. Después, doce cruces de lava de la ruta principal sustituyen la espera de losas viajeras por cinco apoyos fijos: tres refugios negros y dos placas que alternan frío, aviso y calor. Vapor y llamas tienen siluetas distintas. El aviso dura 1,25 s y no daña. En calor, sólo el contacto con la placa activa quita un corazón; se puede esperar en cualquier refugio o saltar sobre una placa sin tocarla. El ritmo se desfasa por placa en 8-2 y 8-3; los cruces del cráter introducen distinta altura entre piedras. Las placas conservan su colisión cuando se calientan: no se retira el apoyo por sorpresa.

Los cruces congelan la fase durante la pausa y rearman los posteriores al reaparecer en un farol. No hacen falta cambios de control, monedas, curación adicional ni nuevos guardados. Las llaves, faroles, secretos y el jefe no se modifican. [Ficha de dinámica](../dinamicas/basalto_termico_obsidiana.json).

## Evidencia y límites

`tools/tests/test_biome_wind_heat.gd` abre las seis escenas reales con enemigos aislados y coloca al héroe al inicio de cada tramo revisado. Comprueba ascensos y saltos con entradas de juego, llaves, fases de calor, daño, pausa y rearme.

`test_world_07_routes.gd` y `test_world_08.gd` también recorren las seis escenas compactadas completas, desde la salida inicial hasta los tres faroles, las tres llaves y la victoria persistida. No recolocan a Diego ni fuerzan el reloj térmico: entran en la corriente y esperan en roca segura cuando es necesario. `test_campaign_secrets.gd` separa la verificación de la rampa de 7-3: contacto al bajar desde la repisa, más paso inferior de derecha a izquierda y a la inversa.

Son regresiones de navegación con el combate aislado, no una medición de duración de primera partida ni una prueba con niños en Android.
