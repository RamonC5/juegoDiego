# Entradas legibles y composición independiente de Super Diego · V3

Base main 3847477 (APK #459). [Spec V3](../../specs/gameplay/entradas-rutas-independientes-v3.md) implementada en las 27 expediciones, 54 bocas de las 24 aventuras de los ocho mundos. No se modifica la topología, el controlador, la IA, el daño, las colisiones, llaves, faroles, secretos ni guardados. Las rutas cortas V1 no se anuncian como dos expediciones.

## Presentación

Cada boca tiene un poste anclado al apoyo real, dos placas de distinto ángulo y sendos pictogramas de la identidad del mundo, con material raster original, borde de contraste y orientación vinculada al primer punto de cada camino. Las dos opciones se leen antes de acceder; la cámara conserva el vistazo horizontal, corrige suavemente Y sólo si el hito quedaría tapado por el HUD y retiene los pies del actor. No existe un cartel flotante de texto ni una tecla nueva. En 1-1 está después de la primera llave.

Dentro de la expedición, la posición física selecciona el territorio elegido. El primer plano de follaje, mineral, estratos o nubes recorta el lado contrario; la fauna de la otra ruta se excluye del render con capas de visibilidad sin suspender su IA, colisiones o ataques. Los extremos de la máscara dejan ver el espacio compartido al entrar/salir; al cambiar de altura por una recepción física, volver o reaparecer, se restauran las capas. No se usa un nuevo collider ni se esconden los pies de Diego. El borde del material de primer plano es natural e irregular, con textura original en coordenadas mundiales, no una caja negra. La composición no usa un reloj para animar la oclusión.

## Pruebas observadas

- `test_fork_route_presentation_v3.gd`: **751/751** normal60 y **751/751** compacto30, 27 decisiones y 54 señales en cada ejecución. Comprueba anclaje por rayo físico de las 54 bocas, dos pictogramas, posición de placa dentro del lienzo y bajo HUD, ambos territorios, ocultación de la fauna contraria y presencia de la fauna propia sin cambiar actividad, límite de máscara que conserva el actor, restitución a la salida y misión. Las muestras se colocan al comienzo o dentro de cada carril para verificar composición; no se atribuyen a esta prueba diagnóstica travesías completas.
- Pruebas de juego de las expediciones anteriores con fauna viva a 60 Hz: Bosque 45/45, Coral 97/97, Ruinas 45/45, Hielo 41/41, Cristal 84/84, Pantano 58/58, Cielo 30/30, Volcán 24/24 = **424/424** con la revisión de presentación. Tras pulir el encuadre del hito de Volcán en compacto, Bosque 45/45 y Volcán 24/24 también a 30 Hz compacto, 69/69.
- [Auditoría de campaña V2](../../pruebas/campana-rutas-independientes/RESULTADOS.md) repetida con V3: **427/427**, mismos índices e IDs, tres llaves, dos faroles, cantidades y arenas. Se mantienen los 27 recorridos físicos y el flujo de APK rápido; las pruebas V3 se añaden al flujo manual de validación.
- Iteración visual: la primera capa del Bosque imitaba un techo de tierra demasiado oscuro; se sustituyó el material por el follaje del árbol ilustrado. El hito del volcán en 8-1 quedaba parcialmente bajo el HUD compacto; se corrigió el campo de anticipación vertical y se repitieron ambos perfiles de presentación + partidas focales 30 Hz. No se altera el zoom ni se cambia la posición del jugador.
- No se ejecutó la suite completa histórica. No se acredita prueba de teléfono físico ni rendimiento a 60 FPS en dispositivo.

## Evidencia visual

48 imágenes GL reales agrupadas en 16 láminas de tres vistas (entrada, ruta alta, ruta baja) en la primera fase de cada bioma. El actor se coloca editorialmente sobre apoyos/corriente/agua según la escena para comprobar el encuadre, se retiran los avisos introductorios sólo en el conductor de captura. Los recortes normal salen de 1280×720 reducidos a 640×360 en la lámina; las capturas compactas mantienen 640×360. Las partidas focales vivas anteriores son evidencia separada.

- Bosque: [normal](01-1280.webp) · [móvil compacto](01-640.webp).
- Coral: [normal](02-1280.webp) · [móvil compacto](02-640.webp).
- Ruinas: [normal](03-1280.webp) · [móvil compacto](03-640.webp).
- Hielo: [normal](04-1280.webp) · [móvil compacto](04-640.webp).
- Cristal: [normal](05-1280.webp) · [móvil compacto](05-640.webp).
- Pantano: [normal](06-1280.webp) · [móvil compacto](06-640.webp).
- Cielo: [normal](07-1280.webp) · [móvil compacto](07-640.webp).
- Volcán: [normal](08-1280.webp) · [móvil compacto](08-640.webp).
