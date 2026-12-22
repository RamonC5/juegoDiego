# Encargo previo · Escala y mecanismos del Bosque Esmeralda

22 de diciembre de 2026. Base `origin/main` **888e87ba77b3a83aacb13e901eb02c9dda59d2c8**,
árbol 895801d9: la PR #12 se fusionó antes de esta intervención, por indicación
expresa de Ramón. Motor Godot 4.7.2, remaster 0.45.

## Pedido y referencias

«En el mundo de bosque revisa el tamaño de los malvados recuerda que en de
agua hemos añadido malvados de distintos tamaños, revisar también el como se
rompen las dianas y se quitan los bloqueos o se ponen los puentes usa las
específicaciones de diseño y la de bosque para hacer estos cambios».
Revisión minuciosa de al menos 45 minutos.

Leer y contrastar el estado jugable con [Bosque](../../specs/gameplay/01-bosque.md),
[Coral](../../specs/gameplay/02-coral.md), [arte](../../PROMPT_REMASTER_DEFINITIVA.md)
y [ritmo](../../worlds/ritmo-entre-fases.md), AGENTS.md, ARQUITECTURA.md,
DINAMICAS.md, fichas de autoría v2, y contratos de fauna/mecanismos.
No reescribir niveles ni la remasterización entera.

## Instrucción

Actúa como diseñador de plataformas, animador técnico y responsable de QA.
Primero mide tamaño visible, cuerpo físico, apoyo del pisotón y hábitat real de
los cinco enemigos forestales, y contrástalo con la escala y las siluetas de
la fauna de Coral. Conserva su identidad raster/articulada; una criatura
grande no es un jefe, no aumenta vidas/daño ni nace dentro del jugador. La
altura, ancho, boca y apoyo se corresponden con la criatura que se ve. Elige
lugares que permiten escapar, saltar o buscar otra cota, sin invadir claros,
techos bajos, avisos de aparición, accesos a dianas ni rutas de recuperación.

Después sigue la cadena **impacto real → fractura irregular → transmisión
visible al mecanismo → apertura/colisión útil → regreso**. Usa material de la
remasterización, no geometría pobre. Evita que la animación atraviese a Diego
o parezca suelo antes de ser apoyo físico; cuando un portón deja el paso libre,
el collider también debe liberarlo. Distingue primer y segundo amarre por forma
y movimiento, no por letras/tono. Respeta pausa, ajuste de movimiento reducido,
retorno y rearme, una sola activación por impacto, botones existentes y Ramón.

Conserva las tres llaves, dos faroles sin curación y tres claros por aventura,
3/4/5 especies, objetos, IDs y posiciones de premios opcionales, secretos,
tótems, progreso, montura, jefes, controles antiguos y Acción a la derecha.
No añadir más dianas ni bloqueos, no hacer monótona la ruta, no cambiar Coral
ni los otros mundos. No modificar historia, desbloqueos ni versión.

## Aceptación

- Inventario de escenas reales antes y después. Confirmar alcance limitado.
- Capturas comparables con la escena real y cámara lateral (estado intacto,
  daño/aviso, transición, abierto; tamaño junto al protagonista).
- Fauna: hitbox, apoyo, avisos, evasión y pisotón con inputs; medir en móvil
  lógico y comprobar que la escala no desplaza colisiones a refugios.
- Mecanismos: impacto real de piña, incluyendo fallo/reintento, y lengua de
  Ramón; comparar estado de escena y apoyo de Diego a lo largo de la apertura.
  Ejercitar pausa, espejo, ida/vuelta y restauración en ambos faroles.
- Tres recorridos completos a 30/60 simulados: llaves, ambos guardados,
  pausa, salida, recarga de progreso y acceso a Nudor. No convertir duración
  del guion ni FPS simulados en una medición de jugador o móvil físico.
- Probar Linux/Compatibility, Windows y APK Android en GitHub. Separar
  limitaciones de conocimientos, resultados y pruebas pendientes.
  Nota de referencia: #358 Android pasó pero Godot 4.7.2 Windows headless
  sufrió 0xC0000005 al cerrar la sonda de Trompiz tras 6/6 comprobaciones.
  Esa deuda no se da por resuelta con un exit code ignorado.
