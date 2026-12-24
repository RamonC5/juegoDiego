# Islas del Cielo V8 · terreno, capítulos y terrazas

Base: main `6263896c0f1258a37ddcca749a3c2cc9d1c51f08`. Revisión local sobre
`codex/gameplay-cielo-v8` durante el encargo de 24/12. El cambio posterior de
Ramón fija aproximadamente **40% vuelo / 60% plataformas según el tiempo
jugable**, en las tres aventuras. La distancia horizontal no equivale al
tiempo: los recorridos vivos de integración miden esa proporción aparte.

## Condiciones observadas

- Los bancos antiguos eran rectángulos de 220 px de ancho en muchos cruces,
  y repetían una cenefa dorada aun en islotes naturales. Las capturas base
  muestran formas cuadradas y escaso tiempo en tierra.
- Se preservan las tres posiciones de misión, los claros de farol, el secreto,
  el desvío, el portón y las cotas auténticas de lanzamiento y aterrizaje.
  Se ensanchan asimétricamente los bancos a ambos lados de los cruces
  ordinarios y se conservan los ordinales de vela y frente. La primera
  lección no se reduce; el carril largo de 7-2 y 7-3 queda en 3450 px
  (pivote, cubierta y corrientes de recuperación intactos).
- Los bancos íntegros de Cielo usan un cuerpo convexo con coronación realmente
  horizontal y lados erosionados, diseñado a partir del mismo perfil que
  recorta el atlas raster propio de caliza con hierba. La luz y sombra
  quedan en el material; el extremo no oculta un collider cuadrado.
  Los cortes de gruta y los límites mantienen su geometría anterior.
- Terrazas opcionales físicas y unilaterales (saltos desde abajo y retorno
  por el suelo), cada una con anclaje de cuerda a roca real, con premios del
  roster histórico. 7-1 alterna una terraza superior con dos laterales;
  7-2 asciende por dos; 7-3 desciende por tres. Las reservas de Nimbón quedan
  fuera de los ramales de terraza. En la primera prueba dos terrazas a
  -205 px no admitían salto directo; se corrigieron a -190 px y se repitió.
- Composición: amanecer abierto con molinos y cascadas en 7-1; arcos,
  molinos y ornamentos mecánicos en 7-2; panorámica tormentosa propia,
  ciudad lejana y ruinas a sotavento en 7-3. Se conservan las escenas
  ilustradas originales con perfiles, espaciamiento, alturas y recortes
  diferentes por capítulo. No se repite artificialmente la panorámica
  para crear profundidad.

| Aventura | Bancos convexos | Terrazas opcionales | Distancia horizontal aérea (base → V8) | Mecánica principal preservada |
|---|---:|---:|---:|---|
| 7-1 | 15 | 12 | 79,0% → 47,5% | primera llegada, balcón de precisión, vuelo largo |
| 7-2 | 15 | 6 | 77,0% → 45,8% | tres velas lanzadoras, tres velas de rescate, vuelo largo |
| 7-3 | 17 | 6 | 79,0% → 48,2% | cinco frentes, cinco velas de rescate, vuelo largo |

No se declara como tiempo real en vuelo el porcentaje de esta tabla.

## Capturas reales A/B

Godot 4.7.2 Compatibility en Linux/Mesa llvmpipe, mismas posiciones mundiales,
resolución y pose. 30 capturas de la base y 30 de la candidata, sin fallos
de guardado, comienzo, primer tercio, banco central, último tercio y meta,
en 1280×720 y 640×360. Para inspección editorial se congeló la física de
Diego y el contacto de la fauna; no son partidas ni victorias. Se conserva
una muestra en las siguientes hojas de contacto:

- [Comparativa principal (muestras de 1280×720)](comparativa-principal.webp)
- [7-1: cinco muestras de 640×360](compacta-7-1.webp)
- [7-2: cinco muestras de 640×360](compacta-7-2.webp)
- [7-3: cinco muestras de 640×360](compacta-7-3.webp)

Se inspeccionaron los perfiles, el paso inferior, las cuerdas hasta roca,
el verde/dorado de las superficies, la profundidad de la nube y la lectura
de los tres capítulos. La prueba de render no reemplaza el recorrido con
fauna viva.

