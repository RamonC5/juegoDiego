# Guardianes · revisión V2 de la auditoría #489
Fecha: 29-12-2026. Base: main 2cfbeaa. Alcance: las ocho arenas de guardianes.
**Autorización**: revisión presentada el 29 de diciembre; Ramón pide aplicar los ajustes directamente a main y entregar APK. Este documento concreta esa revisión; no cambia el número de mundos o aventuras, los identificadores, el guardado, las recompensas ni las reglas de selección libre.

## Referencias y precedencia
- [Especificación de guardianes](jefes-finales.md), especialmente identidad, fases, movimiento, lectura de peligros, defensa y contraataque.
- [Diseño de remasterización](../../PROMPT_REMASTER_DEFINITIVA.md): arte raster HD, contacto y materiales coherentes, mecanismos anclados, claridad de silueta y ayudas táctiles.
- [Coral V9](02-coral-aventura-olas-v9.md) prevalece sobre la antigua arena de Corazán completamente sumergida. La proporción 60/40 se refiere a sus aventuras, no a cuotas temporales del jefe.
- La auditoría de #489 detectó las diferencias entre el objetivo profesional y el juego real. Los tiempos de 17–32 s corresponden a rutas automatizadas conocidas; no son mediciones de primeras partidas infantiles.

## Contrato de combate y actuación
1. Conservar un cierre por fase intermedia y dos en Calderón, con daño exclusivo por lanzamiento nuevo válido. El final es ambiental. No alargar por salud, temporizadores vacíos o más instrucciones.
2. El patrón real de cada ataque determina la actuación. Mantener el mismo guardián, materiales, apoyo, escala y punto de apertura entre reposo, aviso, ataque, recuperación, daño y derrota. Animar miembros relacionados con el ataque; no sustituir la identidad del horno por un reptil ni compartir poses genéricas indiscriminadas. Efectos reducidos no alteran las colisiones.
3. Dibujo y colisión deben tener origen coherente. Validar alcance de impactos, cápsula real del jugador, incluidas posturas agachadas; el peligro se anuncia y debe tener una evasión alcanzable.
4. Si un ataque no se supera, repetir solo la maniobra necesaria. Preservar el mecanismo ya resuelto tras un lanzamiento fallido y renovar arrojadizos accesibles. Pausa congela el estado; muerte reinicia el intento, no el progreso permanente.
5. Mandos táctiles actuales, modo espejo y gestos siguen disponibles. Mantener blancos táctiles constantes, etiquetas y contorno contrastados. Reducir suavemente solo el relleno de un botón que tape al guardián/Diego; nunca mover zonas de entrada durante un gesto. El encuadre incluye el terreno necesario y no reacciona bruscamente al cambio de dirección.

## Ajustes independientes
| Guardián | Ajuste prioritario de diseño |
|---|---|
| Nudor | Raíz y horquillas con tensión física legible, segundo objetivo con decisión de movimiento, balanceo y oportunidad de recuperación. |
| Corazán | Mantener ruta seca y buceo. Abrir la rueda solo cuando Diego realmente neutraliza la ola con salto o cambio de profundidad/protección del remanso. El impacto o invulnerabilidad no cuentan. Repetir la ola fallida, no toda la fase. |
| Escaral | Espejos sujetos a ejes, pedales/contrapeso visibles, haz y salida física; ruta escalonada y refugios coherentes, sin salto ciego. |
| Ventisquín | Descenso, hielo con superficie física y aceleración/impulso legible, nieve donde frenar, salto/refugio contra carga; final visible sin tapar la cruceta. |
| Amatista | Variación de secuencias reconocibles mediante figuras incluso en silencio, respuesta sin postura de ataque, prefijos y reintentos justos. |
| Manglón | Golpe de cola con masa y contacto, no desplazamiento instantáneo del cuerpo completo; cauce y contrapeso físicos, con opciones de regreso. |
| Alisol | Islas separadas por un vacío genuino, apoyos y anillas legibles, viento/descenso y rescate alcanzable; no convertir la arena en corredor llano. |
| Calderón | Lava física bajo el puente, caída con coste y recuperación justa, peldaños inferiores de rescate, anclajes y presión, válvulas y puente basculante. Tuti sale por camino/medio visible y anclado, no por interpolación flotante. |

## Validación de esta revisión
- Cargar desde las escenas reales, verificar rutas de victoria, fallos recuperables y tapado de mandos, con entrada táctil normal/espejo y controles actuales.
- Comparar pasos físicos a 30/60 Hz y capturas reales en Compatibility, incluido compacto. Distinguir resolución lógica forzada de tamaño físico Android.
- Comprobar lanzamiento, daño, pausa, muerte y guardados afectados; incluir los ocho guardianes en las pruebas focalizadas y verificar arranque del paquete exportado.
- Validación completa de la suite solo bajo petición expresa; pruebas enfocadas de los cambios son parte de la implementación. No declarar duración de primera partida, FPS reales o validación en teléfono/Windows si no se han medido.
- Registrar resultados, capturas, fallos preexistentes y límites en REMASTER_JEFES_PROGRESS.md. Publicar main tras verificar los cambios, y enlazar el artefacto Android de esa revisión.
