# Ruinas · focos de la segunda revisión independiente prolongada

## Retención de un haz en movimiento reducido (regresión reproducida)

En el snapshot de producción `a1e177b5f6280af7ea6d0af49c86120fa92672e2` la colisión del rayo calcula correctamente el extremo al tropezar con una piedra. Sin embargo, el hash de dibujo de `SunRuinsStation` / `SolarOpticalRoom` aún no incluía esa geometría. Si ambas posiciones de una piedra impiden iluminar el mismo receptor, el receptor sigue falso, los ángulos no cambian y el modo reducido no fuerza el reloj ornamental; queda el dibujo anterior.

Sonda GL real, Godot 4.7.2 Compatibility Mesa llvmpipe 1200×540, hero en suelo físico próximo, ajuste real `menu_reduced_motion=true`, una pequeña piedra de capa terreno añadida únicamente por la prueba. Se establece un cuadro dibujado con la piedra A situada a 26% de la trayectoria entre fuente y espejo; luego se traslada la misma piedra a 70%. Se esperan siete cuadros realmente dibujados. No se asigna receptor, orientación, tiempo, carga ni puerta. El `queue_redraw()` adicional del ensayo sólo ancla el cuadro A y sirve como control positivo de la señal `draw`, **no** como reparación del juego.

| Mecanismo | Extremo A | Extremo B | Delta | Receptor | Señal draw al cambiar / control positivo |
|---|---|---|---:|---|---:|
| 3-1 entrada | (-249.1079, 423.34) | (-215.6680, 493.30) | 77.541 px | falso→falso | 0 / 1 |
| 3-3 óptica pesos, haz bajo | (76.5742, 358.08) | (115.7344, 449.60) | 99.546 px | falso→falso | 0 / 1 |

Ambos segmentos son de tipo `stone`, `hit=-1`, no previsiones. Los hashes de estado permanecen respectivamente 689803003 y 300222420: la traza física actual y el comando de representación retenido divergen. Es una reproducción deliberada de obstrucción variable e invalida la garantía visual de movimiento reducido; no significa que todas las escenas ordinarias contengan una piedra móvil en esa posición.

Ensayo duradero `tools/tests/test_ruins_reduced_beam_retention.gd`: prueba además 3-2 antes del comienzo de la lluvia, A→B→A, retiro de piedra, receptor siempre apagado mientras hay roca y quietud posterior sin invalidaciones repetidas. En versión previa al arreglo: **34 comprobaciones / 6 fallos exactos**, los dos cambios de oclusión de cada una de las tres ópticas no invalidan. En headless comprueba el estado de invalidación y en GL la señal `draw` real. El arreglo debe incluir la geometría (origen, extremo, tipo, impacto y si es previsión) en la clave retenida, sin sustituir el cálculo físico por una previsión ni ralentizar la comprobación durante carga. Repetir tras arreglo y registrar el SHA distinto.

## Confirmación de optimización decorativa anterior

La sonda de 180 pasos físicos/3 s sobre el pedal sin agacharse, descrita en `revision2-transiciones.md`, se repite idéntica en a1e177b. Actor quieto, salud 3, estado (`fill`, `left_charge`, `right_charge`, `passage`) exactamente [0,0,0,0]. En 3-2 manual x40527/y600 y 3-3 primer peso x9102/y600 hay **0 invalidaciones** de `_redraw` en ambos; la revisión previa `5dd0ee6` hacía 41 en cada. La optimización elimina trabajo ocioso sin cambiar el estado jugable. La habitación de arena aún puede redibujarse mientras las dunas o motas realmente cambian.

## Equidad de las amenazas en 640×360

Ruta real táctica (contactos de pantalla en el HUD, físicos, fauna/máscaras reales, sin asignar salud ni inmunidad). Base `f2a25b4`: 107/107 comprobaciones en 640×360, salud final 2/2/2. En `a1e177b` con primera ruta automática sin estrategia añadida: 129 comprobaciones/3 fallos todos derivados de una derrota en 3-1 al final; 3-2 completa con salud 1 y 3-3 con salud 2. La derrota es un dato de esa conducción de prueba, no una conclusión automática de que el nivel sea imposible ni un resultado de primera partida humana.

