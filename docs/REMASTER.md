# Revisión visual de Super Diego 0.45.0

Base b6f491f827f37d059a883136f55d663a8b955ec3. [Capturas originales de Actions 301](https://github.com/RamonC5/juegoDiego/actions/runs/50635124381). Para comparar se usan los mismos guiones de tools/tests, por nombre de PNG. Una captura de ruta no acredita una partida completa.

| Mundo | Aspectos observados en la base |
|---|---|
| Bosque | El tronco central se repite en los tres arranques. Los verdes de la fauna y el suelo se funden. |
| Coral | La franja del mar corta el fondo. Bajo el agua los elementos pequeños pierden contraste. |
| Sol | Interior borroso a gran escala. El espejo parece un remache y apenas se distingue el grabado. |
| Hielo | La cornisa y el fondo comparten azules y blancos intensos. |
| Cristal | El dibujo lineal de la estación se pierde entre las aristas de la cueva. |
| Pantano | Troncos, pasarelas y raíces presentan valores similares. |
| Cielo | El parapente cruza nubes muy claras. El plano distante domina casi todo el encuadre. |
| Volcán | Las señales cálidas compiten con la lava. |

El HUD tiene cajas muy próximas y los avisos de historia cubren parte del paisaje. Se mantienen los retratos y las poses pintadas. Revisar a escala de teléfono las señales de los jefes y los símbolos de rutas.

## Criterios de arte

Luz superior izquierda, oclusión violeta bajo los salientes y reflejos fríos en cristal. Reservar los blancos cálidos para señales accionables. Cada bioma conserva su pintura y material dominante. El detalle se concentra en el plano jugable y pierde contraste hacia el fondo. La cara de cada espejo lleva un símbolo con borde oscuro, independiente del color. La opción de movimiento reducido debe mantener las señales funcionales y suprimir el movimiento ornamental añadido.

El cristal solar es una ilustración original generada para este proyecto, exportada con alfa a 180 px para un tamaño de juego de unos 56 px. El reflejo se simula localmente para evitar una copia de pantalla por espejo.

## Segunda pasada en Ruinas del Sol

Al comparar la entrada de 3-1 en 62364d3 se apreciaba una repetición del mismo bloque y demasiado contraste detrás de Diego. El frontón utiliza ahora un relieve solar original generado para Super Diego (WebP, 960 × 960). Las trece franjas siguen el perfil de la pirámide. Los siete tramos inferiores tienen escala 1:1 y la luz se atenúa a los pies del jugador.
