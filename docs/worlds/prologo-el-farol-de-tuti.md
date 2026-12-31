# Mundo 0 · El farol de Tuti (0.37.1)

Prólogo opcional y rejugable, antes de Bosque 1-1. Diego pregunta por las
luces, Tuti le explica que ayudan a encontrar el camino a casa y los dos
encienden los faroles. Calderón trae una jaula abierta: Nudor y Manglón
cierran el paso; Tuti retrocede, la puerta y el cerrojo se cierran y los
ocho guardianes salen formando una escolta atada a la misma carga. El
último intercambio deja claro el rescate y por qué empieza en Bosque.

El recorrido y las rampas conservan los mismos colliders y mandos. El
puente y las repisas alinean su superficie visible con el apoyo físico;
los árboles se colocan por la raíz visible, no por el borde de la textura.
La marcha de Tuti reutiliza las seis fases de Diego, con zancada ajustada
a su talla, apoyos alternos, pie fijo durante la fase de carga y marcha
hacia atrás cuando retrocede de cara a Diego. Usa el raster existente,
sin fotografías nuevas. El diálogo deja jugar durante el recorrido,
baja la música, conserva subtítulos y termina al salir u omitir.
El marcador narrativo sigue separado de la campaña.

## Voces

Diálogo original, voces sintéticas ficticias en castellano. Generadas
localmente con [Piper](https://github.com/OHF-Voice/piper1-gpl), modelo
[Sharvard medium es_ES](https://huggingface.co/rhasspy/piper-voices/blob/f91ed70ea42ea6cd64ed84e69e1d005dade0b9d7/es/es_ES/sharvard/medium/MODEL_CARD).
Fuente de entrenamiento Sharvard, [University of Edinburgh DataShare](https://datashare.ed.ac.uk/handle/10283/574),
[CC BY 3.0](https://creativecommons.org/licenses/by/3.0/); véase también la
atribución a Hi-Fi TTS de la ficha del modelo. Se editó la prosodia, se
diferenció el registro de los personajes y se normalizaron las ocho
pistas mono Ogg. Se publican solo las pistas renderizadas, no el modelo,
el sintetizador ni grabaciones del usuario.

En la revisión de los guardianes, Diego la llama **Tuti** en las tres
interpelaciones (inicio, puente y captura), también en las dos que aparecen en la
película de carga. La revisión V4 elimina también esa identificación histórica de toda presentación: el nombre de hablante y objetivo usan Tuti. [Retomas, atribución, sincronía y verificación](../../tools/authoring/intro_tuti/VOZ.md).

## Verificación

Las pruebas de Mundo 0 comprueban marcha, cierre, traslado con ocho
guardianes, orden de las respuestas, recorrido completo con toques,
repetición, omisión y guardados intactos. La comprobación Android pasa por
la entrada desde el mapa, verifica la pista inicial empaquetada y
enciende el primer farol antes de volver a Bosque 1-1. No sustituye una
prueba en móvil físico.

## Revisión 0.46.4 · Faroles de Tuti

[Spec V4](../specs/gameplay/prologo-y-portada-faroles-tuti-v4.md) aprobada. Tres gestos físicos distintos enseñan el papel de la luz; asistencia visible para mandos y movimiento reducido, pista de Tuti durante el secuestro y continuidad visual con Bosque 1-1. Marca editorial en portada y película. Datos persistentes y campaña intactos. Las pruebas y limitaciones quedan en [informe V4](../pruebas/prologo-faroles-v4/RESULTADOS.md).
