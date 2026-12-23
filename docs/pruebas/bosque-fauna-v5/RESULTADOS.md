# Bosque Esmeralda · persecución continua y rápida v5

**Base reproducida:** árbol exacto del APK #433, main d2f26117. Ramón ha
descrito una nueva prueba de una versión del juego: las criaturas no le
siguen al ver a Diego, no aceleran y se paran antes de atacar. No se
atribuye a esa prueba un dispositivo ni una versión concretos.
[Especificación v5](../../specs/gameplay/01-bosque-fauna-v2.md) y
[contrato común](../../specs/gameplay/fauna-persecucion-reactiva.md).

## Diagnóstico medido y solución

En la v4, TELL ejecutaba _hold(delta) incluso al ver que Diego se alejaba:
se animaba y corregía puntería, pero el cuerpo se quedaba parado.
Las velocidades de paseo tampoco competían con marcha/carrera de Diego,
y el antiguo radio de 570 px o límite de terreno de autoría truncaban
la caza aunque el apoyo siguiera conectado. Se introduce locomoción
reactiva a velocidad diferenciada por especie/talla en ROAM, TELL y
RECOVER. Los golpes conservan el compromiso físico, alcance, daño y
espera completa; la recuperación locomotora se separa de la ofensiva.
En suelo conectado se sigue más allá del antiguo radio de casa, sin
salvar muros/fosos artificialmente. El mono sigue dentro de su rama.
Velaluz sigue la altura relativa a Diego, ajusta su rumbo y espera
distancia razonable para picar. Los avisos convergentes reservan un
turno al compromiso sin congelar el movimiento.

En la cámara 640×360 se observó otro motivo del abandono: el recorte
del perseguidor por anticipación lateral de cámara, aunque conservase
visión física. Ahora una adquisición nueva requiere cámara visible;
una criatura que ya detectó no pierde automáticamente su objetivo
cuando queda recortada temporalmente: ha de conservar LOS de terreno,
rango y altura legítimos. La caza no habilita nuevos ataques desde
fuera de cámara: se cancela/rearma el gesto cuando hace falta para
mantener legibilidad. Se preserva daño físico, no un alcance adicional.
En todos los perseguidores se calcula un límite terminal dinámico
equivalente a la reserva de salida; no se modifican perfiles históricos,
censo, IDs, arte ni geometría.

## Evidencia antes/después, mismo motor y escenas reales

Godot 4.7.2 estable oficial, física fijada expresamente a 30/60 Hz
en la suite nueva. A 60 Hz en 1280×720, el conductor pone UNA sola
vez a Diego sobre suelo físico comprobado, conserva **todo el censo**
y usa el eje normal al 100 % durante 0,85 s tras comenzar el gesto.
En cada especie la marcha medida de Diego es 210 px/s y la carrera
330 px/s. Se mide desplazamiento y velocidad REAL del cuerpo durante
TELL, no desplazamiento de proyectil ni STRIKE ni una bandera CHASE.
En base, los diez ensayos registran **0 px, 0 px/s en TELL**.

| Plaza | v5 marcha, desplazamiento / pico físico | v5 carrera, desplazamiento / pico físico |
|---|---:|---:|
| Lengüín 1-1 x8640 | 163,6 px / 291,6 px/s | 201,9 px / 305,0 px/s |
| Velaluz 1-1 x16640 | 156,8 px / 272,2 px/s | 216,8 px / 365,0 px/s |
| Bananeco 1-1 x9430 | 21,6 px / 175,3 px/s | 22,6 px / 201,6 px/s |
| Avellanín 1-2 x21100 | 164,9 px / 298,7 px/s | 212,3 px / 318,0 px/s |
| Trompiz 1-3 x29360 | 164,7 px / 270,0 px/s | 184,6 px / 270,0 px/s |

En Bananeco se dirige a Diego hacia la parte alcanzable de la rama
para medir movimiento válido, no contra el extremo físico de la copa.
Cuando Diego desciende bajo la madera y pierde LOS, el mono cancela
la salida sin inventar un lanzamiento. Los otros cuatro se acercan
siguiendo la retirada a ritmo real. Los diez casos conservan 3 corazones
durante la muestra de preparación. Los otros ensayos acreditan daño
y esquiva naturales.

**Persecución sostenida:** con carrera 330 y suelo conectado, Lengüín
1-1 x30100 y Avellanín 1-3 x14870 atraviesan el viejo límite de hogar.
La ardilla además cruza el límite de autoría antiguo de su suelo
al pasar a un tramo físicamente conectado. No se altera ni el apoyo
ni la posición de la criatura para aprobarlo:

