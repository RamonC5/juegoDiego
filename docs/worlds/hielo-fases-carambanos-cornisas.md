# Cumbres de Hielo · elegir dónde frenar

Esta revisión parte de `origin/main` en `c6fa91357e8cb39fba18ce07db6a7dccc16c5acd` y desarrolla la [especificación de jugabilidad](../specs/gameplay/04-hielo.md). Las tres aventuras cambian la decisión que toma Diego, no el número de vidas ni la forma de manejarlo.

| Aventura | Decisión | Recuperación |
|---|---|---|
| 4-1 · La senda del deshielo | En la bajada, alternar hielo y nieve profunda. Cruzar con impulso y saltar a la repisa alta, o frenar para tomar la curva baja. | La vía inferior recibe un salto corto; el premio de la repisa sigue siendo opcional. |
| 4-2 · La gruta de carámbanos | El goteo y el temblor anuncian la caída. Provocarla desde nieve al margen de la patrulla, o cruzar de una vez con impulso. | La espera no obliga a combatir ni se produce daño por un aviso o una caída fuera de plano. |
| 4-3 · Las aristas quebradizas | Enlazar rampas, adelantarse a la fractura y saltar a un transporte que se ve desde la cornisa. | El transporte vuelve a la zona de embarque. Un salto corto tiene una ruta baja que devuelve a Diego al recorrido. |

La estela se dibuja a partir de la velocidad y del contacto con el hielo; el polvo opaco distingue la entrada en nieve. No alteran la colisión y se detienen en pausa. Con movimiento reducido permanece una huella direccional corta a ras del contacto al ganar impulso, sin historial de estela, polvo ni destellos. Las decisiones no dependen de que el jugador distinga colores ni tenga el sonido activo.

## La bajada y la espera protegida

- **4-1:** la curva empieza en x≈1450. El banco corto queda entre x=1558 y 1607, a y=571. Mantener el impulso hacia el borde alto abre el salto a la repisa de x=1975–2190, y=448; la curva de retorno baja entre x≈1824–2144 y desemboca al nivel del suelo. Las colisiones siguen los perfiles dibujados. Un copo existente señala el retorno en (2120, 478); conserva el identificador de su plaza y no añade colección al presupuesto.
- **4-2:** el refugio de nieve de x=5570–5720, y=600, precede al carámbano de x≈5860. Soltar o frenar sobre el banco provoca el aviso desde fuera de la zona de impacto; mantener el avance pospone el aviso hasta la aproximación más corta y da la ventana para cruzar de una vez. Gotas, oscilación y sombra anuncian el peligro en pasos distintos. Si la cámara pierde la zona durante el aviso, el tiempo de alerta visible empieza de nuevo. La zona de daño sigue por tramos la silueta que cae y su contacto tiene que verse en cámara: no basta con que coincidan las cajas transparentes.

## La cornisa y el transbordador

En 4-3 las cornisas altas están en las gargantas x≈3205 y x≈18140 de la escena. El contacto arranca la fractura hacia delante; al entrar del otro lado, invierte el orden. La primera losa cede después de 0,59 s y las cinco siguientes, con 0,125 s de separación. Cada losa mueve su propia colisión. Los tres apoyos inferiores de cada garganta quedan a y≈689, 751 y 694, desde donde se recupera altura con las rampas existentes.

En la primera garganta, el transbordador tiene dos puntos visibles: (3455, 408) y (3641, 352). Parte por contacto al embarcar; tarda 1,65 s en cada sentido, con 1,15 s para apearse arriba. La vuelta no depende de que Diego siga encima. Al acercarse a una de las dos aristas, un encuadre vertical localizado muestra el borde de recuperación inferior y la cesta antes de saltar. No cambia el zoom ni la cámara de otros tramos.

## Contrato de campaña

