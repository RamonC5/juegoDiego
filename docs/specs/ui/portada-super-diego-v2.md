# Super Diego · Portada cinematográfica V2

**Estado:** requisitos definidos el 24/12/2026, 10:23–10:26 CET. A las 10:31 CET Ramón eligió explícitamente B («El farol de los ocho mundos») y pidió ejecutar directamente sin esperar otra propuesta. La elección A/B y aprobación previa de conceptos ya no bloquean la implementación; no se generará A. Se mantiene la exigencia de calidad y verificación visual antes de considerar definitiva la portada. El paisaje específico de B queda pendiente por cuota de ImageGen. [Evidencia de la primera integración](../../pruebas/portada-v2-b/RESULTADOS.md).

**Base de comparación:** APK #443, commit `42983bee10888a3096ce3a2f551da8ab47bc8bd8`. [Portada V1](portada-super-diego-v1.md) y [capturas reales](../../pruebas/portada-v1/RESULTADOS.md). El usuario rechazó su resultado visual. Se conserva la mejora de accesibilidad y tacto; no se reutiliza su composición como diseño final. Referencia obligatoria: [remasterización gráfica definitiva 2.5D](../../PROMPT_REMASTER_DEFINITIVA.md), en particular §§3, 4, 6, 8, 12, 15, 16, 18–20. Alcance: pantalla de título después de la carga y antes del mapa. No cambiar película de carga, historia, mundos, niveles, progresión, guardados ni controles de juego.

## 1. Seis decisiones del usuario (vinculantes)

| Pregunta | Respuesta confirmada |
|---|---|
| Estilo | Mezcla de Mario Odyssey, Donkey Kong, Sonic y película de animación: expresiva, rica, dinámica y cinematográfica. |
| Composición | Diego, Ramón y Tuti con los ocho mundos al fondo. |
| Papel de Tuti | Tuti en un recuerdo luminoso sobre el paisaje, Diego y Ramón en acción. |
| Marca | Letras 3D grandes, multicolores, estilo plataformas clásico. |
| Movimiento | Portada cinematográfica animada con movimiento suave de cámara y personajes. |
| Interfaz | Logo arriba y un gran botón JUGAR abajo; historia y ajustes como iconos pequeños. |

Las referencias sirven para calidad, lenguaje visual, energía y composición; no para copiar logotipos, figuras, poses, sprites, música, escenarios ni interfaces protegidas.

## 2. Dirección artística: una aventura que empieza antes de pulsar JUGAR

Una ilustración integrada de estilo cartoon moderno 2.5D, como fotograma de una aventura familiar. Luz superior izquierda cálida, volumen real, contornos definidos, sombras de contacto, reflejos selectivos y color rico pero equilibrado. El primer vistazo debe comunicar que Diego va a rescatar a Tuti, que Ramón es su compañero y que existe un mundo por explorar. La imagen no es una fotografía de personajes estáticos ni un menú de tarjetas.

- **Diego**: protagonista reconocible, en acción (cabalgando o dando un salto junto a Ramón), expresión decidida y alegre. Respetar su diseño original: pelo castaño, gafas, pañuelo amarillo, chaleco turquesa, camiseta crema, vaqueros y botas. No volver a usar la pose de pie del retrato V1 como protagonista final.
- **Ramón**: compañero de aventura reconocible según sus ilustraciones aprobadas, en una pose de movimiento natural y con anatomía consistente, sin convertirse en un Yoshi. Si Diego va montado, manos, pelvis y piernas tendrán contacto correcto, y Ramón se apoyará sobre el terreno. Siluetas distinguibles sin depender del color.
- **Tuti**: recuerdo afectuoso y luminoso, rostro reconocible de su personaje ficticio aprobado, integrado en la luz entre nubes o en el resplandor del farol. No una fotografía, un fantasma inquietante, una prisionera visible ni una tarjeta superpuesta. No implica que haya muerto.
- **Paisaje**: continuidad visual y profundidad desde el terreno cercano hasta el horizonte. Motivos de los ocho mundos presentes y reconocibles sin texto, repartidos en planos y con transiciones naturales; no ocho cuadrados ni ocho miniaturas. Bosque Esmeralda: arcos de raíces y copas; Costa de Coral: playa, rocas, espuma y coral en agua clara; Ruinas del Sol: pirámide y piedra arenisca; Cumbres de Hielo: cimas nevadas y azul translúcido; Cuevas de Cristal: entrada rocosa iluminada por geodas; Pantano de Raíces: manglares, nenúfares y bruma; Islas del Cielo: islas flotantes y cascadas; Volcán de Obsidiana: silueta lejana, lava y humo. Orden y posiciones exactas pueden ajustarse en los conceptos sin perder ninguno. En la escena cercana, sendero y suelo físicamente coherentes, sin árboles flotando ni plataformas sin soporte.
- El farol de Tuti funciona como motivo narrativo discreto. No añadir jefes o textos que compitan por el protagonismo.