| Plaza normal, 60 Hz | Base: avance desde hogar / tiempo visto | v5: avance / tiempo visto |
|---|---:|---:|
| Lengüín x30100 | 90,1 px / 0,98 s | 633,2 px / 2,03 s |
| Avellanín x14870 | 164,4 px / 1,38 s | 633,5 px / 2,47 s |

**Móvil 640×360, controles táctiles espejados:** el gesto de marcha
usa eje 0,94 para separar explícitamente marcha de la carrera que
el propio juego activa al superar 0,95. La velocidad efectiva de
marcha es 197,4 px/s y la carrera de eje completo 330 px/s a ambas
cadencias; se valida mínimo y máximo, no se etiqueta una carrera
como marcha. A 60 Hz los cinco avances medidos en TELL caminando
son 155/150/21/156/156 px y corriendo 202/217/23/212/185 px
(Lengüín, Velaluz, Bananeco, Avellanín, Trompiz).

En carrera compacta, Lengüín x24640 continúa 630,3/632,8 px en
2,8 s a 30/60. Permanece físicamente observado durante 40/79 pasos
de simulación recortados por cámara. Avellanín x14870 sigue
630,9/633,5 px, con 21/41 pasos recortados, y cruza el límite
artificial de su apoyo. Las aserciones exigen seguimiento adquirido
durante el recorte **y ningún nuevo TELL fuera del encuadre**.
La inversión real de Lengüín mientras prepara en normal rectifica
la nueva dirección y avanza 166,4/164,6 px a 30/60 tras el cruce,
sin ejecutar al lado antiguo. En compacto el cruce bajo Velaluz
permite comprobar el mismo contrato con ambos cuerpos legibles
(avance 36,4/20,4 px), sin que un doble salto saque del encuadre al
perseguidor terrestre.

## Conservar seguridad, no volver al paseo

En la aproximación obligatoria a cuerdas, una primera versión v5
acortaba demasiado el picado de Velaluz: en 1-2 el origen era
x+1,3 y y440,5 respecto al objetivo horizontal, frente a la v4
x+91,8 y y377,3. La primera esquiva tras compromiso perdía un
corazón. La solución no desactiva la caza: el ave busca posición
diagonal válida en orilla, con al menos 70 px horizontales y 138 px
verticales al objetivo, o se recoloca en lugar de lanzar. Se repitió
la **misma** prueba de cuerdas, sin cambiar aserciones, daño, máscaras,
reloj de lianas ni salud: 24/24 a 30/60, y los siete barrancos completos
43/43 en ambas cadencias, con toda la fauna activa. En el caso de la
ardilla bajo la rama, la caza busca un ángulo de lanzamiento elevado
físicamente libre, reculando unos pasos si acercarse la ocultaría
tras la madera; conserva el arco y su esquiva.

## Comprobaciones focales locales

| Suite | 30 | 60 |
|---|---:|---:|
| V5 persecución continua normal (física 30/60 Hz fijada) | 100/100 | 100/100 |
| V5 640×360 tacto espejo (física 30/60 Hz fijada) | 102/102 | 102/102 |
| Decisión v2: golpes/esquiva, última visión, refugio, nueva adquisición fuera de cámara | 334/334 | 334/334 |
| Lectura v3: postura, origen y compromiso físico sin ayudas predictivas | 32/32 | 32/32 |
| Lianas: espera, esquiva, transferencia, retorno y rearme | 24/24 | 24/24 |
| Siete cruces completos vivos | 43/43 | 43/43 |

En la base exacta, la nueva suite normal a 60 pasa 63/100, **37
fallos**. Estas pruebas observan el juego real por mandos simulados;
las suites antiguas fijan la cadencia del motor de prueba a 30/60
sin reclamar una medición de rendimiento. No se ha jugado en
un teléfono humano ni ejecutado la suite completa automáticamente.

Reproducir la prueba específica:

    godot --headless --path . --fixed-fps 30 --script tools/tests/test_forest_fauna_v5_pursuit.gd -- --fps=30 --compacto --espejo
    godot --headless --path . --fixed-fps 60 --script tools/tests/test_forest_fauna_v5_pursuit.gd -- --fps=60

Las líneas V5_MIDE, V5_LARGO y V5_INVERSION_TELL registran posiciones,
velocidades, muestras de visión, origen de acción, recorte de cámara,
inversión y corazones. No se cambian manualmente estados de IA ni
protecciones para aprobar las pruebas.
