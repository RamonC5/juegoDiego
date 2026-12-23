# Fauna normal · persecución reactiva verificable

**Decisión de Ramón, 23/12/2026:** los malvados no deben limitarse a recorrer
A–B cuando ven a Diego. Esta revisión aplica al Bosque Esmeralda (1-1/2/3)
y Ruinas del Sol (3-1/2/3); el contrato sirve de aceptación obligatoria para
futuras revisiones de fauna. No modifica por sí solo otros seis mundos,
guardianes finales, galería, niveles, recompensas ni mandos.

## 1. Intención jugable

- A–B es una patrulla tranquila **sin información actual de Diego**. No basta
  cambiar el sentido del paseo, un contador de detección, un sprite mirando
  al jugador, una bandera de persecución o iniciar un ataque a distancia fija.
- Al tener percepción legítima, cada criatura **móvil** abandona el patrón
  y aproxima físicamente su cuerpo a Diego según su locomoción, con
  aceleración, frenada, giro y orientación coherentes. Su destino cambia
  si Diego cambia de lado o de altura dentro del espacio navegable.
  Puede frenar a distancia de ataque, retirarse para tomar impulso o
  esperar si otra amenaza tiene el turno; no reiniciar el vaivén por reloj.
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
  aumentando daño, vidas, número de ejemplares o velocidad general.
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
| Aproximación | Diego visible a distancia legal, fuera del alcance inmediato pero dentro de percepción. Después de la reacción, confirmar desplazamiento en su dirección y reducción real de separación mientras exista camino; documentar excepciones de apoyo, preparación, recuperación y espera táctica, no aprobar porque la criatura lanzó desde el mismo sitio. |
| Giro y adaptación | En una misma ejecución real, mover a Diego a izquierda y derecha y detenerlo. El cuerpo móvil rectifica su rumbo dentro del espacio seguro sin esperar a A o B; las criaturas aéreas también ajustan altura permitida. Medir ambas direcciones y el tiempo de respuesta efectivo. |
| Obstáculo y pérdida | Diego se oculta tras terreno o abandona la zona. La última observación no se actualiza sin visión, el cuerpo no atraviesa paredes ni invade refugios. Confirmar búsqueda breve y regreso/descanso sin persecución infinita. |
| Ataque y escape | Cambiar de lado antes de soltar: el ataque se corrige o se cancela legítimamente. Esquivar después: la acción conserva su compromiso físico. Medir daño únicamente por contacto actual, recuperación, ventanas justas y paso sin eliminar toda la fauna. |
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
