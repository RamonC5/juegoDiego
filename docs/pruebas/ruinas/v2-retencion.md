# Ruinas del Sol · retención del dibujo de cámaras históricas

La segunda revisión de las cámaras de arena y pesos incrementó la reconstrucción de comandos aunque el jugador estuviera quieto cerca del mecanismo. La sonda independiente observó que `_visual_clock` hacía variar `_redraw` aproximadamente 14 veces por segundo en una sala sin arena, ni carga, ni desagüe. No era una medición de FPS en teléfono.

## Cambio acotado

- El reloj decorativo sólo avanza si hay grano del distribuidor, motas en una tolva, carga de pesos o desagüe de un pulso, y la sala intersecta la cámara. Las condiciones de las tolvas se comparten entre el dibujo y la decisión de invalidar; no hay una segunda interpretación de cuándo se vierte arena.
- El aviso grabado del próximo pulso cambia de estado y se conserva dibujado hasta el comienzo del movimiento. No necesita invalidar repetidamente las mismas capas. Los indicadores, la arena, los conductos, la cuerda, texturas, perfiles y motas activas siguen presentes.
- El estado físico se calcula primero y siempre con delta: alturas y desplazamiento horizontal de los apoyos, carga, apertura y colisión de las puertas, arena, tiempo y aviso. El reloj físico `_t` y los ciclos de pulso no dependen de la visibilidad ni del reloj ornamental. Movimiento reducido detiene sólo el reloj decorativo; la pausa detiene ambos. Al regresar a cámara se actualiza el dibujo cuando hay actividad.

## Medición reproducible

Godot 4.7.2 oficial, escenas del catálogo de 3-2 y 3-3, 1200×540 lógico, `test_ruins_legacy_render_retention.gd`. Se mide la señal `draw` del Nodo2D y el cambio del hash de invalidación `_redraw` mientras se ejecutan mandos reales y transcurre el tiempo de la escena. La fauna se aísla para medir sólo los mecanismos. La base anterior a la optimización es `4fad02ebbb5667c9ecc06c00b91d7532f77a00c4`.

| Situación | Duración simulada, 60 FPS | Señales `draw` antes → después |
|---|---:|---:|
| Arena antes de accionar torno | 3,02 s | 42 → 0 |
| Aviso inicial con grano animado | 0,48 s | 6 → 6 |
| Desagüe activo con terraza móvil | 0,50 s | 25 → 23 |
| Entre pulsos, terraza en reposo | 1,30 s | 18 → 0 |
| Aviso grabado estático | 0,58 s | 8 → 0 |
| Peso antes de accionar pedal | 3,02 s | 42 → 0 |
| Carga activa del peso | 0,53 s | 32 → 32 |
| Retorno físico sin motas al soltar | 0,27 s | 16 → 16 |
| Pedal liberado, reposo | 1,32 s | 19 → 0 |
| Ambas losas fijadas y puerta abierta | 3,00 s | 42 → 0 |

La terraza sigue moviéndose durante el desagüe; la carga y retorno siguen invalidando por cambio de geometría, sin conservar actividad ficticia. En el retorno del peso el reloj decorativo pasa de avanzar 0,27 s a 0, mientras el reloj físico y las posiciones cambian. La siguiente advertencia llega normalmente tras el reposo. Se comprueba que las cargas, puertas y pulsos terminan en su condición física real, que la pausa congela ambos relojes y que bajo movimiento reducido las dunas siguen subiendo con el reloj de motas fijo. El personaje conserva sus tres corazones.

Resultado focal: base 20/27 a 60 FPS (siete fallos de retención/ornamento); optimización 27/27 a 30 y 60 FPS. Las seis ventanas estáticas tienen exactamente 0 señales `draw` a ambas frecuencias. No se concluye un ahorro concreto de FPS o batería; eso exige medir un dispositivo real y comparar el mismo encuadre.

```bash
godot --headless --audio-driver Dummy --path . --script res://tools/tests/test_ruins_legacy_render_retention.gd --fixed-fps 30
godot --headless --audio-driver Dummy --path . --script res://tools/tests/test_ruins_legacy_render_retention.gd --fixed-fps 60
```
