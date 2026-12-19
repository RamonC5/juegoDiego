# Islas del Cielo · Mundo 7

La ruta principal de cada aventura está construida en recursos independientes para Godot. Conserva el progreso de las aventuras anteriores. Usa el doble salto conocido, tres llaves de plumas, tres faroles sin curación y cristales que no son necesarios para llegar a la salida. Los retornos por rocas, aerolitas y parejas de ascensores permiten buscar llaves que se hayan pasado.

| Aventura | Identidad y reto | Colección especial |
| --- | --- | --- |
| [7-1 · Las terrazas del amanecer](../niveles/world_07_level_01.json) | Ensayo sobre suelo firme, terrazas escalonadas, aerolita a baja altura y un relevo con islote ancho. | Cristales iniciales en azotea, balcón y alero. |
| [7-2 · El puente de los alisios](../niveles/world_07_level_02.json) | Cuatro relevos sobre islotes, cubiertas más lentas, vuelos periódicos de Nóctilo y un acceso diagonal a la torre. | Cristales intermedios en repisa, balcón diagonal y rocas finales. |
| [7-3 · La cornisa del firmamento](../niveles/world_07_level_03.json) | Balcones diagonales más altos, coronas escalonadas, vuelos visibles y varios relevos con descansos en tierra. | Cristales máximos visibles en estantes altos que no cierran el recorrido principal. |

Los 18–22 minutos son presupuesto por primera partida, no duración observada. Las pruebas de navegación sin enemigos aíslan geometría y colisiones, no miden el reto, el tiempo de primera partida ni el uso táctil en dispositivos físicos. La escena carga la pista de campaña 07.

## Secretos aprobados

El 12-12-2026 Ramón confirmó «Apruebo los secretos de los seis mundos». Los desvíos nunca forman parte de la ruta de llaves y sus datos quedan en `game/data/worlds/world_07/secret_0{1,2,3}.json`. El diseño aprobado usa tótems con forma de pluma tallada y deja la pista disponible en pausa. Se comprobó que los tres anclajes tienen más de 1400 px seguidos de suelo a y=600. La navegación del secreto requiere una prueba distinta de la ruta principal.

| Aventura | Lugar | Actividad, premio y regreso |
| --- | --- | --- |
| 7-1 | Balcón guarecido bajo el Mirador de las plumas, justo tras el primer farol. | El tótem marca una entrada baja. Diego se agacha, recoge hojas y vuelve por peldaños anchos al mismo mirador. |
| 7-2 | Cámara de viento bajo el embarcadero doble, poco después del segundo farol. | El tótem queda junto a la bajada al muelle lateral. Diego viaja en una cubierta lateral hasta el cristal intermedio y sube por una escalera corta. |
| 7-3 | Arcada bajo la corona del observatorio después del tercer farol. | El tótem queda en el acceso al pie de la arcada. Dos plataformas ascendentes llevan a un cristal máximo; una rampa exterior devuelve a la cornisa. |

## Jefe

[Alisol, el búho de nube](../jefes/alisol.md), aprobado el 12-12-2026, espera tras las tres aventuras en una isla ancha. Se agacha antes de picar y abre las alas antes de la ráfaga. Diego busca el refugio de roca y lanza al broche cuando Alisol vuelve al posadero. El atlas 2D conserva el broche oculto y visible en poses separadas y un ala articulable.

## Producción y pruebas

```sh
python3 tools/authoring/build_world_07.py
python3 .agents/skills/crear-dinamicas-salto-heroes/scripts/validar_dinamicas.py --actual docs/niveles/world_07_level_0{1,2,3}.json
godot --headless --fixed-fps 60 --path . --script tools/tests/test_world_07_routes.gd
```

## Cometa sobre las aerolitas

Desde una aerolita de vela señalada con mangas de viento, mantener el salto despliega la cometa en pleno vuelo.
La misma pulsación que inicia el salto se mantiene; el toque corto, el segundo
salto y los controles diestro/zurdo conservan sus acciones. Suelta el salto para
caer hacia la cornisa. Si se pierde el contacto al pausar, al volver no queda
un salto retenido. La tela procede del atlas pintado original de mecanismos.

- **7-1:** la aerolita escuela enseña un planeo ancho sobre tierra firme, con
  manga de viento a la salida y una cornisa amplia al aterrizar. Terminar abajo
  no impide continuar.
- **7-2:** la cubierta opcional existente desemboca en dos cintas seguidas.
  La primera sostiene la cometa y la segunda permite sostener el vuelo hasta
  la pluma y la repisa, manteniendo el camino inferior disponible.
- **7-3:** la ráfaga final pasa más arriba: Diego puede renunciar al premio y
  bajar a la primera cornisa, o apurar el planeo por encima de la segunda.
  Los chorros pequeños solo actúan sobre la cometa; las columnas de viento de
  la ruta principal siguen funcionando como antes.

Las plumas del planeo reutilizan el cupo de piezas de cada fase. No cambian
las tres llaves, los dos guardados, los secretos aprobados ni los extremos
de la ruta. La suite `test_sky_kite.gd` usa eventos táctiles, colisiones y
recogida real en las tres escenas; fija el atraque de ensayo y aísla fauna
para repetir ambos desenlaces. La duración real se debe comprobar en un móvil.