## 3. Composición y marca

En horizontal 16:9, reservar aproximadamente el 22% superior para el logotipo, el centro (aprox. 55–60%) para Diego, Ramón, Tuti y la vista de aventura, y la franja inferior para JUGAR e iconos. Son guías, no recortes rígidos: diseñar desde el primer momento para 640×360, 20:9 y 4:3. Mantener personajes enteros y legibles en el campo seguro durante toda la animación.

- Logotipo **SUPER DIEGO** original, grande y centrado arriba. Letras con volumen 3D ilustrado, biseles, extrusión coherente, brillo suave, colores vivos diferenciados por letras o grupos de letras. Debe reconocerse en tamaño pequeño, también sin color. Fijar orientación y contraste; no escudos planos, letras doradas uniformes como V1, contornos repetitivos, tipografía genérica ni copia de logotipos de otros juegos.
- El arte de fondo no lleva texto, botones ni marcas incrustadas. Logo, acción principal e iconos son capas independientes. Sin rótulo «Ocho mundos · 24 aventuras», subtítulos largos ni botones secundarios de texto en la composición principal. No mostrar información de partida aquí.
- Botón **JUGAR**, centrado abajo, principal y de gran tamaño, con diseño ilustrado del mismo lenguaje material (volumen, foco, pulsación y estado normal). Debe abrir el mapa inmediatamente, sin esperar una animación.
- Dos iconos compactos e inequívocos: historia (libro/película, según propuesta aprobada) y ajustes (engranaje original), separados del botón principal y entre sí. Objetivo táctil mínimo 48×48 px lógicos, aunque el pictograma sea menor; nombre accesible y foco visible en teclado/mando. Icono de historia abre la película de Tuti bajo demanda. Ajustes abre un panel accesible con movimiento reducido y retorno, sin cambiar preferencias ajenas a esta pantalla.
- Contraste objetivo de texto 4,5:1 y componentes relevantes 3:1; revisar también escala de grises. Sin área táctil invisible fuera de iconos ni superposiciones. Reservar márgenes seguros para barras, bordes y recortes de móvil.

## 4. Movimiento cinematográfico, no pases de diapositivas

Una escena continua presente desde el primer fotograma de la portada. Crear 4–6 planos independientes reales (cielo/nubes, montañas/islas lejanas, biomas intermedios, terreno cercano, personajes y elementos de primer plano), con profundidad y paralaje suave. No duplicar la misma imagen para fingir profundidad. Cámara con desplazamiento lento y limitado, sin mareos, zoom brusco ni corte que oculte iconos o logo. Propuesta de bucle de 12–18 segundos con principio y retorno continuos; las velocidades y amplitudes se ajustarán en prototipo. No conservar el reemplazo automático a los 12 s por las ocho escenas rotatorias de V1.

