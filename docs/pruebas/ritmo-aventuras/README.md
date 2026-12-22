# Ritmo de las aventuras · revisión de Super Diego 0.45

[Encargo escrito antes de cambiar el juego](ENCARGO.md) ·
[Matriz de referencia de las 24 aventuras](matriz-base.md) ·
[Guion de primera partida en móvil físico](primera-partida.md).

La base es la revisión de diseño de la PR #12 (`3ba3722`). La comparación
abarca los ocho mundos; los cambios jugables de esta entrega se concentran
en Bosque Esmeralda, Cumbres de Hielo y Volcán de Obsidiana, nueve aventuras.
No se cambian botones, acceso libre, prólogo, jefes o secretos aprobados.
Se mantienen las llaves, faroles y piezas de colección con sus IDs originales.

## Qué hace diferente cada tramo

| Fase | Lo que se repetía | Qué decide Diego ahora |
| --- | --- | --- |
| 1-1 | Lanza otra vez para abrir la raíz. | Saltar a un apoyo firme o ganar altura con la rama y la copa. |
| 1-2 | Repite el portón de dos marcas que usó en 1-1. | Agacharse bajo cobertura o pasar por arriba, con o sin Ramón. Más adelante la liana tensa el puente original; la piña sigue como alternativa. |
| 1-3 | Tras embarcar en otra liana, vuelve al mismo tiro doble. | Lee la sombra de Plumín y cambia de cota o baja a la red. Luego puede esquivar a Trompiz desde el suelo o enlazar los apoyos de copa. |
| 4-1 | Toma otro elevador del mismo tipo para alcanzar la llave. | Gana velocidad antes de saltar o asciende por apoyos de roca hasta la misma meseta. |
| 4-2 | Cruza otra de las mismas gargantas con un salto. | Mantiene impulso arriba o baja a un refugio y usa la pasarela que cae tras el aviso. El acceso a la recuperación se ve antes de elegir en viewport compacto. |
| 4-3 | Repite una hilera de losas que se rompen. | Cambia de cota entre dos grupos de losas o recupera el rumbo por abajo. Conserva el transbordador de la primera garganta. |
| 8-1 | Repite la misma válvula de enfriamiento. | Lee el descenso frío y decide si enlaza los apoyos de arriba o baja a la repisa de rescate. |
| 8-2 | Gira otra válvula para saltar por el mismo patrón; al volver, dos ruedas respondían al mismo gesto. | Pisa una prensa que sube con su peso o pasa sin levantarla. Las cuatro válvulas del banco intermedio se accionan por separado y pueden usarse en ambos sentidos. |
| 8-3 | Los dos primeros cauces podían abrirse simultáneamente al agacharse en el banco común. | Dos respiraderos alternan sus avisos: enlaza ambos saltos o para en la roca central. Después elige entre cornisa y paso agachado; el Obsidionte cambia la lectura del puente final. |

[Pruebas y recorrido de Bosque](BOSQUE.md) · [Pruebas y recorrido de Hielo](hielo/README.md) ·
[Pruebas y recorrido de Volcán](volcan.md) · [Encuentros de fauna grande](fauna.md).

El Bosque pasa de 9/15/15 a 7/12/12 portones. Los relevos nuevos dividen
el inventario en tramos con hasta cuatro cierres; entre ellos también hay
acciones antiguas como los barrancos. Se retiran 16 dianas que repetían
la misma apertura, sin quitar las de los puentes que siguen en uso.
El recuento por sí solo no mide la variedad percibida.

## Cómo se comprueba

Se separan los recorridos con controles virtuales, los casos de tacto explícito
y las composiciones de cámara. Una captura posada informa de la posición de las
piezas, no demuestra que se alcancen con el mando. Las pruebas situadas antes
de una maniobra registran contacto y salida; las rutas desde el selector y
desde el inicio verifican accesos, guardados y meta. En cada entrega se
registran las pruebas y el SHA de la versión que realmente las ejecutó.

Las cifras a 30 y 60 se refieren a simulación, no a la velocidad en Android.
Las medidas del renderer Linux por software sirven para comparar, no para
certificar fluidez en móviles. Quedan aparte la primera partida humana,
la lectura con distintos jugadores y una prueba en dispositivo físico. El [primer perfil con reloj real](perfil-intermedio.md)
documenta su propio SHA, antes de la segunda pasada de Volcán y el ajuste final del aviso glaciar.
Consulta también el [perfil focal de Volcán](perfil-volcan.md) y las
[herramientas para reproducir los perfiles y recorridos](../../../tools/qa/ritmo/comparacion/README.md).

### Comprobación adicional del APK

La prueba del APK abre Hielo 4-2 y Volcán 8-3 mediante sus tarjetas reales
antes de volver al ensayo de Bosque 1-1. En cada una comprueba la escena y
su fauna importada, toca el botón Salto y vuelve al mapa por Pausa. Solo la
compilación Android de prueba registra coordenadas de esos controles. Esta
comprobación distingue un problema al exportar o entrar de un fallo de ruta;
no afirma que el emulador haya jugado las dos aventuras de principio a fin.
