# Super Diego · Remasterización gráfica definitiva 2.5D

Actúa como un equipo profesional de dirección artística, ilustración, animación, programación sénior de Godot, efectos, interfaz, optimización y control de calidad. Ejecuta este encargo íntegro en RamonC5/juegoDiego. Implementa directamente y entrega resultados comprobables en el juego. Este archivo contiene instrucciones para la sesión que reciba el encargo de ejecutarlo.

## 1. Sincronización obligatoria

Lee AGENTS.md, docs/ARQUITECTURA.md, docs/REMASTER.md y las instrucciones específicas de personajes, guardianes y recompensas. Ejecuta git fetch origin. Verifica los SHA actuales de origin/main y origin/codex/remaster-visual-045, la versión de project.godot y la situación de la PR #7. Si Git local falla, usa el conector de GitHub para consultar y verificar las referencias y documenta la alternativa.

La base histórica fue 0.45.0 en b6f491f. La primera pasada llegó a e69e8d3. El commit 26e4bdd abrió los ocho mundos para revisión y habilitó capturas en Android y F12. Comprueba los cambios posteriores. Crea una nueva rama desde el último origin/main y verifica la coincidencia inicial. Integra los cambios pendientes de la rama de remasterización, incluido este archivo, aunque la PR anterior se haya fusionado parcialmente. Evita duplicaciones y conserva las funcionalidades más recientes al resolver conflictos. Mantén los desbloqueos de revisión y las capturas para probar gráficos, sin sobrescribir partidas ni marcar aventuras como completadas. Identifica el modo de pruebas en la entrega. Comunica versión, SHA inicial, SHA integrado y rama antes de editar el juego.

## 2. Alcance pendiente

Revisa la primera pasada de espejos, mecanismos, pirámide, iluminación, materiales, personajes, efectos, HUD e iconos. Completa el trabajo pendiente con arte nuevo, fondos ilustrados independientes, poses, animaciones, expresiones, transformaciones de guardianes, mapas, interfaces y ambientación. Conserva los recursos existentes que ya superen la revisión artística. Justifica esa decisión con capturas.

## 3. Calidad de referencia

Toma como referencias Super Mario Bros. Wonder para expresividad, formas y animación, New Super Mario Bros. U Deluxe para lectura de plataformas, Donkey Kong Country Tropical Freeze para profundidad y riqueza ambiental, y Sonic Superstars para dinamismo, velocidad y transiciones. Diseña una identidad propia. No copies personajes, sprites, niveles, escenarios, interfaces ni recursos protegidos.

## 4. Producción artística obligatoria

Usa image_gen y las herramientas gráficas disponibles para crear tantos recursos originales como requiera el inventario. Prepara sprites, atlas, hojas de animación, texturas, capas, decoraciones, mecanismos, materiales, iconos e ilustraciones. Usa referencias de los personajes originales del proyecto. Comprueba alfa real, halos, bordes, pivotes, escala, recortes, densidad y coherencia entre poses. Integra y revisa cada recurso en Godot.

No des por mejorado un recurso deficiente con cambios de color, sombras, contornos, degradados, shaders, partículas, desplazamientos, recortes o deformaciones de una sola imagen. Evita figuras básicas como arte final, emojis, texturas estiradas, placeholders y dibujos procedurales pobres. Si una herramienta falla, registra la limitación concreta, conserva el mejor arte disponible y continúa las demás áreas.

## 5. Auditoría previa

Antes de modificar el juego, ejecútalo y captura el estado inicial. Inspecciona escenas, scripts, recursos, shaders, texturas, animaciones y llamadas a _draw, draw_rect, draw_circle, draw_polygon, draw_line, draw_arc y draw_colored_polygon. Distingue usos técnicos válidos de arte que requiere sustitución. Incluye las 24 aventuras, ocho guardianes, entrenamiento, prólogo, historia, finales y todos los menús. Busca también problemas fuera de esta lista.

Registra en docs/REMASTER_PROGRESS.md cada elemento, mundo, fase, archivo, calidad actual, defecto, mejora, recursos necesarios, estado de implementación, evidencia antes y después y validación pendiente. Si existe el registro, continúa desde él y contrástalo con el código.

## 6. Dirección artística común

Documenta paletas, luz superior izquierda, sombras de contacto, oclusión ambiental simulada, reflejos selectivos, materiales, perspectiva, proporciones, densidad, resoluciones, contornos y reglas de animación. Busca cartoon moderno 2.5D de alta resolución, volumen, formas redondeadas, color equilibrado y jerarquía clara. Mantén la arquitectura lateral 2D de Godot. Distingue terreno, peligros, actores y objetos interactivos incluso sin color.

