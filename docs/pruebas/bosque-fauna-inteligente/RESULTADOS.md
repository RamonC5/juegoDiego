# Bosque Esmeralda · revisión de fauna v2 (23/12/2026)

Base comparada: `74d5c7bd60ec57345044012be9d9acd6fbb8deb7`.
[Especificación aprobada](../../specs/gameplay/01-bosque-fauna-v2.md) ·
[alcance anatómico](../bosque/fauna-v2/alcance-anatomico.md) ·
[anclajes y capturas emparejadas](../bosque-fauna-v2/lenguin.md).

## Resultado de implementación

Las 177 plazas existentes (45/66/66) y la introducción de 3/4/5 especies se
conservan. Perfil exclusivo de las tres aventuras del Bosque, basado en
percepción a 10 Hz, línea de visión, memoria breve, apoyo, compromiso
visible y física real. Para Lengüín, la boca deformada y el origen de la
lengua comparten la misma transformación; para el fruto, la mano animada
es la salida balística. La detección no sigue al jugador detrás de paredes.
Los avisos finales quedan bloqueados: 0,42/0,52/0,65 s por talla.

| Especie | Diferencia jugable |
| --- | --- |
| Lengüín | Acercamiento por soporte; longitud/dirección variable de lengua hasta compromiso; retrae desde el hocico. |
| Bananeco | Busca posición sobre su rama, calcula parábola visible y bloqueada desde la mano. |
| Velaluz | Picado hacia una cota real; sombra sobre el suelo, recuperación física y remontada al ocuparse la zona de lianas. |
| Avellanín | Rodadura en mismo suelo o arco hacia un apoyo elevado; recupera sin atravesar sólidos. |
| Trompiz | Carga con alcance real por tamaño; frena en obstáculos y bordes, avisa más al ser grande. |

Alcances físicos comparados (px; normales → variantes): lengua 143→182,
plátano 304,31→364,12/421,90, picado 225,78→271,77, avellana 240→312,
Trompiz 235→295→355. La vida y el daño no crecen con la talla.

## Evidencias locales

Godot 4.7.2, cadencias de render simuladas 30 y 60, física original. Las
suites nuevas no usan protección/curación para afirmar impacto o esquiva.
En muestras individuales la preparación inicial se sitúa en terreno
libre. El estudio A/B de rendimiento sí congela el héroe, por separado.

- Perfiles de 177 plazas: 1273/1273 a cada cadencia; 48 encuentros comparables
  con 24 impactos de un corazón y 24 esquivas, 278/278 a cada cadencia.
- Percepción, elección, compromiso y evasión: 334/334 por matriz; normal
  30/60, táctil real reducido 640×360 en espejo 30/60. Los resultados
  finales independientes incluyen normal60 y espejo30.
- Lengua: 3909/3909 por cadencia, 960 muestras de boca y 360 de fruto por
  cadencia; error máximo de raíz anatómica 0,000043 px, punta 0 px.
  Comparativas en color y escala de grises, 1280×720 y 640×360.
- Alcance de cambios: 636/636 por cadencia, 32 escenas de campaña, guardados
  anteriores y manifiestos de recursos/IDs/colisiones; las otras 21
  aventuras y ocho guardianes quedan con la configuración anterior.
- Siete cruces obligatorios con la fauna original activa: 43/43 a cada
  cadencia, todos los 35 agarres, siete aterrizajes en terreno, salud 3/3,
  cero impactos y ninguna inmunidad añadida. En 1-1 hay un pisotón real
  registrado y luego aterrizaje en suelo. Son comienzos locales por
  barranco, no siete partidas nuevas. 24/24 por cadencia adicionales:
  esquiva del aviso en la orilla, balanceo, suelta, rearmado en suelo.
- Presión de fauna activa 24/24, tallas 718/718, Ramón 14/14 y montura
  grande 18/18, paso de Ramón 22/22, mecanismos 50/50, y aceptación
  geométrica completa 176/176 por cadencia. Esta última aísla fauna para
  verificar geometría y persistencia: **no equivale a partida viva**.
- 1-2, estudio vivo a 60: llegada a meta, las tres llaves, dos faroles,
  pausa y victoria persistida, 12/12. 664,75 s simulados, cinco corazones
  perdidos acumulados, un reintento real desde segundo farol y salud final
  1/3; sin invulnerabilidad, máscaras ni recolocaciones artificiales.
  El conductor de 1-1 y 1-3 todavía requiere refinamiento para completar
  las copas con fauna activa; 1-3 ya atravesó dos barrancos con fauna en
  un recorrido continuo y logró la primera llave/farol antes de una derrota.
  No se da por superada la aceptación completa de la especificación.
- Entradas, combate y persecución heredados a 60: 389/389, 207/207, 64/64.
  A 30, las mismas 5, 28 y 7 aserciones fallidas de la base (fixtures
  históricos sensibles a cadencia); sin relajarlas ni llamarlas verdes.

## Microperfil de rendimiento

Seis puntos comparables, mismos rectángulos de cámara y 100 frames por
punto con Compatibility OpenGL software. Medianas de draw calls:
128→132 en la primera zona con aviso dinámico, 70→70, 90→90, 101→101,
73→73, 93→93. Este cambio de +4 representa el aviso activo, no una
reducción general de render. El tiempo de cuadro en la máquina compartida
varía y es peor en varios puntos; no demuestra 60 FPS en móvil.
Ocho retornos reales al mapa: en ambas versiones 0 nodos huérfanos y 52
nodos del mapa; memoria de texturas estabilizada desde el tercer retorno
268,315→270,190 MiB (+1,875 MiB); memoria estática 81,994→84,918 MiB al
octavo, sin crecimiento por repetir el retorno. No se oculta el coste.

Medición adicional aislada de coste de métodos de fauna (3 repeticiones
×240 pasos en cada uno de seis puntos, 3–8 enemigos cercanos):
mediana de medianas base→candidata, ms: 0,477→0,444; 0,582→0,549;
0,256→0,253; 0,357→0,339; 0,318→0,320; 0,335→0,350.
P95: 0,869→0,630; 0,740→0,701; 0,447→0,468; 0,436→0,481;
0,402→0,560; 0,677→0,499. Mantiene 10 consultas/s por fauna cercana.
No equivale a la medición de GPU o teléfono. Pendiente comprobar un
dispositivo físico, la lectura del aviso con un jugador y el rendimiento
sostenido real.

## Reproducibilidad y estado

Ejecutar las suites del workflow `validate.yml`; los resultados de esta
nota son locales, no resultados del Action ni APK. Los estudios manuales
`tools/tests/study_forest_live_journey.gd` (por fase usando
`FOREST_LIVE_PHASE=2`) y `study_forest_fauna_budget.gd` son diagnósticos,
no puertas de CI. Usar XDG_DATA_HOME temporal y Godot 4.7.2.
No fusionar hasta aprobación y verificación de CI/Android del SHA;
la PR debe dejar claros los pendientes de recorrido completo y rendimiento.
