# Ocho ayudantes: física y lectura en la arena V3

Godot 4.7.2 estable. Se ensayó la cápsula, los sentidos y el rebote de **DiegoPlayer**; no una aproximación matemática del salto.

| Ensayo del director | 30 Hz reales | 60 Hz reales |
|---|---:|---:|
| Contratos de pisotón, salida, persecución y arbitraje | 366/366 | 366/366 |
| Integración, ocho arenas de producción, arte y plegado obligatorios | 96/96 | 96/96 |
| Mismo recorrido renderizado: incluye la comprobación de cada PNG | 160/160 | 160/160 |
| Resolución física del PNG / cantidad | 640×360 / 64 | 1280×720 / 64 |

Las 96 verificaciones de escena se repiten en la fila de render: no son otras 96 mecánicas diferentes. Se usó GL Compatibility, Mesa llvmpipe 25.0.7 y audio Dummy: el aviso, el suelo y el dorso se ven sin sonido. No es una medición de rendimiento de móvil ni una prueba humana.

**Qué se hizo.** Para cada especie, una caída rápida por el centro y un salto corto por el borde produjeron exactamente un rebote. Se rechazaron el ascenso desde abajo, el descenso que comienza debajo, el roce lateral, el salto a través de un piso y la invulnerabilidad sin aterrizar. Un arrojadizo real atravesó el ayudante sin vencerlo ni dañar al jefe. Al desplazarse Diego, el ayudante cambió de sentido durante el seguimiento pero no en la carga comprometida. El flanco en terreno firme dañó una sola vez; la retirada lo desactivó. Se comprobaron pausa, repetición de señal, presupuestos de ★/★★/★★★, omisión de bocas inseguras, rescate, victoria y reinicio sin acumulación. Un soporte con techo demasiado bajo se descarta; al llegar a un precipicio el refuerzo frena y mantiene un breve apoyo pisable.

**Alcance de las escenas.** La prueba de captura aísla la llamada: se adelanta el guardián hasta su apertura y se activa su receptor de impacto; se deja que arbitre la aparición, el suelo y la pasada reales. Para medir de forma repetible la intersección se coloca a Diego sobre el dorso con velocidad de caída; a partir de ahí el movimiento, las colisiones y el rebote son los de producción. No constituye por sí misma una victoria completa por entradas del jugador. Las rutas de victoria, los bordes, Coral y Tuti tienen evidencias separadas en el directorio superior.

**Fotogramas.** Cada lámina contiene ocho recortes **a escala nativa** de fotogramas distintos alrededor del foco real, sin sustituir el fondo ni dibujar los personajes encima. Las etiquetas están fuera de la captura. El PNG completo y las coordenadas del foco se generan en cada ejecución con render. La reacción al pisotón y el plegado posterior son dos siluetas diferentes; ambas son inofensivas.

| Mundo | 1280×720 · 60 Hz | 640×360 · 30 Hz |
|---|---|---|
| 1 · Brotecaz | [secuencia](01-60hz.webp) | [compacta](01-30hz.webp) |
| 2 · Cáscaro | [secuencia](02-60hz.webp) | [compacta](02-30hz.webp) |
| 3 · Escarabote | [secuencia](03-60hz.webp) | [compacta](03-30hz.webp) |
| 4 · Bolín | [secuencia](04-60hz.webp) | [compacta](04-30hz.webp) |
| 5 · Prismín | [secuencia](05-60hz.webp) | [compacta](05-30hz.webp) |
| 6 · Raizón | [secuencia](06-60hz.webp) | [compacta](06-30hz.webp) |
| 7 · Nubillo | [secuencia](07-60hz.webp) | [compacta](07-30hz.webp) |
| 8 · Escorín | [secuencia](08-60hz.webp) | [compacta](08-30hz.webp) |

## Reproducción

Después de importar el proyecto con el editor 4.7.2, en un perfil de pruebas aislado:

```sh
godot --headless --path . --fixed-fps 30 --script tools/tests/test_guardian_refuerzos_v3.gd -- --ticks=30
godot --headless --path . --fixed-fps 30 --script tools/tests/test_guardian_refuerzos_v3.gd -- --ticks=30 --produccion --require-art
godot --path . --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 30 --disable-render-loop --script tools/tests/test_guardian_refuerzos_v3.gd -- --ticks=30 --produccion --require-art --capture-dir=/tmp/refuerzos-30
```

Repetir con `60` en la frecuencia física, los fotogramas, la ruta de destino y `--ticks`. Usar `--world=N` para aislar una especie. El modo captura exige un dispositivo de render real: no simula imágenes desde `--headless`.
