# 4 · Cumbres de Hielo — Controlar la velocidad y elegir dónde frenar

Propuesta para Work · Super Diego 0.45 · referencia inicial 05d3843. El inventario antiguo del prototipo precede a las 24 aventuras actuales. Contrasta cada intervención con la versión que encuentres al empezar.

## Encargo independiente

En RamonC5/juegoDiego actualiza origin y crea `codex/gameplay-hielo` desde origin/main. Registra el SHA. Lee AGENTS.md, docs/ARQUITECTURA.md, docs/DINAMICAS.md y docs/worlds/ritmo-entre-fases.md. Revisa `game/features/levels/biomes/ice_cracking_cornice.gd`, sus consumidores y la fauna local. Sigue el proceso de fichas v2 del proyecto y valida con --actual. Implementa y prueba estas tres intervenciones en la ruta jugable. Reutiliza comportamientos existentes donde encajen.

## 4-1 · Aprendizaje

Alternar hielo y nieve profunda en una bajada. La estela indica velocidad. Conservar impulso permite alcanzar una repisa alta y frenar ofrece una curva inferior protegida.

## 4-2 · Decisión

Carámbanos que gotean y tiemblan antes de caer abren dos opciones. Provocar la caída desde nieve o cruzar de una vez con impulso. Separar la zona de frenado de la patrulla enemiga.

## 4-3 · Desafío

Una fractura avanza por la cornisa detrás de Diego. Enlazar rampas y saltar a un transporte que se ve antes del despegue. Un carril inferior recoge saltos cortos y permite volver.

## Integración

- Sustituye tramos repetidos. Respeta el ritmo del resto y mide el recorrido. Conserva tres llaves distintas, dos faroles jugables sin curación y los tres claros físicos por aventura.
- Mantén secretos y tótems, IDs, guardados, límite de 100 opcionales incluidos cristales y fragmentos, progresión de fauna 3/4/5 y jefe con objetos lanzables. Reubica premios existentes para señalar rutas. Ningún atajo evita llaves.
- Diseña para 10 años. Conserva controles táctiles, espejo y teclado sin botones nuevos. Usa arte original coherente con la remasterización, avisos por forma y movimiento, descanso y salida visible. Evita daño al aparecer o desde fuera de cámara.
- Limita cambios al mundo indicado. Aísla cualquier extensión compartida para que quede inactiva fuera de él. No cambies versión, desbloqueos, prólogo ni otras campañas.

## Pruebas de aceptación

Entrar despacio y a máxima velocidad. Verificar frenado antes del borde, ausencia de impactos fuera de cámara, retorno del transporte y reconstrucción de la cornisa al reaparecer.

Recorre las tres escenas reales con controles normales. Registra por aventura duración, llaves, ambos guardados, pausa en plena acción, recuperación desde cada farol y llegada a meta. Comprueba persistencia al recargar y acceso al jefe. Contrasta a 30 y 60 FPS. Ejecuta las pruebas del repositorio pertinentes y comprueba Android y Windows donde estén disponibles.

Entrega una PR hacia main sin fusionar. Incluye cambios por fase, comandos y resultados, captura o vídeo del momento principal y pruebas pendientes. Distingue dispositivo real de simulación.

### Fauna normal: revisión independiente V5

El contrato vinculante de persecución y de ataque de las cinco especies se detalla en [su especificación propia](04-hielo-fauna-v5.md). Se mantienen recorridos, plazas y guardianes.

## Ampliación: decisiones de recorrido (24/12/2026)

Ver [bifurcaciones por fase y pruebas propias](04-hielo-bifurcaciones.md) y el [contrato común de campaña](bifurcaciones-campana.md). Se mantienen las mecánicas obligatorias de esta especificación.
