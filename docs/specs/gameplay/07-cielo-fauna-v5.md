# 7 · Islas del Cielo — fauna reactiva v5

## Encargo, referencia y límites

Revisión de las tres aventuras, desde main 1abda893 (árbol de trabajo 4754aad).
Complementa [07-cielo](07-cielo.md), [persecución reactiva v5](fauna-persecucion-reactiva.md)
y [dirección artística](../../PROMPT_REMASTER_DEFINITIVA.md), §§6, 9, 10,
15, 19, 20. No sustituye a Alisol, el curso aéreo ni su cámara de llegada.

En la versión de referencia la patrulla aérea oscila alrededor de su origen;
la terrestre recorre A/B. El aviso fija rumbo y curva antes de la suelta y
congela el cuerpo; no se adapta si Diego sigue planeando. La cámara puede
cancelarlo aunque persista visión. El carril futuro dibujado y el signo de
detección sobran: los gestos del personaje y la física dan información suficiente.

## Comportamiento por especie

| Especie | Caza (px/s objetivo; patrulla original) | Preparación natural, compromiso y evasión |
|---|---:|---|
| Cometín | 370; 114 | Al mover sus alas busca diagonal al lado del Diego observado, ajusta el descenso sin subir por encima de la altura de adquisición. Morro y alas se inclinan; sólo al salir se fija una diagonal descendente limitada por el espacio real, sin curva dibujada ni corrección posterior. Sigue caza al salir del picado. Deja vía baja/alta y nunca bloquea aterrizaje. |
| Nubalto | 350; 109 | Orejas y patas impulsan una caza terrestre sobre la misma isla; orienta y prepara mientras avanza. Salto físico con origen y lado actual; el sentido se fija al despegar, recupera apoyo y sigue si lo ve. |
| Giravela | 380; 107 | Pie y vela aceleran sobre terreno, giran al cambiar Diego de sentido. Inclinación de vela antes de carrera recta; la carrera no gira, se frena en límite real del muelle. |
| Trompaviento | 305; 85 | Camina más deprisa para situar su fuelle a distancia, sin salirse de la plataforma. Hincha y orienta la boca al carril horizontal del héroe observado; suelta ráfaga recta desde el cuerpo real, sin apuntar detrás. Si no tiene carril al soltar, continúa acechando. |
| Paracaidita | 345; 76 | Se recoloca lateralmente y si procede desciende hacia el héroe observado; recoge pies/tirantes y pliega canopia al caer. Compromete una caída vertical sólo si existe carril de intercepción actual. Vuelve a abrir la tela y puede recuperar su cota de salida con velocidad física, nunca superar la de adquisición mientras dure el encuentro. |

Los objetivos son velocidad de locomoción, no teletransporte; curva de aceleración,
frenada y separación táctica evitan atravesar al jugador. La marcha y carrera
del héroe (210/330) sirven de referencia. Se conservan altura, alcance y variantes
medianas del raster aprobado: no se obtiene una criatura más rápida estirándola
ni modificando el daño, las plazas o el tamaño del sensor. Durante la aproximación
y el rearme sólo el apoyo o una barrera real limita el avance. Se observa a Diego,
no una predicción de sus pulsaciones; si se oculta, no se actualiza su posición
y se investiga brevemente el último punto.

### Límites físicos y paso justo

- Las criaturas terrestres conservan el banco real de nacimiento, reservando
  el labio de despegue y aterrizaje. No persiguen a través del abismo. Para
  atacar a quien llega desde el aire deben esperar al menos 0,38 s después
  del contacto de Diego con apoyo estable.
- Las criaturas aéreas cazan en el espacio de su travesía real, no en la
  estrecha banda A/B, ni en zonas de llegada, recuperación, corrientes
  especiales, refugios/portones. Reservar franja vertical y ambos bordes;
  el barrido del cuerpo real recorta la maniobra ante la roca.
- Mantener la percepción con distancia y línea física aunque un recorte
  transitorio de cámara o su anticipación de llegada saque al perseguidor
  del cuadro. Para atacar, origen, gesto y contacto deben ser visibles;
  nunca dañar desde fuera. Mantener el arbitraje local de turnos.
- Ataques de cuerpo limitados a la maniobra que inicia; un solo impacto
  por ejecución. Los vuelos dejan espacio para pasar sin derrotarlos.
  Conservar la pausa, reaparición de nubes, refugios, y pisotón/arrojadizos.

### 7-2: guardia de vela (excepción ambiental)

El Cometín asociado al ciclo de una vela no invade su cubierta ni caza de
una estación a otra. Sigue siendo un encuentro guionado, activado por
la tensión real de la tela y no por un icono de detección. La dirección del
cruce depende físicamente del carril de la vela, no de la posición futura
de Diego. Comprometer el arco sólo al salir; no dibujar la trayectoria.
El aviso nace de la propia caída/gesto y de la tela que se tensa. El centro
de la vela conserva el descanso y la elección de esperar dos o más ciclos;
los bordes conservan la decisión de salida. No hay ataque invisible.

## Tres aventuras y aceptación