Diego y Ramón tienen animación propia y coordinada: preparación, desplazamiento/impulso, gesto, pausas, respiración y mirada. Articulaciones, patas, brazos, ropa y accesorios animados con poses o partes válidas de personaje, no deformaciones de una sola imagen. Sombras permanecen en el suelo de acuerdo con altura y luz. Tuti conserva serenidad en un resplandor sutil; agua, nubes, hojas, reflejos, bruma y lava se mueven de forma localizada. No parpadeos, cambios violentos de exposición ni efectos que tapen la lectura.

Mantener logo y controles estáticos respecto a pantalla. Al pulsar JUGAR, historia o ajustes, la respuesta es inmediata. Detener o pausar animación cuando el menú no está visible, app en segundo plano, panel modal o reducción de movimiento activada. Reducción de movimiento conserva una composición estática **igualmente completa**, sin cámara, partículas animadas ni bucle; nunca sustituirla por la portada rechazada. Conservar preferencia entre sesiones. No añadir música, diálogos ni audio nuevos; conservar el comportamiento sonoro existente y el vídeo de carga.

## 5. Producción artística y validación

> Actualización: B elegido directamente; pasos de comparar conceptos y elegir tratamiento se omiten, no se espera otra propuesta. Se permite implementar las partes independientes ahora y generar el arte B cuando haya cuota; no presentar el arte provisional como definitivo.

1. Auditar el estado real de V1 y referencias de los personajes; registrar identidad, recursos, dependencia de la película, botones, zonas seguras y capturas previas.
2. Generar al menos dos propuestas visuales originales completas utilizando image_gen y referencias aprobadas de Diego, Ramón y Tuti. Mostrar las dos propuestas a Ramón antes de integrar, al menos en formato horizontal y con una prueba de recorte móvil. Ambas cumplirán sus seis elecciones; variar encuadre, puesta en escena, posición del recuerdo de Tuti, distribución de mundos y colores del logo. Mostrar el logo y los controles en contexto. No pedir aprobación de una simple descripción textual como sustituto de la aprobación del diseño visual.
3. Tras selección, generar recursos separados de la propuesta aprobada: planos de fondo con transparencia cuando proceda, logo en alta resolución, iconos/estados, poses o partes articuladas compatibles, efectos y sombras. Inventariar procedencia, dimensiones, alfa, bordes, pivotes, escalas, materiales y licencia de cualquier recurso externo. No usar fotografías privadas en los recursos.
4. Revisar la composición estática y una prueba animada corta (secuencia o vídeo), incluida la versión de movimiento reducido. Verificar coherencia anatómica, contacto, continuidad de paralaje y composición en los cuatro tamaños. Solicitar aprobación visual del diseño y movimiento antes de integrarlo definitivamente.
5. Si la generación no está disponible (como ocurrió con V1), documentar el error concreto. **No sustituir las propuestas aprobables por una sola foto de Diego sobre un bosque ni publicar otra portada provisional.** Avanzar solo en análisis, inventario y medidas reversibles, y esperar a disponer de arte que cumpla el encargo.

Brief de generación: portada original panorámica de plataformas 2.5D cinematográfica, protagonista Diego en acción con Ramón original, Tuti como recuerdo cálido y protector, paisaje integrado de ocho biomas con relieve y horizonte, composición con espacio superior para logo multicolor tridimensional y franja inferior para JUGAR e iconos; luz cálida de arriba a la izquierda, gran profundidad, materiales ilustrados de alta calidad, expresión y dinamismo, sin copiar franquicias, sin texto ni interfaz incrustados en las capas de fondo.

## 6. Contrato técnico, accesibilidad y rendimiento

Conservar `startup.gd` y la película de carga/replay, `entrance.tscn`, navegación existente JUGAR→mapa y todos los mundos/fases desbloqueados según la decisión del usuario. Mantener datos, acciones y retorno. No crear un nivel bajo la portada. Usar Godot Control y animación/capas independientes, recursos importados de calidad con compresión adecuada, carga asíncrona durante película si procede, caché limitada, reciclaje/pausa de animaciones. No cargar las ocho escenas jugables a la vez. Asegurar acceso a JUGAR si falta un recurso o hay un aviso del sistema, dejando constancia de cualquier fallback sin presentarlo como resultado visual definitivo.

