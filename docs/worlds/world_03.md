# Ruinas del Sol · Mundo 3

Tres aventuras principales de 16 regiones de autoría. Diego abre cada salida con **tres llaves de arenisca** y dispone de **dos faroles jugables que no curan**. Se conservan tres claros físicos de diseño; el claro central sin sensor no ofrece guardado ni farol. Los cristales y coleccionables son opcionales; 74, 80 y 86 piezas totales por aventura, incluidos los cristales y fragmentos. Se mantienen los tres secretos aprobados, sus accesos, tótems e IDs históricos.

| Aventura | Identidad de exploración y ritmo | Objetivo |
| --- | --- | --- |
| 3-1 · El patio de los relojes | Aprender el espejo de latón: cada giro proyecta un tramo real y un receptor con símbolo gemelo. Después, galerías con escaleras que responden al reflejo, desvío bajo y elección de aperturas. | Abrir la primera puerta con luz; llegar a las tres llaves sin gastar objetos. |
| 3-2 · Las galerías del mediodía | Leer la sombra del próximo derrame desde el nicho; dos reflectores se cubren por turnos. Desviar al lado despejado y atravesar la salida segura. La galería exterior tiene un escarabajo con vuelo anunciado. | Abrir la galería de la segunda llave y mantener posibilidad de retorno; otras cámaras conservan las terrazas de arena y repisas. |
| 3-3 · El templo del último rayo | Aplicar lo aprendido: contrapeso físico eleva una lente, dos haces a distintas alturas y bloqueo antes del ascenso. Soltarlo prematuramente permite rectificar. | Conseguir las tres llaves, terminar el ascenso y conservar la salida después de enclavar la alineación. |

Se conservan los pedales de heliostato históricos ([contrato](../dinamicas/pedales_heliostato.json)), los desvíos con losas y la recuperación espacial. Las puertas ópticas nuevas suben con su colisión, se retienen una vez abiertas y no aplastan. El juego no exige colección completa para avanzar ni añade botones. La música y Escaral conservan su implementación anterior.

## Secretos aprobados

Ramón aprobó las ubicaciones y actividades el 12-12-2026: «Apruebo los secretos de los seis mundos». Cada entrada se señala con un tótem. Las coordenadas, las pistas y los tipos de reto están definidos en los archivos `secret_01.json`, `secret_02.json` y `secret_03.json`.

- **3-1:** detrás del primer farol, pasadizo bajo la escalinata. Entrar agachado, romper dos vasijas para recoger hojas y volver por peldaños.
- **3-2:** galería lateral tras el segundo farol. Dejar piedras sobre dos placas para alzar una reja, recoger un cristal intermedio y salir por arriba.
- **3-3:** cámara bajo la rampa final, junto al tercer claro físico de autoría. Viajar sobre una losa móvil para alcanzar un cristal máximo y volver por una rampa.

## Jefe

[Escaral, guardián de la arenisca](../jefes/escaral.md), espera en un patio aparte tras la tercera aventura.

## Evidencia

Los recursos base .tres son reproducibles con `python3 tools/authoring/build_world_03.py`; la escena compone después los mecanismos nuevos. Las fichas v2 están en [3-1](../niveles/world_03_level_01.json), [3-2](../niveles/world_03_level_02.json) y [3-3](../niveles/world_03_level_03.json). Véanse el [encargo](../pruebas/ruinas/ENCARGO.md), la [matriz de aceptación](../pruebas/ruinas/aceptacion.md) y el [registro final](../pruebas/ruinas/README.md). El recorrido histórico aislando combate no mide primera partida normal; las nuevas pruebas distinguen geometría y ruta con fauna activa.

```sh
for nivel in 1 2 3; do
  RUINAS_SUITE=$nivel godot --headless --fixed-fps 60 --path . --script tools/tests/test_world_03_traverse.gd || break
done
```

Se mantienen referencias y opciones aparte. Tiempo de primera partida y revisión en Android/Windows físicos pendientes. El presupuesto de diseño sigue siendo 18–22 min por aventura; no es una medición ni acredita el mínimo.