7-1 enseña sustentación/aterrizaje sin fauna y luego Cometín, Nubalto y
Paracaidita. 7-2 mantiene sus tres estaciones y añade Giravela; 7-3 añade
Trompaviento y conserva los refugios y frentes. El nuevo comportamiento no
añade enemigos ni modifica el itinerario de llaves, faroles, secretos,
recorridos alternativos, portones, HUD, controles ni boss.

Pruebas focales a 30 y 60 pasos físicos reales, normal y compacto, con
marcha/carrera a entrada máxima en las plazas existentes: registrar
desplazamiento, velocidad, seguimiento TELL y rearme, giro, bloqueo real,
pérdida de visión, compromiso y contrajuego. Verificar los cinco perfiles
en las escenas de aventura, además de guardias de vela, aterrizaje sin daño
inesperado, reserva de apoyos y pausa. Una prueba de curva fijada antes de
la preparación resulta incompatible con v5: cambiarla por evidencia de
adaptación durante preparación y curva inmutable tras compromiso.
La suite completa sigue siendo manual. No presentar frecuencia fija como
medición de rendimiento ni prueba de un teléfono.

Evidencia local: [pruebas y resultados](../../pruebas/cielo-fauna-v5/RESULTADOS.md).


## Revisión de ritmo ofensivo (23-12-2026)

Ramón pide reducir el tiempo de carga de los enemigos, no aumentar daño,
eliminar contrajuego o recuperar las flechas predictivas. Cielo hereda
el contrato común revisado: 66% de la preparación anterior en fauna
normal y 72% en ejemplares grandes, con suelo de legibilidad por
anatomía, práctica y cruce. Las especies terrestres siguen ese perfil.
El mínimo aéreo de 0,94 s se transforma con el mismo helper (en vez
de volver a imponer el mínimo histórico después de reducirlo). La
tensión de los tres Cometines de vela dispara el gesto como antes,
con la cubierta central segura y su ciclo físico de 1,15 s intacto.
El picado/caída ya comprometidos y la gracia de aterrizaje de 0,38 s,
los sensores de talla, el alcance, el rearme y la regla de un golpe
no cambian. Mientras Diego sea visible el cuerpo aún caza durante la
preparación; si falta carril físicamente viable, la preparación se
revisa y no se fuerza un golpe por reloj. Medir a 30/60 normal/compacto
el inicio real hasta el compromiso, el avance de los cinco perfiles
a mando completo, la recuperación, la maniobra de vela y la ruta con
fauna viva.

Evidencia de esta revisión: [contraste de duración](../../pruebas/cielo-carga-v6/RESULTADOS.md).

## Revisión de altura del combate aéreo

El jugador debe poder superar al volador y atacarlo desde arriba. Cometín
y Paracaidita fijan una cota superior al adquirir visión; durante la
persecución observan los cambios de posición, pero el salto, planeo o
cambio de cota de Diego no elevan ese techo ni provocan remontada tras
un descenso. La limitación afecta al
objetivo de vuelo y al desplazamiento físico (incluida la inercia) durante
aproximación, preparación, compromiso y rearme. Pueden descender y
durante el rearme sólo recuperar hasta la cota de salida, nunca por encima
de la cota fijada, con sus colisiones y velocidad normales;
no se congela la persecución lateral ni se modifica el pisotón. Tras
terminar la investigación y regresar a la patrulla natural, una nueva
adquisición puede fijar una cota correspondiente a ese encuentro.

El cruce ambiental de los tres Cometines de vela se mantiene: su ruta
descendente y retorno al punto propio no dependen de la altura de Diego.
No se amplía la zona de caza ni se invade un refugio, corriente o banco de
aterrizaje. Nubalto, Giravela y Trompaviento conservan sus movimientos de
suelo, incluidos sus saltos de ataque. Verificar a 30/60 Hz el ascenso real
del héroe y la cota alcanzada del cuerpo enemigo, la persecución lateral,
la recuperación y el contacto de pisotón con sensor existente; conservar
la lectura natural del gesto y la duración abreviada de v6.

Evidencia: [salto, cota y pisotones reales](../../pruebas/cielo-carga-v6/ALTURA.md).


## Propuesta V8 de caída desde las nubes

[Islas de nube y Nimbón](07-cielo-islas-nube-v8.md) propone una nueva variante física de la familia Paracaidita; no rompe el censo 3/4/5 ni sustituye sus perfiles existentes. Mantiene V5/V6/V7, con caída comprometida, recuperación, lectura visible y posibilidad de pisotón. Pendiente de aprobación e implementación.

- [Cielo V9 · Daño efectivo, rutas alternativas y corrientes](07-cielo-maniobras-rutas-v9.md#5-contrato-de-daño-de-los-malvados): contacto visible y barrido físico, pérdida efectiva de un corazón ante golpe válido, negativos de esquiva/protección y una sola aplicación por ataque.

**Actualización 24/12/2026:** [V8 · margen de reacción equilibrado](fauna-carga-equilibrada-v8.md) prevalece en la duración de preparación. Persecución, anatomía, cota física y ataque comprometido permanecen.
