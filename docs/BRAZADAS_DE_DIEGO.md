# Diego nadando

En Costa de Coral, incluido Corazán, Diego usa un ciclo inspirado en el crol,
adaptado a una silueta de plataformas bajo el agua. La animación anterior
movía dos puños por el mismo lado del cuerpo y exageraba la separación de las
botas. La nueva alterna palmas abiertas y hace visible el alcance, el agarre
y la tracción hacia atrás por debajo del cuerpo, y el recobro por otro arco.
La referencia de movimiento se consultó en [U.S. Masters Swimming](https://www.usms.org/fitness-and-training/articles-and-videos/articles/how-to-swim-freestyle)
y el [análisis práctico de fases en vídeo](https://pubmed.ncbi.nlm.nih.gov/37440758/)
como referencias adicionales. Intención visual, no simulación biomecánica.

- Cada hombro ancla sus propios segmentos. Los codos articulan la palma con
  cinemática inversa y los brazos se desfasan medio ciclo. Las claves forman
  una curva periódica de diez puntos, con un recobro distinto de la tracción.
- El rostro se orienta sobre el cuello, sin girarlo como parte de una foto de
  pie ni deformar sus gafas. La malla sugiere un giro leve de hombros. El batido
  corto sale de cadera, llega con retraso a rodilla y acaba con flexión de bota.
- La cadencia varía entre 0,33 y 1,16 ciclos/s, con dos patadas por ciclo de
  cada brazo. Al reducir impulso, la zancada acuática se alarga primero en
  planeo; al parar queda una remada leve. La física no depende del dibujo.
- Con un objeto, una mano se queda cerrada en su agarre real, la otra rema y
  ambas piernas baten. Recoger, lanzar, recibir daño y volver a tierra conservan
  sus animaciones y marcadores. Las palmas reutilizan la hoja de aterrizaje.
- Los UV de los dos recursos originales conservan la ropa y el material de
  vestuario. Se mantiene la orientación 360° solo en dibujo/mano; la cápsula
  física, los sensores y el control no se giran ni se estiran.

## Comprobar

`tools/tests/test_swim_orientation.gd` abre las tres aventuras desde el
catálogo real y prueba, entre otros, ocho direcciones, alternancia de brazos,
arcos de propulsión y recobro, conexión de hombros, batido compacto, planeo,
agarre, colisiones y retorno seco. Resultado local: 210 comprobaciones sin
fallos en Godot 4.7.2.

`tools/tests/capture_swim_strokes.gd`, con Compatibility y una pantalla real
o virtual, guarda el ciclo horizontal, buceo diagonal, objeto y pose seca.
Para guardar dos ciclos y el frenado a 20 imágenes/s, definir
`SUPER_DIEGO_SWIM_CYCLE=1`. Por defecto escribe en
`art/characters/diego/swim_preview/`, o en `SUPER_DIEGO_SWIM_PREVIEW_DIR`.
Se revisaron ambos rigs desde la misma aventura y cámara, y se recompuso la
unión del cuello al observar el primer render. No sustituye una prueba en
teléfono físico ni una medición de rendimiento.
