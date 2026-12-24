# 6 · Pantano de Raíces — Gobernar una balsa con el peso de Diego

Propuesta para Work · Super Diego 0.45 · referencia inicial 05d3843. El inventario antiguo del prototipo precede a las 24 aventuras actuales. Contrasta cada intervención con la versión que encuentres al empezar.

## Encargo independiente

En RamonC5/juegoDiego actualiza origin y crea `codex/gameplay-pantano` desde origin/main. Registra el SHA. Lee AGENTS.md, docs/ARQUITECTURA.md, docs/DINAMICAS.md y docs/worlds/ritmo-entre-fases.md. Revisa `game/features/levels/biomes/swamp_balance.gd`, sus consumidores y la fauna local. Sigue el proceso de fichas v2 del proyecto y valida con --actual. Implementa y prueba estas tres intervenciones en la ruta jugable. Reutiliza comportamientos existentes donde encajen.

## 6-1 · Aprendizaje

En un canal poco profundo, caminar a proa acelera el tronco y retroceder lo frena. Mostrar el efecto con la estela. Atracar junto a una raíz para recoger la llave.

## 6-2 · Decisión

En bajamar, abandonar la balsa para cruzar por raíces. El barro burbujea antes de que salga un depredador. La subida del agua devuelve el tronco a un embarcadero accesible.

## 6-3 · Desafío

Accionar una compuerta con el contrapeso y navegar por el cauce elegido. Una vía rápida pasa bajo ramas que exigen agacharse y otra ofrece descansos. Reunirlas antes de la llave.

## Integración

- Sustituye tramos repetidos. Respeta el ritmo del resto y mide el recorrido. Conserva tres llaves distintas, dos faroles jugables sin curación y los tres claros físicos por aventura.
- Mantén secretos y tótems, IDs, guardados, límite de 100 opcionales incluidos cristales y fragmentos, progresión de fauna 3/4/5 y jefe con objetos lanzables. Reubica premios existentes para señalar rutas. Ningún atajo evita llaves.
- Diseña para 10 años. Conserva controles táctiles, espejo y teclado sin botones nuevos. Usa arte original coherente con la remasterización, avisos por forma y movimiento, descanso y salida visible. Evita daño al aparecer o desde fuera de cámara.
- Limita cambios al mundo indicado. Aísla cualquier extensión compartida para que quede inactiva fuera de él. No cambies versión, desbloqueos, prólogo ni otras campañas.

## Pruebas de aceptación

Perder la balsa en ambas orillas, esperar un ciclo de agua y cambiar la compuerta a mitad de trayecto. Garantizar recuperación, ausencia de atrapamientos y acceso a las tres llaves por ambas rutas.

Recorre las tres escenas reales con controles normales. Registra por aventura duración, llaves, ambos guardados, pausa en plena acción, recuperación desde cada farol y llegada a meta. Comprueba persistencia al recargar y acceso al jefe. Contrasta a 30 y 60 FPS. Ejecuta las pruebas del repositorio pertinentes y comprueba Android y Windows donde estén disponibles.

Entrega una PR hacia main sin fusionar. Incluye cambios por fase, comandos y resultados, captura o vídeo del momento principal y pruebas pendientes. Distingue dispositivo real de simulación.

### Fauna normal: revisión independiente V5

El contrato vinculante de persecución y de ataque de las cinco especies se detalla en [su especificación propia](06-pantano-fauna-v5.md). Se mantienen recorridos, plazas y guardianes.

## Ampliación: decisiones de recorrido (24/12/2026)

Ver [bifurcaciones por fase y pruebas propias](06-pantano-bifurcaciones.md) y el [contrato común de campaña](bifurcaciones-campana.md). Se mantienen las mecánicas obligatorias de esta especificación.
