# Lectura de mecanismos y salidas

| Mundo | Cambio respecto a la primera pasada | Prueba del recorrido |
|---|---|---|
| Bosque | El fruto y el torno distinguen pestillo y puente. Se conserva el apoyo durante el crecimiento. | test_forest_canopy_keys, test_bridges |
| Coral | Poleas y cierres sobre el pecio, detrás de la ruta de buceo. | test_coral_wrecks, test_coral_ocean_route |
| Ruinas | Símbolos gemelos y reflejos locales sin atravesar piedra; previsión antes de giro. Derrame alterno con bandejas de arena físicas, drenaje y dintel transitable; contrapeso reversiblemente alzado y apoyo auxiliar descensor. Las nueve hojas históricas suben con sus formas; la pesa solar opcional se anuncia y oscila sobre la repisa real. | test_ruins_optical_physics, test_ruins_legacy_stress, test_ruins_heliostat_relays, test_ruins_pendulum_trap, test_ruins_journey_routes |
| Hielo | El accionamiento del transporte emplea símbolos de hielo. El labio nevado del apoyo se rompe con la cornisa. | test_highland_transport, test_ice_descents |
| Cristal | Cristales y cierres de resonancia en la puerta. Se mantienen los símbolos de los pulsos y la caducidad de cada apoyo. | test_crystal_echo_waves, test_world_05_routes |
| Pantano | Cesta, amarre y polea acompañan la inclinación física de los contrapesos. | test_swamp_counterweights, test_swamp_navigation |
| Cielo | Símbolos de vela y viento en relevo, transporte e islas. | test_sky_kite, test_sky_soaring_lanes |
| Volcán | Válvula, esfera y aguja sobre el pistón indican el progreso térmico. | test_swamp_volcanic_machines, test_volcano_lava |

La revisión de [Cumbres de Hielo · 0.45](../worlds/hielo-fases-carambanos-cornisas.md#corrección-de-diseño) ilustra por separado el estrato, el carámbano, la cesta y sus pilares, encuadra el apoyo de rescate y conserva la silueta activa de la cornisa hasta que se separa su colisión.

Los ocho arcos comparten anclaje en el suelo y sensor. Al abrirse ascienden sin deformar la ilustración. Se mantienen los tres alojamientos de llave y la activación del nivel original. Las capturas de mecanismo y meta son puntos de cámara. Las pruebas de pedales y de llegada usan acciones y colisiones en Godot.

![Piezas de mecanismos en cuatro filas](../../game/assets/textures/remaster/parts.webp)

![Puertas de los ocho mundos](../../game/assets/textures/remaster/portals.webp)
