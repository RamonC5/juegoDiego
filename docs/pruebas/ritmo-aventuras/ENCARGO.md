# Encargo previo · Ritmo de las aventuras de Super Diego

Fecha: 21 de diciembre de 2026. Encargo de Ramón: quitar monotonía, usar de vez en cuando
enemigos más grandes, leer las especificaciones de jugabilidad y diseño y dedicar dos horas
a revisar y cambiar el juego. Base de trabajo: Godot 4.7.2, remaster 0.45, PR #12
`3ba37222d58ad880b1bc4e6bffd726f70719c8a5`; main de partida `28ba148`.
Rama de iteración `codex/ritmo-aventuras`. Este documento se escribe antes de editar el juego.
El análisis considera las 24 aventuras; la corrección se concentra en las nueve fases objeto
de la revisión anterior (Bosque, Hielo y Volcán). No extrapolar esa corrección a los otros cinco mundos.

## Instrucción de diseño

Actúa como diseñador sénior de plataformas 2D y responsable de calidad. A partir de
`docs/specs/gameplay/`, `docs/PROMPT_REMASTER_DEFINITIVA.md`, `docs/DINAMICAS.md`,
`docs/worlds/ritmo-entre-fases.md` y `docs/worlds/recorridos-campana-8020.md`,
haz que cada aventura proponga decisiones diferentes desde el recorrido a sus tres llaves.
Las tres fases de cada mundo conservan su tema, pero deben diferir en qué lee y qué hace Diego.
No confundir cambio de arte, otro enemigo de la misma conducta, repetición a mayor velocidad
o un atajo secreto con una decisión nueva de la ruta habitual. El 80/20 es criterio,
no una estadística que pueda declararse desde el código.

1. Abre y mide la versión de referencia: mapa de encuentros por fase, tipos, posiciones,
   llaves, faroles y tramos que repiten la misma acción. Señala la racha repetida más larga.
   Contrasta observaciones al jugar con geometría y datos; distingue estimaciones y pruebas.
2. En las nueve fases, escoge un trecho repetido de la ruta principal y cambia su función.
   Sustituye, no apiles más peajes. Prioriza modificar una elección entrenada, no meter
   un botón, requisito o tutorial nuevo. Mantén un suelo de ensayo o un refugio visible.
   Alterna **enseñar → cambiar la decisión → combinar brevemente → dejar respirar**,
   sin que todas las fases repitan los mismos lugares o la misma secuencia mecánica.
3. En Bosque: enseñar a enlazar alturas desde suelo firme en 1-1; convertir la montura,
   alcance y patrulla en decisión de ruta en 1-2, sin exigir Ramón; en 1-3 leer la sombra
   o cambiar de cota y recuperar rumbo desde la red. Evita repetir la misma diana por secciones.
   En Hielo: contrasta descenso y frenada en 4-1, espera protegida o paso rápido en 4-2,
   y transporte frente a fractura encadenada en 4-3. No copies el banco o la cornisa tres veces.
   En Volcán: balance y rescate en 8-1; preparación y cambio de cota con vapor en 8-2;
   válvula, peso enemigo y fallo de anclaje en 8-3. No hagas un túnel de puentes iguales.
4. Escoge excepcionalmente fauna grande, no más de un encuentro así por fase y solo donde
   su presencia cambie por dónde pasar o cuándo actuar. Reutiliza especies y poses originales
   si cumplen acabado. No basta escalar un sprite, la vida o el daño: el cuerpo visible,
   el sensor de pisotón y el alcance deben coincidir; una retirada, barrido, peso o altura
   debe producir un respiro o abrir un paso. Aviso legible desde un refugio, alternativa
   razonable sin daño inevitable, y sin aparición encima de Diego. No convertir fauna en un jefe.
5. Conserva mandos actuales (cruceta, Salto, Acción derecha, espejo, teclado, mando), dos faroles
   sin curación y tres claros físicos, tres llaves, 3/4/5 especies, objetos, IDs y guardados.
   Mantén secretos y tótems sin reubicarlos, topes de colección, acceso libre y progresión,
   prueba de tiempo, montura, jefes y prólogo. No copies arte ajeno ni reduzcas el estándar
   2.5D. Respeta materiales, alcance visual y estados por forma/posición/movimiento,
   con pausa, movimiento reducido y lectura en gris.
6. Verifica por fase: recorrido desde inicio con entradas normales a 30 y 60 simulados,
   prueba de cada opción y recuperación real, llegada con tres llaves y tras reintento,
   pausa, guardado y accesibilidad. Conserva las regresiones transversales. Registra
   encuentros jugados antes/después, duración de simulación y límites de primera partida;
   captura puntos comparables. Si cambia un enemigo, comprueba hitbox, aviso sin daño,
   combate o evasión y restauración en farol. Distingue simulación, emulador y móvil físico.
   Compara tiempos de dibujo con reloj real si el candidato añade cargas. No aprobar
   una fase que tenga la misma decisión con un nombre distinto ni compensar con pasillos
   o esperas. No fusionar hasta completar pruebas del candidato y la revisión solicitada.

## Orden de trabajo

- Auditoría jugable y geométrica, mapa de decisiones y prioridad de sustituciones.
- Implementación por bioma en zonas separadas con cambios pequeños y reversibles.
- Revisión cruzada: control, aviso, dificultad justa, visual original, ritmo y regresiones.
- Registro explícito de qué funciona, qué queda igual y qué falta probar en móvil físico.