- Las tres escenas reales y Ventisquín se conservan. Se mantienen los controles actuales en pantalla, espejo, teclado y mando. No se toca el acceso libre de `main`, el prólogo ni los otros mundos.
- Cuatro zonas de nieve por fase, dos faroles jugables sin curación y los tres claros físicos de autoría. En las dos primeras fases, el banco del claro sin sensor se reutiliza para plantear la decisión; el claro físico no desaparece.
- Tres llaves distintas abren la puerta. Un atajo no las sustituye. Se conservan el secreto aprobado, el tótem, los identificadores de premios y de guardado y la progresión de fauna 3/4/5. Los presupuestos conservan 74, 80 y 86 piezas opcionales, incluidos cristales y fragmentos, bajo el tope de 100. La colección no condiciona al jefe ni a la puerta.

## Corrección de diseño

La primera entrega de #11 separaba las decisiones pero dejó perfiles con dientes superpuestos, un bloque sobre el refugio, una cesta formada por alambres y una parte útil del rescate fuera de encuadre. Contrastamos esos puntos con [la dirección de arte](../PROMPT_REMASTER_DEFINITIVA.md), [los escenarios](../remaster/escenarios.md) y [los mecanismos](../remaster/mecanismos.md).

- En 4-1, la cara pintada usa un recorte continuo de la veta del material original sobre la geometría física. La nieve no hereda los brillos ni se dibuja como una plataforma adicional. La bajada antes del banco tiene pendiente propia y permite medir el impulso, también sin carrera automática.
- En 4-2 cuatro capas se leen por silueta: estrato, pico, gotas y sombra casi plana. El estrato es una ilustración en el plano trasero; solo el pico interactúa. El pico y la huella destacan también sin color.
- En 4-3 el cable coincide con el eje móvil de la cesta y acaba en dos pilares anclados al perfil de los flancos. El canto de cada losa permanece en su cota de colisión hasta soltarse. La grieta y las esquirlas avanzan de losa en losa; no se anima el suelo sano.

El estrato, el carámbano, la cesta y los pilares son cuatro ilustraciones WebP originales generadas para Cumbres de Hielo, con alfa limpio. Complementan los materiales de la 0.45 en lugar de reemplazar fondos, personajes o fauna. Los apoyos y el techo se dibujan estáticamente; solo cambian la grieta, la caída o la cesta al actuar. La veta de la pista mantiene sus secciones y tintes, pero reparte el lienzo en sectores acotados de 1024 unidades para que el renderer descarte los sectores fuera de cámara sin redibujar el mapa.

## Capturas

[Comparación anterior / revisión en las tres fases](../pruebas/hielo/revision-diseno.webp) ·
[Contraste a 640 × 360 sin color](../pruebas/hielo/revision-640-gris.webp).

