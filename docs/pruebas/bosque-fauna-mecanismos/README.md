# Bosque Esmeralda · revisión conjunta de fauna y mecanismos

Base 888e87ba77b3a83aacb13e901eb02c9dda59d2c8, posterior a la fusión de PR #12.
[Encargo de revisión](ENCARGO.md) · [Medidas y arte de fauna](../bosque/tamanos-fauna/README.md) ·
[Ficha y comparativas de mecanismos](../revision-bosque-mecanismos/README.md).

## Resultado de diseño

Se varían 48 de las 177 plazas
existentes, sin añadir enemigos, vidas ni puntos de daño. Alturas de perfil:
Lengüín 39/50, Velaluz 47/58, Bananeco 58/68/84, Avellanín 54/76, Trompiz
49/62/106 px lógicos. La talla grande de Trompiz conserva la ruta de doble
cota anterior. Mantener el adulto aislado, aviso suficiente, hueco real
para la evasión y pisotón coherente con su cuerpo. [Comparativa a escala
de píxel nativo](../bosque/tamanos-fauna/detalle-tallas.webp).

Las piezas de diana pintadas se dispersan según el impacto de piña o
lengua. Las dos sujeciones de un portón se liberan de manera independiente.
La última mueve la madera y su área sólida juntas (0,45 s); las dos
barreras bajas de 1-3 se hunden para no tapar el recorrido alto.
Las pasarelas crecen desde ambos anclajes y el paso se publica físicamente
cuando se asienta (0,60 s). No se repone un solo portón/diana retirados
en la revisión de ritmo precedente. La ayuda describe que las raíces ceden
en lugar de afirmar un paso libre mientras aún hay madera sólida.
El [encuadre compacto](../revision-bosque-mecanismos/encuadre-compacto.webp)
solo se desplaza cerca de los puentes de Bosque en ventanas lógicas bajas;
la inspección previa mostraba los brotes recortados y ahora se ven las dos
orillas durante la apertura.

## Verificación integrada

Godot 4.7.2 exacto, comandos en los scripts de cada sección. Las cifras
siguientes indican comprobaciones por tasa de simulación, no partidas
completadas por un usuario ni lecturas de FPS del dispositivo:

| Prueba | 30 | 60 |
| --- | ---: | ---: |
| Alcance: las 24 aventuras reales | 163/163 | 163/163 |
| Tamaño y contacto de la fauna | 718/718 | 718/718 |
| Margen de reacción (15 encuentros por tasa) | 48/48 | 48/48 |
| Ramón y fauna grande, normal y espejo | 18/18 | 18/18 |
| Montura y talla con otro guion | 14/14 | 14/14 |
| Impacto, portón, puente, colisión y recuperación | 155/155 | 155/155 |
| Dianas de Ramón | 33/33 | 33/33 |
| Llaves en las copas | 40/40 | 40/40 |
| Ritmo y rutas alternativas | 51/51 | 51/51 |
| Tres recorridos de principio a meta, recuperación y Nudor | 176/176 | 176/176 |
| Encuadre para ventanas bajas y mandos | 72/72 | 72/72 |

Los otros casos locales cubren montura/tronco, aviso con fauna, mecánicas
originales, paneles de ayuda, rotura, y recuperación real. La prueba
`test_forest_revision_scope.gd` se generó ejecutando la referencia de main;
comprueba todos los 1.920 IDs y posiciones de premios de las 24 aventuras,
los dos faroles, tres llaves, claros, dianas/puentes/portones, terreno, plazas
de enemigos y los cuerpos de las otras 21 aventuras. Se ejecuta como puerta
de calidad de esta revisión (no fija el diseño para futuras revisiones
autorizadas). El juego se abre desde el catálogo real de aventura, no la
escena vacía. La ruta completa se midió con combate aislado: 236,92,
391,97 y 427,25 segundos simulados, iguales a la base; no son duraciones
de primera partida.

Con ventana de juego Compatibility se capturaron 8 escenas de fauna y
39 estados de mecanismos del conjunto integrado, sin errores de captura.
La nueva sonda de encuadre verificó 72/72 en ambas tasas; se volvieron a
capturar los 39 estados de mecanismos en la ventana 1200×540. El recorrido
de interfaz abrió las nueve aventuras de Bosque, Cumbres de Hielo y
Volcán desde la portada, película, tarjeta, dirección táctil y retorno por
Pausa al mapa: 86/86 incluyendo las imágenes, con perfil nuevo.

## Rendimiento local de encuentros

