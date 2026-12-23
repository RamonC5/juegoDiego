# Avance dentro de las 24 aventuras · 23/12/2026

**Base exacta:** main `c9ac32e73eaba35e50faf875e513e59d224860c6`,
árbol `1cc8da8980d2588ec19197dce3f35e6a180b3913`.
Especificación [v1.1](../../specs/gameplay/avance-dentro-de-fase.md),
implementación directa solicitada por Ramón. Las ocho familias de placas
y faroles fueron **aprobadas por Ramón a las 17:46 CET**.

## Arte e integración

[Lámina aprobada](propuesta-aprobada.webp). El generador de imágenes
respondió HTTP 429 por límite de uso. Se usaron exclusivamente los
raster originales de remaster 0.45: corona, jambas, hoja y borde físico
de cada portal; faldón de terreno, viñeta de cada fase y retrato de
Diego original. [Generador reproducible](../../../tools/art/build_journey_art.py).
No son imágenes generadas nuevas ni un rectángulo recoloreado.
La numeración es texto real, 19/25 px, sobre la placa. Los dos faroles
son el mismo recorte de 192×220 de `BiomeMarkerArt.texture_for`
utilizado en el escenario, no otro icono ni un tótem. Estado de
recuperación por contacto y forma: aro doble activo, huella visitada.
Entrada, faroles y vano distinguibles; el retrato va debajo del trazo
para no ocultar el arte del guardado cuando coincide con él. No se
llena como barra de experiencia ni se ofrecen soluciones. El objetivo
imperativo desaparece de las 24 aventuras; pausa conserva las cifras
reales y el propósito de Tuti. El primer mundo explica los faroles en
su relato; se conserva el tutorial propio de la PR de portones sin
fusionarlo ni anticiparlo a un cierre legacy.

La UI conserva los botones y todos los contadores. El recorrido ocupa
34 px en compacto y 40 en ancho para separar retrato/faroles; se
comprueba la cabecera completa, no sólo el tamaño teórico de un icono.
La base recortaba los mandos y, en ventanas lógicas de 360, los pies de
Diego en Coral/Hielo/Volcán. Se corrige el límite vertical local del
lienzo bajo sin cambiar zoom, física, mando ni anticipación horizontal.

## Pruebas y evidencia

96 capturas comparables (24 aventuras × 2 tamaños × base/candidato),
en los mismos puntos preparados junto al primer guardado efectivo.
Compatibility, 640×360 en gris, sin sonido y mandos espejo; 1280×720
color. No equivalen a jugar 24 fases enteras ni a teléfono físico.
En lienzos bajos la cámara nueva corrige el recorte de pies histórico,
por lo que los casos 2/4/8 muestran el nuevo encuadre deliberado.

- Cabeceras de las 24 fases: [color 1–4](cabeceras-color-1.webp),
  [color 5–8](cabeceras-color-2.webp), [gris 1–4](cabeceras-gris-1.webp),
  [gris 5–8](cabeceras-gris-2.webp).
- Escenario completo: [mundos 1–4](escenas-gris-1.webp),
  [mundos 5–8](escenas-gris-2.webp).
- [Modelo y límites](modelo-orientacion.md): 396 zonas en 24 JSON
  exclusivos; dos faroles efectivos y retorno, posición del cuerpo,
  56 trayectos verticales de geometría real, nado 2-1 ida/vuelta y
  estados de llaves/final independientes.
- 816/816 modelo, 440/440 HUD y 96/96 cierre legacy a cada cadencia.
  Compatibilidad adicional de solo lectura con el árbol de PR21
  `022ea4328a2c87a859e2fe5d30ebe130bd9d2a03` **local no fusionado**:
  288/288 a cada cadencia en 24 cierres físicos, tres encajes,
  apertura sin victoria y cruce válido. No se modificó esa rama
  al retestar el modelo.
- Giro 134/134, Cristal 180/180, Pantano 29/29, Hielo 37/37,
  Volcán 66/66, avisos 48/48, objetivos 177/177, rejuego 45/45 y
  recompensas 51/51 a ambas cadencias; gestos 298/298, historia
  56/56 y vuelos 21/21 a 60. Suman 5.189 comprobaciones verdes
  en las tandas seleccionadas. A 30 las suites históricas de
  gestos/historia/vuelo registran los mismos 25/1/3 fallos de
  cadencia que la base exacta, reproducidos; no se han ocultado
  ni editado esas aserciones. No se proclama aprobación íntegra
  de todo el juego o 60 FPS medidos en móvil.
- Importación y exportación **de datos** Android ZIP local: 24
  perfiles byte a byte idénticos y 34 raster con importaciones
  válidas. Pendiente APK firmado de GitHub.
- La CI automática genera el APK sin pruebas de juego por la
  instrucción posterior de Ramón; pruebas completas manuales con
  `full_validation`, sin afirmar validación del APK rápido.

## Rendimiento

[Mediciones brutas](rendimiento-host.json). Godot 4.7.2 Compatibility,
Mesa llvmpipe escritorio virtual a 60 FPS máximos reales (no fixed-fps).
Una fase por mundo, misma posición y cámara en base/candidato,
90 fotogramas de reposo; repetición inversa compacto sin pruebas
concurrentes. Para igualar cámara en compactos 2/4/8, ambas mediciones
de reposo se fijan en el encuadre corregido. En movimiento real
120 ticks de controles por fase a 1280×720, desplazamiento final
exactamente igual en las ocho parejas (delta de posición 0).
Datos: mediana de las ocho fases, no un promedio de móvil.

| Muestra | p95 base → candidato (ms) | FPS medio por fase, mediana | Draw calls medianas |
|---|---:|---:|---:|
| Reposo ancho | 23,28 → 22,48 | 58,94 → 59,63 | 119 → 123 |
| Reposo compacto | 21,69 → 21,06 | 59,93 → 58,08 | 101 → 108 |
| Compacto repetido en orden inverso | 20,52 → 20,07 | 59,74 → 60,02 | 101 → 108 |
| Movimiento real (ancho) | 21,77 → 21,63 | 59,66 → 59,55 | 118,5 → 122,5 |

En la primera tanda compacta p99 subió 36,53→70,79ms; repetida sin
concurrencia y con orden invertido 39,25→31,43ms, el pico no fue
reproducible como regresión persistente. Carga mediana compacta
292,69→327,67ms en la primera, 312,23→312,18ms repetida;
movimiento ancho 327,12→303,94ms. Variaciones individuales (especialmente
Cristal/Hielo) y carga fría del host son visibles en los datos brutos;
no se extrapolan a hardware físico. Presupuesto de llamadas ≤12
adicionales superado favorablemente (incrementos controlados +4 a +8);
memoria texturas normal mediana +0,36 MiB, compacta −0,20 MiB.
El árbol regresa a 2 nodos y 0 huérfanos en los 8 retornos por tanda.
Recursos nuevos 326.114 bytes raster y 45.738 bytes perfiles, datos
exportados comprimidos (con remaps) 849.356 bytes, bajo 2 MiB.
Modelo usa sólo su perfil, no carga los 24, y la vista actualiza
estado semántico y posición pixelada sin reconstruir el trazo.
Recorrido visual completo con fauna/humano y teléfono físico pendientes.
