# Registro de validación del cambio de ritmo

## Comparación automatizada

- Referencia `3ba3722`: **100/100** ejecuciones de la batería transversal
  con Godot 4.7.2 en Linux. Las nueve rutas objetivo también se midieron aparte
  a 30 y 60 imágenes simuladas.
- Candidato intermedio `b20f8c2`: la batería local descubrió tres guiones
  heredados que ya no probaban lo correcto: exigían que se rearmaran portones
  retirados, consultaban una colisión que ya no existe o iniciaban el salto
  sobre el vacío del relevo de Hielo. Se conservó la prueba de los cierres
  existentes y se añadió contacto y retorno físico del paso que los sustituye.
- Candidato del juego `04292e7` (GitHub `5209787` con el mismo árbol):
  **125/125** ejecuciones locales, sin cambios del runtime durante la serie.
  En Windows x64, Godot 4.7.2 nativo: **26/26** ejecuciones (13 a cada tasa).
  [Ejecutables y resultados de esta versión](https://github.com/RamonC5/juegoDiego/actions/runs/50904628710).
  El juego no se certifica a 60 FPS porque dichas tasas eran simuladas.
- Windows detectó una salida anormal del motor después de que el fixture
  de fauna activa acabara todas sus comprobaciones. Se mantuvo la prueba:
  ahora detiene voces antes de liberar cada escena. En la repetición las
  24 comprobaciones y la salida nativa limpia constan a ambas tasas.

## Entrada, datos y lectura del jugador

- Contraste independiente de las 24 escenas: IDs y posiciones protegidos
  (tres llaves, dos faroles, tres claros, tótems/secretos y colección) intactos;
  4-1 conserva las 74 ubicaciones y una prueba abre un perfil de la versión
  anterior sin recontar lo que ya se había recogido.
- Entrada por película, mapa, tarjetas y pausa con eventos de interfaz:
  comprobada en una preparación de prueba con perfil temporal, sin escribir
  victorias ni afirmar que se trata de un teléfono.
- Los dos centros solapados de Volcán se reprodujeron con tacto en la base.
  El caso que verifica los cuatro mandos, la zona neutra y la vuelta por
  ambas cámaras dio **80/80** por tasa con la segunda pasada, con controles
  normales y espejo. En Hielo el refugio de 4-2 se proyecta antes del salto
  en 960 × 540, sin que la salida quede bajo Acción o Salto.
- La sonda de lava esperaba un cuadro renderizado tras cada paso de física:
  a 30 imágenes saltaba un paso en cada vuelta y daba cinco falsos fallos
  de temporización, presentes también sin las últimas correcciones. Ahora
  cuenta pasos físicos y verifica el cauce y un impacto real: **66/66**
  a cada tasa. No cambia la física del juego.
- [Perfil intermedio reproducido con reloj real](perfil-intermedio.md).
  Los datos no equivalen a FPS estables en un dispositivo de juego.

La ampliación de la prueba del APK abre 4-2 y 8-3, pulsa Salto y vuelve al
mapa desde el menú de pausa. Se registra la ejecución en el SHA que
la lleve; no se reutiliza el resultado Android de un paquete anterior.
Incluso con esa verificación siguen pendientes la fluidez en un móvil
físico, una primera partida humana y la percepción de dificultad.
