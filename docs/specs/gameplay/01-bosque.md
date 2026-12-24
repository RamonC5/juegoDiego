# 1 · Bosque Esmeralda — Enlazar rebotes sin perder altura

Propuesta para Work · Super Diego 0.45 · referencia inicial 05d3843. El inventario antiguo del prototipo precede a las 24 aventuras actuales. Contrasta cada intervención con la versión que encuentres al empezar.

## Encargo independiente

En RamonC5/juegoDiego actualiza origin y crea `codex/gameplay-bosque` desde origin/main. Registra el SHA. Lee AGENTS.md, docs/ARQUITECTURA.md, docs/DINAMICAS.md y docs/worlds/ritmo-entre-fases.md. Revisa `game/features/levels/biomes/forest_latch_fruit.gd`, sus consumidores y la fauna local. Sigue el proceso de fichas v2 del proyecto y valida con --actual. Implementa y prueba estas tres intervenciones en la ruta jugable. Reutiliza comportamientos existentes donde encajen.

## 1-1 · Aprendizaje

Sobre suelo firme, una rama se arquea al aterrizar. Saltar durante su recuperación da altura extra para alcanzar una copa. Un rebote normal siempre lleva al camino bajo.

## 1-2 · Decisión

Desde la montura, acertar a la fruta libera una rama tensada. Elegir entre saltar enseguida al atajo o esperar en el tronco hasta que pase el patrullero. La fruta se rearma si se pierde el salto.

## 1-3 · Desafío

Enlazar rama, liana y copa mientras un ave cambia de postura y cruza el hueco; su sombra sigue únicamente su cuerpo real. Una red de hojas devuelve al pie del árbol.

## Fauna reactiva

Aplicar la [especificación de fauna v5](01-bosque-fauna-v2.md) y el
[contrato común](fauna-persecucion-reactiva.md). El trayecto A/B
es patrulla sin objetivo; los enemigos móviles persiguen físicamente
a Diego cuando lo ven a ritmo claramente mayor que patrulla, rectifican
el rumbo y mantienen persecución durante la preparación del ataque, sin
regresar automáticamente al origen mientras la visión siga siendo válida.
Conservar ramas, refugios, barrancos, lianas, montura y apoyos.

## Integración

- Sustituye tramos repetidos. Respeta los 9,2–10,94 minutos estimados de 1-1 y el ritmo del resto y mide el recorrido. Conserva tres llaves distintas, dos faroles jugables sin curación y los tres claros físicos por aventura.
- Mantén secretos y tótems, IDs, guardados, límite de 100 opcionales incluidos cristales y fragmentos, progresión de fauna 3/4/5 y jefe con objetos lanzables. Reubica premios existentes para señalar rutas. Ningún atajo evita llaves.
- Diseña para 10 años. Conserva controles táctiles, espejo y teclado sin botones nuevos. Usa arte original coherente con la remasterización, avisos por forma y movimiento, descanso y salida visible. Evita daño al aparecer o desde fuera de cámara.
- Limita cambios al mundo indicado. Aísla cualquier extensión compartida para que quede inactiva fuera de él. No cambies versión, desbloqueos, prólogo ni otras campañas.

## Pruebas de aceptación

Saltar antes, durante y después del rebote. Fallar la diana y soltar la liana pronto. Verificar que se puede repetir sin reiniciar y que la rama nunca duplica el impulso.

Recorre las tres escenas reales con controles normales. Registra por aventura duración, llaves, ambos guardados, pausa en plena acción, recuperación desde cada farol y llegada a meta. Comprueba persistencia al recargar y acceso al jefe. Contrasta a 30 y 60 FPS. Ejecuta las pruebas del repositorio pertinentes y comprueba Android y Windows donde estén disponibles.

Entrega una PR hacia main sin fusionar. Incluye cambios por fase, comandos y resultados, captura o vídeo del momento principal y pruebas pendientes. Distingue dispositivo real de simulación.

## Ampliación: decisiones de recorrido (24/12/2026)

Ver [bifurcaciones por fase y pruebas propias](01-bosque-bifurcaciones.md) y el [contrato común de campaña](bifurcaciones-campana.md). Se mantienen las mecánicas obligatorias de esta especificación.
