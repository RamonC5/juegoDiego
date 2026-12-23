# Corazán mixto V9 · rompiendo la cámara sumergida

**Revisión aprobada por Ramón el 23/12/2026 a las 23:07 CET.** Base del contraste: main `72fd00616ccdef8354930c0565f606fa6b9ed0f3` (APK #439). Versión del motor local: Godot **4.7.2**, render Compatibility cuando se indica. La arena anterior era sellada, con agua desde y205 hasta y638, proyectiles sumergidos y ninguna cornisa seca. La revisión conserva la identidad, recompensas, 6 impactos y dos fases; ahora exige realmente jugar en ambos medios.

## Resultado de juego

- Agua abierta horizontal en y410; cuatro plataformas emergidas con colisiones de una cara a y392, y365, y392 e y340; fondo sólido en y638 y dos rompientes físicas. Entrada seca y retorno al suelo mediante brazada voluntaria, sin mover el plano de agua ni colocar al jugador.
- Pinza y onda amenazan de verdad al jugador seco; si se queda inmóvil pierde un corazón. Saltar antes del impacto permite evitar ambas. Cuando Diego bucea, la franja se fija en profundidad al iniciar el aviso, con posibilidad real de esquivar y usar el remanso o estela. La pinza termina antes de iniciar la onda.
- Dos ruedas reales en el agua (primera a x379/y554; segunda a x665/y554). Acción con manos libres dentro de alcance, línea de paso libre y cuerpo sumergido; activa un campo ascendente local y sus burbujas, rueda, rejilla y calibre. Ninguna manipulación de la rueda resta salud.
- La perla sólo se abre al aterrizar en la cornisa de tiro después de la bomba. Al tercer impacto se rearma y requiere otra bomba. Los impactos físicos de un objeto seco sólo cuentan estando abierta. Una prueba independiente hace que un proyectil **mojado toque la perla abierta**; no resta salud. También se hace chocar un proyectil seco contra coraza cerrada, sin daño.
- Una ventana perdida conserva la bomba. Derrota/reintento restablecen ambas ruedas, corriente, estado del jefe, munición y colección.
- Corrección encontrada mediante prueba de premios: la pinza móvil empujaba las piezas libres de sus puestos. El arrojadizo de arena se mantiene libre de esa colisión hasta que es lanzado; quedan intactos collider y trayectoria de los proyectiles y el resto de arrojadizos del juego. Tampoco se desplaza artificialmente el personaje.

## Comparativas gráficas verificadas

| Evidencia | Consulta |
|---|---|
| A/B del mismo encuentro al entrar, misma cámara, tamaño 1280×720 y doce pasos desde la aparición. | [Antes y después](comparativa-entrada.webp) |
| Secuencia real de 640×360 con controles invertidos, 30 Hz; entrada, aviso, bombas, apertura y victoria. | [Lámina compacta](compacto-espejo-30hz.webp) |
| Pinza desde superficie, resolución por salto. | [Aviso](aviso-pinza.webp) |
| Bomba sumergida accionada: rueda, apertura y corriente. | [Bomba 1](bomba-activa.webp) |
| Regreso a la cornisa, la perla visible y objetos secos. | [Ventana](perla-abierta.webp) |
| Segunda fase: la bomba distinta abre el siguiente turno. | [Bomba 2](bomba-fase-2.webp) |

La capa de roca, el arte del guardián y la esclusa provienen de los raster 0.45 originales. Se conserva su proporción; la cresta del atlas ahora está alineada con la cota física y el soporte se ancla al fondo en segundo plano, no invade el corredor de agua de delante. No se generaron ilustraciones nuevas ni se presentaron primitivas como acabado final. Las capturas son de la escena real con Compatibility, no montajes de conceptos ni estados falsos de victoria. La comparación A/B conserva encuadre y tiempo; la posición inicial de Diego y su medio cambian precisamente por el rediseño.

## Pruebas ejecutadas

Se preparó una copia aislada de la base Git y de los cambios acotados del guardián para no importar scripts que todavía estaban en edición paralela en las aventuras. No se afirma que estas pruebas sean un playtest humano, que un móvil físico logre 60 FPS ni que la suite automática de exportación reproduzca una partida. La integración final puede volver a ejecutarlas con las mismas órdenes.

| Banco | 60 Hz normal | 30 Hz compacto, espejo |
|---|---:|---:|
| Ruta real de Corazán, motor sin render | 65/65 | 65/65 |
| Ruta real de Corazán, GL Compatibility | 65/65 | 65/65 |
| Tiempo desde el reinicio limpio hasta victoria (motor sin render) | 54,92 s | 55,20 s |
| Tiempo desde el reinicio limpio hasta victoria (GL) | 55,43 s | 55,73 s |

Cada carrera oficial parte de la aparición seca, con las amenazas reales activas, dos zambullidas y dos ruedas físicas. Se completaron seis impactos válidos desde superficie y se conservaron los tres corazones. No se recolocó al héroe, no se cambió salud, colisiones, mecanismos ni estados del jefe para completar la carrera. Las sondas negativas (daño al no saltar, rechazo coraza cerrada, tiro mojado contra perla abierta, pérdida del turno, derrota) son explícitamente separadas y reinician antes de medir la victoria. Acciones, recogidas, saltos y brazadas se efectúan por los rectángulos lógicos táctiles; para el recorrido determinista, la dirección se alimenta por las entradas virtuales normales del mismo controlador.

**Sonda móvil adicional: 10/10** en 640×360 a 30 Hz, tanto controles normales como invertidos. Con un pulgar sostenido pasa de carrera a nado, cambia rumbo por arrastre diagonal, pulsa Acción con el segundo pulgar y mantiene el control, luego pulsa Brazada, emerge y aterriza. Usa sólo eventos de pantalla reales; la invulnerabilidad de preparación se limita a esperar la primera cadena de ataques para aislar el control, no a la carrera oficial anterior.

**Premios: 16/16** a 60 Hz. Se recogen los tres premios originales (vasija, hielo, canto), se transportan saltando cornisas reales y se lanza cada uno a la perla. Reposición de todos los objetos perdidos y del objeto sostenido al morir, con los tres umbrales de colección intactos. Se usan posiciones de ensayo para aislar esa trayectoria, pero no se inyecta daño ni se simula la rueda: la Acción normal la abre y el lanzamiento hace contacto físico.

**Roles de guardianes: 13/13** a 60 Hz. El remanso profundo protege físicamente; en las otras dos arenas se comprueban los contratos anteriores.

**Tácticas de guardianes: 23/23** a 60 Hz. La estela de Corazán se recorre nadando sin daño ni inmunidad, gana un segundo y no resta resistencia; el resto de jefes se verifica en la misma suite.

**Regresiones adicionales locales:** superficie y nado de Coral (incluida la arena mixta) 54/54; poses articuladas de los ocho guardianes 157/157; encuadre de arena 6/6. Para las aventuras, esta copia aún conservaba el diseño base V8; la revisión V9 de niveles tiene su propia evidencia.

## Reproducción

```bash
godot --headless --path . --script res://tools/tests/test_corazan.gd --fixed-fps 60
CORAZAN_RATE=30 CORAZAN_COMPACT=1 godot --headless --path . --script res://tools/tests/test_corazan.gd --fixed-fps 30
godot --headless --path . --script res://tools/tests/test_corazan_touch_mixed.gd --fixed-fps 30
godot --headless --path . --script res://tools/tests/test_corazan_mixed_arsenal.gd --fixed-fps 60
godot --headless --path . --script res://tools/tests/test_early_guardian_roles.gd --fixed-fps 60
godot --headless --path . --script res://tools/tests/test_guardian_tactics.gd --fixed-fps 60
CORAZAN_CAPTURE_DIR=/tmp/corazan-v9-frames godot --path . --rendering-method gl_compatibility --audio-driver Dummy --script res://tools/tests/test_corazan.gd --fixed-fps 60
CORAZAN_RATE=30 CORAZAN_COMPACT=1 CORAZAN_CAPTURE_DIR=/tmp/corazan-v9-compacto godot --path . --rendering-method gl_compatibility --audio-driver Dummy --script res://tools/tests/test_corazan.gd --fixed-fps 30
CORAZAN_AB_PATH=/tmp/corazan-entrada.png godot --path . --rendering-method gl_compatibility --audio-driver Dummy --script res://tools/tests/capture_corazan_entrance.gd --fixed-fps 60
```

Para el A/B, ejecutar el último comando con el mismo script en la revisión base y candidata, en dos destinos distintos. El archivo WebP es la composición vertical de ambas capturas intactas.
