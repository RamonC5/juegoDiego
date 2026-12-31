# Super Diego · Rediseño de la jugabilidad de los jefes finales

## 1. Configuración obligatoria

- Modelo GPT-6.2 con el nivel de razonamiento máximo disponible (xhigh).
- Utiliza agentes especializados en paralelo si están disponibles.
- Trabaja con autonomía hasta completar la implementación.
- Dedica especial atención al diseño de videojuegos infantiles, experiencia de usuario, animaciones y jugabilidad.

## 2. Sincronización obligatoria con main

Antes de realizar cualquier modificación, conéctate a `RamonC5/juegoDiego` y ejecuta `git fetch origin`. Comprueba el último commit de `origin/main`. Crea la rama nueva `codex/jefes-infantiles-v2` directamente desde ese commit y verifica que ambos SHA coinciden. Informa del commit y la versión de partida. No reutilices ramas antiguas. Conserva todas las funcionalidades y mejoras gráficas existentes.

## 3. Objetivo principal

Rediseña completamente la jugabilidad de todos los jefes finales de todos los mundos y de las tres aventuras de Super Diego. Actualmente algunas mecánicas son demasiado complejas para un niño y requieren acciones poco naturales o difíciles de descubrir.

Inspírate en los principios de diseño de plataformas familiares como Super Mario, Donkey Kong, Kirby y Sonic, manteniendo personajes, recursos gráficos y mecánicas originales.

Los combates deben ser intuitivos, divertidos, espectaculares, fáciles de comprender, progresivamente desafiantes, diferentes entre sí, adecuados para niños de 5 a 10 años y satisfactorios incluso al repetirlos.

**Un niño debe poder descubrir cómo derrotar al monstruo sin saber leer y sin necesidad de que un adulto se lo explique.**

## 4. Auditoría previa de todos los jefes

Analiza individualmente cada jefe. Identifica nombre, mundo, diseño gráfico, animaciones, mecánica actual, forma de recibir daño, complejidad infantil, acciones poco intuitivas, tiempos de espera, problemas de dificultad, bloqueos y elementos que merece la pena conservar.

Documenta el resultado en `docs/JEFES_JUGABILIDAD_INFANTIL.md` y continúa directamente con la implementación.

## 5. Filosofía de los nuevos combates

Cada jefe debe tener una mecánica principal fácil de entender. El ciclo habitual será el siguiente.

1. El monstruo avisa de su ataque mediante una animación.
2. Diego esquiva, salta, nada o se aparta.
3. El monstruo comete un error o queda vulnerable.
4. Diego aprovecha para golpearlo.
5. El monstruo reacciona de forma divertida.
6. Comienza una nueva ronda con alguna variación.

La primera oportunidad de ataque debe servir como tutorial visual integrado en el combate.

Elimina o simplifica secuencias complejas de interruptores, puzles obligatorios, combinaciones difíciles de botones, instrucciones que haya que memorizar, dependencias excesivas de objetos concretos, ventanas de ataque demasiado cortas, puntos débiles difíciles de identificar, esperas prolongadas, ataques imposibles de anticipar, mecánicas que obliguen a leer y situaciones en que el niño no entienda por qué el monstruo no recibe daño.

## 6. Mecánicas propuestas para cada tipo de mundo

Comprueba los mundos reales antes de asignar estas propuestas orientativas. Conserva la identidad de cada jefe existente y aprovecha sus características físicas.

| Entorno | Ataque | Cómo derrotarlo |
|---|---|---|
| Bosque | Embiste a Diego | Apartarse para que choque contra un árbol y saltar sobre él |
| Coral y mar | Persigue a Diego bajo el agua | Esquivar su embestida para que quede atrapado en el coral y golpear su punto débil |
| Lava | Salta y genera ondas de fuego | Saltar las ondas y aprovechar cuando se enfría y queda agotado |
| Hielo | Se desliza a gran velocidad | Esquivar para que choque contra una pared y quede mareado |
| Desierto | Se esconde bajo la arena | Evitar su salida y saltar sobre él cuando quede parcialmente enterrado |
| Selva | Golpea el suelo y provoca la caída de frutas | Aprovechar una fruta o saltar sobre el monstruo cuando se agache |
| Cielo | Realiza ataques en picado | Esquivar para que aterrice bruscamente y quede vulnerable |
| Castillo final | Combina ataques aprendidos anteriormente | Superar pequeñas rondas que reutilicen mecánicas conocidas |

Cada jefe debe tener personalidad propia y una forma reconocible de combatir. Evita repetir siempre embestida y salto. Introduce también mecánicas sencillas como devolver una pelota mediante un salto, rebotar sobre una plataforma elástica, aprovechar un escudo temporal, romper una armadura mediante varios saltos, hacer perder el equilibrio al monstruo, utilizar burbujas submarinas, esquivar una aspiración, aprovechar elementos móviles del escenario o hacer que el enemigo se golpee con sus propios ataques.

## 7. Dificultad progresiva

Ajusta estos valores iniciales mediante pruebas reales.

