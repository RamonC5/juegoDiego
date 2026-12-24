# Cumbres de Hielo · ampliación de las tres aventuras V4

## Qué cambia

Estudio de 30 minutos previo al código, fuentes primarias de Nintendo y base de comparación documentados en [la especificación](../../specs/gameplay/04-hielo-expansion-v4.md). Se amplía la aventura después de su recorrido anterior, sin alterar sus cuatro zonas de nieve, bifurcaciones independientes, ID de fase, llaves ni secretos. Hay siete capítulos, 39 situaciones físicas y 14 nuevas plazas de fauna por fase (nunca especies nuevas: 3/4/5 en cada aventura).

Los 35 retos inicialmente presupuestados daban 102,80 / 101,07 / 101,93 s activos después de corregir las costuras de suelo. Se añadieron otras cuatro situaciones no gratuitas por fase y se hizo el apoyo de pendientes sólido, con la misma veta del material original del glaciar. Un ensayo independiente detectó que el salto de labio se quedaba corto por comparar la altura del pie con el extremo de la rampa; corregido, el contacto real da 610 px/s y recibe al otro lado.

## Evidencia de partida normal completa (candidato final, 60 físicas, 1280×720)

Conductor de las tres escenas de campaña, desde su punto de aparición original, con toda la fauna activa, únicamente dirección y gestos de Salto/Acción, sin modificar salud, posición del jugador, físicas, llaves o colisión. El reconocimiento de la amenaza se apoya en cercanía y silueta/proyectil. Tras obtener las tres llaves se atraviesa el nuevo tramo y se inserta en el portón con los mandos normales, no se simula la victoria ni la persistencia.

| Fase | Base viva (s, main afe39f6) | Candidato total (s) | Diferencia (s) | Tramo nuevo real (s) | Corazones finales |
|---|---:|---:|---:|---:|---:|
| 4-1 | 82,25 | 202,30 | +120,05 | 119,02 | 1/3 |
| 4-2 | 96,85 | 211,72 | +114,87 | 113,83 | 3/3 |
| 4-3 | 94,88 | 209,65 | +114,77 | 113,75 | 3/3 |

**82/82 comprobaciones sin fallos.** Las 117 células se atravesaron físicamente, se conservaron los dos faroles, las tres llaves, la apertura real al insertar, el paso por la salida y el progreso persistente por ID. En 4-1 dos contactos quitaron corazones: se termina viva y no se inyecta invulnerabilidad. No se convierte la fauna en adorno. Los tiempos se miden por el reloj de etapa, no por el tiempo de proceso ni el número de fotogramas de vídeo.

## Ensayo focal de los mecanismos

Bancos de entrada preparados en el mismo nivel; después se usan cuerpos y mandos normales. Aquí solo se aísla la colisión/actividad de fauna para atribuir un efecto a su mecanismo. No equivale al recorrido completo.

- Peso detectado por colisión; las dos bandejas se mueven en sentidos opuestos y Diego permanece en su soporte real.
- Trineo parte por contacto y transporta a Diego ≥140 px, con colisión de cubierta alineada.
- Tapón se rompe por choque de cabeza; desaparece la colisión y la bandeja baja físicamente >100 px.
- Costra se fractura por peso, pierde colisión y Diego aterriza en recepción inferior real.
- Brisa cambia la velocidad mediante fuerza local con signo; fuera del volumen no existe fuerza.
- Placa/alud avisan por aproximación visible; si Diego se queda quieto, la masa visible alcanza su cuerpo y quita exactamente un corazón.
- Impulso de labio: pulsación de salto real, alcanza 610 px/s, cruza el hueco y recibe físicamente.

**21/21 a 60 físicas, normal y 21/21 a 30 físicas, compacto**. La velocidad de lanzamiento medida es 610 px/s en ambas variantes. La segunda comprobación de labio usa eventos InputEventScreenTouch y ScreenDrag introducidos por root.push_input en los controles clásicos reales; en compacto con control espejado, arrastre de la zona de movimiento y pulsación en salto separado. Ambas dan 610 px/s y recepción física, no se escribe un eje de control por código en ese ensayo.

## Cruces focales finales en compacto (30 físicas, 640×360)

| Fase | Añadido activo (s) | Células | Corazones | Resultado |
|---|---:|---:|---:|---|
| 4-1 | 115,97 | 39/39 | 3/3 | llega al umbral |
| 4-2 | 119,87 | 39/39 | 1/3 | llega al umbral |
| 4-3 | 114,43 | 39/39 | 3/3 | llega al umbral |

