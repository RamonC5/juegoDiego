# Islas del Cielo · Acabado visual aislado

Base comparada: `deaf71d78e0ef5726d43fc5181e071b7a03fdb7b` (main).
La revisión parte de la dirección de arte 0.45: luz cálida de arriba a la
izquierda, sombras frías, material pintado, información funcional por forma
y movimiento. No altera movimientos, origen de enemigos, colisiones,
mandos, llaves, faroles, trofeos, secretos ni cámara.

## Problemas observados y soluciones

- **7-1:** la silueta pintada de monumentos de fondo competía con Diego y con
  la entrada de las primeras térmicas. Se mantiene la panorámica clara, se
  separan tamaños y velocidades de tres capas con contraste subordinado y se
  desplaza el horizonte también en vertical (13% del centro efectivo,
  limitado a los márgenes de la imagen). El molino lejano conserva su
  función ambiental; no es una plataforma.
- **7-2:** una escalera colgante del atlas ambiental y el cable real de la
  cubierta se superponían. Se elimina ese motivo específico de la capa
  intermedia de estas aventuras, dejando arcos/ruinas que se leen lejanos;
  el detalle cercano se mantiene bajo la vista. Los bordes claros marcan el
  apoyo físico, no un escalón de adorno.
- **7-3:** en la base, los frentes anunciados estaban en un cielo de pleno
  sol. El nuevo [mar de nubes en tormenta](../../../../art/levels/islas_del_cielo/sea_of_clouds_storm_v001.md)
  mantiene la composición original y el mismo aspecto 1672 × 941, con
  nubes azul-violeta, luz cálida entre nubes y profundidad. WebP de 84.3 KB
  (tamaño exacto en Git). Se pinta solo el fondo: sin rayos de peligro
  falsos ni obstáculos.
- **Tres aventuras:** la caliza real reutiliza el raster pintado sin romper
  su veta entre filas, con canto de luz en la cota exacta, sombra lateral
  dentro del rectángulo y sin apoyos falsos. Las máscaras de color se
  agrupan en un solo dibujo retenido por plataforma. El shader atmosférico
  nuevo solo se carga en estas fases; el shader compartido de los otros siete
  mundos y el paisaje de Alisol siguen siendo los originales. Movimiento
  reducido inmoviliza ornamentos, no señales de viento jugables.

## Evidencia

[Comparación real de las tres escenas](comparativa.webp).
Godot 4.7.2 Compatibility, render de Linux/llvmpipe: 18 capturas de la
base y 18 de la revisión final (dos tamaños lógicos, 1280 × 720 y 1200 ×
540; orilla, corriente y punto principal de cada fase). Los encuadres son
dirigidos para estudiar arte: se suspendió el contacto de la fauna y se
posicionó a Diego en los elementos de la escena. El recorrido jugado y la
cámara del cambio integral tienen pruebas separadas. No se simula una
victoria. A 60 FPS fijo, la comparación de las 18 capturas antes y después
de agrupar el canto conserva la panorámica y figuras: error medio RGB
absoluto máximo 0.042/255, solo hasta 0.319% de píxeles cambian más de ocho
niveles (principalmente el filete de las superficies reales).

```sh
godot --headless --audio-driver Dummy --path . --fixed-fps 30 --script tools/tests/test_sky_presentation.gd
godot --headless --audio-driver Dummy --path . --fixed-fps 60 --script tools/tests/test_sky_presentation.gd
godot --headless --audio-driver Dummy --path . --fixed-fps 60 --script tools/tests/test_render_retention.gd
godot --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 60 --script tools/tests/capture_sky_art.gd -- /tmp/sky-art
```

Resultados: **42/42** en cada reloj, incluida la panorámica correcta, cobertura
del lienzo al ascender/descender incluso en extremos, los dos tamaños,
movimiento reducido, rectángulos físicos y ausencia de cambio del shader
en los otros siete mundos. **11/11** regresiones de dibujo retenido de mar,
lianas y fondo. Capturas: 18/18 sin errores de Godot. Las pruebas no
afirman rendimiento ni una partida de una persona en Android/Windows.

## Perfil de costes

`study_sky_art_budget.gd` monta las tres escenas auténticas a 960 × 540
físicos / 1280 × 720 lógicos en Compatibility. Dos zonas (orilla/corriente)
por fase, mismo recorrido de cámara dirigido, 80 frames por zona; sin
reloj fijo para el tiempo de render. El presupuesto mide el mismo diseño
físico, antes de integrar los cambios del curso aéreo. En la tabla se
medían llamadas de dibujo medianas por cuadro:

| Zona | Base | Acabado sin agrupar | Acabado agrupado |
| --- | ---: | ---: | ---: |
| 7-1 orilla | 294 | 299 | 295 |
| 7-1 corriente | 222 | 222 | 222 |
| 7-2 orilla | 340 | 345 | 341 |
| 7-2 corriente | 256 | 256 | 256 |
| 7-3 orilla | 377 | 382 | 374 |
| 7-3 corriente | 295 | 295 | 295 |

Texturas reportadas por Godot: 251.96 MiB en todos los puntos y revisiones
(no se duplican ambas panorámicas). El p95 de tiempo real varió entre
ejecuciones: por ejemplo, 7-3 corriente 27.3 ms base, 26.8 y 33.6 ms en
las dos ejecuciones sin agrupar y 49.0 ms en la primera agrupada.
Hubo otros procesos de verificación del proyecto en la misma máquina.
No se puede deducir una mejora estable de FPS ni descartar un problema de
rendimiento en un equipo concreto de esta muestra. El recuento confirma
que el acabado agrupado no incrementa llamadas en vuelo y solo añade una
en las dos primeras orillas medidas. Falta valorar en móvil físico la
lectura a brillo reducido, color y velocidad percibida.
