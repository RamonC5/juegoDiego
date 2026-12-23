# Volcán · pruebas de fauna v5

Base: main 1abda893 (APK #434), motor Godot 4.7.2, escenas reales 8-1/8-2/8-3. Se conservaron las plazas y datos de autoría (13/14/12, 3/4/5 especies). No se movieron enemigos ni se simularon temporizadores/ataques. Se inicializa a Diego en zonas locales reales, se deja madurar el gesto y se manejan los controles. Ensayos aislados desactivan temporalmente otros enemigos para medir cada impacto; la verificación táctil utiliza **todo el censo activo**.

## Candidato

`tools/tests/test_volcan_reactive_pursuit.gd` con `-- --ticks=30/60`, a física real. Para 640×360: `SUPER_DIEGO_VOLCAN_REACTIVE_COMPACT=1`; 1280×720 por defecto. En las cuatro ejecuciones, **53/53**, 212 comprobaciones. La versión de 51 comprobaciones (previa al refuerzo del caso de lengua) falla 18/51 en la base intacta con el mismo conductor; incluye trazas con avance enemigo de 0–12 px y caza cero al antiguo A/B.

- Las cinco especies y el Carbonujo gigante recorren aproximadamente 70–157 px durante el intervalo TELL de 0,6 s; Diego marcha (210 px/s) y corre (330 px/s) mediante su control real. En la base los cuerpos avanzaban solo 0–12 px por inercia residual. No se dibuja traza predictiva ni se inflige daño anticipado.
- Forjillo sigue a Diego más allá del antiguo territorio: 750,3 px durante 3,15 s con línea de visión a 60 Hz; a 30 Hz, 781,7 px durante 3,10 s. Después la roca del apoyo situado en x3580 corta el rayo; se conserva el último avistamiento y no empieza otro golpe.
- Carbonujo responde a la inversión con desplazamiento de 78,0/75,6 px a izquierda (60/30 Hz), tras esquiva por doble salto, tres corazones. No es un cambio exclusivamente visual.
- 8-1 con todo el censo activo (13/13), arrastre táctil clásico al 100%, 102,6/116,7 px del enemigo mientras Diego avanza 138,4/150,0 px (60/30 Hz), tres corazones.
- Forjillo alcanza x13945,0/13942,4 desde su posición inicial x13545 sin cruzar la orilla x13980 ni perder su apoyo.
- Escoria: 53/26 muestras de un vuelo real, velocidad horizontal constante, gravedad y dirección comprometidas, sin homing.
- Magmalandra: 17/9 muestras; 0,00 px de error del origen de lengua respecto al socket pintado, longitud máxima 131 px, sin exceso sobre el alcance autorizado. Con la cápsula corporal real, quedarse inmóvil cuesta exactamente un corazón; salto tras el compromiso conserva los tres, sin inmunidad artificial.
- Obsidionte (balancín 8-3): válvula por control real, el guardián pisa su tablero y continúa apoyado; 95/48 contactos durante la estancia de Diego en la repisa inferior, sin ataque en dicha repisa, sin caída al magma ni daño.

## Regresiones focales

- `test_volcan_tilting_bridges.gd`: 86/86, reloj físico original de 60 Hz. El Obsidionte produce 5,2° de inclinación por contacto, sin peso de Diego. Los dos balancines, cadenas/rotura, salida inferior y repisa inestable siguen funcionando.
- `test_volcano_lava.gd`: 66/66, reloj físico original de 60 Hz. Caída y magma, aviso, pausa, erupción, daño único, reintento y aliviadero sin regresión.
- `test_world_08.gd` (ruta original con combate aislado, `--fixed-fps 60`): 110/110, rutas completas, las llaves/portones, guardados y Calderón.
- `test_volcan_reactive_live_crossings.gd`: 14/14 normal a render fijo 60 y 14/14 compacto a render fijo 30, ambas con física original 60. Tres cruces de puente reales, censo 13/14/12 sin apagar enemigos; dos corazones intactos hasta la salida. En 8-3, pisotón y rebote físico del Obsidionte, posterior aterrizaje en primer tablero inclinado −30,0°/−30,3°, salto temprano sin cambiar la física y segundo tablero/salida. No se afirma haber completado las tres aventuras con combate activo: son sectores de puente inicializados desde su acceso.
- Estas son pruebas locales focales, no la batería completa CI. Sin validación en móvil físico ni prueba humana.
