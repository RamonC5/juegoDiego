# 3 · Ruinas del Sol — Leer la luz mientras cambia la sala

Propuesta para Work · Super Diego 0.45 · referencia inicial 05d3843. El inventario antiguo del prototipo precede a las 24 aventuras actuales. Contrasta cada intervención con la versión que encuentres al empezar.

## Encargo independiente

En RamonC5/juegoDiego actualiza origin y crea `codex/gameplay-ruinas` desde origin/main. Registra el SHA. Lee AGENTS.md, docs/ARQUITECTURA.md, docs/DINAMICAS.md y docs/worlds/ritmo-entre-fases.md. Revisa `game/features/levels/biomes/solar_lens.gd`, sus consumidores y la fauna local. Sigue el proceso de fichas v2 del proyecto y valida con --actual. Implementa y prueba estas tres intervenciones en la ruta jugable. Reutiliza comportamientos existentes donde encajen.

## 3-1 · Aprendizaje

Mostrar el recorrido del haz mediante polvo iluminado y símbolos gemelos en espejo y receptor. Cada giro anticipa el siguiente tramo. Abrir la primera puerta con un reflejo.

## 3-2 · Decisión

La arena tapa por turnos dos reflectores. Desde un nicho, leer la sombra del próximo derrame y desviar el haz por el lado libre. Un escarabajo patrulla la galería exterior.

## 3-3 · Desafío

Usar el contrapeso para elevar una lente y alinear dos haces a distinta altura. Bloquear la alineación correcta antes de iniciar el ascenso por la pirámide.

## Fauna reactiva

Aplicar la [especificación de fauna v5](03-ruinas-fauna-v3.md) y el [contrato común](fauna-persecucion-reactiva.md). Patrullar A/B solo sin percepción ni memoria; las criaturas móviles persiguen físicamente a Diego cuando lo ven, aceleran respecto al paseo, continúan mientras preparan sus ataques, cambian de dirección y se recolocan con apoyos y límites propios hasta perder visión real. No alterar los recorridos ópticos o invadir el nicho con perseguidores.

## Integración

- Sustituye tramos repetidos. Respeta el ritmo del resto y mide el recorrido. Conserva tres llaves distintas, dos faroles jugables sin curación y los tres claros físicos por aventura.
- Mantén secretos y tótems, IDs, guardados, límite de 100 opcionales incluidos cristales y fragmentos, progresión de fauna 3/4/5 y jefe con objetos lanzables. Reubica premios existentes para señalar rutas. Ningún atajo evita llaves.
- Diseña para 10 años. Conserva controles táctiles, espejo y teclado sin botones nuevos. Usa arte original coherente con la remasterización, avisos por forma y movimiento, descanso y salida visible. Evita daño al aparecer o desde fuera de cámara.
- Limita cambios al mundo indicado. Aísla cualquier extensión compartida para que quede inactiva fuera de él. No cambies versión, desbloqueos, prólogo ni otras campañas.

## Pruebas de aceptación

Probar todas las orientaciones y dejar caer el contrapeso antes de tiempo. Comprobar que un haz obstruido no activa el receptor, que se puede rectificar desde ambos lados y que ninguna puerta aplasta a Diego.

Recorre las tres escenas reales con controles normales. Registra por aventura duración, llaves, ambos guardados, pausa en plena acción, recuperación desde cada farol y llegada a meta. Comprueba persistencia al recargar y acceso al jefe. Contrasta a 30 y 60 FPS. Ejecuta las pruebas del repositorio pertinentes y comprueba Android y Windows donde estén disponibles.

Entrega una PR hacia main sin fusionar. Incluye cambios por fase, comandos y resultados, captura o vídeo del momento principal y pruebas pendientes. Distingue dispositivo real de simulación.

## Ampliación: decisiones de recorrido (24/12/2026)

Ver [bifurcaciones por fase y pruebas propias](03-ruinas-bifurcaciones.md) y el [contrato común de campaña](bifurcaciones-campana.md). Se mantienen las mecánicas obligatorias de esta especificación.
