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
