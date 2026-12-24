# 6 · Fauna del Pantano de Raíces — caza en terreno vivo (v5)

Complemento independiente a [06-pantano.md](06-pantano.md), conforme a
[persecución reactiva v5](fauna-persecucion-reactiva.md) y
[la remasterización, §10](../../PROMPT_REMASTER_DEFINITIVA.md).
No sustituye la aventura de balsas y mareas ni el encuentro con Manglón.

## Auditoría y alcance

- Las escenas de autoría mantienen las plazas Lodolapo, Turbiona y
  Nenúflig (6-1), Raizanco (6-2) y Cascarisco (6-3), incluidas las plazas acuáticas ya integradas
  anteriormente. El censo físico vigente y sus índices son la fuente
  autorizada: 23/27/25 plazas, tres/cuatro/cinco especies del reparto.
  Mantener las variaciones de talla y plazas especiales existentes.
- El motor anterior detenía el cuerpo en TELL, regresaba al origen al
  recuperarse y congelaba la puntería desde el comienzo del gesto.
  Los marcadores de destino, flechas y arcos sumergidos convertían la
  agresión de Turbiona en un itinerario explicado. Esta revisión no
  añade textos de descubrimiento ni de ataque.
- Conservar los raster articulados aprobados (patas, papada, raíces,
  alas de hoja, aletas y pinzas); el gesto nace de esas articulaciones
  y de la superficie física, no del estiramiento de un sprite.
  Mantener tamaño, daño, pisotón, IDs, 100 opcionales máximo, llaves,
  faroles y recuperación. Sin cambios globales de controles o cámara.

## Cinco conductas diferenciadas

| Especie | Caza con LOS | Compromiso | Escape |
|---|---|---|---|
| Lodolapo | Carrera anfibia en suelo conectado, 300 px/s (265 mediano), acelera y sigue mientras infla papada. En 6-2 el ejemplar enterrado permanece anclado al vado; no finge caminar sobre agua. | Lengua a partir de la boca en dirección actual, recogiéndose. Nada de lengua flotante ni trayectoria anunciada. El anclado no emerge con pleamar, encima de la raíz o solapado con Diego. | Cambiar de lado antes de que suelte, saltar/retirarse después. |
| Raizanco | Paso pesado 280 px/s (240 grande), arrastre de raíces y frenada antes de un borde. | Afianza las raíces y produce pisotón a ambos lados con alcance real; nunca aumenta HP para simular peligro de talla. | Salto temporal; reapertura mientras recoge raíces. |
| Nenúflig | Vuelo 350 px/s; abandona órbita y corrige lateralmente, incluso al preparar ráfaga. No asciende por encima de su altura de adquisición al perseguir un salto de Diego. | Orientación a Diego en el último instante; corriente visible sólo al salir de las alas. | Esquiva vertical o lateral después de suelta, sin giro mágico del proyectil. El salto y doble salto de Diego pueden alcanzarle con el sensor de pisotón real. |
| Turbiona | Nado 335 px/s dentro del canal, siguiendo profundidad y última posición. Nunca persigue por tierra ni golpea desde debajo de una cubierta. En 6-3 sólo la variante existente salta durante travesía real; acompaña por delante al tronco móvil, no se coloca bajo quien embarca. | Cola y burbujas localizadas se desplazan con el pez; torpedo sumergido o salto físico. La potencia y el arco se comprometen al salir con la velocidad actual del tronco, y se cancelan si la travesía deja de ser válida. Sin flechas, carril, destino pintado o aviso textual. | Cubierta física en 6-1/2, reposar al centro o frenar y esperar en 6-3, recuperación por el costado de la madera. |
| Cascarisco | Marcha rápida con pinzas 280 px/s (250 mediano), pivota y sigue durante su preparación física para lanzar barro. | Terrón balístico desde la pinza, no teledirigido ni señalando futuro impacto. | Saltar o cambiar de lado tras suelta, pisotón durante recuperación. |

Las velocidades son objetivos del motor, no cifras declaradas de rendimiento
ni de desplazamiento medido. Las pruebas deben informar valores reales y
distinguir limitación por suelo, refugio o anclaje.

## Límites de seguridad y legibilidad

1. Patrulla sin visión; reacción rápida dentro de LOS válido y soporte físico;
   locomoción continua durante preparación y enfriamiento, hasta pérdida
   real de contacto visual. La cámara no resetea una visión adquirida: sí
   prohíbe un nuevo golpe invisible.
2. Agua: límites físicos de las dos orillas, superficie actual del canal y
   refugios; no convertir la balsa dinámica en suelo de patrulla. Nunca
   colisión invisible, ni pisotón bajo madera. La entrada a una cubierta
   legítima cancela ataque sumergido. No daño durante gracia de desembarco.
