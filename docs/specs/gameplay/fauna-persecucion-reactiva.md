# Fauna normal · persecución continua, acelerada y verificable (v5)

**Ampliación V6, 20:46 CET:** [carga ofensiva más rápida en los siete mundos terrestres/aéreos](fauna-carga-rapida-v6.md), sin cambios a Coral; la persecución durante preparación y el compromiso físico siguen siendo vinculantes.

**Decisión de Ramón, 23/12/2026:** los malvados no deben limitarse a recorrer
A–B cuando ven a Diego. Este contrato se aplica al Bosque Esmeralda
y Ruinas del Sol, y desde el encargo de las 19:36 CET también de forma
independiente a las quince aventuras de los mundos 4–8:
[Hielo](04-hielo-fauna-v5.md), [Cristal](05-cristal-fauna-v5.md),
[Pantano](06-pantano-fauna-v5.md), [Cielo](07-cielo-fauna-v5.md) y
[Volcán](08-volcan-fauna-v5.md). La ampliación de las 20:20 CET incluye
[Costa de Coral](02-coral-combate-submarino.md): locomoción relativa al
agua, Salto/Brazada ofensivo solo en sus tres aventuras y ventanas de
contraataque para ambas familias de enemigos. No se modifican guardianes,
galería, geometría, recompensas ni mandos de otros mundos. Cada bioma tiene
su adaptador, spec y pruebas; la política de percepción y continuidad es
compartida allí donde encaja físicamente.

**Revisión vinculante 23/12/2026, 19:05 CET:** Ramón probó la versión
anterior y la persecución todavía no se sentía real. No se acepta una
criatura que avanza lentamente, deja de correr al preparar un golpe
o regresa al punto inicial aunque Diego siga a la vista. La v5
prevalece sobre cualquier regla anterior que permitiese tal conducta.
La velocidad de Diego (marcha 210, carrera 330 px/s en el perfil
normal del proyecto) es la referencia de calibración, no la entrada
artificialmente lenta de una prueba de IA.

## 0. Contrato obligatorio de velocidad y continuidad

- **Patrulla y caza son ritmos distintos.** Desde el primer avistamiento
  válido la criatura móvil acelera claramente por encima de su patrulla;
  el objetivo de diseño en un tramo libre es perseguir la marcha normal
  de Diego y presionar su carrera. Referencias de calibración: terrestres
  ágiles 260–350 px/s, robustos 230–300, voladores 330–400; el mono de rama
  sigue a un ritmo perceptiblemente superior dentro de su apoyo. Las
  cifras concretas dependen de cada ficha, con aceleración/frenada y
  distancia de seguridad; quedan prohibidos los incrementos de HP/daño o
  cambios globales a otras especies como sustituto de la locomoción.
  Medir velocidad **por desplazamiento real del cuerpo** y compararla
  con su patrulla física, no con una variable o velocidad solicitada.
- **Perseguir mientras se prepara.** La preparación/anticipación es una
  animación superpuesta a la locomoción, no un estado de inmovilidad.
  Cuando Diego retrocede o cambia de lado, el cuerpo de toda criatura
  móvil debe continuar persiguiendo, reajustando distancia, altura,
  orientación y origen del ataque. Solo detenerse si está en distancia
  efectiva ante un Diego quieto, por el bloqueo real del apoyo, presión
  de refugio u otro límite físico legítimo. Un giro o bloqueo de turno
  puede retrasar el ataque, nunca restaurar la patrulla ni congelar una
  persecución viable. Mantener el margen justo de preparación; al final,
  comprometer solo si la maniobra sigue siendo físicamente válida;
  en caso contrario continuar la caza y volver a prepararla.