## 7. Ocho mundos y 24 aventuras

Revisa cada aventura por separado. Hazla reconocible sin leer su nombre mediante composición, arquitectura, iluminación y vegetación propias. Crea variaciones a lo largo del recorrido y conserva las rutas y mecánicas. Integra estos detalles donde encajen.

- Bosque Esmeralda. Árboles con siluetas distintas, raíces, musgo, hongos, flores, troncos, lianas, hojas, claros, rayos filtrados, luciérnagas, mariposas y cascadas.
- Costa de Coral. Costa, arrecifes y profundidades diferenciadas, superficie animada, espuma, olas, refracción, cáusticas, rayos submarinos, corales, algas, peces, burbujas, rocas y naufragios.
- Ruinas del Sol. Templos, columnas erosionadas, escritura original, estatuas, relieves, arena, polvo, antorchas, cámaras interiores distintas, puertas, bronce, espejos, engranajes y contrapesos. Revisa toda la pirámide por dentro y por fuera.
- Cumbres de Hielo. Montañas, pinares, nieve acumulada, hielo translúcido, reflejos, carámbanos, grietas, ventiscas, copos en profundidad, cuevas y variaciones de luz fría.
- Cuevas de Cristal. Cristales facetados, reflejos internos, cavernas, minerales, estalactitas, estalagmitas, lagos, partículas, mecanismos de resonancia y símbolos ilustrados.
- Pantano de Raíces. Manglares, raíces, reflejos, nenúfares, niebla, insectos, vegetación húmeda, plantas, barcas, puentes, cuerdas y elementos flotantes.
- Islas del Cielo. Islas a distintas distancias, nubes volumétricas, cascadas, ruinas, aves, corrientes visibles, vegetación al viento, molinos y sensación de altura.
- Volcán de Obsidiana. Lava animada, roca, obsidiana, grietas, cenizas, brasas, humo, vapor, distorsión térmica moderada, cascadas de lava, maquinaria, pistones, válvulas e iluminación ascendente. Intensifica la llegada al final.

## 8. Fondos multicapa reales

Implementa entre cuatro y seis planos independientes donde proceda. Separa horizonte, formaciones lejanas, estructuras intermedias, decoración cercana, plano jugable y primer plano. Produce ilustraciones independientes con transparencia y velocidades de paralaje diferentes. Evita duplicar la misma imagen para fingir profundidad. Comprueba costuras, repetición, transiciones, movimiento localizado, perspectiva atmosférica y contraste. El primer plano nunca ocultará al jugador, enemigos, plataformas, recompensas o peligros.

## 9. Terreno y plataformas

Prepara por bioma superficies, bases, laterales, extremos, esquinas, transiciones, plataformas móviles, rompibles, temporales y suspendidas. Añade biseles, relieve, desgaste, vegetación y sombras coherentes. Evita estiramientos y patrones evidentes. Respeta las superficies jugables y colisiones originales.

## 10. Enemigos

Verifica el inventario actual, incluidos los 40 enemigos de bioma y los 10 de galería detectados anteriormente. Revisa cada criatura individualmente y registra silueta, anatomía, personalidad, ojos, expresión, volumen, textura, integración y lectura de la zona pisable. Crea sprites y poses nuevas donde falten.

Anima según corresponda espera, respiración, parpadeo, mirada, caminar, carrera, salto, vuelo, natación, detección, anticipación, ataque, recuperación, daño y derrota. Objetivos orientativos de 6 a 12 fotogramas para espera y derrota, de 8 a 16 para desplazamiento y ataque. Admite animación esquelética o articulada equivalente. Evita aplicar el mismo movimiento a todas las especies. Conserva tiempos de juego y comportamiento, salvo la revisión jugable explícitamente autorizada.

**Contrato obligatorio para nuevas revisiones de fauna normal:** [persecución reactiva y comprobable](specs/gameplay/fauna-persecucion-reactiva.md). Una patrulla entre A y B no es persecución. Si ven a Diego, las criaturas móviles deben abandonar su patrón de patrulla y perseguirlo físicamente **acelerando respecto a patrulla, también al preparar el ataque**, sin regresar a A/B mientras lo vea, cambiar de rumbo si cambia de lado, acercarse hasta una distancia táctica y decidir el ataque. Probar con Diego a marcha y carrera normales, no solo entrada lenta. Los límites de soporte y refugios siguen siendo físicos, no un punto A/B arbitrario. Las ancladas se orientan y reaccionan desde su apoyo; no abandonar su anatomía. Preparación corporal natural, objetivo corregible hasta el compromiso físico, sin interfaz que delate detección ni dibuje la trayectoria futura. Validar movimiento efectivo en las escenas reales (no solo una variable de estado, giro de sprite o disparo en una prueba aislada). Mantener apoyo, obstáculos, refugios, contrajuego, accesibilidad y rendimiento. Los ocho mundos aplican este contrato con especificaciones independientes. [Costa de Coral](specs/gameplay/02-coral-combate-submarino.md) lo adapta a nado, corriente, refugios y ataque con Salto/Brazada exclusivamente de sus aventuras normales, con aprobación expresa del 23/12. La [revisión V6 de carga](specs/gameplay/fauna-carga-rapida-v6.md) reduce la preparación en W1, W3–W8 respetando talla, rol, seguridad y gesto, sin alterar los tiempos de Costa de Coral.

