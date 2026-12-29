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

## Revisión V2 · 29 de diciembre

La arena contiene tres bancos sólidos de roca celeste convexa y dos terrazas a distinta altura. Sus perfiles raster son los mismos que definen la superficie de colisión, con dos precipicios genuinos sin suelo invisible. La panorámica original de mar de nubes sustituye al fondo con senda dibujada; los mástiles, tensores, arco y polea tienen anclajes visibles en sus rocas. Los suministros básicos y especiales mantienen sus identidades y puestos.

La primera manga transporta en diagonal hacia el aro, que coincide con su abertura visual. Cruzarlo no abre por sí solo el cierre: Diego debe aterrizar en la terraza derecha. El inicio de la segunda fase libera una segunda manga lateral opuesta; el jugador conserva el rumbo y puede vencer el viento. La anilla exige alcanzar con la mano su volumen, se fija al marcador de agarre real y acompaña el descenso por la cuerda. La nube bajo los precipicios primero sustenta y luego devuelve a un lugar seguro por velocidad y colisión; conserva vidas y fase, y sólo repite la maniobra pendiente. Si se falla un tiro, se mantienen resueltos los objetivos y se amplía la ventana 3,5 s para permitir volver físicamente desde otra isla.

[Prueba específica V2](../../tools/tests/test_guardians_swamp_sky_v2.gd): 36/36 comprobaciones conjuntas al simular 60 Hz físicos y 36/36 a 30 Hz físicos con pantalla 640×360, espejo y movimiento reducido. La ruta conocida dura 19,87 s a 60 Hz y 18,77 s a 30 Hz, con un lanzamiento, los tres corazones y una victoria persistida. El rescate conserva fase y vida, sin teletransporte (máximo 6,6 px/paso a 60 Hz y 13,2 px/paso a 30 Hz). Se verificó la segunda manga cerrada inicialmente y abierta después del cierre, recepción antes del lanzamiento y contacto de anilla con la mano (error 0,0 px). El tiempo de primera partida infantil y el dispositivo físico quedan por comprobar.
