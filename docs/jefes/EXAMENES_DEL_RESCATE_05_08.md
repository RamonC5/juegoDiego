> Histórico. Las reglas de apertura y victoria se han sustituido por [objetivos de fase](../REMASTER_JEFES_PROGRESS.md).

# Cuatro guardianes en el camino de Tuti (mundos 5–8)

Implementación sobre la campaña 0.35.0, base `49f3af7`. No sustituye a los
guardianes aprobados ni añade un enemigo, llave, punto de guardado o recompensa.
Los cuatro aparecen tras sus tres aventuras, conservan posición física de los
puntos de tiro, atlas pintados, esquema de progreso y reintento en su propia
arena. El propósito narrativo (siguiente paso hacia Tuti) no es un segundo
requisito de victoria.

| Guardián | Aviso, reto y respuesta | Recuperación |
| --- | --- | --- |
| **Amatista** (Cuevas de Cristal) | El primer cristal se marca en el suelo antes de que suene el eco. El pulso viaja de una columna a otra al compás de 156 BPM; la siguiente se marca a la vez que la actual pulsa. Se puede correr lateralmente a un hueco. En la segunda fase hay un pulso más y la dirección se invierte; el picado sigue apuntando a un sitio fijo, anunciado por separado. | Se apaga el eco y el pecho queda expuesto al terminar la cadena. |
| **Manglón** (Pantano de Raíces) | Salir de la marca de la cola y saltar la ola baja. El tronco de raíces es un apoyo físico: pesa el lado pisado y se inclina con Diego encima. En la segunda fase pasan dos crestas separadas. Saltar o quedarse sobre el tronco sirve; no es obligatorio pisarlo. | Mantener el peso brevemente alarga en 0,85 s la apertura posterior. Si no se usa el balancín, se puede vencer en la ventana normal. |
| **Alisol** (Islas del Cielo) | Leer la postura y evitar el área fija del picado. Al abrir sus alas aparecen dos corrientes que ralentizan la caída del personaje si ya está en el aire. Permiten sostener un salto sobre la ráfaga; a ras de suelo también sirven los resguardos de roca. La segunda fase encadena maniobras más rápidas sin alterar la lectura. | Aterriza y recoge las alas; los apoyos y las piñas siguen a cota normal. |
| **Calderón** (Volcán de Obsidiana) | El manómetro carga antes del ataque. La altura del aviso distingue brasa baja (saltar) y vapor alto (agacharse). En la tercera fase los tres respiraderos marcan las posiciones antes de expulsar el vapor; los espacios entre ellos siguen seguros. | Cae la presión y el corazón de basalto se abre. |

## Regla de daño y reintento

- Los avisos nunca dañan. Altura y lugar se leen por silueta, trayectoria,
  márgenes de suelo y carga visible; no dependen de sonido, color o vibración.
  Las posturas y las corrientes conservan su información con movimiento reducido.
- Se puede acercar y lanzar con las tres fuentes básicas renovables. Los
  premios por colección son opcionales. Se aceptan sólo tiros reales dirigidos
  al punto débil durante la apertura, una vez por lanzamiento, hasta dos en
  las aperturas amplias. Se conserva el máximo de uno en la última fase de Calderón.
- Derrota de Diego: vuelve al inicio de la arena, con avisos, presión, balance y
  munición restablecidos; no se repite 8-3 ni se pierde equipación. Victoria:
  se apagan los efectos dañinos y se conserva la victoria única existente.

## Pruebas y alcance

- `test_late_guardian_arenas.gd` llega a las escenas reales desde el catálogo,
  prueba señal y daño de Amatista, la carga física del tronco, impulso aéreo,
  refugio, vapor alto al agacharse y al estar erguido, espacio seguro entre
  respiraderos, lanzamientos básicos reales, fin del daño y restauración.
- `test_campaign_guardians.gd` recorre las fases y registra victorias únicas
  reales. `test_boss_arsenal.gd` comprueba compatibilidad de recompensas.
- No se ha medido dificultad de una primera partida en teléfono físico.
