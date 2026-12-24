# 7 · Islas del Cielo — Pilotar el vuelo con las corrientes

Propuesta para Work · Super Diego 0.45 · referencia inicial 05d3843. El inventario antiguo del prototipo precede a las 24 aventuras actuales. Contrasta cada intervención con la versión que encuentres al empezar.

## Encargo independiente

En RamonC5/juegoDiego actualiza origin y crea `codex/gameplay-cielo` desde origin/main. Registra el SHA. Lee AGENTS.md, docs/ARQUITECTURA.md, docs/DINAMICAS.md y docs/worlds/ritmo-entre-fases.md. Revisa `game/features/levels/biomes/sky_islands.gd`, sus consumidores y la fauna local. Sigue el proceso de fichas v2 del proyecto y valida con --actual. Implementa y prueba estas tres intervenciones en la ruta jugable. Reutiliza comportamientos existentes donde encajen.

## 7-1 · Aprendizaje

Una manga de viento muestra la salida lateral de la columna. Practicar ascenso y salida sobre una isla ancha. La salida superior ofrece una ruta de precisión.

## 7-2 · Decisión

Aterrizar sobre velas que se tensan y lanzan a Diego con la siguiente ráfaga. Cambiar de borde permite elegir destino. Un ave anuncia su cruce antes del lanzamiento.

## 7-3 · Desafío

Descender a sotavento entre islas que protegen del viento lateral. Alternar caída y sustentación para esquivar un frente de tormenta y aterrizar en una vela de rescate.

## Integración

- Sustituye tramos repetidos. Respeta el ritmo del resto y mide el recorrido. Conserva tres llaves distintas, dos faroles jugables sin curación y los tres claros físicos por aventura.
- Mantén secretos y tótems, IDs, guardados, límite de 100 opcionales incluidos cristales y fragmentos, progresión de fauna 3/4/5 y jefe con objetos lanzables. Reubica premios existentes para señalar rutas. Ningún atajo evita llaves.
- Diseña para 10 años. Conserva controles táctiles, espejo y teclado sin botones nuevos. Usa arte original coherente con la remasterización, avisos por forma y movimiento, descanso y salida visible. Evita daño al aparecer o desde fuera de cámara.
- Limita cambios al mundo indicado. Aísla cualquier extensión compartida para que quede inactiva fuera de él. No cambies versión, desbloqueos, prólogo ni otras campañas.

## Pruebas de aceptación

Salir por ambos bordes, perder una ráfaga y caer al rescate. Comprobar que no se suman impulsos al solapar columnas, que la cámara muestra el destino y que el viento cesa al tocar suelo protegido.

Recorre las tres escenas reales con controles normales. Registra por aventura duración, llaves, ambos guardados, pausa en plena acción, recuperación desde cada farol y llegada a meta. Comprueba persistencia al recargar y acceso al jefe. Contrasta a 30 y 60 FPS. Ejecuta las pruebas del repositorio pertinentes y comprueba Android y Windows donde estén disponibles.

Entrega una PR hacia main sin fusionar. Incluye cambios por fase, comandos y resultados, captura o vídeo del momento principal y pruebas pendientes. Distingue dispositivo real de simulación.

### Fauna normal: revisión independiente V5

El contrato vinculante de persecución y de ataque de las cinco especies se detalla en [su especificación propia](07-cielo-fauna-v5.md). Se mantienen recorridos, plazas y guardianes.


### Revisión V8: arte aéreo y enemigos de caída

La [spec V8](07-cielo-islas-nube-v8.md) amplía esta dirección con formas orgánicas, plataformas aterrazadas, Nimbón y encuentros de caída. Documento propuesto el 24/12; su implementación se realizará tras aprobación, sin perder las velas, corrientes, cámara y rutas existentes.

- [Cielo V9 · Maniobras, corrientes vectoriales, rutas con elección y daño efectivo](07-cielo-maniobras-rutas-v9.md): revisión aprobada el 24/12/2026, 14:52 CET, sobre V8; modifica navegación y combate sin duplicar misión ni tocar otros mundos.
