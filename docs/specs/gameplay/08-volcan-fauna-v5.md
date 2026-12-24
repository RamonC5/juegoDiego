# Volcán de Obsidiana · Fauna reactiva v5

Contrato: [persecución reactiva común](fauna-persecucion-reactiva.md), [jugabilidad del Volcán](08-volcan.md) y [dirección artística de remasterización](../../PROMPT_REMASTER_DEFINITIVA.md). Se aplica a las tres aventuras normales; no modifica Calderón, los recursos, la lava, los puentes ni la identidad de las criaturas.

## Diagnóstico y objetivo

En el árbol de main 1abda893, con Diego avanzando mediante el control a intensidad 1, la preparación de Forjillo, Carbonujo, Cenizal, Magmalandra y Obsidionte interrumpe la locomoción: a 60 Hz en 0,60 s Diego recorre 116/172 px (marcha/carrera), mientras el adversario permanece inmóvil o resbala unos 0–12 px por la inercia residual. No es una persecución útil. El rango de paseo no representa una pared.

Tras adquirir a Diego, las criaturas deben seguirlo con los ojos y los pies/alas, acelerar de manera visible y cambiar de dirección por su posición física. Mantienen la persecución durante preparación y rearme, no solo el giro de la cabeza. Recalcular distancia, lado y altura antes de soltar un ataque. Frenar cuando falte apoyo, haya un muro auténtico, esté en el alcance propio o se pierda de vista a Diego (memoria corta, regreso físico). Un recorte breve de cámara no borra una persecución adquirida con visión física. No iniciar ni dañar sin legibilidad en cámara. No exclamaciones, dianas de destino, líneas de trayectoria futura ni texto táctico superpuesto. Las animaciones de ataque, placas, alas, horno y mandíbula anuncian lo que está ocurriendo.

## Cinco especies (velocidades objetivo máximas, px/s)

| Especie | Paseo original | Caza | Conducta comprometida |
|---|---:|---:|---|
| Carbonujo | 90 | 285 (250 gigante) | Al acercarse encorva placas y da ondas bajas que terminan en la orilla del apoyo. El gigante se enrolla y rueda en la dirección comprometida; sin seguir mágicamente en la rodada. |
| Forjillo | 81 | 300 | Orienta el horno y avanza mientras prepara la escoria; lanza desde la abertura visible con arco corto ajustado al dato final, sin modificar gravedad, alcance físico máximo, vida del proyectil ni daño. |
| Cenizal | 97 | 380 | Vuela hacia la cota y lado de Diego; puede sobrevolar lava en el aire. Suelta un abanico de tres chispas desde el cuerpo orientado con dirección ajustada al último dato; después no son teledirigidas. |
| Magmalandra | 113 | 350 | Corre sobre apoyo y estira mandíbula; lengua anclada al hocico, se extiende y recoge hacia el lado elegido; el suelo determina el alcance del cuerpo, la geometría visible el de la lengua; contacto con la cápsula física real de Diego (no solo el punto alto del tronco), de manera que golpear sus piernas con la lengua baja funciona y saltar la evita. |
| Obsidionte | 78 | 270 (235 balancín) | Se aproxima y eriza vidrio. El que habita el balancín conserva su masa y el contacto auténtico; recorre únicamente su propio tablero y sus púas siguen la inclinación física. No persigue a través de la repisa de rescate situada debajo. |

El paseo de reposo y las ventanas originales de daño, resistencia, vulnerabilidad y enfriamiento permanecen. La aceleración superficial y el vuelo responden al objetivo, no a una sinusoide sobre A/B. Una carrera de 330 px/s puede superar a los animales pesados, pero no obliga al enemigo a abandonar inmediatamente la caza. Mantener el censo 13/14/12 y progresión 3/4/5 especies de las plazas existentes.

## Escenario y justicia

- Ninguna criatura terrestre inventa apoyo, cruza lava a pie, atraviesa colisión ni cae por seguir un objetivo más allá de un banco sin salida. Los proyectiles y ondas no atraviesan roca. Cenizal es el único de esta fauna que puede navegar por el aire.
- El Obsidionte especial de 8-3 debe seguir aportando par al balancín mediante el contacto del collider; no alterar masa, eje, vapor, válvulas, cadenas ni ruta de rescate. Cuando se sumerge el tablero, se oculta y no ataca. La recuperación inferior no es un objetivo suyo.
- Faroles, refugios/seguridad de entrada y zona del portón se preservan. No crear un golpe invisible, sorpresa de aparición ni dos amenazas coordinadas sin ventana de evasión.
- Las tres llaves, dos faroles, tres claros y acceso al jefe continúan intactos. Sin modificación de texturas, siluetas ni tamaños aprobados; los sockets corresponden a la geometría pintada de la pose real.

## Verificación focal

Controles a 1.0, marcha y carrera, en las tres escenas reales a física de 30/60 Hz y tamaño normal/compacto: medir desplazamiento del jugador y enemigo durante preparación, velocidad respecto al paseo, inversión de lado, seguimiento tras recorte, pérdida de visión, fin de persecución y rearme; confirmar compromiso sin homing, anatomía, orillas reales y tablero. Probar también el circuito de balancines y lava. Con todo el censo activo, validar accesos y salidas de los tres cruces; el rebote natural del Obsidionte no debe invalidar el aterrizaje y, ante una inclinación mayor de 20°, debe seguir siendo viable saltar temprano a un apoyo real. Diferenciar automatización local, emulador y dispositivo físico; no interpretar la ausencia de fallos en una simulación como garantía de acabado o prueba humana.

Evidencia local: [pruebas y resultados](../../pruebas/volcan-fauna-v5/RESULTADOS.md).

## V6 · carga ofensiva acelerada

[Contrato V6 común](fauna-carga-rapida-v6.md). Carbonujo, Forjillo,
Cenizal, Magmalandra y Obsidionte preparan con mayor rapidez; los
gigantes/pesados conservan un margen coherente con tamaño y gesto.
Comprobar emisión real a 30/60; ninguna reducción autoriza atravesar
la lava, cortar las cadenas, desplazar el guardián de tablero ni atacar
la repisa inferior. Se mantiene la caza durante preparación y el
compromiso físico de lengua, escoria y ondas.

## V7 · Altura de Cenizal alcanzable

En cuanto adquiere visión, Cenizal conserva como techo su cota física inicial. Mientras mantiene visión o memoria, no asciende al saltar Diego ni al preparar chispas; puede bajar y perseguir lateralmente a velocidad V6. La aproximación sobre tierra busca unos 68 px por encima de los pies de Diego, dejando una oportunidad de pisotón o ataque con objeto mediante saltos normales de control clásico. Durante recuperación solo puede regresar a la altura de despegue, nunca superarla ni volver a subir para esquivar. Si el techo de combate no permite franquear un cauce sobre la lava, se detiene antes del borde real; no atraviesa el magma ni las plataformas. Tras pérdida real de visión y retorno al territorio, recupera su patrulla aérea de autoría. Se conservan las chispas, tiempos V6, puentes y guardián. Validar salto real, techo medido, persecución horizontal y derrota con física, también en móvil compacto.

**Actualización 24/12/2026:** [V8 · margen de reacción equilibrado](fauna-carga-equilibrada-v8.md) prevalece en la duración de preparación. Persecución, anatomía, cota física y ataque comprometido permanecen.
