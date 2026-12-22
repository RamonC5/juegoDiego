# Encargo previo · Islas del Cielo 0.45

Base contrastada con `git fetch origin`: `deaf71d78e0ef5726d43fc5181e071b7a03fdb7b`.
Rama local: `codex/gameplay-cielo`. Ramón pidió el 22-12-2026 ejecutar íntegramente
`docs/specs/gameplay/07-cielo.md` y, tras la revisión, fusionar la PR a main.

## Diagnóstico antes de intervenir

El prototipo descrito en la spec no es el que llega a esta revisión. La campaña
ya tiene un parapente articulado, vuelo reversible, térmicas, rocas con colisión,
varias velas móviles, un descenso y una cubierta de rescate. El ascenso repetido
está distribuido por decenas de cruces. El estado actual deriva principalmente
de `sky_flight_stage.gd`, `sky_flight_course.gd` y `sky_sail_relay.gd`; el mecanismo
original de `sky_islands.gd` permanece para el aprendizaje/herencias. En 7-2 la
vela de enlace habilita viento al contacto, pero no ofrece el lanzamiento
orientado por borde que pide la spec. No confundir desplazarse sobre una vela
con elegir un impulso esperándolo. En 7-3 el frente no ofrece aún una secuencia
de descenso y salvamento diferenciada del resto de ascensos. La cámara tiene
una corrección global de giro recién fusionada: no deshacerla al anticipar
aterrizajes ni modificar física de movimiento para simular una cámara mejor.

## Criterios de ejecución

- 7-1: manga legible desde un puerto seguro, aprender entrada/ascenso, salida
  ancha recuperable y precisión opcional en cota alta. La estabilidad y
  cobertura de viento se leen por forma, no por una flecha superpuesta.
- 7-2: posarse sobre cubierta con colisión real, tensado anticipado, salida por
  borde elegible y lanzamiento físico por ráfaga. El contacto con la cubierta
  debe otorgar tiempo de decidir, no daño instantáneo. Un ave anuncia el cruce;
  el jugador puede evitarla o combatir. Perder el impulso no es un bloqueo.
- 7-3: alternar plegar/abrir ala a sotavento del relieve y salir a una vela de
  rescate. Las corrientes son legibles y no se acumulan; zona protegida deja
  de empujar. Las situaciones se diferencian entre sí, con descansos.
- Mantener la lectura del acabado 0.45: original, raster, luz y materiales
  coherentes, profundidad atmosférica que no parezca colisión. Avisos por
  trayectoria, postura y forma; sin sacudidas ni destellos obligatorios.
- Cámara de vuelo exclusiva de las tres aventuras, sin saltos al invertir
  sentido y con previsión de la superficie física que puede alcanzarse.
  Probar en configuración móvil compacta, espejo y movimiento reducido.
- Tres llaves, dos faroles activos sin curación y tres claros físicos, secretos
  y tótems previamente aprobados, 74/80/86 opcionales como máximo presente
  (límite contractual 100), IDs, catálogo de recompensas, fauna 3/4/5 y arenas
  originales. Todos los mundos permanecen seleccionables. No tocar versión,
  entrada, controles ni otras campañas. Los avisos y reloj se congelan en pausa.
- Pruebas a 30 y 60 FPS simulados desde las escenas reales, objetivo, ambos
  sentidos/bordes, fallo recuperable, reinicio de farol, pausa, avance con
  viento contrario, cámara y fauna. Registrar tiempos, condiciones y límites.
  Comprueba que 24 escenas y guardados siguen compatibles, y no confundir
  emulador Android o Linux con teléfono o partida de público objetivo.
- Leer AGENTS, ARQUITECTURA, DINAMICAS, remaster 0.45, ritmo entre fases y skill
  de fichas v2. Conservar anteriores aprobaciones de secretos sin migrarlas.
  Documentar y comprobar fichas nuevas con --actual; sumar pruebas locales,
  GitHub Actions Native Windows y exportación/emulador antes de fusionar.
