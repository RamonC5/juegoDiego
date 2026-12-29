# Manglón · La trampa del pantano

El caimán conserva su identidad de corteza y raíz. El encuentro se abre tras las tres aventuras de Pantano y termina en la ruta al Cielo. El equipo inicial es suficiente.

1. Al levantar la cola fija una sombra. Su contacto dura desde 0,30 hasta 0,58 s de ataque. Hay que salir de ella y saltar la cresta de barro que viaja desde la derecha a 395 px/s.
2. Pisa el extremo izquierdo del tronco durante 0,7 s seguidos. El contacto con el cuerpo del balancín inclina el tronco y alza la cesta opuesta. Lanza una piña al broche abierto.
3. Vuelve sobre la cesta derecha. Con la cola marcada, cruza el pivote antes del impacto. La cesta cargada eleva el lado izquierdo. Salta al pestillo de la repisa izquierda mientras la cola sigue dentro. Si quedan 1,2 s se anuncia la sacudida. Tras el fallo basta con regresar a la cesta.

El pestillo requiere un nuevo aterrizaje. El lanzamiento por sí solo no activa la salida. El intento se reinicia sin cambiar la colección.

[Datos](../../game/data/worlds/world_06/boss.json) · [Controlador](../../game/features/bosses/campaign_boss_late.gd) · [Tronco físico](../../game/features/bosses/late_boss_elements.gd)

## Verificación de la ruta conocida

[Prueba de partida](../../tools/tests/test_play_678.gd) con Godot 4.7.2 en Linux sin pantalla. Entradas táctiles simuladas a 60 y 30 fps de renderizado, con 19,37 s y 19,78 s respectivamente. También superada con teclado simulado y movimiento reducido a 60 fps. Tres vidas al terminar, victoria única y perfil temporal actualizado. [Pruebas de recuperación](../../tools/tests/test_late_guardian_arenas.gd) para pausa, reintento, munición y cierre tras fallar.

Quedan por medir la comprensión en una primera partida y el rendimiento en Android y Windows físicos.
