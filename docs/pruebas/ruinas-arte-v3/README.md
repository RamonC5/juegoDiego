# Ruinas del Sol · las tres galerías interiores

Base: `6e47095b5706af7a739a6a823f9416bc7e41d9b0` (main, APK #490). La [auditoría de 0.45](../ruinas/arte.md) dejó sin producir la panorámica de la galería al agotar ImageGen su cuota. La [segunda revisión](../ruinas-v2/arte.md) corrigió las formas y la óptica, pero aún usaba dos hiladas de mampostería en las cámaras y un recorte de playa para la arena. Al repetir seis encuadres con Godot, en cada una de dos resoluciones, esa repetición seguía presente en las tres fases.

## Qué se ve y qué no se modifica

| Aventura | Cámara ilustrada original | Silueta y actuación que se preservan |
| --- | --- | --- |
| 3-1 | Claustro helíaco, capiteles helicoidales y relieve solar hundido al fondo. | Las aberturas al paisaje exterior siguen siendo reales. Se distingue el primer plano del reflector y el par de símbolos. |
| 3-2 | Cisterna excavada, bandas de erosión y arquería reculando en sombra. | Ninguna cuerda ni corriente de arena pintada. Las tolvas, el nicho y el contorno físico del montón conservan su cota. El material granular tiene ilustración propia. |
| 3-3 | Bóveda del observatorio con vanos apuntados, bronce y profundidad violeta. | Los contrapesos, lentes y rayos permanecen por delante de la arquitectura. Los dos símbolos de circuito no dependen del color. |

Son tres láminas diferentes de 1536×1024, no tres tintes de una sola. El muestreo conserva proporciones: los paños adyacentes comparten una vista continua; por cada dos paños hay una junta arquitectónica real. Se mantienen los frescos narrativos en las transiciones. Se ilustran 10/6/8 paños cerrados de la pirámide y además los anexos cerrados V4 (5/7/7). Los recortes hacia el cielo, las azoteas, las fachadas escalonadas, Escaral, los espejos, la colisión, el guardado y la interfaz no cambian. Las llamadas de dibujo son retenidas, sin nuevos procesos por fotograma. No se animan paredes ni se añaden partículas. Las texturas se cargan en las instancias W3, sólo la lámina de la fase activa, y la prueba comprueba que se libera al salir: no hay textura W3 nueva en el mundo 5 ni en el jefe.

Los cuatro recursos WebP de juego suman **509.194 bytes** antes de importar (~497 KiB). La textura máxima es una lámina de 1536×1024; tamaño de archivo no equivale a VRAM. [Procedencia y encargo de cada original](../../../art/levels/ruinas_del_sol/galerias-v3.md).

## Capturas reales y repetición

Las 12 vistas de la base y las 12 de la versión ilustrada usan las mismas escenas reales, un apoyo físico equivalente en el mismo punto y la misma resolución (1280×720 y 640×360). Las comparativas enseñan el primer espejo elegido en x9500, la sala de arena en x28140 y la de contrapesos en x40690. También se revisaron las posiciones x7520, x9000 y x9050 para comprobar transiciones con patios y apoyos. Los montajes conservan HUD y controles; la columna gris es la misma captura desaturada. Se distingue el rayo físico del fondo incluso en gris y los enemigos conservan su silueta. No son vídeos de una partida continua ni una certificación de contraste.

![Comparación de cámara antes y después](galerias-antes-despues.webp)

![Color y grises a resolución compacta](movil-gris.webp)

Godot 4.7.2 con GL Compatibility (llvmpipe), `--audio-driver Dummy`. Código ejecutable para repetir en una ventana tras `--headless --editor --import --quit`:

```sh
godot --path . --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 60 \
  --script tools/tests/capture_ruins_illustrations_v3.gd -- /tmp/galerias-w3
```

## Comprobaciones y límites

| Prueba | Resultado del candidato |
| --- | --- |
| `test_ruins_illustrations_v3.gd` | 76/76; proporción y costuras, aislamiento por capítulo, liberación del recurso, 3 llaves/2 faroles, exclusión de azoteas y jefe. |
| `test_ruins_optical_physics.gd` | 148/148 en base y candidato; espejos, paso protegido, oclusión de arena y elevación física. |
| `test_ruins_expansion_mechanisms_v4.gd` | 17/17; las situaciones físicas del anexo responden. |
| `test_ruins_expansion_v4.gd` (`RUINAS_EXPANSION_LIVE=1`, `SUPER_DIEGO_TEST_HZ=60`) | 36/36; siete capítulos de cada aventura desde el inicio de su ampliación, con fauna activa. No es una partida desde el título hasta Escaral. |
| `test_ruins_presentation.gd` (histórica) | **166/173 en ambas**. Los mismos siete mensajes de recursos históricos retenidos antes y después. El test nuevo comprueba separadamente el ciclo de vida de las láminas. |
| `test_ruins_journey_routes.gd` (histórica) | **31/43 en ambas**. El guion antiguo no activa el primer farol cerca de x12812 y no llega a la victoria en las tres fases; coincidencia exacta de las doce líneas de fallo. No se han rebajado estas pruebas. |

Se usó reloj de simulación fijo para repetibilidad, no como medición de 60 FPS en móvil. La comprobación de teléfono Android físico y de percepción por un niño sigue pendiente. Los resultados remotos de Actions se comunican por separado.
