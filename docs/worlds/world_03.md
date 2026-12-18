# Ruinas del Sol · Mundo 3

Tres recorridos principales de 16 salas. Diego abre cada salida con **tres llaves de arenisca** y se guarda en **tres faroles que no curan**. Los cristales son opcionales: escalonados accesibles en 3-1, desvíos de altura intermedia en 3-2 y secuencias superiores en 3-3. Las salas combinan versiones de dificultad creciente de componentes que el juego ya tiene; no añaden comandos de control.

| Aventura | Aprendizaje y ritmo | Objetivos |
| --- | --- | --- |
| 3-1 · El patio de los relojes | Se aprende el arco bajo y a aterrizar sobre un pedal en arena plana. Más adelante se orientan dos heliostatos para alzar otro portón, se cruzan losas fijas del canal seco y se sube a una terraza con losa móvil. | Llaves en la escalinata, pórtico y torre. Dos arcos a final de ruta permiten practicar de nuevo sin un salto ciego. |
| 3-2 · Las galerías del mediodía | Se ensayan los ascensos en losa sobre suelo firme. Se combinan pedales a alturas distintas, canal atravesado sobre una losa horizontal y un cruce en dos relevos con islote de descanso. | Llaves en mirador, bóveda y balcón. La misma losa vuelve a su origen para recuperar una llave olvidada. |
| 3-3 · El templo del último rayo | El patio del templo alterna portones con dos heliostatos, pasos agachados y cruces de losas en dos relevos. Los faroles quedan antes del bloque de retos, no al borde del hueco. | Llaves en portal, nave y templo. Los cristales más exigentes están en losas altas apartadas; se puede terminar sin ellos. |

Los nueve portones de arenisca utilizan [pedales de heliostato](../dinamicas/pedales_heliostato.json): un aterrizaje acciona el espejo y proyecta un rayo a la compuerta. No requieren dianas ni arrojadizos. Enemigos terrestres y vuelos puntuales usan comportamientos del proyecto. Se conserva el ritual de abrir la puerta con las tres llaves, el rebote de los objetos y recuperación espacial. La música se integra en la banda sonora de campaña; queda pendiente valorarla en un dispositivo físico.

## Secretos aprobados

Ramón aprobó las ubicaciones y actividades el 12-12-2026: «Apruebo los secretos de los seis mundos». Cada entrada se señala con un tótem. Las coordenadas, las pistas y los tipos de reto están definidos en los archivos `secret_01.json`, `secret_02.json` y `secret_03.json`.

- **3-1:** detrás del primer farol, pasadizo bajo la escalinata. Entrar agachado, romper dos vasijas para recoger hojas y volver por peldaños.
- **3-2:** galería lateral tras el segundo farol. Dejar piedras sobre dos placas para alzar una reja, recoger un cristal intermedio y salir por arriba.
- **3-3:** cámara bajo la rampa final, junto al tercer farol. Viajar sobre una losa móvil para alcanzar un cristal máximo y volver por una rampa.

## Jefe

[Escaral, guardián de la arenisca](../jefes/escaral.md), espera en un patio aparte tras la tercera aventura.

## Evidencia

Los .tres son reproducibles con `python3 tools/authoring/build_world_03.py`. Las fichas v2 están en [3-1](../niveles/world_03_level_01.json), [3-2](../niveles/world_03_level_02.json) y [3-3](../niveles/world_03_level_03.json), con estado «ampliación» mientras se completa la verificación. `test_world_03_routes.gd` pasó 39 comprobaciones, incluidas tres activaciones de farol sin curación y tres recogidas de llave por nivel. La siguiente prueba pasó 18 comprobaciones por escena de campaña, de principio a fin sin teletransporte y aislando el combate; no mide una primera partida normal.

```sh
for nivel in 1 2 3; do
  RUINAS_SUITE=$nivel godot --headless --fixed-fps 60 --path . --script tools/tests/test_world_03_traverse.gd || break
done
```

Se mantienen referencias y opciones aparte. Tiempo de primera partida y revisión en Android/Windows físicos pendientes. El presupuesto de diseño sigue siendo 18–22 min por aventura; no es una medición ni acredita el mínimo.