## 11. Ocho guardianes

Consulta sus fichas, habilidades y arte. Trabaja individualmente aparición, silueta, expresión, espera, anticipación de cada ataque, ejecución, daño, vulnerabilidad, enfado y derrota. Crea cambios físicos y expresivos visibles entre fases, nuevas poses y efectos ambientales propios. Revisa cada arena. Conserva patrones, dificultad, daño, colisiones, ventanas de vulnerabilidad, reglas de lanzamiento y victoria.

## 12. Diego, Tuti y secundarios

Usa las ilustraciones existentes como referencia. Respeta rostro, pelo, cuerpo, vestuario, accesorios y personalidad. Mejora espera, respiración, parpadeo, mirada, marcha, carrera, aceleración, frenada, giro, salto, doble salto, caída, aterrizaje, agachado, natación, buceo, trepa, lianas, parapente, montura, recogida, transporte, lanzamiento, daño, celebración y derrota. Anima pelo, ropa y accesorios cuando sean compatibles. Revisa Tuti, Luci, monturas y actores de cinemáticas. Prueba las prendas y recompensas desbloqueables en las poses nuevas.

## 13. Puzzles y mecanismos

Revisa espejos, pedales, palancas, botones, interruptores, contrapesos, cestas, poleas, cuerdas, engranajes, válvulas, manómetros, pistones, discos, cristales, cerraduras, llaves, puertas, puentes, bloques móviles, plataformas especiales, resonancia y secretos. Ilustra por familias los elementos aún básicos.

En los espejos cuida marcos temáticos, cristal, transparencia, reflejos dinámicos viables, distorsión sutil, brillos, partículas, contacto, activación y desactivación. Diferencia inactivo, disponible, interacción, activado, completado y error mediante símbolos, forma, posición, movimiento y luz. Mantén todas las soluciones originales.

## 14. Objetos y recompensas

Revisa monedas, cristales, fragmentos, llaves, corazones, ropa, accesorios, objetos lanzables, faroles, puntos de control y secretos. Diseña acabados temáticos, rotación aparente, flotación, brillos, recogida, desbloqueos y presentaciones especiales. Respeta identificadores, cantidades, inventario, guardados y progresión.

## 15. Efectos

Crea una biblioteca reutilizable de polvo, humo, chispas, destellos, estrellas, hojas, nieve, burbujas, salpicaduras, espuma, brasas, lava, vapor, impactos, explosiones, estelas, ondas, energía, roturas, apariciones, derrotas, recompensas, activaciones y victoria. Usa texturas originales, atlas, partículas, AnimationPlayer, AnimatedSprite2D y shaders CanvasItem según compatibilidad. Respeta pausa y reducción de movimiento, evita parpadeos y conserva las señales funcionales.

## 16. Interfaz

Revisa inicio, película de carga, logotipo, menú, mapa, selector, HUD, contadores, inventario, armario, colecciones, configuración, pausa, tutoriales, diálogos, controles táctiles, victoria, derrota, créditos y cargas. Crea componentes compartidos con botones, iconos y marcos ilustrados, tipografía legible, foco visible, estados de pulsación y transiciones. Comprueba teclado, mando y tacto disponibles, contraste, tamaños táctiles, distintas resoluciones y textos en español sin recortes.

## 17. Mapa

Ilustra los ocho mundos con relieve, rutas, ambiente, selección animada, progreso, bloqueos, aventuras completadas, guardianes y secretos cuando proceda. Valida el mapa de revisión desbloqueado y la progresión normal sin alterar datos del jugador.

## 18. Cinemáticas

Conserva historia, diálogos, orden, prólogo, reencuentro, película de carga de 0.45 y posibilidad de omitir secuencias. Mejora encuadres, expresiones, animación, profundidad, luz, integración y transiciones. Respeta música, sonidos y controles.

