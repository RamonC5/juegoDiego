# Cuevas de Cristal (mundo 5)

Tres aventuras de recorrido principal. Las llaves de amatista activan la puerta de tres ranuras; se recogen por contacto sin soltar lo que lleva Diego. Los faroles están sobre orillas firmes al principio de los tramos 5, 9 y 13 y no curan. Los cristales no bloquean pasos ni la salida.

| Aventura | Recorrido | Escalada de dificultad |
| --- | --- | --- |
| 5-1 · La galería de los ecos | Primera secuencia: triángulo, rombo. Se practica en suelo firme y después en terrazas y ante pasarelas. | Tres cristales iniciales sobre repisas anchas. El puente abierto se cruza en ambos sentidos. |
| 5-2 · Los ascensores violetas | El orden cambia a rombo, triángulo; hay que leer la veta grabada y cambiar de dirección. Dos ecos a distinta altura abren algunos portones. | El relieve señala la primera losa sin depender del oído ni del color. La geoda de la segunda llave conserva sus tres notas. |
| 5-3 · El corazón de la geoda | Triángulo, rombo, triángulo: la losa repetida exige salir y volver. Los pasos enlazan terreno bajo, terrazas y ascensores. | El orden se conserva al pausar y los errores se pueden repetir sin perder vidas ni buscar munición. |

Los 16 tramos por aventura conservan su geometría de autoría. En la ruta principal las losas activan portones y pasarelas facetados; no admiten impactos de arrojadizos. Las estaciones reutilizan las posiciones transitables de los antiguos puestos y sus ID de recuperación. No cambia la geoda de la segunda llave, que conserva su propia partitura y exige parar sobre cada nota. Las zonas secretas mantienen ubicación, premios y retorno. Solo cambia la activación del puente de Geoda hendida, que Ramón aprobó sustituir por dos placas el 18 de diciembre: «Sí, pon las placas de cristal».

La propuesta de autoría conserva el objetivo de **18–22 min de primera partida** por aventura. No hay medición humana, física de dispositivos ni de la dificultad con el público objetivo. El ritmo debe comprobarse jugando antes de declarar alcanzado el objetivo.

## Secretos opcionales aprobados

Ramón aprobó estas ubicaciones y actividades el 12 de diciembre de 2026: «Apruebo los secretos de los seis mundos». Son rutas opcionales y ninguna guarda una llave. Sus configuraciones se encuentran en `game/data/worlds/world_05/secret_*.json`.

| Aventura | Ubicación y tótem | Actividad y retorno |
| --- | --- | --- |
| 5-1 · Hueco de mica | Junto al primer farol, en la repisa de mica. Tótem de mica como farol mineral al comienzo del entrante. | Agacharse bajo un resalte de cristal, recoger hojas y volver por peldaños anchos. |
| 5-2 · Geoda hendida | Después del segundo farol, en una galería lateral alta. Tótem de geoda partida sobre el inicio de la subida. | Pisar el rombo y el triángulo en el orden grabado para desplegar el mismo puente, cruzar hasta el cristal intermedio y bajar al camino por el mismo retorno. |
| 5-3 · Refugio de amatista | Después del tercer farol, bajo la última terraza de la geoda. Un tótem facetado marca el bolsillo lateral bajo. | Subir en una plataforma, saltar entre dos repisas visibles hasta un cristal máximo y volver por una rampa. |

[Amatista, guardiana de la geoda](../jefes/amatista.md), es el encuentro posterior a las tres aventuras. No exige ningún secreto.

## Regeneración y pruebas

```sh
python3 tools/authoring/build_world_05.py --check
python3 .agents/skills/crear-dinamicas-salto-heroes/scripts/validar_dinamicas.py --actual docs/niveles/world_05_level_*.json
godot --headless --fixed-fps 60 --path . --script tools/tests/test_world_05_routes.gd
```

La prueba abre las tres aventuras desde el selector y toca las losas con movimiento y saltos; comprueba el cruce en ambos sentidos, los faroles sin curación y la persistencia de cada victoria. Aísla el contacto de enemigos para no confundir un fallo geométrico con combate o dificultad; no equivale a certificar Android o Windows físicos.
