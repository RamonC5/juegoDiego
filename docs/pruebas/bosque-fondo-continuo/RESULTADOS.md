# Bosque · continuidad del fondo, 25/12/2026

Base: árbol `a96203fe7d4298973132f79b331008d77a4241e5` de main `f785d054773daaec4f02e76682ff2a8e1de8cc41`. Corrección aislada en las aventuras 1-1, 1-2, 1-3. Fuera de alcance: cambios de arte de los propios enemigos, demás biomas y Nudor.

## Diagnóstico reproducible

- El antiguo `ForkRoutePresentationV3` superponía un polígono en capa 18 con follaje repetido opaco. En el núcleo, la elección por altura de los pies decidía qué lado ocupar y qué franja de paisaje tapar; el intervalo entre ambos territorios (235–245 px) desmontaba el telón. Se reproducía al oscilar por esas cotas: el telón estaba activo en 198 de 202 muestras de subida/bajada de cada fase, y se quitaba de golpe al cruzar el intervalo.
- `ForestBackdrop` retiraba definitivamente su material tras 18 cuadros con delta lento; un modo fijo de 30 Hz lo desencadenaba aun sin demostrar saturación. En cada fase de la base, las 202 muestras posteriores al calentamiento habían perdido el material inicial. No es una medición de rendimiento móvil.
- El plano cercano no multiplicaba su paralaje vertical por la unidad del lienzo en Bosque; la misma altura aparente desplazaba el doble de la proporción de imagen en 640×360.

## Corrección

El horizonte, sus tres planos, árboles y texturas originales 0.45 existen desde el arranque y no se cambian al seleccionar una aventura. No se monta un telón dinámico en W1. Sólo se atenúan de manera continua los apoyos secundarios y premios que residen inequívocamente dentro del carril lejano, por distancia vertical y posición en la ruta. Los apoyos se ven completos al aproximarse (≤220 px); no cambian física ni IDs. Se conserva el aislamiento de fauna existente y se dejan intactos suelo principal, mecanismos, entradas y salidas. Se preserva la pasada de pintura del Bosque durante la aventura, con paralaje vertical proporcionado al encuadre y horizonte suavemente desplazado, sin costura. Los otros siete biomas y Nudor conservan su política anterior.

## Resultados focales

`tools/tests/test_forest_backdrop_forks.gd` carga las escenas del catálogo y usa su cámara real. El barrido diagnóstico mueve el actor en incrementos de 5 px, de y600 a y100 y vuelta; no se confunde con un recorrido jugado. A 30/60, normal y compacto: **39/39 en cada uno (156 comprobaciones)**, sin telón ni sustitución del material en las 202 muestras de cada escena/modo, identidad de panorama, tres capas y árboles intacta, reencuentro y restitución por señal de reaparición. El desplazamiento máximo del plano cercano por paso de 5 px fue 2,700 px (1280×720) y 1,350 px (640×360); el horizonte 0,375/0,188 px. El mayor cambio de opacidad de un apoyo/premio lejano por paso fue 0,0652; ningún apoyo a 210 px o menos perdió opacidad. Inventario aislado de arte de dosel/sotobosque: 7/7, 10/5, 11/5 elementos. Las tres llaves y dos faroles siguen intactos.

`tools/tests/test_forest_long_canopy.gd` con toque/arrastre efectivo, entradas desde el suelo y contactos físicos, sin reposicionar al actor entre apoyos; fauna aislada para medir geometría. **39/39** a 60 Hz normal: ambas rutas de las tres aventuras. A 30 Hz compacto, 36/39; los tres fallos proceden de un salto histórico de la primera repisa al segundo apoyo de 1-1 (mínimo y302,8803 para una recepción y300). Reproducción en el árbol base exacto: 10/13 con los mismos pies, cota mínima y tres fallos. No atribuibles al fondo; no se altera física para maquillarlos.

## Comparativas reales

Godot 4.7.2 Compatibility, Xvfb/Mesa llvmpipe. Repetición con sincronización de lectura de cuadro: **39/39** a 30 Hz normal con render real. Comparativas de la primera pasada, mismas posiciones diagnósticas de la escena, resolución lógica 1280×720. Montaje reducido para documentación, las imágenes proceden del renderizador real, no son mockups. Capturas del alcance aislado de fondo, previas a la integración independiente de color de fauna. En particular entre las cotas 250 y 240 se distingue el salto del antiguo telón a izquierda y el paisaje persistente a derecha.

- [1-1 antes/después](1-1-comparativa.webp)
- [1-2 antes/después](1-2-comparativa.webp)
- [1-3 antes/después](1-3-comparativa.webp)

No se ejecutó automáticamente la suite completa, ni se afirma rendimiento o partida en teléfono físico. El resultado de 30/60 corresponde al tiempo fijo de QA, no a FPS medidos. Validación con el APK en móvil físico sigue pendiente.
