# Cuevas de Cristal (mundo 5)

Tres aventuras de recorrido principal. Las llaves de amatista activan la puerta de tres ranuras; se recogen por contacto sin soltar lo que lleva Diego. Los faroles están sobre orillas firmes al principio de los tramos 5, 9 y 13 y no curan. Los cristales no bloquean pasos ni la salida.

| Aventura | Recorrido | Escalada de dificultad |
| --- | --- | --- |
| 5-1 · La galería de las dianas | Se practica con una piña que vuelve a su puesto desde suelo firme y sin enemigos cerca. Una diana libera el primer camino; el puente se presenta después. Las llaves aparecen tras un portón de una diana, otro con tiro desde la terraza y, por último, uno de dos dianas. | Tres cristales iniciales sobre repisas anchas. El puente abierto vuelve a permitir el paso en los dos sentidos. |
| 5-2 · Los ascensores violetas | Se prueba un elevador antes de exigirlo. Dos puentes, un cruce por repisas y los tiros desde altura alternan con plataformas móviles. Las tres llaves se obtienen tras llegar a la diana elevada y abrir el portón con un lanzamiento. | Tres cristales intermedios sobre grupos de dos repisas, separados del recorrido imprescindible. Los vuelos tienen una ruta visible y no invaden los faroles. |
| 5-3 · El corazón de la geoda | Alterna el tiro desde suelo y terraza, dos salidas posibles en los huecos con repisas de retorno, puentes que se abren al acertar y elevadores. El último portón combina tiro bajo y ascenso antes del tiro superior. | Tres cristales máximos sobre grupos de tres repisas anchas, con caída recuperable al camino. Un último camino firme conecta con la salida. |

Los 16 tramos por aventura tienen geometría y objetivos definidos en `tools/authoring/build_world_05.py`. Se reutilizan las físicas, el guardado y la rotura en facetas ya implementados: no se presenta la diana como una mecánica nueva del motor. Cada puesto dispone siempre de otra piña; el tiro fuerte, la muerte o la caída de una piña no pueden dejar un portal sin munición. Las dianas de un portón se encuentran en su lado de entrada y no se requieren de nuevo al regresar después de resolver el paso. Se puede combinar el doble salto con los pasos ya aprendidos, pero no se pierde el control esperando a una plataforma.

La propuesta de autoría conserva el objetivo de **18–22 min de primera partida** por aventura. No hay medición humana, física de dispositivos ni de la dificultad con el público objetivo. El ritmo debe comprobarse jugando antes de declarar alcanzado el objetivo.

## Secretos opcionales aprobados

Ramón aprobó estas ubicaciones y actividades el 12 de diciembre de 2026: «Apruebo los secretos de los seis mundos». Son rutas opcionales y ninguna guarda una llave. Sus configuraciones se encuentran en `game/data/worlds/world_05/secret_*.json`.

| Aventura | Ubicación y tótem | Actividad y retorno |
| --- | --- | --- |
| 5-1 · Hueco de mica | Junto al primer farol, en la repisa de mica. Tótem de mica como farol mineral al comienzo del entrante. | Agacharse bajo un resalte de cristal, recoger hojas y volver por peldaños anchos. |
| 5-2 · Geoda hendida | Después del segundo farol, en una galería lateral alta. Tótem de geoda partida sobre el inicio de la subida. | Lanzar a una diana para desplegar un puente de retorno, cruzar hasta un cristal intermedio y bajar por un tramo bajo al camino. |
| 5-3 · Refugio de amatista | Después del tercer farol, bajo la última terraza de la geoda. Un tótem facetado marca el bolsillo lateral bajo. | Subir en una plataforma, saltar entre dos repisas visibles hasta un cristal máximo y volver por una rampa. |

[Amatista, guardiana de la geoda](../jefes/amatista.md), es el encuentro posterior a las tres aventuras. No exige ningún secreto.

## Regeneración y pruebas

```sh
python3 tools/authoring/build_world_05.py --check
python3 .agents/skills/crear-dinamicas-salto-heroes/scripts/validar_dinamicas.py --actual docs/niveles/world_05_level_*.json
godot --headless --fixed-fps 60 --path . --script tools/tests/test_world_05_routes.gd
```

La prueba utiliza los controles de movimiento y salto, recoge piñas y las lanza contra las dianas, comprueba los puentes en ambos sentidos, los faroles sin curación y la persistencia de cada victoria. Aísla el contacto de enemigos para no confundir un fallo geométrico con combate o dificultad; no equivale a certificar Android o Windows físicos.