- **Mientras lo vea, no volver a A/B.** El seguimiento se mantiene
  aunque cambie la dirección del sprite, termine la preparación o
  transcurra un temporizador. No usar el origen, un extremo de patrulla
  o un reloj como condición para abandonar una persecución con visión
  válida. Si una criatura llega a una barrera real o reserva de farol,
  portón, liana o galería, debe continuar orientada al objetivo y
  buscar una posición alcanzable; no cruzar ni modificar esa barrera.
  Depurar los márgenes de autoría que limitan el paseo tranquilo:
  distinguirlos de soporte navegable y seguridad de campaña. Conservar
  detección física, límites seguros, refugios y pérdida de visión si
  Diego sale del espacio realmente perceptible. Distinguir la visión física
  del enemigo de la cámara del jugador: el encuadre limita la adquisición
  nueva, los gestos de ataque y todo daño jugable invisible. Una anticipación
  de cámara que deja momentáneamente atrás a un perseguidor previamente
  adquirido no significa por sí sola que Diego haya desaparecido tras una
  pared. Mantener locomoción cerca y con línea de visión legítima mientras
  no haya riesgo fuera de cuadro; si el gesto no es legible, cancelar o
  esperar para emitir sin abandonar el seguimiento físicamente válido.
- **Tras la ejecución**, reposicionar/aterrizar de forma física y
  continuar la caza cuando el cuerpo pueda hacerlo; el enfriamiento
  regula el siguiente golpe, no obliga a quedarse parado ni regresar.
  No confundir caza previa con un proyectil teledirigido: una lengua,
  plátano, rayo o carrera ya comprometidos mantienen física, dirección
  y ventanas de esquiva. Sin daño continuo ni múltiples impactos por
  un mismo ataque. Los centinelas realmente anclados orientan el cuerpo
  y el ataque, no se desprenden artificialmente.

**Evidencia obligatoria específica v5:** rechazar una prueba que
mantiene axis lento (por ejemplo 0,12) y declara que el enemigo
persigue. Comparar al menos un tramo de entrada normal y de carrera
completa, con las posiciones y velocidades medidas por paso; en cada
especie móvil demostrar aceleración respecto a patrulla y avance
significativo durante el tiempo de preparación cuando Diego se mueve.
Comprobar el cambio de sentido antes de la suelta y que el mundo sigue
ofreciendo contrajuego. Registrar casos de límites físicos y anclaje
como tales, no contabilizarlos como una persecución exitosa a campo
abierto. Usar al menos una escena completa con todas las amenazas y
mandos táctiles clásicos a resolución compacta, además de aislar
controles para medir anatomía y trayectorias. La v4 es la referencia
negativa que debe fallar este criterio, aunque sus tests anteriores
hubieran pasado.


## 1. Intención jugable

- A–B es una patrulla tranquila **sin información actual de Diego**. No basta
  cambiar el sentido del paseo, un contador de detección, un sprite mirando
  al jugador, una bandera de persecución o iniciar un ataque a distancia fija.
- Al tener percepción legítima, cada criatura **móvil** abandona el patrón
  y aproxima físicamente su cuerpo a Diego según su locomoción, con
  aceleración, frenada, giro y orientación coherentes. Su destino cambia
  si Diego cambia de lado o de altura dentro del espacio navegable.
  Puede frenar a distancia efectiva de un Diego quieto o retirarse para
  tomar impulso; esperar un turno de golpe no obliga a frenar la caza.
  No reiniciar el vaivén por reloj ni durante la preparación.
- Seguimiento no significa atravesar paredes, caminar por el aire, nadar
  fuera de agua, o abandonar arbitrariamente un apoyo. Los centinelas
  fijados a un pedestal o rama buscan el mejor gesto/ángulo desde su apoyo;
  no se exige desplazamiento imposible. Una criatura móvil con rama, calle,
  terreno o carril disponible sí se recoloca en ese espacio. Si no puede
  llegar, busca un punto legítimo alcanzable o espera; no finge que persigue.
- Mirada, detección cercana y memoria limitada del último punto real
  observado; sin visión nueva a través de obstáculos ni conocimiento de
  botones o movimientos futuros. Al perderlo, investiga ese último punto
  y después descansa o regresa. La detección no es daño. Faroles, refugios,
  entrada de especies, zonas de recuperación y mecanismos conservan seguridad.