**21/21 aserciones sin fallos**. Mantiene el límite de 105–135 s; la salud de 4-2 refleja dos golpes reales sin derrota ni invulnerabilidad de ensayo. Esta prueba parte de la entrada de la extensión, no de la entrada histórica. No se declaran cubiertas las combinaciones cruzadas 30 Hz normal/60 Hz compacto en este ensayo.

## Reproducción

Ejecutar sobre raíz del proyecto y Godot 4.7.2:

    godot --headless --path . --script res://tools/tests/test_ice_live_route_v5.gd --fixed-fps 60
    godot --headless --path . --script res://tools/tests/test_ice_expansion_machines.gd --fixed-fps 60
    godot --headless --path . --script res://tools/tests/test_ice_expansion_machines.gd --fixed-fps 30 -- --30 --compact
    godot --headless --path . --script res://tools/tests/test_ice_expansion_v4.gd --fixed-fps 30 -- --30 --compact

El conductor focal de ampliación coloca a Diego una sola vez en la antigua entrada para medir el añadido; durante el cruce no lo recoloca ni altera su vida/colisiones; el portón sigue cerrado al no haber recogido las llaves históricas. El test de campaña viva sí recorre desde el inicio y acredita victoria completa. Los fotogramas de captura son diagnóstico visual, no sustituyen partida.

No representa una partida humana de un niño de diez años, ni rendimiento medido sobre un móvil, ni validación Android/Windows. La ejecución de la suite completa y la APK corresponden al responsable de integración de campaña.

## Revisión visual

14 capturas de las escenas reales mediante GL Compatibility / Mesa llvmpipe con pantalla virtual, no maqueta de Photoshop. Cada cámara se deja estabilizar y se prepara la entrada al mecanismo sin alterar su arte. Se comparó el estrato anterior (discontinuidad azul oscura en el canto) con el corregido, que prolonga la veta y la nieve/pátina del material existente por la pendiente. Las capturas son de presencia/lectura de aproximación; no son prueba de que cada ataque esté en su fotograma de impacto. En compacto parte del pilar alto o la segunda plataforma puede salir del campo al estar quieto, mientras que el control de cámara histórico anticipa en movimiento; por eso se mantiene la prueba de cruce real en ambos tamaños.

| Mecánica | Normal 1280×720 | Compacta 640×360 |
|---|---|---|
| Contrapesos con cables y dos soportes | [normal](1-balance-normal.webp) | [compacta](1-balance-compact.webp) |
| Labio y recepción del salto | [normal](1-boost-normal.webp) | [compacta](1-boost-compact.webp) |
| Trineo suspendido | [normal](1-sled-normal.webp) | [compacta](1-sled-compact.webp) |
| Estrato de aguja y trayectoria | [normal](2-icicle-normal.webp) | [compacta](2-icicle-compact.webp) |
| Tapón de hielo, placa y anclaje | [normal](2-plug-normal.webp) | [compacta](2-plug-compact.webp) |
| Banco para el alud y refugio | [normal](3-avalanche-normal.webp) | [compacta](3-avalanche-compact.webp) |
| Costras y recepción inferior | [normal](3-fragile-normal.webp) | [compacta](3-fragile-compact.webp) |

Para reproducir capturas, ejecutar con renderizador GL (no headless) con el directorio de salida en ICE_CAPTURE_OUT:

    godot --rendering-method gl_compatibility --resolution 1280x720 --script res://tools/tests/capture_ice_expansion_v4.gd --fixed-fps 60
    godot --rendering-method gl_compatibility --resolution 640x360 --script res://tools/tests/capture_ice_expansion_v4.gd --fixed-fps 60 -- --compact

## Regresión de aceptación de campaña y reaparición

Se ejecutó también el conductor de aceptación histórico adaptado al nuevo mapa de faroles y al nuevo portón. Se aísla fauna para separar persistencia y mecanismos; provocando derrota por el procedimiento del banco de pruebas, se usa el reintento normal del menú en ambos faroles de cada fase. No se toca el estado de las llaves o de la meta. **106/106**, 60 físicas normal. Los seis reintentos conservan llaves y rearman; al tocar farol no se curan los dos corazones de ensayo. La pausa en el recorrido antiguo sigue sin avanzar reloj ni física. Se llega al portón, se inserta, se atraviesa, se guarda por ID y se verifica al recargar que queda accesible Ventisquín sin simular victoria. Totales de etapa (incluyen recorrido y ese procedimiento de prueba, separados de duración viva): 195,17 / 205,72 / 208,50 s; máximos de velocidad de hielo 636,5 / 636,5 / 620 px/s.

    godot --headless --path . --script res://tools/tests/test_ice_campaign_acceptance.gd --fixed-fps 60