Medir antes y después en mismo equipo, versión y condiciones: duración de carga, fotogramas reales/segundo, tiempos de cuadro, memoria, texturas, llamadas de dibujo y tamaño APK. Objetivo 60 FPS estables en dispositivo de referencia; optimizar o reducir efectos si no se alcanza. No usar FPS fijos de prueba como medición de rendimiento. Identificar qué se pudo medir y qué queda pendiente de un teléfono físico.

## 7. Aceptación y pruebas

| Área | Condición verificable |
|---|---|
| Dirección artística | Propuesta aprobada y escena real coherente; tres personajes con papel definido, ocho biomas reconocibles, originalidad, profundidad, logo multicolor arriba. |
| Movimiento | Secuencia real de un ciclo completo sin saltos bruscos, actores articulados y contacto con el suelo; composición consistente con movimiento reducido. |
| Interfaz | JUGAR abajo, dos iconos accesibles; toque, teclado, mando, foco, reflujo, 1280×720, 640×360, 1440×648 y 1024×768. Sin recorte ni solapamiento. |
| Regresión | Arranque y película, omitir/repetir historia, modo reducido persistente, mapa desbloqueado, volver al título y guardados intactos. Probar interacción durante distintas partes del ciclo. |
| Evidencia | Capturas reales A/B en igual punto/tamaño/estado, vídeo o fotogramas representativos, datos de rendimiento, prueba de reducción de movimiento y registro de arte. Sin afirmar prueba física no realizada. |
| Distribución | Revisar cambios, recursos incluidos y firma de APK. Compilación rápida automática; suite completa solo cuando Ramón lo solicite, pruebas focales locales necesarias. |

**Orden de entrega actualizado:** especificación, B elegido por Ramón, integración funcional, arte específico B, validación visual y movimiento, pruebas focales, evidencia, publicación y APK verificada. La revisión de arte es parte de la aceptación, no solo el recuento de comprobaciones. No modificar código al publicar esta spec.

## 8. Revisión protagonista de Diego (24/12, 10:57 CET)
Ramón declara aprobadas las letras y distribución de la APK #447. **Congelar** logotipo multicolor, su posición, los tres controles y la composición general restante. Solo ajustar la presencia de Diego, con inspiración en el dinamismo y encuadre de portadas de plataformas 3D como Mario Odyssey, sin copiar personajes, accesorios, ilustraciones ni composición protegida. Diego debe ser protagonista inequívoco: salto abierto, expresión alegre y decidida, miembros en perspectiva 3/4 hacia el espectador, sin pose de marcha lateral con objeto frente a su cuerpo. Mantener gafas, pelo, ropa y proporciones del original. Reservar espacio bajo el logo en todas las fases de movimiento, sin interferir con Ramón, Tuti, farol ni controles. El farol puede estar anclado en su poste ilustrado durante el salto. La reducción de movimiento debe conservar el fotograma heroico. Revisión inicial usa el salto original, raíz común y escala uniforme; una nueva ilustración original del héroe en perspectiva frontal queda pendiente de la cuota de ImageGen. [Comparativa y pruebas](../../pruebas/portada-v2-b-heroe/RESULTADOS.md).

### 8.1 Candidato de arte original (27/12/2026)
Ya se pudo generar el protagonista original frontal 3/4 con ImageGen. Cuatro poses de portada (salto, caída, aterrizaje y saludo), el mismo farol en la mano, gafas, identidad y proporciones conservadas. Se mantiene la composición B aprobada, incluso el poste del fondo, y la selección JUGAR/Historia/Ajustes exactamente en su lugar. El atlas es exclusivo de la portada; no modifica el personaje que se usa en las aventuras. Candidato actualizado desde main después de APK #464, pendiente de valoración visual en móvil; no se fusiona de nuevo antes de decidir. [Comparativas y pruebas](../../pruebas/portada-v3-arte/RESULTADOS.md) · [Encargo y originales](../../../art/characters/diego/portada-v3/prompts.md).