| Parámetro | Aventura 1 | Aventura 2 | Aventura 3 |
|---|---:|---:|---:|
| Golpes necesarios | 3 | 4 | 5 |
| Aviso antes del ataque | 1,8 s | 1,5 s | 1,2 s |
| Tiempo vulnerable | 4 s | 3,5 s | 3 s |
| Duración orientativa | 30–45 s | 45–60 s | 60–90 s |
| Dificultad | Fácil | Media | Desafiante |

El jefe final del juego podrá necesitar algún golpe adicional si sigue siendo entretenido. Aumenta la dificultad mediante variaciones de ataques, movimientos y cambios de escenario. Evita cantidades excesivas de vida o velocidades desproporcionadas.

## 8. Inteligencia adaptativa para niños

Cuando Diego falle repetidamente contra el mismo jefe, reduce ligeramente la velocidad y la frecuencia de ataques consecutivos, amplía el tiempo vulnerable, refuerza las señales visuales y facilita la aparición de corazones de recuperación. Tras varios intentos fallidos activa una asistencia adicional para completar el combate. Hazlo discretamente. Anima al niño a seguir intentándolo y evita mensajes que le hagan sentir que está jugando mal.

## 9. Rediseño completo de la vida del monstruo

**Elimina completamente el contador numérico visible de los jefes finales y sustitúyelo por un indicador gráfico profesional, animado y personalizado.**

Incluye un retrato ilustrado del monstruo, marco decorativo acorde con su mundo, barra de vida segmentada, acabado cartoon con volumen, bordes redondeados, brillos, reflejos, sombras suaves, colores vivos y animaciones fluidas. Integra el conjunto en el HUD existente.

Cada segmento representa un golpe necesario para derrotarlo. El niño debe comprender visualmente cuánto le queda sin interpretar cifras.

| Mundo | Estética del indicador |
|---|---|
| Bosque | Madera, hojas y enredaderas |
| Coral | Conchas, coral y burbujas |
| Lava | Roca volcánica y magma brillante |
| Hielo | Cristales y escarcha |
| Desierto | Piedra tallada y detalles dorados |
| Selva | Bambú, flores y vegetación |
| Cielo | Nubes y destellos |
| Castillo | Metal, gemas y elementos ornamentales |

Adapta estos estilos a los mundos existentes.

- **Inicio.** El retrato entra animado, la barra se rellena progresivamente y el monstruo hace una breve presentación.
- **Daño.** El segmento afectado se ilumina y se rompe o desaparece con partículas. El retrato muestra sorpresa o enfado y la barra da un pequeño rebote.
- **Último golpe.** El último segmento palpita suavemente, el retrato muestra cansancio y se refuerza visualmente la oportunidad de victoria.
- **Derrota.** Desaparece el último segmento, el monstruo muestra una expresión divertida y la interfaz se retira con una animación de celebración.

Sin números de vida visibles, porcentajes, barras rectangulares genéricas, emojis como recursos definitivos ni elementos provisionales. Evita depender exclusivamente del color. No tapes a Diego, al enemigo, las plataformas o los controles táctiles. Adapta el indicador a distintas resoluciones y relaciones de aspecto en Android y Windows.

## 10. Comunicación visual de los monstruos

| Estado | Comunicación visual |
|---|---|
| Preparando ataque | Se agacha, toma impulso o infla el cuerpo |
| A punto de embestir | Mira hacia Diego y mueve los pies |
| Ataque peligroso | Marca visualmente la trayectoria |
| Agotado | Respira profundamente y baja la cabeza |
| Mareado | Aparecen estrellas animadas alrededor de su cabeza |
| Vulnerable | El punto débil se ilumina y emite destellos |
| Recibe daño | Rebota, se sorprende y retrocede |
| Enfadado | Cambia su expresión y postura |
| Derrotado | Realiza una animación cómica y memorable |

El lenguaje corporal debe permitir anticipar todo el combate. En las primeras oportunidades puede aparecer una pequeña flecha animada o una silueta que sugiera la acción correcta. Retírala cuando el jugador demuestre que ha comprendido la mecánica.

## 11. Personalidad y animaciones

Haz que los monstruos se enfaden cuando fallan, se rasquen la cabeza al perder de vista a Diego, resbalen y caigan de manera divertida, intenten recuperar el equilibrio, miren a Diego antes de atacar, celebren prematuramente, se sorprendan al recibir un golpe, queden mareados tras chocar o intenten levantarse tras ser derrotados y vuelvan a caer.

Crea recursos y fotogramas originales cuando sean necesarios. Mantén la escala proporcionada respecto a Diego, respetando las mejoras realizadas anteriormente.

## 12. Combates dinámicos sin tiempos muertos

Diego debe poder moverse durante prácticamente todo el combate. Los ataques deben generar oportunidades para interactuar. Haz participar al escenario e incorpora una pequeña sorpresa en cada ronda. Ofrece alternativas cuando el jugador pierda una oportunidad de ataque. Regenera automáticamente los objetos imprescindibles. Ningún combate puede quedar bloqueado. En los enfrentamientos submarinos aprovecha la libertad de movimiento horizontal y vertical.