- Mantener diferenciación de especie y talla, alcance físico, ritmo
  apto para 10 años y escapes justos. No neutralizar estas diferencias
  aumentando daño, vidas o número de ejemplares; la velocidad específica
  de caza aumenta según el contrato v5, no la patrulla tranquila ni todos
  los actores del juego indiscriminadamente.
- Ataques naturales: postura y animación, no detector de Diego, diana,
  aviso textual, arco ni carril futuro. Apuntar durante preparación,
  comprometer dirección y potencia al soltar, despegar o contactar.
  Proyectil o carga ya comprometida conserva física e inercia; no sigue
  mágicamente a Diego. Los indicios ambientales y señales de mecanismos
  conservan su función; no pertenecen a la interfaz de detección de enemigos.

## 2. Criterios de aceptación de futuras revisiones

| Escenario | Evidencia mínima |
|---|---|
| Comparación contra A–B | Misma plaza y estado inicial, Diego invisible/fuera de alcance frente a Diego visible. Registrar posición real del enemigo, del jugador, dirección y velocidad por muestras de física. La ruta móvil debe cambiar de forma medible, no solo el nombre del estado. |
| Aproximación | Diego visible a distancia legal, fuera del alcance inmediato pero dentro de percepción. Después de la reacción, confirmar desplazamiento en su dirección y reducción real de separación mientras exista camino; documentar excepciones físicas (apoyo, pared, refugio); TELL y enfriamiento por sí solos no autorizan inmovilidad. Comparar velocidad real de patrulla, aproximación, marcha y carrera; no aprobar porque la criatura lanzó desde el mismo sitio. |
| Velocidad y continuidad v5 | Registrar tiempo/velocidad solicitada y **desplazamiento real** mediante entrada normal y carrera del jugador. Avance perceptiblemente superior a patrulla, sostenido en ROAM, TELL y recuperación tras asentarse donde hay visión y camino; demostrarlo contra la referencia #433. |
| Giro y adaptación | En una misma ejecución real, mover a Diego a izquierda y derecha y detenerlo. El cuerpo móvil rectifica su rumbo dentro del espacio seguro sin esperar a A o B; las criaturas aéreas también ajustan altura permitida. Medir ambas direcciones y el tiempo de respuesta efectivo. |
| Obstáculo y pérdida | Diego se oculta tras terreno o abandona la zona. La última observación no se actualiza sin visión, el cuerpo no atraviesa paredes ni invade refugios. Confirmar búsqueda breve y regreso/descanso sin persecución infinita. |
| Ataque y escape | Cambiar de lado y alejarse antes de soltar: el cuerpo sigue persiguiendo y el ataque se reajusta desde su posición actual o se cancela legítimamente sin abandonar la caza. Esquivar después: la acción conserva su compromiso físico. Medir daño únicamente por contacto actual, recuperación, ventanas justas y paso sin eliminar toda la fauna. |
| Variación y nivel real | Ejercitar las cinco especies y variantes existentes, al menos en su aparición real; a 30/60 con controles reales o simulación de entrada, registrar posiciones, no alterar artificialmente la IA ni su terreno. No confundir prueba aislada, emulador y teléfono físico. |
| Regresión | Conservar plazas e IDs, mecanismos, llaves, faroles, portones, secretos, montura, cámara, paisaje y otros mundos. Comprobar pausa, muerte y recuperación y ausencia de pistas tácticas. Pruebas focales locales; suite completa solo bajo petición de Ramón. |

Registrar tasa, SHA, condiciones, antes/después, distancia y limitaciones.
Un test que se limita a `can_see_player()`, `CHASE`, dirección de mirada
o invocar un ataque privado no demuestra persecución. La reacción al jugador
debe verse en el mundo y conservarse al invertir su rumbo, sin instruir al
conductor con una trayectoria interna.

## 3. Especificaciones de bioma

- [Bosque Esmeralda: fauna](01-bosque-fauna-v2.md).
- [Ruinas del Sol: fauna](03-ruinas-fauna-v3.md).
- [Dirección de diseño general](../../PROMPT_REMASTER_DEFINITIVA.md), §10.
