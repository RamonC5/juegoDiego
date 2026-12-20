# Trazadas de Cumbres y vuelo largo de Islas

Se trata de ganar impulso leyendo el terreno, no de acelerar el motor del
juego o exigir un nuevo botón. La aceleración queda en corredores acotados, sin
alterar la física general, los dos faroles, las tres llaves, la colección, los
secretos aprobados ni las arenas.

| Fase | Decisión y recuperación |
| --- | --- |
| 4-1 | Aprender el peralte visible: la velocidad de entrada y pulsar junto al último surco determinan el impulso adicional. Un salto temprano o no saltar conserva la pista baja. |
| 4-2 | Un carámbano deja esquirlas físicas y pasa de peligro a apoyo. Saltar desde su cresta con velocidad permite enlazar con el balcón de hielo; pasar por debajo sigue siendo viable. |
| 4-3 | La arista avisa al agrietarse. Una salida limpia desde su segunda mitad conserva y amplifica la velocidad de patinaje; si cae, los peldaños bajos reciben y devuelven a Diego al recorrido. Se puede hacer en ambos sentidos. |
| 7-1 | Dos vuelos se unen sin exigir aterrizaje. La cubierta de emergencia, bajo una térmica ancha, permite ensayar el vuelo sostenido. |
| 7-2 | Se retiran dos llegadas obligatorias y se enlazan mediante una térmica alta; las tres velas móviles de enlace quedan en otras travesías. |
| 7-3 | El tramo unido encadena dos alturas antes de volver a los corredores de sotavento. Se conservan los cinco frentes y ambos sentidos de contraviento. |

**En el aire:** mantener Salto dentro de la térmica gana altura. Desde arriba,
suelta momentáneamente para picar y mantén otra vez sin cambiar de rumbo para
conservar el impulso horizontal. No gana impulso por mantener sin más, no hay
botón adicional y al invertir el rumbo se cancela la ayuda. Quien no pica puede
seguir con el mismo parapente o bajar hasta la cubierta de emergencia. La
cubierta es un apoyo atravesable por abajo, no un muro, y la corriente ancha
permite despegar desde ella. El impulso se olvida al aterrizar, reaparecer,
recibir daño o perder el mando; no se guarda. Los nudos de viento de la arena
de Alisol no tienen esta física adicional.

**Verificado con Godot 4.7.2:** 46 vuelos seguidos en escenas reales (15/15/16),
con final guardado, llaves y faroles y fauna aislada. El número anterior era 49;
se omitió una escala obligatoria en cada fase. No es una medición de duración
jugada por personas. `test_sky_soaring_lanes.gd` comprueba la cubierta, la
ganancia desde ella, el picado y la reapertura con toques inyectados. También se
comprueban ambos sentidos del viento, controles invertidos, física del balcón,
salida por ambos lados de la cornisa y recuperación baja. Queda por probar el
tacto y la legibilidad en un móvil físico.
