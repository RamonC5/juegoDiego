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

## Revisión V2 · 29 de diciembre

El balancín conserva su pivote y las dos cestas. Un vado de 45 px de profundidad separa las dos orillas; los planos inclinados de entrada y salida tienen geometría física y el lecho no es un hueco pintado. Los apoyos nacen de raíces con el raster del manglar y el pedestal del balancín tiene dos pies. Los suministros básicos siguen a ambos lados; los dos premios opcionales del centro conservan X e identidad y se apoyan a la cota real del fango.

La cola ya no desplaza todo el animal de golpe a la marca. Se aproxima durante el aviso fijado, planta el cuerpo, golpea con las tres articulaciones visibles de la malla original y vuelve por la orilla. Se comprueba el arco de contacto y el barrido entre pasos frente a la cápsula real del jugador, incluso agachado; la sombra de aviso no causa daño. La cresta sigue el cauce y la orilla. El contrapeso requiere contacto con el tronco, inclinación efectiva y carga sostenida. En el final el extremo articulado debe tocar la cesta móvil durante el ataque y Diego haber cruzado el pivote. La pose colgada pivota desde el rizo de la cola, anclado a la cesta, también desde el primer fotograma de victoria.

[Prueba específica V2](../../tools/tests/test_guardians_swamp_sky_v2.gd): 36/36 comprobaciones conjuntas al simular 60 Hz físicos y 36/36 a 30 Hz físicos con pantalla 640×360, espejo y movimiento reducido. La ruta conocida dura 21,63 s a 60 Hz y 21,90 s a 30 Hz; conserva los tres corazones, un lanzamiento y una victoria persistida. La sonda inmóvil sufre un único impacto real; la raíz de la pose suspendida permanece alineada con la cesta (error 0,00 px). El contacto físicamente plantado y el alcance se comprobaron en los dos ritmos. El tiempo de primera partida y la validación en teléfono real continúan pendientes.
