# Revisión de arte submarino

Cada PNG es la pose de partida. La malla de 14 × 14 celdas interpola en coordenadas UV locales desde el centro. El reloj en segundos lo proporciona el actor. No se lee el tiempo del sistema ni se usan temporizadores de dibujo. Al congelarlo, la pose y la fase se mantienen. El controlador se ocupa del daño, la reacción al pisotón y el espejo.

Los cuatro PNG pasaron `validate_sprite.py` y la importación con Godot 4.7.2. La suite `tools/tests/test_enemy_motion.gd` pasó 334 comprobaciones de regresión. Las formas nuevas se revisaron aparte en Linux con Compatibility y Mesa llvmpipe. En una galería temporal de 1280 × 720 se reprodujeron 48 muestras a intervalos de 1/15 s sobre fondos azul oscuro y turquesa, con vista ampliada, normal y espejo reducido al 65 %. Para medir movimiento interno se compararon las muestras 3 y 10 en ataque con posición, rotación y progreso fijos, contando diferencias de más de 8 niveles en al menos un canal RGB. Cada ficha incluye el recuento individual.

El entorno Wayland virtual produjo avisos de señal 11 aunque se guardaron las capturas. Quedan pendientes el rendimiento y la lectura en dispositivos Android y Windows reales.
