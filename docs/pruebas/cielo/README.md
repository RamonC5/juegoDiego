# Islas del Cielo · Pilotar el vuelo

Base `deaf71d78e0ef5726d43fc5181e071b7a03fdb7b` (main, Bosque/cámara/sombra PR #13). Godot 4.7.2 oficial con SHA-512 del repositorio. [Encargo](ENCARGO.md) y [spec completa](../../specs/gameplay/07-cielo.md). Se mantiene 0.45 y no se cambia el esquema de partida, la apertura de mundos ni el mando.

## Lo que cambia en partida

| Aventura | Decisión central | Apoyo/recuperación |
| --- | --- | --- |
| 7-1 | Aprender el ascenso, leer la manga y escoger salida lateral. | Llegada de 340 px; balcón alto opcional de 184 px y térmica estrecha, con premio histórico. |
| 7-2 | Posarse sobre tres velas que se tensan y decidir el borde; el ave anuncia el cruce antes de soltar. | Cubiertas reales inferiores, corrientes de recuperación y centro sin lanzamiento involuntario. |
| 7-3 | Leer cuándo sopla el frente, plegar y reabrir el parapente entre las rocas. | Cinco velas bajas y nuevas alturas de puerto; calma, agujas, techo y refugio alternados. |

La vela usa contacto real de pie; al soportar a Diego se detiene durante el tensado, y cuando sale retoma su ruta. La ráfaga se produce tras 1,15 s nominales; permanece en el centro si no escoge borde. El lanzamiento modifica velocidad, no posición. El mástil está conectado a una guía con dos poleas y extremos sostenidos visualmente por aerostatos; ese dibujo no crea colisiones ni altera la trayectoria. El ciclo de tormenta de 6 s tiene aviso y rampa de fuerza, con sotavento por geometría física. Los solapes de columnas seleccionan una fuerza, nunca suman. Suelo protegido o ala plegada cancela viento. No se repiten todos los descensos con la misma silueta de roca.

La cámara anticipa una superficie real alcanzable (incluidas las velas y balcón) conservando la amortiguación global de giro. En lienzo compacto usa un campo fijo en entrada/redimensionado (zoom 0,82 mínimo), no zoom ligado al movimiento. El HUD compacto de revisión se aplica solo a las tres aventuras; Alisol conserva el suyo. El cielo de tormenta es una panorámica original ImageGen; las capas decorativas se distinguen de la roca física. La fauna conserva censo y progresión 3/4/5, trayectorias avisadas y refugios sin daño inevitable.

- [Momentos en partida](momentos-ruta.webp) — demostraciones focalizadas; Diego se sitúa al inicio de cada prueba y el resto es control/ciclo físico real, fauna activa y vidas intactas.
- [Cámara y comparativa](camara/README.md), [arte](arte/README.md), [fauna](fauna.md).

## Validación reproducible

Desde raíz (importar primero `godot --headless --audio-driver Dummy --path . --import` con Godot 4.7.2), ejecutar cada suite a `--fixed-fps 30` y `--fixed-fps 60` mediante `godot --headless --audio-driver Dummy --path . --fixed-fps <fps> --script tools/tests/<suite>.gd`. Perfil local nuevo por ejecución. Los resultados de integración están en la tabla:

| Suite | 30 | 60 |
| --- | ---: | ---: |
| test_world_07_routes | 85/85 | 85/85 |
| test_sky_gusts | 34/34 | 34/34 |
| test_sky_route_shelters | 23/23 | 23/23 |
| test_sky_front_steering | 14/14 | 14/14 |
| test_sky_camera_preview | 86/86 | 86/86 |
| test_sky_fauna_crossings | 215/215 | 215/215 |
| test_sky_presentation | 42/42 | 42/42 |
| test_sky_revision_scope | 256/256 | 256/256 |
| test_camera_reversal | 134/134 | 134/134 |

La suite de recorridos usa controles normales y físicas de escena, aislando el combate para repetir el camino. 46 cruces reales, 9 llaves, 6 faroles sin curación y dos reintentos por aventura, pausa, victoria persistida y acceso a Alisol. En 7-2 aterriza de verdad en cada vela, espera 69 ticks físicos y sale por borde derecho sin salto manual para activar la ráfaga; prueba focal también borde izquierdo. La revisión de fauna conserva espera quieta de tres ráfagas sin perder vidas ni auto-lanzamiento, y en móvil compacto se verificó que el aviso fuera de encuadre se cancela. Los rescates permiten aterrizar a y682 (7-2) y y626 (7-3), sin daño y relanzar ganando aproximadamente 117 px. El aviso medido dura 1,167 s a ambas tasas. Empuje lateral a sotavento 0 frente a 26 px/s por paso de barlovento. Todos los cuerpos y posiciones de las 21 aventuras restantes y los contratos de las ocho arenas coinciden con la referencia base de 32 escenas de la prueba de alcance. Colección opcional 74/80/86, todos IDs originales.

| Aventura | Duración sintética 30/60 | Vuelos | Máximo velocidad horizontal del recorrido |
| --- | ---: | ---: | ---: |
| 7-1 | 136,3/136,3 s | 15 | 330 px/s |
| 7-2 | 217,8/217,8 s | 15 | ≈320 px/s (sin carrera automática) |
| 7-3 | 157,5/157,5 s | 16 | 330 px/s |

No se presentan estos tiempos como duración de primera partida: están excluidos combates, exploración opcional y tiempo humano de decisión. No se alarga con esperas artificiales. Los siete archivos v2 pasan `validar_dinamicas.py --actual`; 24 pruebas unitarias del validador. El presupuesto antiguo de 18–22 min en fichas históricas es una estimación, no una medición.

La suite nueva se ejecuta en Linux y Windows nativo desde Actions; el smoke Android abre las tres aventuras en el selector, realiza un salto real y vuelve al mapa por Pausa. Es validación de exportación, no una partida completa en el móvil. Los resultados del flujo CI se registran en la PR. No se ha hecho playtest con teléfono físico o con público objetivo; los perfiles de render con software local no certifican FPS de un dispositivo.

### Revisión de la primera ejecución de Actions

La prueba histórica de reparto detectó tres coordenadas aéreas que cambiaron intencionadamente. Se comprobó el inventario original y el de bioma por índice y especie y la geometría física de las nuevas patrullas, sin alterar el juego: 333/333 a 30 y 60 FPS. Véase [fauna](fauna.md). El proceso Windows del run paralelo pasó; otro terminó con una excepción de cierre después de 42/42 comprobaciones de presentación. Se detiene y drena el audio antes de liberar cada escena, sin ocultar fallos nativos (42/42 nuevamente a ambas tasas en Linux). Queda repetir CI Windows. El preset Android exportado como ZIP de recursos incluye los mecanismos y el arte nuevos; la prueba de recursos binarios pasó 123/123. El ZIP de recursos no es un APK instalable; falta la validación del APK en emulador.