`tools/qa/bosque/perfil_encuentros.gd` mide reloj real, no --fixed-fps.
Ventana 960×540, referencia lógica 1280×720, Compatibility llvmpipe Mesa
CPU (tres hilos/acotado a tres núcleos), sin VSync forzada por el motor,
tres marchas por fase de 120 px en plazas próximas a Bananeco,
Avellanín y Trompiz. Comparativa control A2 → candidata B → control A3:
27/27 marchas verificadas, tres corazones intactos. Mediana de p95 por
marcha 29,05 / 22,66 / 27,28 ms respectivamente. Mediana memoria de
texturas 264,18 MiB en los tres pases. Otras series del agente de fauna
mostraron tiempos variables, incluso candidatos más lentos en software
con carga concurrente; su comparación en el mismo proceso de área aislada
no observó una penalización consistente. El dato de marcha no acredita
60 FPS estables ni ausencia de ralentización en un teléfono físico.

## Rendimiento local de la apertura

`tools/qa/bosque/perfil_mecanismos.gd` activa las dianas por su señal normal
para comparar una ventana de render de 1,25 s, no para acreditar disparos
reales. Dos repeticiones de puente y portón en cada aventura, ventana
1200×540 lógica, llvmpipe y reloj real. En los seis ensayos de comparación
inicial y alternativas, las 72 aperturas quedaron completadas y sin daño.
La versión intermedia de los amarres llamaba ocho veces al dibujado de
cada banda curva; para evitar esa sobrecarga, el candidato final agrupa
exactamente sus triángulos, UV, tintes y textura en un único dibujo para
cada cable nuevo. No modifica la geometría física.

| Pase | Puente p95 mediana (ms) | Portón p95 mediana (ms) | Puente llamadas mediana | Portón llamadas mediana |
|---|---:|---:|---:|---:|
| Referencia A1 | 28,18 | 26,16 | 110,65 | 90,30 |
| Candidato previo B | 30,30 | 27,44 | 118,45 | 110,20 |
| Referencia A2 | 31,37 | 27,93 | 111,60 | 90,35 |
| Candidato final por triángulos C | 31,72 | 28,12 | 110,95 | 96,20 |

Una alternativa de polígono recortado tuvo una muestra atípica de 154,96 ms
al comienzo (no se reprodujo al repetir el pase); se prefiere la geometría
indexada idéntica, que reduce llamadas respecto a B sin recalcular la
triangulación. La medición final solo describe estos puntos de software
y no acredita el rendimiento de Android, ni permite prometer que no
habrá una caída de fotogramas en dispositivos físicos.

## Estado de plataformas

El cierre nativo de Godot 4.7.2 tras las seis comprobaciones de Trompiz
de la PR anterior (#358, Windows) estaba identificado antes de esta
revisión. Aquella PR se fusionó explícitamente por petición de Ramón con
Android ya validado. La prueba nativa de este candidato conserva
los pasos fijos de 30/60 con reloj acotado para el encuentro y exige
código de salida correcto. Si el motor vuelve a cerrar, se registra el
módulo, la excepción y el offset disponibles sin volcar memoria; no se
ignora el error. La causa no está demostrada. La prueba de dos
aserciones de Lengüín de la suite histórica `test_forest_expansion` a 30
ya fallaba en la base; el agente de mecanismos lo reprodujo sin sus
cambios, y a 60 su suite pasó. Las nuevas comprobaciones de avisos y
evasión se ejecutan a las dos tasas y no dependen de esa excepción.

Pendiente ejecutar la CI de Windows y el APK ARM64 en el emulador para
este commit y, después, una primera partida en teléfono físico. El
auditor de Android añade la apertura de Bosque 1-2 y 1-3 por tarjeta
normal y comprueba la variedad de alturas que crea el APK, salto táctil
y vuelta por Pausa; no teletransporta ni declara recorrer todo el bosque.

## Resultado final del conjunto local

Se repitieron después del encuadre y del agrupado de triángulos las
verificaciones seleccionadas de la revisión: **47/47 ejecuciones Linux
correctas**, 11.113 comprobaciones en total (incluye repeticiones a ambas
tasas). Alcance, rutas de Bosque, fauna, ventanas de reacción, puentes y
montura, más regresiones transversales de la campaña, cartas, cambio de
fase, colección e identidad. El cambio de fase ejecutó 169 comprobaciones
y no dejó nodos huérfanos. El selector de guardianes no crea victorias.
Los 21 casos Python de auditoría Android, la ficha v2 más nueve fichas de
Bosque (10/10) y las 24 unidades del validador pasaron.

La última pasada Compatibility obtuvo de nuevo 39/39 imágenes de
mecanismos y 8/8 de fauna, sin errores. Al contrastar las 39 capturas de
mecanismos **antes y después del agrupado de triángulos** (misma ventana
y guion, ambas a 1200×540), la mediana de la diferencia absoluta media
de RGB fue 0,0002 y la mayor 0,0013, sobre 255 niveles por canal:
la agrupación conserva prácticamente idéntica la lectura renderizada.
La CI de la nueva rama y el APK instalable todavía deben verificarse.
