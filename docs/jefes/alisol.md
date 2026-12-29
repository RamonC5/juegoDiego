# Alisol · La vela del cielo

El búho de nube mantiene su arnés y las dos islas del mundo 7. El encuentro se juega tras las tres aventuras y conserva la cometa de vuelo.

1. Aparta a Diego del picado. La sombra queda fija y el contacto dura desde 0,30 hasta 0,58 s del ataque. La ráfaga viaja hacia la izquierda hasta el refugio.
2. Salta desde la roca a la primera columna. Cruza el aro hacia la derecha y aterriza para lanzar al arnés.
3. Con media vela abierta, vuelve a iniciar el vuelo por abajo. Cruza el aro. La media vela frena la caída hasta la segunda columna. La corriente eleva a Diego hasta la anilla. Pulsa Acción, suelta Salto y desciende con ella. Tocar suelo antes del agarre conserva la vela y reinicia el recorrido aéreo.

El doble salto aislado no registra el enlace de las dos columnas. La anilla consume Acción antes de recoger o lanzar y permite terminar con las manos vacías.

[Datos](../../game/data/worlds/world_07/boss.json) · [Controlador](../../game/features/bosses/campaign_boss_late.gd) · [Escenario](../../game/features/bosses/late_boss_elements.gd)

## Verificación de la ruta conocida

[Prueba de partida](../../tools/tests/test_play_678.gd) con Godot 4.7.2 en Linux sin pantalla. Entradas táctiles simuladas a 60 y 30 fps de renderizado, con 17,42 s y 17,78 s respectivamente. También superada con teclado simulado y movimiento reducido a 60 fps. Tres vidas al terminar, victoria única y perfil temporal actualizado. [Pruebas de recuperación](../../tools/tests/test_late_guardian_arenas.gd) para pausa, reintento, munición y cierre tras fallar.

Quedan por medir la comprensión en una primera partida y el rendimiento en Android y Windows físicos.
