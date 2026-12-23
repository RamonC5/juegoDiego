# Persecución reactiva · diagnóstico integrado

Base exacta: main `af227f1eeae420dcd53276200c42d4e3c2598a65`
(árbol `2804544ffcf1bfe808fb8bc05533352a05ceb9f0`).
Motor Godot 4.7.2, misma versión de construcción Android.

## Fallo reproducido y solución

- Bosque: la fase de recuperación volvía al punto A o al punto de
  aparición aunque Diego siguiera visible. Se mantiene una pausa
  vulnerable real, y al terminarla se reanuda la persecución física
  sin adelantar el próximo ataque. La polilla recupera altura antes
  de avanzar. El mono se recoloca en su rama, nunca vuela detrás.
- Ruinas: prueba de alcance ofensivo usada como detección; movimiento
  entre extremos y retorno sistemático a pesar de observar al jugador.
  Cada especie ahora tiene visión, memoria y locomoción de acercamiento
  diferenciadas del ataque. El zorro rastrea, la vasija anclada gira sin
  desplazarse, la móvil se acerca, Tablizo y escarabajo ajustan la cota
  dentro de su hábitat, Pilastrón camina con peso, Solrueda se orienta y
  rueda por terreno real. El ataque se compromete cuando sale, no antes;
  no dibuja indicadores de detección ni arcos futuros.

## Contraste independiente en escenas reales

Mismo punto inicial de Diego y secuencia de entradas (sin maniobra de
esquiva deliberada), 640×360. Todas las criaturas permanecen activas.
Una colocación de inicio por encuentro, sin cambiar estadísticas,
estados ni colisiones del enemigo. Medición cada 0,1 s. La diferencia
entre base/candidato es movimiento del cuerpo, no una bandera interna.
No es una evaluación humana de dificultad.

En la ventana medida de patrulla/reposicionamiento (ROAM/RECOVER,
separación horizontal >80 px), Lengüín recorre 55,46→184,48 px
hacia Diego y 64,77→0 px en sentido contrario; Pilastrón
31,29→80,03 px hacia Diego y 120,57→0 px alejándose.
Velaluz 32,22→136,18 px hacia Diego; Tablizo reduce los tramos
de alejamiento 143,44→42,16 px. Estas distancias se miden por
diferencia de posiciones de física, no por una velocidad pedida.
[Serie resumida, cuatro encuentros y 43 muestras por caso](medicion-compatibility.json).
El guion no intenta esquivar; conservar salud durante la esquiva
se comprueba en las suites físicas específicas.

[Comparativa de dos encuentros en Compatibility](comparativa.webp):
mismo tiempo y entrada, distinta posición debido a la IA. La banda de
historia y el aviso de colección pertenecen al juego actual, no indican
detección o trayectoria. El Lengüín vuelve al origen en la base y
permanece siguiendo a Diego en el candidato; Pilastrón pasa de retroceder
a acercarse. Capturas diagnósticas del desarrollo, no emulador Android.

El guion `tools/tests/probe_fauna_live_input.gd` produce las series
de posiciones y, con pantalla GL, fotogramas de las escenas. Con
`FAUNA_LIVE_VIRTUAL=1` usa el controlador normal de movimiento
sin sintetizar contacto de pantalla; sin esa variable utiliza
pulsación/arrastre clásico. `FAUNA_LIVE_FILTER` limita especies;
`FAUNA_LIVE_OUT` escribe JSON. La prueba de aceptación es la suite
conductual por especie, no esta sonda diagnóstica.

## Aislamiento

Capturadas independientemente las 24 aventuras por el selector real
antes y después. Todos los cuerpos, plazas, anatomía, límites,
geometría, llaves, faroles, claros, portones y rutas se conservan.
Las tres fases de Ruinas solo cambian cadenas `warning` y `counter`
en 55 de 64 registros; nueve ya describían gestos reales. Los otros
21 niveles mantienen sus huellas exactas. El delta textual enumera
las diez combinaciones de especie/táctica y su censo por aventura;
se comprueba el nuevo texto literal y se normalizan únicamente esos
dos campos al comparar la referencia anterior. No se regeneran los
hashes aprobados de portones/territorios.

Pruebas focales independientes:
- 786/786 a 30 y 60, alcance de los 24 niveles y ocho arenas,
  incluidas las 64 comprobaciones de texto y los tres censos.
- 6457/6457, catálogo de fauna, progresión, plazas y regeneración
  de las 24 aventuras, a 60.
- 621/621, poses de fauna y miembros, a 60.
- 288/288, 24 portones físicos y HUD de avance, a 60.
- Contrato de workflow: 15 pasos automáticos de compilación/integridad,
  57 pasos de validación solo manual y Windows manual.

No se ejecuta la batería completa de GitHub en cada push, por decisión
de Ramón. Compilación y firma del APK son una comprobación distinta.
No se ha jugado en teléfono físico.
