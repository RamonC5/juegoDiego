# Control raster V001

Se verifican ocho atlas, 48 poses, ocho respuestas terminales y ocho bocas independientes. Cada silueta posee alfa suave real, extremos de celda transparentes y una sola masa dominante (>97% de los píxeles sólidos). La suela de las 48 poses mide exactamente y=175 (ancla y=176); la de los elementos ambientales está en y=119. Las seis siluetas de cada especie son distintas. Ningún dibujo lleva sombra de suelo.

Las columnas Δpaso y Δmín son el número de píxeles que cambian de ocupación en el tercio inferior (filas 130:192, umbral alfa 80): entre las dos zancadas y entre el par más similar de las seis poses. Ancho = ancho mínimo del dorso; hueco = máxima separación del apoyo horizontal respecto del exterior visible. Ambos en píxeles del atlas; a escala de juego 0,39, 5 px de atlas equivalen a 1,95 lógicos. Alfa interior es la media mínima a cuatro píxeles bajo el contacto; no se trata de una máscara rectangular del sprite.

| Especie | Δpaso | Δmín | Ancho del dorso | Hueco máx. | Alfa interior /255 | Bytes WebP (3) |
|---|---:|---:|---:|---:|---:|---:|
| Brotecaz | 1968 | 1472 | 41 | 3 | 242.5 | 110866 |
| Cáscaro | 1040 | 1040 | 49 | 4 | 249.9 | 85164 |
| Escarabote | 2050 | 1808 | 50 | 4 | 250.6 | 79534 |
| Bolín | 1751 | 672 | 34 | 4 | 250.9 | 78970 |
| Prismín | 2297 | 600 | 47 | 3 | 251.5 | 89612 |
| Raizón | 3100 | 1582 | 44 | 3 | 251.9 | 82366 |
| Nubillo | 1669 | 1343 | 35 | 5 | 246.0 | 72292 |
| Escorín | 1236 | 681 | 41 | 5 | 246.6 | 63314 |

En total: **662,118 bytes WebP**; el montaje de cada mundo carga únicamente su propio atlas, boca y respuesta terminal. No incluye el tamaño del contenedor Godot, código ni caché de escena.

Los esquemas siguientes son **inspecciones de arte**, no capturas del juego. Magenta = apoyo del pisotón; marca gris = pivote. Las dos últimas columnas no son soportes pisables. En Brotecaz se midió la cúpula manualmente, por debajo de la ramita y la hoja.

![Control de apoyos, mundos 1–4](dorsos-01-04.webp)

![Control de apoyos, mundos 5–8](dorsos-05-08.webp)

![Lámina de lectura a 0,39 y 0,195 en color y en gris](lectura-compacta.webp)

Estos controles **no prueban** por sí solos ni el daño, ni éxito de niños, ni FPS, ni rendimiento de un móvil físico. Requieren escenas de producción y las pruebas de la rama.