## Pruebas focales

```sh
godot --headless --audio-driver Dummy --path . --fixed-fps 30 --script tools/tests/test_sky_cloud_banks_v8.gd -- --ticks=30
godot --headless --audio-driver Dummy --path . --fixed-fps 60 --script tools/tests/test_sky_cloud_banks_v8.gd -- --ticks=60
godot --headless --audio-driver Dummy --path . --fixed-fps 30 --script tools/tests/test_sky_presentation.gd
godot --headless --audio-driver Dummy --path . --fixed-fps 60 --script tools/tests/test_sky_presentation.gd
godot --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 60 --script tools/tests/capture_sky_v8_terrain.gd -- /tmp/cielo-v8-terreno
```

- **649/649 a 30 Hz y 649/649 a 60 Hz físicos**: consultas de puntos de
  la física, cota de apoyo en cuatro coordenadas, máscara de arte idéntica
  al cuerpo convexo, extremos erosionados sin pared invisible, cuerpo
  inferior sólido, cuerdas conectadas a los bancos, paso libre, salto
  auténtico desde abajo y aterrizaje en cada terraza, número de llaves,
  faroles y plataformas, tres velas/cinco frentes y aislamiento de Alisol.
- **42/42 a 30 y 42/42 a 60**: panorámica/capas/cobertura en posiciones
  extremas, compacta, modo reducido, apoyos y sentido de colisión, otros
  siete mundos y arena de Alisol. Esta prueba retiene las aserciones
  rectangulares de los apoyos antiguos y comprueba el nuevo contorno en
  los bancos que lo usan.

## Límites de producción

ImageGen devolvió HTTP 429 por límite de uso del plan, con reinicio indicado
el 27/12 a las 18:08 CET. No se utilizó otra API ni el material de Nintendo;
el atlas propio 0.45 y los fondos ilustrados existentes se conservan, en
vez de sustituirlos por placeholders. La ilustración raster **nueva** de
piedra celeste erosionada y una hoja original de extremos y terrazas
siguen pendientes de esa capacidad. La forma física, el material
existente y las mejoras jugables sí están integrados. Las cuerdas y
contornos son dibujo técnico derivado de los anclajes físicos, no un
reemplazo de ilustraciones pendientes. No se afirma una partida
humana ni 60 FPS sostenidos en un Android físico.

## Muestreo de render sin reloj fijo

`study_sky_art_budget.gd`, Godot Compatibility, llvmpipe,
960×540 físicos / 1280×720 lógicos. Dos zonas (orilla/corriente principal)
por fase, 80 cuadros por zona. Muestras secuenciales de la base y de la
candidata integrada; otros ensayos del proyecto en la misma máquina.
Se reporta tiempo real de cuadro de este medio, no un presupuesto de
teléfono Android:

| Zona | Base mediana/p95 ms | V8 mediana/p95 ms | Llamadas dibujo base→V8 | Texturas MiB base→V8 |
|---|---:|---:|---:|---:|
| 7-1 orilla | 11,275 / 15,270 | 8,653 / 11,413 | 351 → 343 | 258,65 → 258,66 |
| 7-1 corriente | 11,130 / 15,515 | 8,660 / 13,180 | 292 → 290 | 258,65 → 258,66 |
| 7-2 orilla | 15,075 / 25,062 | 9,475 / 14,728 | 339 → 334 | 260,73 → 260,74 |
| 7-2 corriente | 10,710 / 13,483 | 8,158 / 12,918 | 277 → 275 | 260,73 → 260,74 |
| 7-3 orilla | 12,643 / 23,561 | 10,509 / 16,584 | 376 → 371 | 270,07 → 270,09 |
| 7-3 corriente | 12,112 / 14,691 | 9,361 / 12,357 | 314 → 312 | 270,07 → 270,09 |

Objetos de render medianos: 1153–1423 en base, 1452–1713 en candidata,
por más cuerpos y superficies de autoría. Llamadas y memoria de texturas
no crecen de forma relevante en esta muestra. El tiempo de cuadro de
software varía por carga y no demuestra mejora estable ni 60 FPS del
móvil físico.