3. En bajamar las burbujas del fango duran al menos 1,24 s; el cuerpo asciende
   de verdad y no se activa solapado. Si la marea vuelve, duerme bajo el
   lecho. La gracia de entrada se mantiene. Sin mensajes didácticos
   recurrentes; las burbujas, estelas y espuma nacen del contacto local y
   describen agua/barro, no el punto de impacto futuro.
4. Preservar muelles, raíces de descanso y rescate, compuertas, peso real,
   claros y faroles; no impedir acceso a llaves o portones por persecución
   sin salida. Turnos locales conservan el tiempo de respuesta.
5. Capturas comparables: la silueta y postura siguen legibles con poco
   movimiento y sin audio; no añadir símbolos de detección. Las pruebas
   de física y la ejecución a 30/60 son diferentes de un pase visual en
   un teléfono o por un niño.

## Ritmo de ataque — revisión 23/12

- El gesto corporal del ataque normal debe ser breve, sin suprimirlo: 66 % del tiempo anterior en fauna ligera y mediana; 72 % en grandes. Mínimos 0,42 s para leve, 0,52 s para pesado, 0,60 s para gigante; práctica 0,58 s y cruce 0,52 s. Se aplican después de los modificadores de encuentro. No se altera Costa de Coral ni ningún jefe.
- Turbiona reduce también el mínimo específico de preparación de torpedo (antes 1,18 s) y salto sobre tronco (1,25 s), mediante el mismo criterio común; el salto conserva margen adicional frente al torpedo. Su trayectoria se fija únicamente al salir, jamás al detectar a Diego. La madera sigue ofreciendo protección y el jugador puede volver al centro: no se acorta recuperación, ni gracia ni la emergencia ambiental del fango (1,24 s).
- Verificar por tiempo físico a 30 y 60 Hz en plazas reales, no leyendo sólo los valores nominales: desde gesto hasta golpe, sin daño anticipado, persecución activa, refugios, salida y reentrada en agua y control de balsa. Sin nuevas señales de puntería.

## Accesibilidad del vuelo reactivo

- Nenúflig conserva la altura de adquisición como techo físico de la caza; baja si la geometría y el jugador lo permiten, pero no puede elevar ese techo al perseguir a Diego durante un salto o doble salto, ni al preparar, soltar o recuperar la ráfaga. La LOS y la orientación del ataque siguen respondiendo a la posición observada. Conserva el margen vertical de 133 px de su carril (respecto a los pies de Diego), que evita bloquear los pasos de las llaves, limitado por ese techo.
- Volver a la órbita de autoría sólo después de perder visión y agotar la memoria de caza, sin trasladar el cuerpo a la fuerza. No alterar Turbiona: es fauna acuática, su torpedo y salto 6-3 requieren sus propias cotas de agua, balsa y marea.
- Prueba física en una plaza de Nenúflig: Diego adquiere suelo real, provoca visión y realiza salto/doble salto con mandos; registrar cota mínima del cuerpo mientras hay visión o memoria, persecución horizontal y posibilidad real de alcanzar el sensor superior. A 30/60 Hz y mando clásico, no confundir hacerlo alcanzar geométricamente con un pisotón consumado.

## Aceptación

- Escenas completas: inventario e IDs de los tres niveles, mismas tallas y
  apariciones progresivas; medir movimiento real de cada especie móvil
  a partir de una plaza real, marcha 210 y carrera 330, avance durante
  TELL y rearmado, inversión y LOS. Al perder visión, memoria temporal
  sin actualizar posiciones ocultas; el cuerpo no atraviesa apoyos.
- Probar al menos una plaza con todo el reparto activo y mando táctil
  clásico compacto, y bancos focales para separar interferencias entre
  enemigos. Aislar el actor no permite alterar movimiento ni colisiones.
- Casos de agua: torpedo con giro antes de comprometerse, después trayectoria
  congelada; apoyo real en el tronco; en 6-3 salto desde y hacia agua,
  al centro del tronco sin salto inevitable. Salida de fango y marea con
  colisión exclusivamente tras emergencia. Pruebas focales de balsas,
  recuperación y cambios de rumbo, no sólo bandera de vista.
- No ejecutar suite completa sin que Ramón la pida. Registrar tasa,
  resolución, muestras, fallos y límites de cada comprobación. Separar
  verificación local de APK, pruebas físicas y revisión artística.

## Evidencia

[Véase el registro de pruebas y resultados](../../pruebas/pantano-fauna-v5/RESULTADOS.md).

[Revisión del ritmo de ataque del 23/12](../../pruebas/pantano-fauna-v5/CARGA-23-DIC.md).

[Prueba física del techo de vuelo y pisotón de Nenúflig](../../pruebas/pantano-fauna-v5/TECHO-VUELO-23-DIC.md).

**Actualización 24/12/2026:** [V8 · margen de reacción equilibrado](fauna-carga-equilibrada-v8.md) prevalece en la duración de preparación. Persecución, anatomía, cota física y ataque comprometido permanecen.
