# Ocho guardianes de Super Diego

## Revisión de arte y combate

La comparativa visual 1, con referencia `26b718f`, muestra las ocho arenas antes de la sustitución. El cambio entre fases se apoyaba en el color, la cadencia y los miembros del mismo cuerpo. Se conservan las aperturas originales, porque el centro de cada joya se corresponde con la zona de recepción del lanzamiento. También se mantienen las marcas de carril, altura, tiempo y dirección, legibles sin sonido.

Se han añadido **19 dibujos** en tres atlas. Las filas de los dos primeros siguen el orden de los mundos. Se utilizan celdas cuadradas de 384 px y un apoyo inferior común en (192, 376). El tercero se carga solo en el volcán. La luz principal procede de arriba a la izquierda.

![Los ocho guardianes en las poses de ataque, con las defensas cerradas.](../../game/assets/textures/remaster/bosses.webp)

![Los ocho guardianes exhaustos, con las extremidades recogidas.](../../game/assets/textures/remaster/retreat.webp)

![Calderón con la cresta dorada prepara el pisotón, el vapor y la brasa.](../../game/assets/textures/remaster/calderon.webp)

Las imágenes se generaron a partir del reparto original. Los encargos de [furia](../../art/levels/remaster/bosses.txt), [retirada](../../art/levels/remaster/retreat.txt) y [fase final](../../art/levels/remaster/calderon.txt) conservan los detalles de identidad. La última hoja toma como referencia la octava celda de furia.

## Cambios individuales

| Ficha de combate y celda | Problema observado | Anticipación, ataque y retirada | Elementos de la arena |
| --- | --- | --- | --- |
| [Nudor](../jefes/nudor.md) · 1 | La figura cerrada dominaba el plano con los brazos bajos | Alza ambos puños para el golpe y adelanta un hombro al barrer. Las muñecas llegan después. Termina con los nudillos en tierra | Tierra y hojas sobre la grieta. El cruce de raíces sigue indicando el atasco |
| [Corazán](../jefes/corazan.md) · 2 | Una pinza y un caparazón compartidos entre fases | Se abren las dos pinzas. La mayor se proyecta en la carga. Al final repliega las patas y baja los ojos | La campana conserva los dos avisos y la carga deja burbujas. Se mantienen los refugios y la estela de flanqueo |
| [Escaral](../jefes/escaral.md) · 3 | Reflejo reducido a un canto de bronce difícil de localizar | Levanta patas y cuerno en el golpe, raspa con las patas en la ráfaga y repliega la cabeza bajo el caparazón | Espejo de 94 px con cristal y brillo, dos pedales, indicador de presión, giro y escarabajo de activación |
| [Ventisquín](../jefes/ventisquin.md) · 4 | Escasa diferencia entre carga y espera | Estira aletas y puntas, recoge la cabeza al cargar y acaba sentado en la nieve | Astillas tras el desplazamiento. Se conservan las flechas de la curva y el extremo de la pista |
| [Amatista](../jefes/amatista.md) · 5 | La pose anterior de alas plegadas se confundía con los cristales de fondo | Despliega membranas con las puntas retrasadas. Se inclina en picado y recoge las alas al caer | Geodas bajo los tres pulsos, sin desplazar la franja de descarga |
| [Manglón](../jefes/manglon.md) · 6 | Cola y morro apenas sobresalían de las raíces | Abre la mandíbula, arma la cola para el golpe y la deja recogida al apoyar el hocico | Balancín de madera con nudos y pivote. La segunda onda conserva la misma separación |
| [Alisol](../jefes/alisol.md) · 7 | Batido corto y fondo muy claro | Despliega las dos alas, flexiona remeras, adelanta garras y baja la cabeza en la retirada | Alas en ambas salidas de viento, estela en la ráfaga y flechas verticales en la corriente |
| [Calderón](../jefes/calderon.md) · 8 | Las tres fases compartían cuerpo y los mandos eran ruedas esquemáticas | En la segunda fase abre las fauces. En la tercera separa las placas y levanta los brazos, ruge hacia arriba o eleva la cola según el ataque. Reposa con el morro en las patas | Válvulas de cobre, cierres y agujas vinculadas a la presión, vapor y brasas en sus carriles |

## Movimiento y validación

[GuardianAction](../../game/features/bosses/guardian_action.gd) contiene las zonas UV, los pivotes y las amplitudes de cada pose. La aparición intercala el rugido entre 0,42 y 1,12 segundos. La espera, la primera fase y la apertura usan las piezas originales. En fase 2 el cambio de postura se produce al cumplirse 0,16 segundos de aviso. En fase 3 se ve desde el primer instante. Los dos cuerpos se excluyen y el viajero sigue el recorrido de la pose cerrada. La recepción del tiro sigue ligada al estado de combate.

La malla de 40 × 40 subdivisiones mueve entre cuatro y cinco articulaciones por dibujo de ataque. El impulso principal alcanza su máximo en 0,12 s y se disipa a los 0,46 s. Amatista bate a 11,4 rad/s y Alisol a 7,8 rad/s. Las puntas llegan con un desfase de 0,62 rad y la mitad de amplitud del ala. La retirada utiliza su propio dibujo sin prolongar la victoria. Con reducción de movimiento se suprimen rugido de entrada, oscilaciones y partículas ambientales. Se mantienen las posturas de aviso, las señales de los mecanismos y el viaje que indica peligro. Los relojes reciben el tiempo del encuentro.

El comprobador de sprites verificó 19 celdas RGBA y sus márgenes al decodificar los tres WebP. Se inspeccionaron las hojas sobre fondo contrastado. En Godot 4.7.2, [test_boss_pose.gd](../../tools/tests/test_boss_pose.gd) ejecuta 157 comprobaciones de postura, transformación, punto débil, campana, activación por fase, retirada y reinicio. El perfil de la prueba define al inicio el movimiento normal y comprueba después el modo reducido.

La serie `world_XX_boss-*` de [capture_remaster.gd](../../tools/tests/capture_remaster.gd) fuerza estados visuales sin otorgar victorias. Las pruebas de combates físicos se ejecutan por separado. Quedan por contrastar las capturas posteriores a la integración y la continuidad en Android y Windows físicos.

En las nueve suites locales se registraron **834 comprobaciones sin fallos**. Se utilizó un perfil temporal independiente por suite y un reloj fijo de 60 Hz para reproducir los encuentros. Este resultado mide la lógica de juego.

| Prueba | Comprobaciones |
| --- | ---: |
| test_boss_arsenal | 236 |
| test_boss_framing | 6 |
| test_boss_pose | 157 |
| test_campaign_guardians | 220 |
| test_corazan | 55 |
| test_early_guardian_roles | 13 |
| test_guardian_tactics | 23 |
| test_late_guardian_arenas | 51 |
| test_nudor | 73 |
