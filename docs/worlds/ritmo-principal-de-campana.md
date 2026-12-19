# Ritmo jugable del camino principal

Base contrastada: 0.35.0, `49f3af7`. Las 24 aventuras de campaña
conservan inicio, distancia y meta, tres llaves, dos faroles jugables,
el recuento 74/80/86 y las zonas secretas. Este ajuste no añade una
nueva fase ni convierte la colección en requisito.

## Aplicación

| Mundo | Recorrido |
| --- | --- |
| Bosque | El prólogo tiene una raíz baja que pide saltar. Después, la repisa permite caer sobre Lengüín; su rebote alcanza la rama y desde ella se llega al agarre de liana para cruzar por las hojas o se baja sin penalización. En las siguientes fases, la baja aproximación permite enlazar con cornisas antes separadas. |
| Coral | La primera corriente se aprende en el agua real, desde una boca reconocible. Las siguientes combinan impulso horizontal, burbujas ascendentes y cambios de profundidad; el jugador conserva la dirección y puede evitarlos. La superficie se queda inmóvil y la mayoría de la ruta sigue bajo el agua. |
| Ruinas | Las aproximaciones de arenisca encadenan escalones cortos antes de los espejos del recorrido. No hay dianas nuevas ni se cambia ninguna placa o requisito solar. |
| Hielo | El apoyo bajo también conserva la inercia, ofrece otra altura antes de la curva y no constituye una quinta zona de nieve. Un salto normal permite llegar a su cara superior. |
| Cristal | Las cornisas de eco tienen colisión y elevación de amplitud baja: el brillo anuncia el pulso, pero su punto bajo se alcanza con un salto. Se añaden cornisas a la cadena cuando ya se ha visto el ritmo, sin reescribir las notas de las geodas. |
| Pantano | En el primer cruce real, la balsa reacciona al peso antes y tarda menos en cruzar. Sigue sin salir sola ni sustituye el contrapeso en otros tramos. |
| Islas | La primera corriente de práctica y hasta dos corrientes posteriores sostienen antes la subida de Diego, sin cambiar el balcón de llegada. No hace falta apretar salto mientras se asciende. |
| Volcán | Las primeras travesías reducen la fase roja, no el aviso de vapor ni la protección de las rocas negras. Cruzar en el hueco correcto encadena los apoyos y reduce la espera. |

Los apoyos de entrada y recepción se leen dentro del escenario. Las
dinámicas nuevas siguen el estado del mundo: pausa congela los pulsos;
la rama y liana reinician la parte posterior al lugar de reaparición.
No se añaden botones a los mecanismos, ni animaciones obligatorias que
corten el control de Diego.

## Verificación

`test_campaign_main_rhythm.gd` carga las 24 aventuras reales y prueba
el uso físico de los apoyos y corrientes, navegación sin doble salto
en la muestra, y el encadenado de Bosque con un enemigo real. No prueba
una partida física en un teléfono ni mide cuánto tarda un jugador
nuevo en aprender los movimientos. Usa entradas virtuales deterministas
para aislar la geometría y los mecanismos del ruido de la fauna;
las pruebas de mandos y enemigos se ejecutan por separado.
