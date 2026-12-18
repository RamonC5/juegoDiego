# Diego nadando

En Costa de Coral, incluido el combate con Corazán, la pose ya no es un
fotograma de caída que se estira. Diego alterna los brazos: extiende uno,
flexiona el codo al recuperar, empuja y deja que el otro continúe. La patada
se origina en la cadera, pasa con retraso por la rodilla y termina en la bota;
las piernas se mueven en oposición. Al soltar el control disminuyen
progresivamente la amplitud y la cadencia. Con un objeto, una mano se fija al
agarre y la otra y las piernas siguen nadando.

El dibujo conserva el aspecto, colores y equipamiento de Diego: las piezas
se deforman sobre una malla 2D con las UV de su textura aprobada. El ángulo
sigue la dirección del nado y gira solo el dibujo y la mano; ni la cápsula ni
los sensores cambian de orientación. Lanzar, recoger, recibir daño y volver
a tierra conservan sus animaciones y marcadores originales.

## Comprobar

- `tools/tests/test_swim_orientation.gd` abre las tres aventuras desde el
  catálogo real y comprueba el dibujo visible, ocho direcciones, alternancia,
  patadas, agarre, reinicio y colisiones.
- `tools/tests/capture_swim_strokes.gd`, con Compatibility y una pantalla
  real o virtual, guarda un ciclo horizontal, buceo diagonal, objeto y pose seca
  en `art/characters/diego/swim_preview/`. Las capturas son de inspección:
  no es una medición de rendimiento en Android.
