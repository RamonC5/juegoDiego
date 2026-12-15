# Estudio de controles móviles y duración · Super Diego 0.17.1

**Encargo del 15 de diciembre de 2026:** estudiar primero los gestos en móvil y acortar aproximadamente un minuto cada aventura. Referencia anterior: campaña 0.17.0, commit `5be692a`. Los ocho combates se cuentan aparte: no se quitan fases, ventanas de reacción ni golpes requeridos para forzar un minuto.

## Controles móviles

El área de desplazamiento también detecta toques cortos para coger/lanzar y arrastres verticales para agacharse/trepar. Antes, un ruido horizontal pequeño podía salir de la zona muerta del movimiento aunque siguiese dentro del radio de un toque; tras desplazarse, la componente vertical acumulada podía cambiar el modo sin un gesto deliberado. En la liana también era posible alternar al oscilar alrededor del umbral.

Se mantiene el esquema ya aprendido: un toque para saltar y otro para el doble salto; arrastre para moverse; gesto vertical para agacharse o trepar; toque corto para objetos. Se distingue zona muerta analógica de compromiso del gesto, se guarda el máximo desplazamiento para no convertir un arrastre que regresa en toque y se usa un margen al entrar/salir de la trepa. Teclado, mando, ajuste e intercambio de manos continúan. Se usa la posición lógica del evento de Godot, sin cambiarla por desplazamiento físico no escalado. [Documentación de Godot: InputEventScreenDrag](https://docs.godotengine.org/es/4.x/classes/class_inputeventscreendrag.html). [Controles y pruebas](CONTROLES_TACTILES.md).

## Ritmo de las 24 aventuras

Las fichas ya contenían presupuestos por segmento, no tiempos observados en un móvil. Se excluyeron secretos, pausas, cargas y derrotas. Para cada aventura se buscó omitir **una repetición intermedia** y empalmar bancadas compatibles a la misma altura. El estimador atribuye al intervalo eliminado su proporción del presupuesto de la sección. El ahorro de carrera recta (distancia / 330 px/s) es otro indicador, deliberadamente más pequeño: no cuenta saltos, lanzamiento, montarse en plataformas ni esperar. Ni uno ni otro sustituye a una primera partida.

Se mantienen el ensayo inicial, las tres llaves, los tres faroles, los cristales, los fragmentos, las mecánicas propias de cada mundo y la posición relativa y actividad de los secretos. Los datos originales son la base de autoría; el perfil versionado aplica el recorte al cargar cada escena. Los objetos que siguen en ruta conservan sus IDs de colección; las hojas de secciones retiradas que ya estaban recogidas siguen contando. En 1-1 también se evita una diana redundante en un portón avanzado; no se ha atribuido a esa diana un tiempo observado.

| Aventura | Presupuesto anterior (min) | Distancia menos (px) | Ahorro estimado del tramo (s) | Carrera recta (s) |
| --- | ---: | ---: | ---: | ---: |
| 1-1 | 9.20–10.94 | 3550 | 45 | 10.8 |
| 1-2 | 18.00–22.00 | 4710 | 74 | 14.3 |
| 1-3 | 18.00–22.00 | 4710 | 74 | 14.3 |
| 2-1 | 18.00–22.00 | 3345 | 60 | 10.1 |
| 2-2 | 18.10–21.60 | 2980 | 60 | 9.0 |
| 2-3 | 18.00–22.00 | 2805 | 60 | 8.5 |
| 3-1 | 18.00–22.00 | 2815 | 60 | 8.5 |
| 3-2 | 18.00–22.00 | 3075 | 60 | 9.3 |
| 3-3 | 18.00–22.00 | 3150 | 60 | 9.5 |
| 4-1 | 18.00–21.60 | 1560 | 59 | 4.7 |
| 4-2 | 18.00–21.60 | 1600 | 59 | 4.8 |
| 4-3 | 18.00–21.60 | 1690 | 60 | 5.1 |
| 5-1 | 18.10–21.90 | 2075 | 60 | 6.3 |
| 5-2 | 18.10–21.90 | 2595 | 60 | 7.9 |
| 5-3 | 18.10–21.90 | 2700 | 60 | 8.2 |
| 6-1 | 18.40–21.03 | 2035 | 59 | 6.2 |
| 6-2 | 18.90–21.48 | 2125 | 60 | 6.4 |
| 6-3 | 19.25–21.93 | 2120 | 59 | 6.4 |
| 7-1 | 18.00–22.00 | 2280 | 60 | 6.9 |
| 7-2 | 18.00–22.00 | 2265 | 60 | 6.9 |
| 7-3 | 18.00–22.00 | 2520 | 60 | 7.6 |
| 8-1 | 18.01–21.56 | 1940 | 60 | 5.9 |
| 8-2 | 18.01–21.56 | 2248 | 60 | 6.8 |
| 8-3 | 18.01–21.56 | 2147 | 60 | 6.5 |

El recorte no es idéntico al segundo: Bosque 1-1 es más corto de partida y se estima por debajo del minuto solo por geometría; en 1-2 y 1-3 quitar una repetición entera es preferible a seccionar el mismo aprendizaje en dos. En los demás, las estimaciones están cerca de 60 s. La aceptación en teléfono requiere medir inicio a puerta antes/después, con configuración idéntica y sin secretos ni pausas, y comprobar en especial toque de objetos al mover, cambios de dirección y la liana.

### Verificación reproducible

- `python3 tools/authoring/plan_route_pacing.py --check` comprueba que el perfil coincide con las rutas de autoría.
- `godot --headless --fixed-fps 60 --path . --script tools/tests/test_route_pacing.gd` abre las 24 escenas desde el catálogo real, cruza cada empalme en ambos sentidos, comprueba los faroles y cristales guardados, verifica secretos de campaña y usa contactos de llaves y puerta. Para esos contactos finales se colocan fixtures; no es una partida completa de los 24 niveles.
- GitHub Actions incluye la comprobación de que el APK contiene exactamente el perfil publicado y conserva el arranque en emulador del mapa y de Bosque 1-1. La comodidad y los tiempos de primera partida siguen pendientes de teléfono físico.
