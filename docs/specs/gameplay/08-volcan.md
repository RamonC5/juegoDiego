# 8 · Volcán de Obsidiana — Saltar antes de que el puente se incline

Propuesta para Work · Super Diego 0.45 · referencia inicial 05d3843. El inventario antiguo del prototipo precede a las 24 aventuras actuales. Contrasta cada intervención con la versión que encuentres al empezar.

## Encargo independiente

En RamonC5/juegoDiego actualiza origin y crea `codex/gameplay-volcan` desde origin/main. Registra el SHA. Lee AGENTS.md, docs/ARQUITECTURA.md, docs/DINAMICAS.md y docs/worlds/ritmo-entre-fases.md. Revisa `game/features/levels/biomes/obsidian_volcano.gd`, sus consumidores y la fauna local. Sigue el proceso de fichas v2 del proyecto y valida con --actual. Implementa y prueba estas tres intervenciones en la ruta jugable. Reutiliza comportamientos existentes donde encajen.

## 8-1 · Aprendizaje

Sobre una repisa fría, enseñar un puente suspendido con eje central. El peso cerca del extremo hunde ese lado. Saltar antes de la pendiente crítica lleva arriba. Dejarse deslizar permite saltar desde una plataforma inferior y reincorporarse.

## 8-2 · Decisión

Sobre lava, enlazar un balancín con un pistón de vapor. La cadena se tensa y cruje antes de deslizar. Esperar cerca del eje permite sincronizar el salto con el vapor. Dejar visible el apoyo inferior.

## 8-3 · Desafío

Desviar el magma con una válvula y cruzar dos puentes. Un enemigo desplaza el equilibrio del primero. El segundo pierde un anclaje tras un aviso progresivo. Saltar al apoyo frío antes del vuelco o recuperarse por debajo.

## Integración

- Sustituye tramos repetidos. Respeta el ritmo del resto y mide el recorrido. Conserva tres llaves distintas, dos faroles jugables sin curación y los tres claros físicos por aventura.
- Mantén secretos y tótems, IDs, guardados, límite de 100 opcionales incluidos cristales y fragmentos, progresión de fauna 3/4/5 y jefe con objetos lanzables. Reubica premios existentes para señalar rutas. Ningún atajo evita llaves.
- Diseña para 10 años. Conserva controles táctiles, espejo y teclado sin botones nuevos. Usa arte original coherente con la remasterización, avisos por forma y movimiento, descanso y salida visible. Evita daño al aparecer o desde fuera de cámara.
- Limita cambios al mundo indicado. Aísla cualquier extensión compartida para que quede inactiva fuera de él. No cambies versión, desbloqueos, prólogo ni otras campañas.

## Pruebas de aceptación

Medir ángulo y contacto en centro y extremos. Probar salto temprano, tardío y rescate inferior. El tablero y su colisión rotan juntos en el paso de física. Aplicar par según masa y distancia al eje, amortiguación, retorno y topes. Verificar que no atraviesa, lanza dos veces ni arrastra a Diego tras despegar. Restaurar cadenas y válvulas al reintentar.

Recorre las tres escenas reales con controles normales. Registra por aventura duración, llaves, ambos guardados, pausa en plena acción, recuperación desde cada farol y llegada a meta. Comprueba persistencia al recargar y acceso al jefe. Contrasta a 30 y 60 FPS. Ejecuta las pruebas del repositorio pertinentes y comprueba Android y Windows donde estén disponibles.

Entrega una PR hacia main sin fusionar. Incluye cambios por fase, comandos y resultados, captura o vídeo del momento principal y pruebas pendientes. Distingue dispositivo real de simulación.

### Fauna normal: revisión independiente V5

El contrato vinculante de persecución y de ataque de las cinco especies se detalla en [su especificación propia](08-volcan-fauna-v5.md). Se mantienen recorridos, plazas y guardianes.

- [Bifurcaciones de fundición](08-volcan-bifurcaciones.md), aprobadas 24/12 15:09 CET: cornisas de obsidiana, recorrido inferior y equipo físico de fundición sobre bancos secos, sin saltarse las salas obligatorias.