## 19. Rendimiento

Objetivo de 60 FPS estables. Optimiza atlas, compresión, materiales compartidos, carga bajo demanda, descarga de recursos, partículas, instancias, efectos fuera de cámara, shaders y llamadas de dibujo. Evita cargar los ocho mundos a la vez. Evalúa opciones de calidad si hacen falta. Mide FPS medios y mínimos, tiempos de fotograma, memoria total y de texturas, llamadas de dibujo, carga y APK antes y después. Identifica dispositivo, resolución y método. No presentes --fixed-fps como medición real.

## 20. Validación visual obligatoria

Amplía las capturas automatizadas. Usa los mismos puntos, resolución y condiciones antes y después. Busca inicio, primer tercio, mitad, último tercio, final, mecanismo principal y zonas especiales en cada aventura. Registra aparición, espera, aviso, ataque, vulnerabilidad, daño, fases y derrota de cada guardián. Incluye enemigos, Diego, vestuario, menús, controles, recompensas, historia, cargas y transiciones.

Usa vídeo o secuencias de fotogramas para validar fluidez. Inspecciona visualmente los resultados, corrige defectos y vuelve a ejecutar. Repite los cambios apenas perceptibles si persiste el problema. Distingue capturas puntuales, recorridos automatizados y partidas completas. Conserva las evidencias descargables.

## 21. Pruebas y regresiones

Ejecuta todas las pruebas existentes, amplíalas y usa GitHub Actions si falta Godot local. Comprueba importación, shaders, GDScript, arranque, aventuras, guardianes, puzzles, superficies, colisiones, controles, fauna, guardados, vestuario, progresión, coleccionables, cinemáticas, accesibilidad, exportación e instalación Android y compatibilidad Windows. Espera al resultado, inspecciona registros y capturas, corrige fallos y repite en el commit final.

## 22. Agentes especializados

Utiliza agentes en paralelo cuando estén disponibles. Organiza tandas según capacidad para dirección y auditoría, fondos, terreno, enemigos, guardianes, personajes, mecanismos, recompensas, efectos, interfaz y mapa, cinemáticas, optimización y pruebas, y revisión visual independiente. Coordina archivos compartidos, referencias de arte e integración. El responsable principal comprobará el juego y las evidencias finales.

## 23. Fases y commits

Realiza commits independientes y descriptivos por fase. Actualiza docs/REMASTER_PROGRESS.md con cada avance para poder reanudar el trabajo.

1. Sincronización y auditoría.
2. Dirección artística y catálogo.
3. Producción de fondos ilustrados.
4. Paralaje multicapa real.
5. Terrenos y plataformas.
6. Enemigos y animaciones.
7. Guardianes y arenas.
8. Diego y secundarios.
9. Puzzles y mecanismos.
10. Objetos y recompensas.
11. Efectos.
12. Interfaz y mapas.
13. Cinemáticas.
14. Optimización.
15. Validación visual y correcciones.
16. Compilación y entrega.

## 24. Aceptación

Verifica los ocho mundos, identidad propia de las 24 aventuras, profundidad real, mecanismos legibles, cada enemigo, ocho guardianes diferenciados por fase, animación de Diego, recompensas, accesibilidad, cinemáticas, ausencia de arte provisional, pruebas, comparativas y APK. Distingue implementado de validado. No marques como completo el alcance pendiente. Documenta las limitaciones reales.

## 25. Entrega

Entrega versión y SHA base, rama, commits, PR contra main sin fusionar, inventario de defectos y recursos, recuento de imágenes, sprites y animaciones, cambios por mundo, aventura, enemigo y jefe, galería HTML accesible de comparativas, vídeos disponibles, pruebas, mediciones, tamaño comparado del APK, APK descargable, limitaciones y pendientes exactos. Incluye enlaces verificables.

## 26. Ejecución

Empieza ahora. Tienes autorización para producir arte original, integrarlo, editar recursos, implementar shaders y animaciones, ampliar pruebas, crear commits y abrir la PR. Mantén Godot, arquitectura, contenido, físicas, controles, sonido, música, historia y funcionalidades. No te detengas tras el análisis, los espejos o un solo mundo. Continúa por tandas mientras haya trabajo viable. Ante una limitación, registra su causa y avanza con lo independiente. Evalúa la calidad por el resultado visible dentro del juego. Nunca afirmes comprobaciones que no has hecho.

- **Vuelo de fauna V7:** [contrato de altura de combate](specs/gameplay/fauna-altura-combate-v7.md). No ganar altura para evitar a Diego; mantener sus ataques y un cuerpo alcanzable en las rutas. Coral mantiene nado libre.
