# Combate aéreo de Nenúflig: techo reactivo y pisotón real

Base `72378f0`; revisión del 23/12. Se conserva el margen vertical local de 133 px sobre los pies de Diego que evitaba bloquear la ruta de la llave. Por encima de él prevalece la cota superior de combate común. No se altera Turbiona ni el arco de salto sobre la balsa.

## Banco focal `test_swamp_air_combat_ceiling.gd`

Godot 4.7.2 headless. Escena real 6-2, Nenúflig de la plaza x31555; Diego pisa el suelo de autoría (31700,600). Otros actores aislados, sin modificar apoyos, colisiones del actor, sus estados/relojes, velocidad, vida ni inmunidad de Diego. Se espera adquisición, luego el gesto corporal TELL inicial. Diego inicia salto y doble salto con los mandos y ajusta el recorrido lateral. El sensor del pisotón debe operar realmente, no basta con la comparación de coordenadas.

| Entorno | Comprobaciones | Y al adquirir / Y mínima | Avance lateral | Elevación Diego | Distancia X mínima por encima del sensor | Resultado |
|---|---:|---:|---:|---:|---:|---|
| 60 Hz, 1280×720 | 9/9 | 490,542 / 490,542 | 86,84 px | 226,48 px | 1,24 px | Pisotón real; 3 vidas, 59 ticks desde salto |
| 30 Hz, 640×360 táctil espejo | 9/9 | 490,542 / 490,542 | 99,95 px | 217,51 px | 0,16 px | Pisotón real; 3 vidas, 30 ticks desde salto |

Prueba previa en compacto: iniciar el salto inmediatamente al adquirir visión mantuvo 0 px de ascenso del enemigo y 217,51 px de elevación de Diego, pero no alcanzó lateralmente el sensor porque perseguía al volador durante toda la aproximación. Otro intento al final de TELL recibió un golpe. El conductor final espera el **inicio** de TELL antes de saltar; no modifica ningún dato de IA ni hace al personaje invulnerable. Esto verifica que hay una ventana táctica real incluso en el móvil simulado. No implica certificación de todas las rutas ni prueba en un teléfono físico.

No se ejecuta la suite completa, ni se afirma validación en APK. Turbiona queda fuera del techo común por su hábitat `water`; su mecánica no se ha modificado en este cambio.
