# 2 · Costa de Coral — Aprender a esquivar bajo el agua

Propuesta para Work · Super Diego 0.45 · referencia inicial 05d3843. El inventario antiguo del prototipo precede a las 24 aventuras actuales. Contrasta cada intervención con la versión que encuentres al empezar.

## Ampliación aprobada · combate submarino V5

[Combate submarino reactivo y control de profundidad](02-coral-combate-submarino.md). Aprobada el 23/12/2026 a las 20:20 CET. Su contrato de Salto/Brazada y preparación reactiva prevalece sobre la antigua limitación a esquivar y los avisos de trayectoria del encargo original. Se conservan mecanismos y rutas.

## Ampliación aprobada · relieve y plataformas acuáticas

[Arrecifes escalonados, plataformas y aventura vertical](02-coral-relieve-plataformas.md). Aprobada por Ramón el 23/12/2026 a las 21:33 CET; conserva el contrato anterior de combate submarino y define el nuevo relieve físico de las tres aventuras.

## Ampliación aprobada · aventura mixta V9

[Aventura entre las olas (V9)](02-coral-aventura-olas-v9.md). Aprobada el 23/12/2026 a las 23:07 CET: 60% de tiempo activo en superficie, 40% buceando por aventura; dos ciclos como mínimo, acción y exploración, y arena mixta de Corazán. Prevalece sobre las proporciones submarinas anteriores.

## Encargo independiente

En RamonC5/juegoDiego actualiza origin y crea `codex/gameplay-coral` desde origin/main. Registra el SHA. Lee AGENTS.md, docs/ARQUITECTURA.md, docs/DINAMICAS.md y docs/worlds/ritmo-entre-fases.md. Revisa `game/features/levels/coral/coral_water.gd`, sus consumidores y la fauna local. Sigue el proceso de fichas v2 del proyecto y valida con --actual. Implementa y prueba estas tres intervenciones en la ruta jugable. Reutiliza comportamientos existentes donde encajen.

## 2-1 · Aprendizaje

Tras la primera inmersión, mostrar desde un refugio cómo un pez espada repliega las aletas, fija la trayectoria y embiste en línea recta. Cruzar por arriba o abajo mientras se recupera. Repetir en el regreso con la llave.

## 2-2 · Decisión

Entre los mandos del pecio, una morena asoma antes de morder y una medusa abre su campana antes de descargar. Alternar sus ventanas. Dejar un hueco protegido frente a cada mando y una salida a superficie.

## 2-3 · Desafío

Un tiburón persigue a Diego por la zanja en dos tramos separados por un refugio. Aprovechar los pulsos de corriente para cambiar de profundidad y hacer que choque contra un arrecife quebradizo. Habilitar retorno aunque se falle la maniobra.

## Integración

- Sustituye tramos repetidos. Respeta el ritmo del resto y mide el recorrido. Conserva tres llaves distintas, dos faroles jugables sin curación y los tres claros físicos por aventura.
- Mantén secretos y tótems, IDs, guardados, límite de 100 opcionales incluidos cristales y fragmentos, progresión de fauna 3/4/5 y jefe con objetos lanzables. Reubica premios existentes para señalar rutas. Ningún atajo evita llaves.
- Diseña para 10 años. Conserva controles táctiles, espejo y teclado sin botones nuevos. Usa arte original coherente con la remasterización, avisos por forma y movimiento, descanso y salida visible. Evita daño al aparecer o desde fuera de cámara.
- Limita cambios al mundo indicado. Aísla cualquier extensión compartida para que quede inactiva fuera de él. No cambies versión, desbloqueos, prólogo ni otras campañas.

## Pruebas de aceptación

En cada aventura demostrar un ataque real con Diego totalmente sumergido y una esquiva sin daño. Verificar que salir del agua corta la persecución, que el pez no corrige el rumbo tras fijarlo y que ningún ataque alcanza el interior del refugio. Probar ida y vuelta con corriente adversa.

Recorre las tres escenas reales con controles normales. Registra por aventura duración, llaves, ambos guardados, pausa en plena acción, recuperación desde cada farol y llegada a meta. Comprueba persistencia al recargar y acceso al jefe. Contrasta a 30 y 60 FPS. Ejecuta las pruebas del repositorio pertinentes y comprueba Android y Windows donde estén disponibles.

Entrega una PR hacia main sin fusionar. Incluye cambios por fase, comandos y resultados, captura o vídeo del momento principal y pruebas pendientes. Distingue dispositivo real de simulación.

## Ampliación: decisiones de recorrido (24/12/2026)

Ver [bifurcaciones por fase y pruebas propias](02-coral-bifurcaciones.md) y el [contrato común de campaña](bifurcaciones-campana.md). Se mantienen las mecánicas obligatorias de esta especificación.