Se instrumentó de forma independiente el estado real TELL, la trayectoria que usa el aviso del enemigo (haz de Tablizo, muestras del arco y pisada de Dunizco), la transformación de cámara y los rectángulos del HUD y zonas Jump/Acción. Muestras físicas de cada periodo de aviso inmediatamente anterior a los impactos en la ruta bruta:

| Encuentro 3-1 | Impacto físico | Aviso nominal / ticks observados | Trayectoria entera dentro viewport | Solapes HUD / controles (muestras) | Margen geométrico mínimo |
|---|---|---:|---:|---:|---:|
| Tablizo #5 | x6860.30; y599.97 | 0.99 s / 60 | 60/60 | 0/0 | 83 px |
| Dunizco #8 del vigía | x17791.86; y449.99 | 0.98 s / 59 | 59/59 | 0/0 | 25.6 px |
| Tablizo #19 | x41923.51; y599.96 | 0.92 s / 56 | 56/56 | 0/0 | 82 px |

El margen es geométrico de los puntos muestreados, no certificación subjetiva de color/contraste. Los tres golpes llevan aviso previo dentro de cuadro y no oculto bajo los controles. El conductor no los leyó. Con el driver de contrajuego visible `e0df8f79` (sólo pruebas) en el mismo a1e177b, 640×360, la ruta 3-1 completa **42/42, salud 3/3, 197.5 s simulados**: se retira de ambos Tablizo tras leer aviso y recibe el salto en el inicio seguro de la nueva repisa. El arco del Dunizco se cancela al cambiar de posición y salir su extremo de cuadro (17 ticks TELL, 10 con toda trayectoria dentro; ningún daño posterior). Confirma una alternativa real sin bajar daño ni usar inmunidad. Perfil GL real de esa conducción también completa 3-1 con salud 3.

## Caso adversario de la galería del escarabajo (3-2)

Mismo snapshot `a1e177b` y contrajuego `e0df8f79`: 1200×540 completa 3-2 **47/47, salud 3, 245.2 s simulados**, leyendo Arcilón, escarabajo y Tablizo. A 640×360, GL y headless repiten la misma derrota: el primer salto esquiva aviso del escarabajo (salud 3→3), pero la orden automática de volver al waypoint intermedio cruza de regreso al enemigo.

Traza real de colisiones en 640: x27465.57 antes de leer; x27609.60 tras el salto; el driver dirige input -1 (izquierda) y llega a x27530.52; el collider del escarabajo da normal (+1,0) al herir el lateral, el héroe se queda con vx=0 empujando contra él. El enemigo vuelve a x27615/y555, el héroe en x27665/y600 sigue empujando a la izquierda durante su recuperación; después recibe ataques en x27736.49, 27737.37 y 27739.17. Salud 2→1→0. En 1200, el segundo salto y el pisotón físico retiran al enemigo y el mismo waypoint se alcanza siguiendo adelante. No se deben confundir ambos casos: la conducción cautelosa compacta de este snapshot no completa, aunque la ruta bruta sí había completado con un corazón. No se ha demostrado una imposibilidad física de escapar: el propio conductor insiste contra un collider. Coordinar revisión del retorno por el apoyo y lectura de la trayectoria, sin dar invulnerabilidad ni desactivar cuerpo. La revisión de cámara `6e2e883` y siguientes no estaba en a1e177b; volver a ensayar con ese código antes de afirmar resolución.

## Rendimiento: alcance de las consultas

- La cámara de a1e177b mantiene un índice de salas y apoyos en `setup`; actualiza proyecciones de sus rectángulos, no busca todos los hijos ni dispara raycasts por cuadro. La ampliación posterior de suelo firme indexa formas reales en la misma preparación y lee contacto superior en `get_slide_collision`, sin consulta al mundo físico masiva nueva. El estudio de viaje comprueba referencias débiles de cámara/vista previa, entradas y formas de todos los índices cuando se cierra una aventura larga.
- `SunGateStation` consulta trazas durante giro/carga o al recuperar foco y a 10 Hz en reposo próximo. `SolarSandRoom` invalida reloj ornamental sólo si hay animación visible. La entrada `SunRuinsStation` y las ópticas interrogaban cada tick en una ventana cercana y mantenían invalidación decorativa; la regresión de movimiento reducido anterior es un motivo adicional para que la clave de dibujo contemple los extremos físicos y no sólo la carga.
- `RuinsAttackPath` construye la curva balística, el carril o las poses de salto **al iniciar el aviso**, o al rearmar un retorno, no cada cuadro de la trayectoria completa. Los test de paso de cápsula y rayos al suelo garantizan terreno real. La consulta tiene coste concentrado de preparación, no una multiplicación global en cada enemigo fuera de pantalla. El turno de fauna evalúa vecinos sólo tras elegibilidad/rango; no se ha observado una retención de cámara o entidades tras las escenas recorridas.

