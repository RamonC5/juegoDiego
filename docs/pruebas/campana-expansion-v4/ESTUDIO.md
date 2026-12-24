# Estudio y referencia antes de ampliar

Base main: `afe39f6c59c2a3c0260117502900d80831cceba8`. Investigación iniciada el 24/12 a las 17:55 CET. Las fichas de cada bioma y el [contrato común](../../specs/gameplay/expansion-campana-v4.md) contienen las fuentes, las decisiones de diseño y la duración objetivo. En esta etapa no se cambia código de producción.

## Evidencia visual

- [Cielo y Volcán, seis finales antes de la ampliación, 1280×720](cielo-volcan-base-1280.webp).
- [Las mismas seis escenas diagnósticas, 640×360 y gris](cielo-volcan-base-640-gris.webp).

Las capturas usan el juego real GL Compatibility, colocado inicialmente en el claro final para comparación focal. No son fotogramas de una partida completa. En Cielo se ve la caliza erosionada, hierba, nubes, telas y separación de planos; mantener esa claridad y evitar cubrir los apoyos con primer plano. En Volcán el basalto oscuro y el fondo de magma aportan identidad; los bordes de apoyo claro y el blanco del peligro deben seguir legibles en gris, sin saturar todo de rojo. El HUD y portón anteriores se mantienen con su arte y semántica al desplazar el cierre.

## Comprobaciones de referencia

Las 24 paredes derechas invisibles están exactamente en el límite del apoyo final y tienen 80 × 2000 de tamaño. Los 24 portones están dentro del banco final, a 180–225 px del límite. Se tomaron inventarios de llaves/IDs, fauna, regiones, claros, bifurcaciones y 8 arenas antes de la edición. Las modificaciones deliberadas son meta, límites, anclajes de guardado y algunas posiciones ordinarias; no los IDs ni las llaves.

| Sonda | Resultado previo |
|---|---|
| Cielo ruta viva 60 normal | 82/82 y 144,8 / 228,7 / 165,5 s |
| Cielo ruta viva 30 compacto espejo | 82/82 y 143,9 / 229,5 / 166,4 s |
| Corrientes Cielo V9 | 71/71 |
| Vuelos largos | 21/21 |
| Volcán rutas 60 normal (fauna aislada) | 110/110 y 114,6 / 127,6 / 134,2 s |
| Volcán presentación 30 FPS, física de prueba original | 110/110 |
| Puentes de Volcán | 86/86 |
| Lava de Volcán | 66/66 |
| 8 fichas de dinámica V2 | Consistencia documental correcta |

Los resultados anteriores describen únicamente la base. Los tiempos son de simulación, no de un niño jugando. Las mediciones por bioma, procedencia de los ejemplos de Mario y las propuestas de adaptación están en sus respectivas ocho especificaciones. No se cuenta la pausa, carga ni tiempo inmóvil impuesto como parte de una ampliación de dos minutos.

Sondas de compatibilidad añadidas durante el estudio: modelo de avance 792/792 en 24 perfiles, contrato de portones 288/288, rejuego 47/47. La duplicación de la definición local de 7-1 conserva intacto el recurso previo al anexar terreno (16 frente a 17 secciones del recurso de diagnóstico); existen dos Areas reales conectadas al checkpoint y dos imágenes de farol. Las listas de travesías del escenario y del curso Cielo son copias distintas (15/15), por lo que añadir un cruce exige actualizar las dos, no asumir que comparten referencia. El límite de recuperación de objetos acababa en 41470 con ancho 41370; debe desplazarse coherentemente además de la cámara y la pared.

Cierre de la etapa de estudio: **18:25:34 CET**, más de 30 minutos desde el encargo. Las ocho fichas propuestas y los documentos ya estaban en el commit local de documentación antes de la primera edición de código de producción; se inició la implementación paralela tras ese cierre. Referencia de trabajo 58e3b5a (documentación), base pública afe39f6.