Tomas de las escenas reales en Godot 4.7.2 Compatibility (Linux), a 1280 × 720 y render directo a 640 × 360. Las tomas indican un mecanismo en uso, no una partida completa ni una medición de rendimiento. Las [capturas anteriores de #11](../pruebas/hielo/4-1-estela.jpg) se conservan como referencia.

```bash
godot --rendering-method gl_compatibility --fixed-fps 60 --path . --script tools/tests/capture_ice_gameplay.gd -- /tmp/cumbres
godot --rendering-method gl_compatibility --fixed-fps 60 --path . --script tools/tests/capture_ice_gameplay.gd -- /tmp/cumbres-640 --phone
```

## Verificación

Las [fichas v2](../DINAMICAS.md#cumbres-de-hielo--una-decisión-por-fase) conservan los campos de orden y tres claros del esquema documental. Eso no es un prerrequisito real ni tres reapariciones. Sus tiempos son presupuesto de autoría, no medidas de una partida real.

Ejecutar desde el repositorio:

```bash
python3 .agents/skills/crear-dinamicas-salto-heroes/scripts/validar_dinamicas.py --actual \
  docs/niveles/world_04_level_0{1,2,3}.json \
  docs/dinamicas/{curvas_peraltadas_hielo,carambanos_cumbres,impulso_hielo,cornisa_fractura_progresiva_hielo}.json
for fps in 30 60; do
  godot --headless --fixed-fps "$fps" --path . --script tools/tests/test_ice_campaign_acceptance.gd
  godot --headless --fixed-fps "$fps" --path . --script tools/tests/test_ice_mechanics_acceptance.gd
done
```

El recorrido completo maneja a Diego con controles virtuales, sin llevarlo directamente a la meta, y aísla el combate. En ambos faroles, la activación es por contacto; se inyecta la derrota para verificar la recuperación por el menú real. La prueba comprueba las tres llaves, la pausa durante el movimiento, la llegada a meta, la escritura de tiempo y llaves y la reapertura del perfil. También confirma que el destino de Ventisquín es cargable y no aparece ganado. Las pruebas focales aíslan los mecanismos.

Con Godot 4.7.2, el recorrido de aceptación pasó **105/105** a cada tasa. Son segundos del cronómetro simulado, con el combate aislado, no minutos de una primera partida. La pausa y los reintentos se ejercitan por separado en el mismo recorrido.

| Fase | A 30 FPS | A 60 FPS | Pico en contacto con pista |
|---|---:|---:|---:|
| 4-1 | 84,50 s | 83,82 s | 636,5 px/s |
| 4-2 | 87,47 s | 86,80 s | 636,5 px/s |
| 4-3 | 91,43 s | 90,80 s | 620,0 px/s |

Las mecánicas específicas pasaron **37/37** a cada tasa. En 4-1, con el mismo mando, la velocidad de cresta a descenso sube de 192,2 a 271,6 px/s y, tras soltar en la nieve, baja a menos de 12 px/s antes del borde. Otra pasada consigue la repisa y su copo con salto normal. En 4-2, ambas rutas sin daño funcionan; exponerse visiblemente sí cuesta una vida y hacerlo fuera de plano no daña. Al ocultar la zona durante la alerta, la cuenta se reinicia. En 4-3 se comprueba la cesta y el primer apoyo inferior en el encuadre previo al salto (1280/1536 × 720: borde en Y 685, y 960 × 540: borde en Y 505), la fractura en secuencia y el regreso al muelle tras desplazar a Diego 186 px por contacto. Las señales normal y reducida se detienen en pausa.

Además, `test_ice_phase_variation.gd` pasó 28/28, `test_ice_banked_routes.gd` 37/37 y `test_ice_descents.gd` 19/19 a ambas tasas. `test_biome_solhielo.gd` pasó 113/113 a los 60 FPS usados por CI. Al forzar 30 FPS con perfiles limpios, tanto la base `cae751f` como la revisión reproducen las mismas tres comprobaciones fallidas del gesto antiguo (110/113), con las mismas posiciones finales. Las pruebas específicas de esta revisión sí pasan a 30 y 60, incluidas las de frenada y mandos clásicos. Los contratos de ritmo y recogida aprobaron 546/546 y 209/209, respectivamente. El validador comprobó las siete fichas con `--actual` y sus 24 pruebas unitarias. El cambio de fase pasó 169/169 comprobaciones tras sectorizar, incluidas las reaperturas de las 24 aventuras en ambos órdenes y la ausencia de nodos huérfanos.

### Perfil del renderer

Se perfilaron 120 cuadros reales por punto después de 40 de calentamiento en Compatibility, Linux con llvmpipe a 1280 × 720 y sin reloj fijo. La comparación A2 → B2 → A3 conserva los mismos puntos de Diego. Las dos corridas de la entrega anterior entre paréntesis indican el rango observado, no una prueba de significancia.

| Fase | Llamadas de dibujo p95 anterior → revisión | Tiempo de cuadro p95 anterior → revisión |
|---|---:|---:|
| 4-1 | 597 → 257 | (35,41–37,27) → 31,52 ms |
| 4-2 | 711 → 480 | (36,24–37,62) → 33,95 ms |
| 4-3 | 712 → 270 | (31,70–33,70) → 33,61 ms |

En 4-3 la cámara muestra más del carril de rescate y el p95 queda dentro del rango de la base en esta prueba; no inferimos una mejora de todos los tiempos ni un resultado de Android. Los datos no son el FPS de un dispositivo físico ni de una partida completa.

La validación automatizada no equivale a una primera partida en un móvil físico ni a una prueba de dificultad con jugadores de diez años.
