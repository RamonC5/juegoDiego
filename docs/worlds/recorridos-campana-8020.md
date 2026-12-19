# Rutas de Super Diego: 80/20 como criterio de diseño

La revisión de 0.39 sustituye pasos del recorrido principal, no solo el decorado
ni los desvíos de colección. Las 24 aventuras mantienen los controles
clásicos, pausa y accesibilidad, tres llaves, dos guardados temáticos,
IDs de objetos y desbloqueo por mundo. No se añaden secretos ni se cambia
su actividad aprobada. Mundo 0 y rescate final conservan su progresión.

| Mundo | El jugador decide en la ruta principal |
|---|---|
| Bosque Esmeralda | Las tres llaves de cada aventura están sobre ramas en las copas. Entrar desde abajo ya no basta: la rama inicial carga con el peso y devuelve el impulso al saltar. Los enlaces laterales de 1-2 y 1-3 se agarran con el gesto arriba para no cortar el paso terrestre. Las lianas del barranco conservan el agarre anterior. Ramón y sus dianas siguen en 1-2. Nudor permite usar la rama para superar el barrido sin retirar el ataque vertical. |
| Costa de Coral | Leer la inclinación de las bocas, escoger una capa de corriente, descansar tras el relieve o esquivar el pulso del faro; los pasos extra ocupan mar abierto, no las orillas. [Diseño de Coral](costa-de-coral-sumergida.md). |
| Ruinas del Sol | Entrar físicamente en la pirámide. Los haces se reorientan desde pedales y mueven los pasos entre cotas y salas. [Pirámide](ruinas-piramide.md). |
| Cumbres de Hielo | Descender sin frenar hasta una zona de nieve, enlazar el impulso o saltar antes de la marca. Se mantienen exactamente cuatro descansos de nieve por fase. [Hielo y cristal](hielo-cristal-recorrido-8020.md). |
| Cuevas de Cristal | Encadenar señales sobre las placas aprobadas y cruzar los apoyos mientras llega la onda visible. Se puede volver a activar el cruce desde cualquiera de las dos orillas. |
| Pantano de Raíces | Cargar un extremo del tronco para navegar, volver al centro para frenar y escoger cómo cruzar canales entre raíces. [Pantano](pantano-navegacion-principal.md). |
| Islas del Cielo | Despegar y mantener el salto para volar con cometa, cambiar altura usando corrientes y soltar para aterrizar; los barrancos principales no tienen una ruta de suelo paralela. [Vuelo principal](islas-vuelo-principal.md). |
| Volcán de Obsidiana | Accionar válvulas para enfriar un paso bajo o levantar los pistones; el jugador abre el paso y puede volver por él. |

## Criterio y verificación

El 20% común describe el presupuesto deseado de desplazamiento de enlace,
lectura de señales y acciones universales, no una cifra que se pueda inferir
del número de scripts, arte ni metros de nivel. La unidad de evaluación es
el **encuentro obligatorio**: en una partida normal, marcar cada decisión
durante la ruta a las tres llaves y la salida, sin pausas, secretos, cargas
ni reintentos. Un salto sobre un hueco con otro decorado no cambia de categoría.
No declarar logrado el 80% de experiencia propia solo por medir distancias:
se requiere la validación con juego real y con distintos jugadores.

Las comprobaciones de Godot separan contacto con suelo y objetos, recorrido,
activación con los gestos clásicos, retorno, recuperación, pausa y continuidad
de partida. La automatización de Android distingue instalación/exportación y
prueba básica de una prueba de control, lectura y rendimiento en un móvil físico.

Las pruebas de ruta continua son recorridos sintéticos protegidos, no
partidas de un niño. En particular, los giros de espejo introducen decisiones
activas de unos segundos por ruta, aunque se conservaron las distancias
y se retiró la subida obligatoria a los tres antiguos escondites de llaves.
No se añaden esperas pasivas para compensar el ritmo.