## 13. Daño, recuperación y reintentos

Evita los golpes consecutivos sin tiempo de reacción. Proporciona invulnerabilidad temporal tras recibir daño y evita que el monstruo permanezca encima de Diego. Garantiza una zona segura al comenzar. Coloca un punto de control inmediatamente antes del jefe. Permite reintentar rápidamente y omitir presentaciones ya vistas. Evita repetir el nivel completo al perder. Mantén los progresos y recompensas obtenidos anteriormente.

## 14. Victoria y recompensas

Haz que la victoria sea uno de los momentos más emocionantes del nivel. Incorpora una animación exclusiva de derrota para cada jefe, partículas y efectos de celebración, reacción de alegría de Diego, efectos sonoros originales, recompensa visual atractiva, apertura animada del camino al siguiente nivel y transición fluida hacia la siguiente pantalla. Evita escenas excesivamente largas y permite omitir celebraciones repetidas.

## 15. Calidad gráfica obligatoria

Utiliza generación de imágenes y herramientas gráficas disponibles para crear recursos originales. Revisa retratos, barras de vida, marcos personalizados, expresiones faciales, animaciones de vulnerabilidad, efectos de impacto, indicadores de ataque, partículas y elementos interactivos del escenario.

Mantén la dirección artística actual de Super Diego y mejora cualquier recurso que desentone. Descarta como resultado definitivo figuras geométricas básicas, gráficos provisionales o interfaces que parezcan herramientas de desarrollo.

## 16. Organización mediante agentes especializados

Si el entorno lo permite, distribuye en paralelo estas responsabilidades.

1. Auditoría del código y mecánicas actuales.
2. Diseño de jugabilidad infantil.
3. Implementación del comportamiento de los jefes.
4. Diseño gráfico de barras de vida y retratos.
5. Animaciones y efectos visuales.
6. Equilibrado de las tres aventuras.
7. Pruebas automáticas y detección de bloqueos.
8. Rendimiento, Android y Windows.

Coordina los cambios para evitar conflictos y mantener una arquitectura común y reutilizable.

## 17. Pruebas obligatorias

Prueba individualmente todos los jefes de las tres aventuras.

- Comprueba que se pueden derrotar con los controles existentes y que la mecánica principal es comprensible sin leer.
- Verifica avisos visuales para todos los ataques, tiempos de reacción apropiados y ausencia de situaciones imposibles.
- Comprueba que no quedan contadores numéricos de vida visibles y que cada segmento corresponde al daño real.
- Prueba los reintentos, la respuesta táctil y la ausencia de superposiciones.
- Verifica compatibilidad de partidas guardadas, progresión de mundos y aventuras y ausencia de regresiones gráficas.
- Mide la estabilidad del rendimiento con un objetivo de 60 FPS en dispositivos compatibles.

Realiza simulaciones automáticas y pruebas visuales. Documenta qué aspectos requieren validación posterior con niños reales.

## 18. Entregables obligatorios

1. Implementa todos los cambios en el código real.
2. Incluye todos los recursos gráficos necesarios.
3. Actualiza la documentación.
4. Genera capturas reales de cada jefe.
5. Genera un vídeo demostrativo de los nuevos combates si el entorno lo permite.
6. Presenta una comparativa de las mecánicas anteriores y nuevas.
7. Actualiza la versión del juego siguiendo el sistema existente.
8. Realiza los commits correspondientes.
9. Sube la rama a GitHub.
10. Crea una Pull Request hacia `main`.
11. Comprueba los resultados de GitHub Actions.
12. Corrige cualquier error de compilación o prueba.
13. Genera una APK instalable para Android.
14. Genera la versión ejecutable para Windows.
15. Facilita los enlaces de descarga de los artefactos generados.

**No fusiones la Pull Request a main hasta que el usuario haya podido probar personalmente la nueva jugabilidad y autorice la fusión.**

## 19. Criterio final de aceptación

Evalúa cada monstruo antes de finalizar.

- ¿Un niño de seis años entendería qué tiene que hacer?
- ¿Puede descubrirlo observando al monstruo?
- ¿Es divertido incluso cuando pierde?
- ¿Puede volver a intentarlo rápidamente?
- ¿Tiene personalidad propia?
- ¿Es diferente de los demás jefes?
- ¿Se entiende visualmente cuánta vida le queda?
- ¿Tiene una presentación gráfica profesional?
- ¿Produce satisfacción derrotarlo?
- ¿Apetecería volver a jugar contra él?

Si alguna respuesta es negativa, revisa y mejora ese combate antes de finalizar.

**La prioridad absoluta es que Super Diego sea fácil de entender, divertido de jugar y emocionante de dominar. La dificultad debe surgir de la habilidad del jugador y de su capacidad para reaccionar, nunca de tener que adivinar qué espera el juego que haga.**

Ejecuta la implementación completa, realiza las pruebas y entrega las compilaciones. El análisis y la documentación por sí solos no completan el trabajo.
