# La escolta de Tuti · comprobación del prólogo jugable

La jaula, el cierre y el guion no son un combate. Cuando Tuti llega al claro aparecen las ocho ilustraciones y mallas articuladas que se utilizan en las arenas de la candidata, no las antiguas láminas de piezas. No hay contadores de vida, ataques, daño, enemigos nuevos ni progresión de jefe en esta escena.

- **Nudor y Manglón** rodean a Tuti: se ven raíces, puños, pies y cola mientras le cortan el paso. **Corazán** se desplaza sobre sus patas en tierra y sostiene el cabo con la pinza; **Escaral** alterna sus dos grupos de patas y tira con la mandíbula.
- **Ventisquín** empuja sobre sus patines; **Amatista** y **Alisol** son los únicos que vuelan, con distinta batida de ala y punta. **Calderón** da la orden mediante su gesto propio, se recoge y acompaña a la comitiva sin golpear a nadie.
- Cada cabo termina en la palma, pinza, aleta, mandíbula o garra que se ve **en el cuadro actual**. Se usa el triángulo deformado del propio raster, con su escala y orientación. Al caminar se mueve la articulación local; no se hace rebotar la ilustración entera. Seis pares/grupos de apoyos se mantienen sobre el perfil real del camino. La jaula no abandona el suelo hasta que Tuti ha entrado y la puerta se ha cerrado.
- El reparto se crea al iniciar la captura, no durante el paseo. Pausar u ocultar el director detiene la actuación. El modo de movimiento reducido conserva los gestos informativos y la misma historia sin balanceo decorativo. En la película de carga, los planos de Nudor y Calderón utilizan el mismo rig y los puntos de agarre por fotograma.

## Evidencia del motor (sin un móvil físico)

| Prueba | Verificación |
|---|---|
| Director y escena, 1280×720, física 60 Hz | **50/50**. Los ocho atlas de arena, mallas, piernas/alas, soporte físico, agarres sobre pigmento, puerta, secuencia de voces, pausa, repetición y movimiento reducido. |
| Director y escena, 960×720 (4:3), física 60 Hz | **50/50** tras corregir una incidencia observada: se recortaba casi una cuarta parte de Calderón en la llegada. El anticipo de la cámara del claro se adapta al ancho; Diego y los ocho guardianes entran enteros. No cambia la cámara del paseo ni la de 16:9. |
| Director y escena, pantalla 640×360 / espacio lógico 1280×720, física 30 Hz | **50/50**. Diego, los ocho guardianes y la jaula se siguen reconociendo sin un encuadre alternativo. |
| Prólogo de principio a fin, cruceta y segundo toque, 60 Hz | **36/36**. Marcha de 64,48 s simulados, tres faroles, puerta, transporte, pista, entrada auténtica al Bosque, omisión y vuelta al mapa. |
| Mismo recorrido, 30 Hz reales, entrada por eventos táctiles, ejecución sin pantalla | **36/36**. Marcha de 64,50 s; mismo desenlace. La partida de campaña y el vestuario se comparan byte a byte; únicamente se escribe el marcador narrativo del perfil temporal. |

Motor **Godot 4.7.2**, render **Compatibility / Mesa llvmpipe** para las capturas. Las frecuencias son pasos de simulación, **no** una medida de FPS en un teléfono. Las imágenes están comprimidas en WebP sin cambiar el encuadre. No representan juego humano ni una prueba en hardware Android o Windows.

- [Llegada con la jaula abierta · 1280×720](jaula-abierta-60.webp)
- [Las ocho siluetas completas en 4:3 · 960×720](encuadre-4x3.webp)
- [Captura durante el recorrido completo con mandos · 1280×720](recorrido-real-60.webp)
- [Diego dice «¡Tuti!» mientras la escolta se la lleva · 640×360](escolta-movil-30.webp)
- [Movimiento reducido en la misma escena · 640×360](reducido-movil-30.webp)

`tools/tests/test_prologue_capture.gd` sitúa a Diego en el claro del prólogo real (prueba focal). Usa `-- --hz=30` o `-- --hz=60`; para obtener imágenes, motor gráfico y `SUPER_DIEGO_CAPTURE_VISUAL=<directorio>`; `SUPER_DIEGO_CAPTURE_ASPECT=mobile` para la superficie compacta. `tools/tests/test_tuti_prologue.gd` recorre **todo** el prólogo sin teletransportar a Diego y usa un perfil temporal. Emparejar la frecuencia de simulación con `--fixed-fps 30` o `--fixed-fps 60`. Esas dos pruebas son distintas: la primera mide directamente la anatomía/escena, la segunda la partida completa.
