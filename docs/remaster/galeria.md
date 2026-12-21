# Galería de comparativas de Super Diego

Descomprime el paquete entero y abre `index.html`. El visor funciona sin conexión. Selecciona mundo, aventura o guardián y punto de cámara. **Vista** permite comparar en paralelo, superponer o aislar una revisión. En la superposición se mueve la separación con el dedo o con las flechas del teclado. Los enlaces bajo las imágenes abren los originales. **Anterior** y **Siguiente** recorren todas las tomas.

El índice HTML incluye el nombre de cada aventura, el punto y enlaces descriptivos aun con JavaScript desactivado. El visor añade texto alternativo por revisión, una región de estado, controles nativos etiquetados y foco visible. Solo solicita las imágenes seleccionadas. La tabla de rendimiento admite desplazamiento horizontal y foco de teclado.

## Reproducir la primera pasada

Desde la raíz del proyecto, con el artefacto visual descomprimido en una carpeta contigua, ejecuta el siguiente comando.

```sh
python3 tools/remaster_gallery.py ../visual1 ../galeria-314 --revision cbdeb53
```

Para otra ejecución, usa el directorio de su artefacto, otro destino vacío **que aún no exista** y el SHA de la propuesta correspondiente. El programa copia los originales sin recodificarlos. Exige coincidencia por nombre entre `base/` y `propuesta/`, los siete puntos de cada aventura y las fases de cada guardián. Los estados de espera se ordenan entre entrada y aviso. Cuando se aporta una espera se exigen las ocho. Ignorar su ausencia en pasadas históricas permite revisar esos archivos de 225 parejas. Con esperas la cobertura es de 233 parejas.

Para adjuntar otras series, añade `--extra ../capturas.tsv`. Cada línea del archivo UTF-8 contiene grupo, título, ruta anterior y ruta propuesta separados por tabuladores, sin cabecera. Las rutas parten del directorio del TSV. Deja vacío el tercer campo únicamente cuando no exista una toma anterior. La galería guarda un nuevo `anexos.tsv` con las rutas internas del paquete para poder reutilizarlo. Si cambia la procedencia anterior, especifica `--extra-base` con su referencia real.

La campaña usa como base `26b718f`. Los anexos previstos proceden de [Actions 308](https://github.com/RamonC5/juegoDiego/actions/runs/50646023363), revisión `43195c0`. Respetan la escala y el guion de cada prueba. Las 237 referencias PNG se distribuyen así.

| Serie | PNG anteriores | Contenido |
| --- | ---: | --- |
| base | 47 | Rutas de los ocho mundos, buceo, nado, segundas aventuras e historia |
| diego | 9 | Lanzamiento, doble salto y lianas |
| mapa | 112 | Mapa, película de entrada, movimiento reducido y cinco secuencias de veinte fotogramas |
| ropa | 18 | Cuatro vistas del armario, siete prendas y siete materiales |
| fauna | 27 | Dos ciclos de doce poses de diez enemigos y tres vistas a escala de juego |
| jefes | 24 | Dos avisos y apertura por guardián |

La toma adicional `map_preview.png` de los ocho mundos abiertos carece de equivalente en 308. El GIF de fauna repite la secuencia incluida en PNG y se deja fuera del visor para evitar reproducción automática.

## Evidencia y límites de la primera pasada

Se contrastaron los 450 WebP de campaña de `26b718f` y `cbdeb53` byte a byte con los archivos del paquete y se comprobaron 16 filas de rendimiento. Las vistas son inspecciones puntuales con cámara dirigida y estados de jefe forzados. El reloj fijo de las capturas no mide la fluidez. La medición independiente de Godot Compatibility usó 1280 × 720, AMD EPYC 9V74, llvmpipe, diez fotogramas de calentamiento y 90 intervalos por segunda aventura. Las medias por aventura abarcaron 33,3–51,1 FPS en la base y 27,8–42,9 FPS en esta propuesta. Se deben repetir en el dispositivo objetivo.

La revisión de planchas de la propuesta identificó estos puntos para volver a inspeccionar.

| Lugar | Observación |
| --- | --- |
| 1–1 y arranques de otros mundos | Los avisos de Tuti permanecen sobre varias tomas sucesivas y tapan parte del fondo. |
| 2–1, mitad | Diego aparece debajo de la arena sobre una banda turquesa plana. Contrastar la posición con la ruta física. |
| 3–1 a 3–3, interiores | La mampostería y los huecos repiten silueta. Contrastar cámaras y relieves de cada sala. |
| 4–2, mitad y último tercio | La simetría de cumbres y árboles delata el reflejo del fondo. |
| 5–1, mecanismo | El cristal claro del segundo plano compite con el mecanismo. |
| 6–2 | La barca y las raíces distinguen la distancia entre planos. |
| 7–3, último tercio | Diego coincide con el cuerpo del tablón. Revisar la colocación tras el salto de cámara. |
| 8–3, último tercio | El foco luminoso del horno coincide con la silueta de Diego. |

En esta pasada la interpolación de posición con física desactivada puede colocar al personaje dentro de geometría o suspendido. Las coincidencias no demuestran errores de colisión.

Se comprobó por separado la navegación de las 463 entradas con un DOM simulado en Node, los cuatro modos, el cambio de mundo y aventura, la tercera fase de Calderón y los 925 enlaces de una prueba de empaquetado con las referencias de 308 duplicadas. Esa prueba solo comprueba el visor. Se ensayó la detección de esperas incompletas con nombres simulados. Falta repetir con las imágenes nuevas, verificar el diseño en navegador y comprobar teclado, tacto y lector de pantalla. El lanzador local de Chromium carecía del ejecutable.