Las métricas GL de viajes largos y el contraste de soportes comunes se archivan separadamente. No se ha validado rendimiento de teléfono físico ni satisfacción de un jugador humano de diez años.

## Verificaciones posteriores a los ajustes focales

**Retención geométrica reducida corregida.** La ampliación del ensayo añade los relés 3-2 y 3-3 de la entrada, por lo que comprueba las cinco ópticas y ambas ramas de `SunRuinsStation`. Antes: 52 comprobaciones, 10 fallos exactos (A→B y B→A de las cinco). Después, ejecución GL Compatibility X11 independiente, perfil desechable y snapshot de trabajo de física sobre c3d0104, diferencia de producción SHA-256 `114d2175715217bdbecdbd50c1d3e67f88398b4b4dcb7c5c04f0c64a20a7a15b` idéntica antes/después: **52/52, exit 0**. Cada cambio A→B emite una nueva señal `draw` (2→3); mover de regreso vuelve a invalidar, y diez cuadros estables no emiten otras señales. Retirar la piedra devuelve recorrido libre al espejo; el receptor no se concede mientras bloqueado. En el snapshot integrado `71c1fc7880661cad20d356882f984a59cceddd15` que contiene el arreglo `8408c9f`, también **52/52 a 30 y 60** headless, sin errores. Se mantiene la comprobación física por tick durante carga y cambios de una losa próxima; la reducción de sondeo sólo corresponde a la entrada quieta.

**La decoración fuera de cuadro no trabaja inútilmente.** Sonda GL normal (sin reducción) sobre Diego inmóvil en suelo real, salud 3, 90 cuadros a reloj fijo30 = 3 s simulados, estado de `beam_paths` y receptor exactamente igual de principio a fin. Márgenes horizontales de sala inflados 200px antes de clasificar como fuera del cuadro, para no confundir origen con extensión del decorado. Antes de ajuste, a1e177b, 45 señales `draw` en cada caso. Después, snapshot de trabajo de física sobre 2207836 con diferencia de producción SHA-256 `278a767e5800c3af0c2a40b3b0c7001be861396b242f2663b0de1d16fec8677d` igual al comenzar y terminar, misma GL y apoyos:

| Caso | Pie de Diego | Intervalo visible X | Sala + 200px X | Draw signals / 90 cuadros antes→después |
|---|---|---|---|---:|
| Entrada 3-1 | (4140,600) | [3458.182,4821.818] | [2455,3185] | 45→0 |
| Óptica 3-2 sin comenzar arena | (27075,600) | [26393.18,27756.82] | [27805,29075] | 45→0 |

Ambas comparaciones mantienen la traza/receptor y salud/pie exactamente iguales, salida 0. Se retiene el reloj ornamental fuera del recinto visible; esto evita regenerar comandos de dibujo, no es un recorte de colisión, orden de arena ni cálculo de cargas. El dato tampoco es un aumento de FPS medido en dispositivo.

**Cruce compacto del escarabajo corregido en el conductor, no bajando su daño.** En `71c1fc7` con la cámara revisada y el driver de contrajuego 62d0bad, el jugador simulado cruza hasta el refugio real x27912.1, sin volver al waypoint transitorio que ya atravesó. Dos ejecuciones independientes de 3-2 640×360 con contactos reales: normal30 y espejo60, ambas **47/47, exit 0, salud 3/3, impactos naturales 0, inmunidad máxima 0.000 s, 245.30 s simulados de nivel**. Las dos lecturas de Arcilón, el escarabajo y Tablizo se atraviesan sin daño. Se recogen las tres llaves, ambos guardados, los dos soles de recorrido y cristal opcional, persiste victoria y, tras cerrar, se liberan las 75 referencias vigiladas (incluye cámara y formas de suelo), queda el recuento inicial de dos nodos y cero huérfanos. Contraste con a1e177b sin la corrección: muerte reproducida por volver hacia el collider, no se borró ese ensayo desfavorable ni se modificó su vida.
