# Ruinas · segunda revisión táctica

Base `f2a25b494c92c7a5039e77f40be47e929ac3af1d`. Se auditó la
composición jugable de las tres aventuras, con 25/19/20 plazas y
3/4/5 especies. No se toca Escaral, la óptica central, el catálogo,
los identificadores de colección ni los guardados. Se conservan
los sprites raster, mallas articulares y gestos originales del
estándar 0.45; sólo las señales físicas de ataque se dibujan junto
a esos rasters. El escarabajo de 3-2 conserva su plaza #5 y el
nicho óptico queda fuera de su jurisdicción.

## Diagnóstico y decisiones

| Antes | Revisión | Contrajuego |
| --- | --- | --- |
| Arcilón marcaba un círculo alrededor del héroe pero soltaba un polvo con velocidad inicial fija, sin que ese círculo representara su parábola. Se repetía el mismo soplo hasta la salida. | La vasija fija una parábola de polvo alta, con muestras de la misma integración semiimplícita y recorte contra la piedra. Variante raseante corta en 3-1 (#1 y #3, primera afianzada y práctica separada), 3-2 (#14), 3-3 (#15). | Leer el arco de caída, alejarse de su punto fijado, o saltar la trayectoria baja. No corrige rumbo después de avisar. |
| Pilastrón producía una onda bilateral que dañaba todo el intervalo llenado. | Se conserva el ejemplar grande de 116 px y los golpes originales. Una plaza mediana de 82 px en 3-2 (#11) lanza una onda frontal con forma marcada y polvo raster viajero. El frente sólo puede causar daño una vez, y se detiene en el suelo/pared real. | Saltar sobre el frente; quedarse detrás de él es seguro. No es otra criatura gigante ni otra especie. |
| Solrueda anunciaba el alcance, pero el desplazamiento dependía de aceleración y frenada del cuerpo; el carril no era necesariamente el real. El gesto y vuelta se repetían. | Los discos fijan un carril a partir de suelo físico, bordes y paredes; la rueda avanza sobre esa trayectoria, gira sobre el centro de su raster en proporción a distancia, sin rotar el collider. Un mediano histórico de 3-3 (#11, 72px) se detiene tras la ida y avisa 1,28 s antes de volver por la misma calle; la vuelta no persigue a Diego. | Esperar más allá de la marca, saltar por encima de la rueda o pisar su lomo. La vuelta no empieza hasta que termina la pausa y si se podría leer el nuevo aviso. |

Las señales siguen un criterio fijo: si el peligro aún no ha sido
avisado *legiblemente*, no empieza fuera de cámara. Una onda cuyo
aviso ya se ha visto durante ≥0,72 s continúa físicamente aunque el
salto eleve la cámara; no se esfuma y no daña con fuente/jugador
fuera de cámara. Se comprobaron los saltos con encuadre normal y
móvil. Las dos maniobras de aterrizaje de Tablizo (#4 de 3-2 y #12
de 3-3) esperan al apoyo estable de Diego y no golpean mientras
está físicamente encima de la plataforma móvil. Los otros
Tablizos conservan su rayo fijado original. En encuentros cercanos
se amplía el turno si dos alcances se cruzan en el mismo
aterrizaje de Diego, sin añadir inmunidad a las ondas visibles.

Se conserva el censo por índice. La nueva definición de las
repisas de 3-1 cambia la cota de apoyo de dos Dunizcos (#8 x17860
a y450; #14 x33945 a y520). El ajuste por índice sólo se activa
cuando la repisa real existe en la definición compuesta, recorta
la patrulla al apoyo y conserva x. No se alteran las plazas de
la primera entrada, los tres claros ni las llaves.

## Evidencia focal previa a integrar las sustituciones de ruta

`test_ruins_tactical_routes.gd` carga las escenas del selector y
aísla únicamente otros actores para medir cada golpe. Diego
conserva su máscara y la salud real; pruebas de ruta viva aparte.
**35/35 a 30 y 60 imágenes/s en 1280×720 y 1200×540**. Se observa
un corazón de daño al ignorar cada aviso, no daño al atravesarlo
correctamente.

- Arcilón: arco alto 62,7 px y raseante 9,3 px. El proyectil siguió
  sus muestras de aviso con 0,00 px de desviación (48 y 26
  muestras hasta impacto). Alejarse del alto y saltar el raso
  conservan tres vidas.
- Pilastrón: frente 148 px, 44 muestras desviación 0,00 px; en el
  ensayo compacto y normal Diego termina de pie detrás del frente,
  vida 3/3, mientras el cuerpo sigue su reloj de avance.
- Solrueda: ida y regreso 48 muestras cada uno, desviación
  0,00 px; retirarse al otro lado de la marca deja leer y esquivar
  ambos ataques. Un salto adicional sobre la rueda puede pisarla y
  conserva tres vidas, sin exigir otro salto si ya fue derrotada.

Los resultados sintéticos no son una medida de habilidad o
dificultad de un niño. Queda la prueba en móvil físico.

### Revisión con las seis rutas físicas integradas

`test_ruins_landing_guards.gd` se ejecutó sobre `1273ae7`, después
de corregir un error de tipo de los puntos de accionamiento en
el dibujo de arena detectado durante estos recorridos. **18/18**
a 30 y 60 imágenes/s en normal y compacto, sin errores de script.

- Los Dunizcos #8/#14 siguen apoyados en la repisa real en 3-1:
  el raycast de suelo comprueba origen y dos extremos. No se
  modificaron identificadores ni x, sólo la cota y los límites.
- Se embarca por gravedad encima de las dos losas físicas de 3-2
  y 3-3; con toda la fauna activa y Diego sin protección artificial,
  llega a más de 200px del embarque y pasa junto al Tablizo durante
  92/91 muestras sin un golpe inevitable. En un segundo escenario
  cae sobre un apoyo fijo, comprueba los 0,35s de estabilidad
  mínimos y después sí aparece el aviso de rayo: no se le ha dado
  inmunidad ni se ha eliminado el enemigo.
- En la calle de la rueda mediana de 3-3 se observa la rueda y el
  Tablizo próximo, cuyos alcances ven al mismo jugador durante
  136/137 ticks con centros distantes hasta 436px. Cero avisos o
  golpes simultáneos en el intervalo común; las amenazas siguen
  siendo activas.

Los tests históricos de fauna y reparto conservan sus contratos
en el candidato integrado: 6457/6457 (250 emplazamientos) y
333/333 a 30/60 imágenes/s, respectivamente. Entradas 389/389 a
60; a 30 quedan los seis fallos históricos de otros mundos,
ninguno de Ruinas. No se han debilitado sus aserciones.

### Contrajuego con controles táctiles no perfectos

`test_ruins_dust_touch.gd`, **8/8** a 30 y 60 imágenes/s en normal
y compacto, reproduce la amenaza de la vasija alta #16 cerca de
x2689 de 3-2. Las 19 plazas permanecen activas, la máscara es 5,
no se altera la trayectoria ni se prolonga la inmunidad del jugador.
Se espera hasta que restan únicamente 0,18 s de aviso; el toque en
la zona de movimiento se desvía (18, 9) px y el arrastre sólo alcanza
el 85 % del radio. Diego se retira 151,3px, sigue en suelo, y cuando
el disparo ya se ha ejecutado reanuda el paso 85,1px; termina con
3/3 vidas. Mismo resultado para mandos normales y espejados, con
movimiento reducido en estos últimos. Así se comprueba que no es
necesario una precisión táctil perfecta ni adivinar una amenaza.

La primera inspección real del golpe de Pilastrón detectó que el
polen amarillo del atlas podía parecer una ficha coleccionable.
Se reutiliza la nube de tierra del atlas `fx.webp`, con una pequeña
estela terrosa y cresta opaca en el centro físico; no cambia el
collider, reloj o alcance. No se añaden procesos ni partículeros.

## Segunda pasada: las cinco especies y sus apoyos

Se revisaron las tres especies restantes en escenas reales partiendo
del árbol integrado `b82553e` (incluye las repisas y los cristales de
las nuevas rutas). No se aumentan censo, alturas, daño ni alcance de
las columnas, ni se cambian plazas de fauna. Escaral permanece intacto.

| Especie | Comprobación y decisión | Respuesta accesible |
| --- | --- | --- |
| Dunizco terrestre | El anterior aviso era un semiarco radio29 alrededor del cuerpo, pero el animal viajaba 116,5px y subía 43,17px. Ahora señala un arco comprometido de 118,44px (mismo alcance del salto), ápice43,17 y pie en el apoyo. Comprueba la caja entera ante dinteles, conserva margen de ambos pies y no corrige rumbo ni se teletransporta en el aire. El aviso ordinario dura ≥0,98s. Contacto comprobado con el cuerpo real, sin agrandar su collider ni el sensor de pisotón. | Retroceder fuera de la curva hasta que aterrice, pasar durante descanso o pisarlo desde arriba. |
| Tablizo | Se verificaron #5/#9/#11 de 3-1 a ambos lados: rayo de 19–20 muestras, desviación 0,00px; un corazón al ignorar y ninguno al salir. Ya detiene vuelo y fija el rayo, por ello no se altera su ataque ni arte. Los dos guardias de losas siguen esperando el desembarco. | Salir de la línea fijada antes del destello; esperar su pausa o buscar apoyo estable. |
| Pilastrón | El gigante histórico #3 de 3-2 ya golpeaba los 282px de suelo bilateral, pero avisaba con gran arco superior y mostraba polen amarillo. Ahora gigante y ordinario dibujan dos franjas reales, recortadas por apoyos, con polvo de tierra del atlas; mantienen alcance, tiempo (0,45s), cuerpo, pisotón y daño del original. El mediano #11 conserva su distinta onda frontal, con pisotón de 66px y cuerpo de 60×74px; el raster y el collider crecen juntos. | Saltar ambas ondas de suelo, no confundir con el frontal que deja atrás una franja segura. |
| Arcilón | Parábolas alta/rasante comprometidas y contrajuego táctil comprobado. | Salir del sitio de caída del polvo alto; un salto sobre el raso. |
| Solrueda | Rueda y regreso sobre carril real, parada y segundo aviso. | Esperar fuera del carril o saltar; no persigue durante la vuelta. |

`test_ruins_remaining_fauna.gd` carga las escenas del selector y aísla
otras faunas sólo en bancos de medida; incluye además el Dunizco #8 de
la cornisa (25 plazas activas y colisiones originales). **34/34** a
30/60 normal y compacto, y las mismas 34/34 en compacto con movimiento
reducido (`SUPER_DIEGO_RUINS_FAUNA_REDUCED=1`). El salto real tiene 41 muestras, 0,00
px de error respecto al aviso, aterriza antes de recuperarse y la sombra
de contacto se apaga en el ápice (alfa0,00). Permanecer en el contacto
real cuesta un corazón; retirarse al ver la curva conserva 3. En la
cornisa se comprueban tres rayos debajo del cuerpo y se retrocede
17725→17641,7px sin caer; el animal vuelve a tocar piedra a ≤2px de la
llegada fijada. El gigante conserva ambos frentes comprometidos (28
muestras, 0,00px de desviación) y exactamente un corazón al ignorarlo;
salto clásico evita la onda. La pausa congela tanto el aviso como el
vuelo real y los dos frentes activos. Si se retira la cámara antes de
leer el aviso completo no nace un salto ni un rayo; si ya se leyó, el
salto aterriza y la onda concluye físicamente, pero no hacen daño con
la fuente fuera de cámara. El
Pilastrón normal de la repisa muestra ambos extremos sobre piedra.

La menor separación del cristal de estas especies es 640,5px con la
variante escarabajo (el nicho sigue fuera de su jurisdicción); Tablizo
≥1218px, zorro común y columna a más de 2000px del
cristal. No invade los premios nuevos.

Para reducir repeticiones de la pista, el escarabajo explica en una
frase sólo su primer anuncio legible por escena; las reapariciones en
farol conservan el aviso visual de ≥1,25s sin repetir texto. La guía
contextual en pausa sigue disponible. `test_ruins_fauna` ahora 38/38
a30/60 normal+compacto, incorpora las tres comprobaciones de esa pista.


## Lectura en carrera, entradas y tótem

No basta con suspender a Diego en un lugar ideal. La nueva sonda
`test_ruins_fast_warning_readability.gd` mueve el dedo real del mando
clásico por los bancos de las escenas de selector. Todos los enemigos
permanecen activos. Tanto en 640×360 como en 1280×720, y a 30 o 60 FPS
simulados, **70/70** (mandos normales y su espejo con movimiento
reducido incluidos en cada ejecución). Exige al menos 280 px/s en el
inicio de aviso al correr; se midieron 330 px/s. Se comprueba cada
punto del aviso al empezar y durante ocho pasos físicos de reacción
antes de invertir el gesto, fuera del rectángulo real de Acción y
Salto. Las muestras quedan íntegramente visibles: zorro 29/29, rayo
2/2 (segmento), polvo alto 64/64, polvo raso 43/43, doble onda 3/3
(origen y extremos), rueda 2/2. Al reaccionar tarde (27–44px de avance)
y retroceder 116–120px aprox., Diego conserva 3/3 vidas y el rumbo del
ataque comprometido no cambia.

La primera aparición de zorro y rueda (`arena`) se comprobó aparte:
se ve la salida a 330 px/s, el cuerpo termina de emerger fuera de
Diego y se activa su gracia ≥0,25s. Si se detiene contra el cuerpo
visible antes del aviso de ataque no pierde una vida. Acortar esa
protección o hacer desaparecer la colisión habría sido incorrecto.
Retrocediendo con el mismo control y esperando la recuperación real
(incluida la vuelta de la rueda) se puede entrar otra vez a 330 px/s:
ambos anuncian entonces con tiempo y se esquivan. No se fuerza el
estado TELL ni se recoloca ningún enemigo.

El examen de la captura de reaproximación encontró un defecto
visual del tótem de secreto: `z_index=4` relativo a la sala podía
ocultar COMPLETAMENTE al héroe y parte de la curva del Dunizco #6.
Sólo para Ruinas la estela dibuja a profundidad absoluta −1, delante
del fondo y por detrás de Diego, la fauna y sus avisos. Mismo atlas,
recorte, altura, coordenadas, premios, sensor y secreto; sin variar
transparencia, física ni introducir nuevas animaciones. Se verificó
el solape real del pecho de Diego **y** los puntos de la curva dentro
del rectángulo de la estela, ahora ambos por delante. El contraste
GL de esa maniobra pasó 26/26 a 640 y 1280 (incluidas las seis
capturas de cada sesión) y permite ver el marcador sin perder al
personaje. `test_ruins_totem_layering.gd` carga las 24 aventuras:
**42/42** a30/60; los otros siete mundos conservan exactamente su
capa relativa 4, atlas/recorte y posiciones de los tótems físicos del
secreto. Se conservan 2/3/3/3/3/3/3/3 marcadores en los ocho mundos. La comparación de alcance de la campaña
`test_ruins_revision_scope.gd` pasa **407/407** a30/60, y
`test_campaign_secrets.gd` pasa **147/147** a30/60, incluida la
obtención y persistencia de recompensas; no cambia un secreto ni un
ID de misión.

## Evidencia visual curada, no recreaciones

Los paneles contienen fotogramas reales de Godot 4.7.2 Compatibility
(software Mesa/llvmpipe), con la misma plaza de fauna y posición
inicial focal; toda la fauna activa. No se han generado imágenes del
juego con un modelo ni se ha reconstruido la interfaz. Las cabeceras
quedan **fuera** de las capturas; las comparativas reducen sólo el
tamaño de visualización cuando se reúnen paneles. Las copias grises
son conversión diagnóstica de los fotogramas, no un filtro del juego.
La base es `f2a25b4` (8 capturas reales); las revisiones generales se
renderizaron en `c3d0104` (13/13), después de la corrección de cámara
que mantiene suelo firme visible en el salto; el contraste exacto del
tótem usa `c3d0104` antes y después únicamente `623785f`. La entrada y
algunos fotogramas reducidos proceden de `292c69d` (13/13 a1280 y
13/13 a640, 88/88 en la sesión GL de velocidad con capturas); no
alteran sus ataques las correcciones posteriores. Las dos parábolas
en carrera del panel gris se capturaron en el candidato con el tótem
corregido. Las fuentes sin agrupar se conservan en QA local.

| Panel | Fotogramas y criterio |
| --- | --- |
| [Arcilón, parábolas](../ruinas-v2/fauna/arcilon-parabolas.webp) | Base frente a revisión, raso arriba y alto abajo. No señalar un círculo ficticio de destino desconectado del proyectil. |
| [Dunizco, salto](../ruinas-v2/fauna/dunizco-salto.webp) | Base, aviso del recorrido real y salto en el aire (sin sombra pegada al pie). |
| [Pilastrón, ondas](../ruinas-v2/fauna/pilastron-ondas.webp) | Arco antiguo, aviso bilateral real, doble onda gigante y frente del ejemplar mediano. Suelo operativo visible mientras Diego salta. |
| [Solrueda, ida y vuelta](../ruinas-v2/fauna/solrueda-carril-retorno.webp) | Base, carril y fin fijo, giro sobre centro y nuevo aviso de retorno. |
| [Tablizo, rayo](../ruinas-v2/fauna/tablizo-rayo.webp) | Se conserva su aviso oblicuo y se muestra el rayo ejecutado mientras Diego sale de la trayectoria. |
| [Lectura gris reducida 640](../ruinas-v2/fauna/lectura-640-gris.webp) | Seis fotogramas capturados con mandos espejados y movimiento reducido: dos formas de polvo, salto, franja bilateral, rayo y carril. Se prueba que las formas se distinguen sin depender del color; los controles no cubren la trayectoria medida. |
| [Entrada desde carrera](../ruinas-v2/fauna/entrada-640-reducido.webp) | Arena del zorro y de la rueda mientras Diego avanza, antes de consolidar el cuerpo. |
| [Tótem 640 antes/después](../ruinas-v2/fauna/totem-640.webp) | Mismo instante de reaproximación con movimiento reducido y espejo, cuerpo oculto frente a cuerpo visible. |
| [Tótem 1280 antes/después](../ruinas-v2/fauna/totem-1280.webp) | Contraste a tamaño normal en el mismo sitio/gesto, sin recortar el juego. |

Reproducción desde la raíz del proyecto (Godot oficial, directorio
`CAPTURAS` existente, sesión gráfica Compatibility):

```sh
SUPER_DIEGO_RUINS_TACTICS_CAPTURE="$CAPTURAS" godot --path . \
  --rendering-method gl_compatibility --audio-driver Dummy \
  --resolution 1280x720 --fixed-fps 60 \
  -s res://tools/tests/capture_ruins_tactics.gd
SUPER_DIEGO_RUINS_TACTICS_CAPTURE="$CAPTURAS" \
SUPER_DIEGO_RUINS_TACTICS_CAPTURE_COMPACT=1 godot --path . \
  --rendering-method gl_compatibility --audio-driver Dummy \
  --resolution 640x360 --fixed-fps 60 \
  -s res://tools/tests/capture_ruins_tactics.gd
SUPER_DIEGO_RUINS_FAST_CAPTURE="$CAPTURAS" \
SUPER_DIEGO_RUINS_FAST_CAPTURE_ONSET=1 godot --path . \
  --rendering-method gl_compatibility --audio-driver Dummy \
  --resolution 640x360 --fixed-fps 60 \
  -s res://tools/tests/test_ruins_fast_warning_readability.gd
```

Para repetir el panel del tótem basta `SUPER_DIEGO_RUINS_FAST_CASE=zorro`
con la sonda anterior; `SUPER_DIEGO_RUINS_FAST_NORMAL=1` usa el encuadre
1280×720. El guion de captura táctica funciona también en la copia
exacta de la base; al ejecutarlo en la base no se cambian actores/arte,
sólo se copia este archivo diagnóstico. Normalmente se esperan 8
capturas de base y 13 de revisión. No son pruebas en un teléfono
físico ni una medición de rendimiento mediante `--fixed-fps`.

Regresión de todas las especies: bioma 6457/6457, reparto 333/333,
encuentros 155/155 y gran formato 62/62 a ambos ritmos. A60, además,
combate genérico 207/207, persecución 64/64 y entradas 389/389. A30,
las suites genéricas de combate/persecución tienen 28 y 7 fallos
idénticos (diff de todas las líneas de fallo vacío) en la base exacta
`f2a25b4`; entradas conserva seis fallos históricos de otros mundos.
No se han cambiado esas aserciones. No se atribuyen al cambio local.
