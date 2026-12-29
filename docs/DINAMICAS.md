# Dinámicas y progresión de Super Diego

[Guardianes V2](specs/gameplay/jefes-finales-revision-v2.md): resolver una maniobra propia de cada bioma, acertar al cierre y vencer mediante el escenario. Conserva los objetos renovables, las fases y la selección libre.

Campaña vigente: [Rescatar a la abuela Tuti · 0.36](worlds/rescate-de-tuti-036.md).

[Recorridos principales 80/20 · 0.39](worlds/recorridos-campana-8020.md):
ascensos, buceo, pirámide, hielo, ondas, navegación, vuelo y presión.

[Ritmo entre fases · 0.40](worlds/ritmo-entre-fases.md): cada segunda y tercera
aventura cambia la decisión principal, no solo el número de obstáculos.
[Ficha de carámbanos](dinamicas/carambanos_cumbres.json) ·
[Ficha de lluvia de arena](dinamicas/lluvia_arena_ruinas.json).

## Campaña · Entradas y composición independiente V3 (24-12-2026, 17:26)

[Especificación V3](specs/gameplay/entradas-rutas-independientes-v3.md): 54 hitos de decisión físicos en los ocho mundos, señales moldeadas con materiales de cada bioma y presentación visual aislada del otro brazo dentro de la expedición. Se conservan colisiones, mandos, fauna y misión.

## Campaña · Expediciones independientes V2 (24-12-2026, 16:23)

[Especificación común V2](specs/gameplay/bifurcaciones-independientes-v2.md) · dos vías sustanciales por fase con soporte real, separación de terreno y fauna propia; hitos de misión comunes. Los ocho mundos tienen diseño independiente: [Bosque](specs/gameplay/01-bosque-bifurcaciones.md), [Coral](specs/gameplay/02-coral-bifurcaciones.md), [Ruinas](specs/gameplay/03-ruinas-bifurcaciones.md), [Hielo](specs/gameplay/04-hielo-bifurcaciones.md), [Cristal](specs/gameplay/05-cristal-bifurcaciones.md), [Pantano](specs/gameplay/06-pantano-bifurcaciones.md), [Cielo](specs/gameplay/07-cielo-bifurcaciones.md), [Volcán](specs/gameplay/08-volcan-bifurcaciones.md). Las decisiones locales V1 conservadas no cuentan como expediciones.

Fichas v2 del nuevo diseño: [Bosque](dinamicas/bosque_expediciones_independientes_v2.json), [Coral](dinamicas/coral_expediciones_independientes_v2.json), [Ruinas](dinamicas/ruinas_expediciones_independientes_v2.json), [Hielo](dinamicas/hielo_expediciones_independientes_v2.json), [Cristal](dinamicas/cristal_expediciones_independientes_v2.json), [Pantano](dinamicas/pantano_expediciones_independientes_v2.json), [Cielo](dinamicas/cielo_expediciones_independientes_v2.json), [Volcan](dinamicas/volcan_expediciones_independientes_v2.json). [Evidencias de integración](pruebas/campana-rutas-independientes/RESULTADOS.md).

## Campaña · Bifurcaciones cortas V1 (histórico, 24-12-2026)

[Especificación común](specs/gameplay/bifurcaciones-campana.md). Siete mundos amplían
las decisiones de recorrido sin duplicar la misión común; Cielo conserva V9.
Fichas v2 independientes (los resultados completos y límites están en cada prueba):

- [Bosque: copas y sotobosque](dinamicas/bosque_bifurcaciones.json)
- [Coral: superficie y buceo](dinamicas/coral_bifurcaciones.json)
- [Ruinas: azoteas y galerías](dinamicas/ruinas_bifurcaciones.json)
- [Hielo: crestas y pista](dinamicas/hielo_bifurcaciones.json)
- [Cristal: vetas y geodas](dinamicas/cristal_bifurcaciones.json)
- [Pantano: raíces y cauces](dinamicas/pantano_bifurcaciones.json)
- [Volcán: cornisas y bancos](dinamicas/volcan_bifurcaciones.json)

## Bosque Esmeralda · tamaños y mecanismos (22-12-2026)

La revisión de escala conserva las 177 plazas y la presentación 3/4/5 de
especies. La rotura por piña o lengua, los dos amarres de cada portón y el
crecimiento desde ambas orillas de los puentes se verifican con el cuerpo
real, no solo con su dibujo. No reaparecen las dianas eliminadas en la
revisión de ritmo anterior. Las raíces bajas de 1-3 se recogen en el suelo
para dejar libre la ruta de lianas. [Ficha v2](dinamicas/acabado_mecanismos_bosque.json) ·
[Pruebas de mecanismos](pruebas/revision-bosque-mecanismos/README.md) ·
[Escalas de fauna](pruebas/bosque/tamanos-fauna/README.md).

## Bosque Esmeralda · decisiones y anatomía de fauna (23-12-2026)

[Especificación v2](specs/gameplay/01-bosque-fauna-v2.md) · [Ficha](dinamicas/fauna_inteligente_bosque_v2.json) · [Alcance anatómico](dinamicas/alcance_anatomico_bosque.json) · [Resultados y pendientes](pruebas/bosque-fauna-inteligente/RESULTADOS.md). Cinco especies con decisiones, alcance físico por talla y lengua desde la boca; mantiene el reparto y las rutas. Revisión en rama, sin fusionar.

## Fauna normal · persecución reactiva (23-12-2026)

La persecución es locomoción física y reactiva, no el vaivén A–B
con la bandera de detección activada. La criatura aprovecha su
apoyo, rango y anatomía, acelera mucho respecto al paseo tranquilo y
sigue a Diego aun durante la preparación del golpe mientras lo vea.
Tras la ejecución se asienta físicamente y continúa sin volver a A/B.
La velocidad y el desplazamiento se contrastan con la marcha y carrera
normales de Diego, no con una entrada artificialmente lenta. El terreno y los refugios prevalecen; los ataques ya
comprometidos no cambian de destino mágicamente. La preparación se
lee en el cuerpo, sin dianas ni trazas anticipadas.
[Contrato común](specs/gameplay/fauna-persecucion-reactiva.md) ·
[Bosque](specs/gameplay/01-bosque-fauna-v2.md) ·
[Ruinas](specs/gameplay/03-ruinas-fauna-v3.md) ·
[Diagnóstico v4](pruebas/fauna-persecucion-reactiva/RESULTADOS.md) ·
[Diagnóstico v5, velocidad y continuidad](pruebas/fauna-persecucion-v5/RESULTADOS.md).
Ampliación independiente a los cinco biomas restantes solicitados:
[Hielo](specs/gameplay/04-hielo-fauna-v5.md) ·
[Cristal](specs/gameplay/05-cristal-fauna-v5.md) ·
[Pantano](specs/gameplay/06-pantano-fauna-v5.md) ·
[Cielo](specs/gameplay/07-cielo-fauna-v5.md) ·
[Volcán](specs/gameplay/08-volcan-fauna-v5.md).
Costa de Coral, jefes, terreno y controles quedaron fuera de ese primer alcance.

### Costa de Coral · ampliación de combate submarino

[Aprobación y spec independientes](specs/gameplay/02-coral-combate-submarino.md).
Salto/Brazada con dirección activa en profundidad permite un impulso breve
con impacto físico; sin dirección o cerca de superficie conserva brazada
normal. Acción mantiene objetos, mecanismos y portones. Las cinco especies
de catálogo y cuatro encuentros de ruta tienen vulnerabilidades acuáticas,
caza real y ataques comprometidos; el tiburón se repele sin abrir la roca.
Se conservan Corazán y los otros siete mundos. [Pruebas](pruebas/coral-combate-v5/RESULTADOS.md).

## Identidad jugable de los ocho mundos · 0.35

[Diseño, progresión y evidencias](worlds/dinamicas-ocho-mundos-035.md). Cada mundo distingue una acción, no solo el decorado. No se añaden fases, botones ni secretos.

Diseño para un niño de 10 años: ocho mundos, cada uno con tres aventuras y un jefe posterior. Los niveles superados siguen disponibles. Cada aventura requiere tres llaves de su ambiente, recogidas automáticamente y sin ocupar las manos; hojas, cristales y secretos permanecen opcionales.

[Banda sonora de los ocho mundos](BANDA_SONORA.md).

[Identidad jugable de los ocho mundos](MUNDOS_CON_MECANICAS_PROPIAS.md).

[Combates finales y arrojadizos por hojas](jefes/COMBATES_Y_ARSENAL.md).

[Depredadores de Costa de Coral](dinamicas/depredadores_coral.json) y
[recorridos, capturas y resultados](pruebas/coral/README.md).
Las conchas del refugio protegen durante la embestida. En el pecio se alternan
mordida y descarga. En la zanja, una brazada a tiempo permite atraer al tiburón
hacia un arrecife quebradizo.

[Costa de Coral bajo el mar: arrecifes, corrientes y zanjas del faro](worlds/costa-de-coral-sumergida.md).

[Rediseño de Costa de Coral: patrullas, vuelos y rutas altas](worlds/costa-de-coral-ritmo.md).

## Bosque Esmeralda · rebotes, lianas y copas

El ensayo del rebote en 1-1 enseña a ganar altura sin cerrar el camino bajo. En 1-2 la fruta, la montura y el tronco introducen una elección de ritmo. En 1-3 la sombra del ave anticipa el cruce de liana y la red de hojas permite recuperarse. No cambian el acceso libre a las fases, los claros, las tres llaves ni los secretos existentes.

[Fichas de 1-1](niveles/world_01_level_01.json), [1-2](niveles/world_01_level_02.json) y [1-3](niveles/world_01_level_03.json) · [Rama elástica](dinamicas/ramas_elasticas.json), [fruta tensada](dinamicas/fruta_tensada_bosque.json) y [cruce de copas](dinamicas/cruce_copas_ave_bosque.json) · [Diseño y verificación](worlds/bosque-rebote-montura-copa.md).

## Ruinas del Sol · Leer la luz, esperar la arena, fijar el peso

La [segunda revisión](worlds/ruinas-piramide.md#segunda-revisión-de-la-especificación-03--estado-vigente)
de la especificación 03 conserva las decisiones principales y añade
variedad en toda la aventura, en lugar de repetir sus cámaras. 3-1 lee la
próxima orientación antes de girar, elige pórtico o altura y explora un patio
hundido; 3-2 elige caminos reversibles con arena que modifica el apoyo y
una pesa antigua de exploración opcional; 3-3 sostiene, fija y usa contrapesos
para ascender, con gradas de recuperación y la losa diagonal. Los relés
históricos tienen rayos locales reales y las hojas mantienen su colisión
hasta despejarla físicamente. Se conservan las tres llaves, dos faroles sin
cura, tres claros, los ID de colección, secretos aprobados y mandos clásicos.

[Fichas de 3-1](niveles/world_03_level_01.json), [3-2](niveles/world_03_level_02.json)
y [3-3](niveles/world_03_level_03.json) ·
[Reflejo de símbolos gemelos](dinamicas/reflejo_simbolos_gemelos.json),
[desvío por arena](dinamicas/desvio_arena_reflectores.json),
[alineación con contrapeso](dinamicas/alineacion_doble_contrapeso.json),
[pesa solar](dinamicas/pesa_solar_contrafuerte.json) ·
[Revisión independiente](pruebas/ruinas/revision2-auditoria-independiente.md)
y [evidencias de mecanismos](pruebas/ruinas/v2-mecanismos.md).

## Cumbres de Hielo · Una decisión por fase

[Bajada y frenada](dinamicas/curvas_peraltadas_hielo.json) ·
[Carámbanos avisados](dinamicas/carambanos_cumbres.json) ·
[Cornisa progresiva](dinamicas/cornisa_fractura_progresiva_hielo.json) ·
[Recorridos y verificación](worlds/hielo-fases-carambanos-cornisas.md).
La velocidad abre una ruta alta, pero la frenada y la recuperación inferior son alternativas jugables. Se conservan llaves, faroles, secretos y colección.

## Volcán de Obsidiana · Puentes basculantes

[Ficha de la dinámica](dinamicas/puentes_basculantes_obsidiana.json) ·
[Criterios y evidencias](pruebas/volcan/README.md).
La carga en el extremo obliga a elegir el momento del salto. Si se pierde el
equilibrio, la repisa inferior da una segunda oportunidad. El aprendizaje
progresa del eje al pistón de vapor y a los anclajes bajo carga.

## Variación del recorrido principal · Bosque, Cumbres de Hielo y Volcán

La [matriz de las 24 aventuras](pruebas/ritmo-aventuras/matriz-base.md) separa las acciones que se repiten de los cambios puramente visuales. La intervención mantiene los tres retos de llave, dos faroles sin curación y los secretos ya aprobados. Se sustituye un tramo que repetía decisiones en cada fase; no se añaden peajes ni botones.

- **Bosque:** [enlazar cotas](dinamicas/enlazar_alturas_bosque.json), [cobertura y contrapeso](dinamicas/cobertura_contrapeso_bosque.json), [red y elección de cota](dinamicas/paso_red_bosque.json). [Recorrido y pruebas](pruebas/ritmo-aventuras/BOSQUE.md).
- **Cumbres de Hielo:** [peralte con dos trazadas](dinamicas/cresta_doble_trazada_hielo.json), [pasarela desde el nicho](dinamicas/pasarela_del_nicho_hielo.json), [relevo de losas](dinamicas/relevo_de_losas_hielo.json). [Recorrido y pruebas](pruebas/ritmo-aventuras/hielo/README.md).
- **Volcán:** [descenso basáltico](dinamicas/descenso_basaltico_resguardo.json), [prensa de embarque](dinamicas/prensa_de_embarque.json), [cornisa y túnel](dinamicas/cornisa_sobre_cauce_seco.json) y [respiraderos alternos](dinamicas/doble_exhalacion_obsidiana.json). [Recorrido y pruebas](pruebas/ritmo-aventuras/volcan.md).
- **Fauna de gran formato:** [protección, ataque anunciado y rutas alternativas](pruebas/ritmo-aventuras/fauna.md). Se modifica una plaza donde cambia la maniobra, no el tamaño de toda la especie.

## Costa de Coral 2-3 · El faro de las mareas

[Recorrido y secreto aprobado](niveles/world_02_level_03.json) · [Relevo de balsas](dinamicas/relevo_de_balsas.json) · [Plan de campaña](PLAN_CAMPAÑA.md). [Corazán](jefes/corazan.md) cierra el mundo tras las tres victorias.

## Costa de Coral 2-2

Un elevador sobre arena permite ensayar antes de los muelles altos. Los muelles tienen un elevador a cada lado para que Diego pueda volver a por llaves pendientes. El tótem después del segundo farol señala tres repisas bajo la cubierta del muelle de las conchas. Allí hay hojas y un corazón extra por intento. Tres cristales de dificultad intermedia se encuentran en terrazas elevadas. [Ficha del nivel](niveles/world_02_level_02.json).

## Costa de Coral 2-1

Cinco balsas enlazan orillas con una parada amplia para embarcar y volver a por llaves pendientes. El segundo farol precede al tótem de conchas que señala la gruta opcional aprobada. Diego pasa agachado, recoge hojas y una vida extra por intento y sale por peldaños de roca. El arrecife permite cruzar por arriba. [Ficha, duración y verificación](niveles/world_02_level_01.json).

## Vuelos entre lianas de Bosque 1-2 · 0.14.0

Ocho murciélagos Nóctilo siguen rutas fijas, sin persecución, en grupos de 2, 3 y 3. El primer vuelo se observa sobre suelo firme; después se combinan alturas con trepa y saltos. Se conserva la recuperación por barranco y farol. Es la segunda dinámica nueva junto a las setas; no exige derrotas ni cambia el secreto. [Ficha](dinamicas/vuelos_entre_lianas.json) · [Pruebas](pruebas/vuelos-0.14.0.md).

## Secreto de Bosque 1-2 · 19-10-2026

El usuario elige subir por una liana y recorrer las copas como secreto. Tras el primer farol, un tótem señala el agarre aéreo; ARRIBA trepa manualmente la liana larga. Cinco copas con hojas llevan a una vida adicional por intento y tres ramas permiten bajar al camino. El acceso permanece, el premio no se repite al reentrar y las tres llaves siguen en la ruta principal. La elección real y sus límites figuran en [Bosque 1-2](BOSQUE_1_2.md).

## Dos puntos de guardado en cada aventura · 19-12-2026

Las 24 aventuras de campaña tienen exactamente dos puntos de guardado en la parte interior del recorrido; activarlos conserva las vidas actuales y su máximo. En Bosque 1-1 se usan los claros firmes de autoría de x=12390 y x=36390 (antes de compactar). El claro del medio (x=24390) conserva su suelo y su resguardo, pero no activa la reaparición. El entrenamiento y los reintentos de jefe no cambian.

La reaparición tras morir mantiene su comportamiento propio. Continúan la consolidación espacial del progreso anterior, el reinicio de lo posterior y la persistencia de colección, equipo y corazón secreto del intento. Los puntos no guardan una posición entre cierres de la aplicación.

## Autoría de niveles: decisiones del 18-10-2026

Aplicar el skill actualizado al diseñar niveles nuevos: incluir al menos una zona secreta opcional por aventura y, **antes de implementarla**, proponer y validar con el usuario su ubicación y lo que Diego hace dentro. Registrar la respuesta real; si cambia la ubicación o actividad, volver a consultar. Señalar siempre la entrada con un tótem del estilo del mundo, sin letras ni iconos flotantes; ofrecer entrada, premio y retorno físicos sin impedir las tres llaves.

Repartir los objetos especiales de colección por dificultad: iniciales y accesibles desde la aventura 1; intermedios (el escalón inmediatamente anterior al máximo) en la aventura 2; máximos en la aventura 3, última antes del jefe. Mantener hojas comunes en todas y retos alcanzables para 10 años. Esta regla de diseño no recoloca objetos existentes ni cambia automáticamente los trajes por hojas. No exigir todas las hojas ni colección completa para avanzar o desbloquear ropa.

Usar fichas versión 2 y el comprobador con `--actual`; con `--mundo`, adjuntar las tres aventuras y su jefe. Conservar fichas históricas en versión 1 sin inventar aprobaciones. Ver [decisiones del skill](../.agents/skills/crear-dinamicas-salto-heroes/references/secretos-y-coleccion.md).

## Colección y recompensas · 0.8.0

Regla vigente 0.11.1: las hojas acumuladas desbloquean pañuelo (12), chaleco (45), explorador (60), guardián (80), Ladybug (100) y Ladybug estelar (150), sin gastarse. Ningún traje exige colección completa, secretos, cristales ni fragmentos; sustituye los requisitos históricos de 0.8.0. Tres fragmentos opcionales, en el claro inicial, la gruta y las lianas, despiertan al acompañante Luci. La ropa es cosmética y estas recompensas no condicionan las tres llaves ni la salida.

El guardado inmediato conserva colección y equipo al morir, cerrar y rejugar, evitando duplicados por ID. Es independiente del reinicio espacial de los mecanismos y de los resultados. El vestuario pausa el juego; Luci se puede desactivar y no añade gestos. La duración principal mantiene la excepción anterior y no se atribuye tiempo medido a los coleccionables.

[Ficha de dinámica](dinamicas/coleccion_bosque.json) · [Reglas](RECOMPENSAS.md) · [Evidencia](pruebas/coleccion-0.8.0.md).

## Corrección anterior sobre plataformas reales · 0.7.5

Soltar abajo o deslizar arriba permite ponerse de pie debajo de las plataformas que se atraviesan al saltar. Solo un techo sólido mantiene la cápsula baja; sigue siendo posible salir avanzando o retrocediendo. El farol guarda las aperturas anteriores y restaura expresamente sus dianas, portones y colisiones, mientras rearma los puzzles posteriores. [Pruebas de retorno](pruebas/recuperacion-0.7.5.md).

## Recuperación y pasos bajos · 0.7.4

Diego puede avanzar y retroceder agachado bajo un bloque, con el mismo dedo que desliza abajo o con un contacto adicional. Si suelta abajo sin espacio para levantarse, otro arrastre le permite salir y recupera la postura al quedar libre.

Morir conserva lo resuelto antes del farol y restablece únicamente el tramo posterior: puentes, portones, sus dianas y piñas, enemigos y ciclos móviles. La posición de origen decide la recuperación, incluso al volver atrás. Las llaves y coleccionables del intento se conservan. Esta regla sustituye los reinicios globales y temporales descritos en las versiones históricas inferiores. [Contrato y pruebas](ARQUITECTURA.md#recuperación-por-farol-y-salida-agachado--074).

## Gruta secreta de hojas · 0.7.2

Junto al tótem de madera y musgo, alrededor de x=11610, agacharse abre la trampilla. El túnel permite caminar realmente por debajo del bosque: sigue las hojas hacia la izquierda, recoge el brote de vida y sal por el ascensor de x=10340. La galería mide 1890 px; el ascensor está separado de la entrada. Su cuarto corazón se concede una sola vez por intento y se conserva al reaparecer. El desvío es opcional y mantiene accesibles las tres llaves y los portones.

El tótem y las lianas tienen acabado raster coherente con el escenario. Las lianas conservan la velocidad del balanceo al saltar y el agarre se aproxima suavemente al nudo. El recorrido continuo de pruebas supera el barranco sin trasladar a Diego entre las cuerdas.

[Especificación del secreto](dinamicas/gruta_hojas_vida.json) · [Barranco de lianas](dinamicas/lianas_dianas_barranco.json) · [Datos del bosque](niveles/world_01_level_01.json).

## Estado y alcance

**Actualización 0.7.0 (prioritaria):** el bosque ahora consta de un prólogo y nueve tramos, 45 enemigos y tres llaves. La duración objetivo es **9,2–10,94 minutos estimados**, aproximadamente la mitad de la versión larga, por petición expresa del 17-10-2026. Se incorpora el [barranco de lianas y dianas](dinamicas/lianas_dianas_barranco.json): cinco lianas oscilantes que se enlazan saltando, con agarre automático aéreo y recuperación desde la orilla. Véase el [recorrido actualizado](niveles/world_01_level_01.json). Los valores de 19 tramos y 18–22 minutos descritos a continuación son **históricos (0.5.0)**, no el nivel que se exporta actualmente.

El bosque histórico 0.5.0 contenía 19 tramos, 81 enemigos con persecución (38 guardianes de plataforma), tres llaves repartidas en tres rutas, 19 pasos de dos marcas, ocho puentes, ocho troncos y 21 faroles. El guardado conserva resultados completados; cerrar reinicia el intento. La ampliación está integrada y la duración de 18–22 minutos sigue siendo estimada, sin medición del público objetivo.

[Recorrido actual](niveles/world_01_level_01.json) · [Raíces dobles](dinamicas/raices_dobles.json) · [Persecución](dinamicas/persecucion_bosque.json) · [Contenido y evidencia](BOSQUE_ESMERALDA.md). Las fichas antiguas del puente y los troncos conservan su contexto de integración inicial. La segunda aventura está integrada; la tercera y los jefes siguen pendientes. El inventario del skill está contrastado documentalmente hasta 0.11.1; revisarlo contra el código al integrar.

## Duración y recuperación

Para el **primer bosque** prevalece la reducción específica autorizada a unos 9–11 minutos. El objetivo general de 15 minutos para futuras aventuras sigue vigente si el usuario no decide lo contrario. Las medidas están pendientes de partidas reales.

Dimensionar cada aventura para al menos 15 minutos de ruta principal en primera partida normal. Usar inicialmente un presupuesto de 18–22 minutos y comprobarlo jugando; descontar pausas, cargas, cinemáticas, secretos y repeticiones por derrota. Las rejugadas expertas pueden ser más cortas. No imponer un tiempo de espera para abrir la puerta.

Introducir una o dos dinámicas obligatorias nuevas por nivel y alternar plataformas, exploración, combate y pequeños rompecabezas. Enseñar primero en un lugar seguro, practicar y combinar después. Repartir exactamente dos puntos de guardado en el interior de cada aventura; activarlos no cura. Calcular el intervalo de los tres tramos sin añadir faroles. Al reaparecer conservar el tramo anterior al farol y repetir el posterior; una diana pertenece al puente o portón que acciona aunque esté situada antes. Reponer herramientas imprescindibles y permitir regresar a una llave pendiente. Proponer guardado del intento como sistema nuevo para poder continuar otro día.

## Progresión propuesta del primer mundo

Bosque 1-2 tiene ahora su [recorrido principal integrado](BOSQUE_1_2.md), con [ficha versión 2](niveles/world_01_level_02.json) y [setas elásticas](dinamicas/setas_elasticas.json). El secreto sobre las copas elegido por el usuario está integrado. El nivel 3 y el jefe continúan como propuestas.

Los nombres y la distribución nueva son propuestas de diseño, no niveles ya implementados.

| Etapa | Dinámicas nuevas previstas | Progresión |
| --- | --- | --- |
| 1-1 · El despertar del bosque ampliado | Puente de diana y troncos viajeros | Integrado: prólogo y nueve tramos, lianas, gruta con tótem y tres llaves. 9,2–10,94 minutos estimados, pendientes de medir. |
| 1-2 · Las copas inquietas | Setas de rebote propuestas; combinar plataformas móviles y objetos intermedios | Explorar alturas. Vuelos entre lianas de Nóctilo integrados en 0.14.0 como segunda dinámica nueva. |
| 1-3 · El corazón de las raíces | Placas de peso propuestas; combinar avance agachado conocido y objetos máximos | Resolver pasos estrechos y mecanismos; practicar lanzamientos antes del jefe. |
| Jefe del bosque | Patrones y vulnerabilidad a objetos lanzados | Desbloquear tras completar las tres aventuras; ofrecer objetos de reposición y repetición del combate. |

No fijar los nombres ni las temáticas de los otros siete mundos a partir del catálogo de llaves. El mínimo de 15 minutos se refiere a las aventuras; el encuentro separado con el jefe tendrá un ritmo propio.

## Skill y fichas

Usar [`crear-dinamicas-salto-heroes`](../.agents/skills/crear-dinamicas-salto-heroes/SKILL.md), invocándolo como `$crear-dinamicas-salto-heroes`. Incluye reglas, catálogo, inventario verificado, plantillas JSON y ejemplos de un puente y una ampliación del bosque.

Guardar las fichas en `docs/dinamicas/<id>.json` y los recorridos en `docs/niveles/<id>.json`, y enlazarlos aquí. Registrar objetivo, controles, aprendizaje, dependencias, éxito, fallo, recuperación, persistencia, accesibilidad, tiempos y pruebas. Diferenciar siempre propuesta, implementación y evidencia.

### Primera dinámica del nivel 1 · El puente de raíces

[Diseño del puente de raíces](dinamicas/puente_diana.md) · [Ficha JSON verificable](dinamicas/puente_diana.json).

Aplicación de `crear-dinamicas-salto-heroes` a `world_01_level_01`: aprender a lanzar una piña a una diana en una pasarela segura y aplicar después la misma relación para abrir el puente principal y alcanzar la segunda llave de ramas. Se reutilizan gestos, lanzamientos y pisotón; las dos estaciones enseñan una sola dinámica nueva.

Estado: **implementada en 0.3.0**, sobre `main` en el commit `11b12f2bd35ad1c068c41be50d5d85082a16ccef`. Incluye piñas con recuperación local, dos puentes, suelo y escalones de ensayo, segunda llave reubicada, tres faroles y aperturas conservadas al morir. La pista del puesto de vasija se ha corregido. Las cuatro suites suman 264 comprobaciones correctas, incluidas 55 de puentes y un recorrido completo con entradas reales.

Los **4–5 minutos** fueron el presupuesto inicial de autoría; no están medidos con un niño ni acreditan 15 minutos del nivel actual. Ampliar la aventura hasta ese mínimo y medir primeras partidas sigue pendiente. El cierre de la aplicación continúa reiniciando el intento.

Validar la ficha desde la raíz del proyecto:

```sh
python3 .agents/skills/crear-dinamicas-salto-heroes/scripts/validar_dinamicas.py docs/dinamicas/puente_diana.json
```

### Segunda dinámica del nivel 1 · Troncos viajeros

[Diseño y recuperación](dinamicas/troncos_viajeros.md) · [Ficha JSON](dinamicas/troncos_viajeros.json).

La versión 0.4.0 añade una plataforma horizontal de ensayo y un tronco ascendente que da acceso a la tercera llave, reubicada en una repisa alta. Usa movimiento y salto existentes, viaje sin mantener arrastre, suelo seguro y ciclos que vuelven a sus puestos. La primera dinámica del puente permanece integrada. Los 2–4 minutos iniciales son una estimación de autoría; la CI supera 292 comprobaciones, incluidas 27 de troncos. La duración observada sigue pendiente.

### Refuerzo de combate del nivel 1 · 0.4.1

Se añaden dos encuentros de la dinámica conocida `pisoton_patrullas`: Terrón después de la primera llave y Moflete en el tramo final. El bosque pasa a nueve patrullas, con las tres llaves como única condición de la puerta. [Posiciones, recuperación y tiempo informado por el usuario](BOSQUE_ESMERALDA.md). No se introduce una tercera dinámica obligatoria ni se atribuyen 15 minutos a este ajuste.

### Ejemplos del skill

Los [ejemplos de autoría](../.agents/skills/crear-dinamicas-salto-heroes/assets/) están marcados como propuestas. El del bosque presupuesta 18–21,6 minutos principales y excluye sus desvíos opcionales; ese cálculo no acredita duración real.

Comprobar los ejemplos desde la raíz:

```sh
python3 .agents/skills/crear-dinamicas-salto-heroes/scripts/validar_dinamicas.py .agents/skills/crear-dinamicas-salto-heroes/assets/ejemplo-dinamica-puente.json .agents/skills/crear-dinamicas-salto-heroes/assets/ejemplo-nivel-bosque.json
```

El comprobador usa únicamente Python 3, no modifica archivos y revisa consistencia documental. Para validar un mundo completo, pasar las tres fichas de aventura y la del jefe con `--mundo`. Faltan siempre las comprobaciones físicas, de duración, tacto y rendimiento que aún no se hayan realizado.





## Ajuste 0.5.2 · Persecución desde plataformas y presentación

La petición posterior permite a todos los enemigos perseguir y bajar de estructuras. Sustituye la restricción anterior de los guardianes de plataforma durante la persecución; la patrulla tranquila sigue respetando los bordes. El HUD usa iconos con cantidades, el salto tiene un impulso de 680 px/s y la cámara acompaña la caída sin limitarse a 260 px/s. El componente `game/ui/hud/hud_counter.gd` reúne presentación y descripciones accesibles; las reglas de combate y recogida siguen en sus funcionalidades. [Detalles y pruebas](PULIDO_0.5.2.md).



## Recuperación y presentación · 0.6.0

Las derrotas posteriores al farol se repiten al morir, incluidas las de enemigos encontrados al volver atrás. Activar el siguiente farol consolida las anteriores. Las llaves y mecanismos siguen conservándose. La música de bosque es ambiental y ajustable; ninguna condición jugable depende de escucharla. Dianas, pasos, troncos y faroles usan símbolos sin letras, con instrucciones en pausa. [Implementación](ARQUITECTURA.md#música-por-nivel-reaparición-y-señales-visuales--060).


## Dianas destructibles y escenario despejado · 0.6.1

Un lanzamiento válido rompe la diana en fragmentos; morir reconstruye todas las dianas, incluidas las anteriores al farol. Los mecanismos y las llaves ya resueltos se conservan, y romper una diana reparada no duplica el progreso. Esta regla sustituye la diana activada permanente. Se retiran los iconos flotantes de escenario; las instrucciones permanecen en pausa. El nuevo tema de plataformas **Esmeralda en marcha** usa batería, bajo y sintetizadores a 128 BPM. [Contrato actual](ARQUITECTURA.md#rotura-y-reconstrucción-de-dianas--061).


## Revisión del barranco · Lianas oscilantes (17-10-2026)

Se sustituye la liana fija que hacía ascender automáticamente y los cinco discos de rebote: ahora hay **cinco lianas oscilantes**, con fases independientes. Diego **salta** para agarrarse automáticamente al nudo visible, se **balancea** y pulsa de nuevo **salto** para soltarse y alcanzar la siguiente liana. Arrastrar horizontalmente ayuda a orientar el movimiento; se mantienen controles táctiles sin botones y equivalencia con teclado/mando. La caída vuelve a dejar el agarre libre y permite reintentar desde la orilla inicial. [Ficha actualizada](dinamicas/lianas_dianas_barranco.json).


## Controles y reserva aérea · 0.7.3

Una pulsación en la mitad izquierda inicia un salto completo y otra en el aire añade un único segundo impulso. El arrastre pasa a la derecha junto con agacharse y recoger/lanzar; las mitades siguen siendo intercambiables. Al soltarse de una liana queda un salto aéreo, y el siguiente agarre renueva la reserva. La pose de manos elevadas gira alrededor del contacto con la cuerda; las colisiones y las reglas de recuperación se conservan. [Controles y pruebas](CONTROLES_TACTILES.md).



## Lanzar saltando y trepar manualmente · 0.12.0

Por petición del 18-10-2026, Diego puede lanzar durante el salto conservando dirección, avance y segundo impulso. Mientras está agarrado a una liana, mantener arriba en la zona de movimiento permite subir; al soltar conserva altura y balanceo. Arrastrar diagonalmente combina trepa y balanceo. W / ↑ y arriba de mando ofrecen la misma acción; salto sigue soltando con impulso. La nueva trepa es manual y sustituye la ausencia de ascenso de 0.7.2, sin recuperar la subida automática histórica. No añade niveles ni cambia el recorrido, las llaves, la zona secreta o los puntos de guardado.



## Bosque 1-3 y cierre con Nudor · 0.15.0

[Recorrido y estado](BOSQUE_1_3.md) · [Ficha v2](niveles/world_01_level_03.json) · [Combate de Nudor](jefes/nudor.md) · [Pruebas](pruebas/bosque-1-3-nudor.md). El recorrido y el combate están integrados; el secreto no se construye hasta validar ubicación y actividad. La ficha permanece en ampliación.

- [Pasos y plataformas propios de cada mundo](worlds/pasos-propios.md).

## Coleccionables opcionales por bioma · 0.34

Las tres aventuras de cada mundo contienen 74, 80 y 86 piezas opcionales,
respectivamente, contando las comunes, los cristales, los fragmentos y los
premios de colección de los desvíos ya aprobados. Ninguna supera 100.
Las llaves imprescindibles y los corazones quedan fuera de ese recuento.
Tras una muestra fácil, hay pequeños grupos con espacio entre ellos:
ramas y saltos en Bosque, profundidad en Coral, escalones cerca de los espejos
en Ruinas, saltos en deslizamiento en Cumbres, repisas de geoda en Cuevas,
desembarcos y raíces en Pantano, columnas de aire en Islas y refugios en
Volcán. No se han puesto más llaves ni partes obligatorias.

La selección utiliza los apoyos y las paredes de cada escena real. Un objeto
recolocado conserva una identidad histórica y no vuelve a concederse al que
ya lo obtuvo. Lo retirado del recorrido sigue contando para el progreso
permanente, sin sumarse al contador visible de la fase actual.

## Islas del Cielo · revisión de vuelo

[Spec 07](specs/gameplay/07-cielo.md): la travesía con parapente se convierte
en aprendizaje de [manga y balcón](dinamicas/manga_balcon_cielo.json),
[velas impulsoras de borde](dinamicas/velas_impulsoras_cielo.json) y
[descenso a sotavento con rescate](dinamicas/frente_sotavento_cielo.json).
Conserva parapente, llaves, faroles, secretos y controles de la campaña;
la cámara anticipa aterrizajes en este mundo. [Integración y pruebas](pruebas/cielo/README.md).

## Pantano de Raíces · revisión de navegación viva

[Spec 06](specs/gameplay/06-pantano.md): tres decisiones diferenciadas:
[amarre físico por peso hacia la llave](dinamicas/amarre_de_raices.json),
[marea autónoma con desembarco al vado](dinamicas/marea_viva_del_muelle.json) y
[compuerta de contrapeso con raudal bajo rama/remanso](dinamicas/compuerta_del_raudal.json).
Se conserva la [balsa bajo carga](dinamicas/balsa_manglar_cargada.json) y
se diferencia la oportunidad de las tres aventuras sin añadir nuevos mandos.
La fauna local anuncia el barro y el agua; el jugador puede evitar el ataque.
No se cambia el secreto, el premio, la llave, el guardado o el jefe de otro mundo.
[Integración y pruebas](pruebas/pantano/README.md).

## Cuevas de Cristal · revisión interactiva de la resonancia

[Spec 05](specs/gameplay/05-cristal.md): tres aventuras distinguen la pareja
emisor-receptor, la fijación de altura y la bifurcación por dirección.
Las ondas modifican apoyos físicos, se pueden repetir sin sonido, avisan
antes de retirarse y conservan la recuperación; las geodas no se unen por
un reloj autónomo. [Fichas v2 de seis recorridos](dinamicas/cristal_recorridos_v2.json),
[5-1](niveles/world_05_level_01.json), [5-2](niveles/world_05_level_02.json),
[5-3](niveles/world_05_level_03.json) y [encargo y pruebas](pruebas/cristal/ENCARGO.md).
Se conservan IDs, secretos, dos guardados sin cura, las tres llaves, Amatista
y los mandos de campaña. El cambio no introduce otro requisito para salir.

## Fin de las 24 aventuras principales · portones

[Especificación v2](specs/gameplay/portones-final-de-fase.md) y
[ficha actual](dinamicas/portones_final_fase.json).
La colección de tres llaves conserva sus IDs y el HUD; en la meta, Acción
introduce cada llave disponible por separado en un cierre alcanzable, con la
mano y el encaje representados. El portón se abre tras la tercera confirmación;
solo el cruce físico del vano por Diego vivo permite continuar el intento.
Las llaves insertadas confirmadas sobreviven al retorno por farol, no a reinicio.
El selector libre, los jefes y el prólogo tienen su contrato anterior.
[Revisión y pruebas](pruebas/portones/README.md).

## Fauna normal V6 · carga más rápida

[Contrato V6](specs/gameplay/fauna-carga-rapida-v6.md). Reducción de
la preparación de ataques en los siete mundos excepto Costa de Coral,
con mínimos por talla, rol y gesto físico. No cambia la persecución,
el daño, la trayectoria comprometida, los refugios ni el rearme.

## Costa de Coral V8 · relevo de profundidad, roca y muelles inclinados

[Especificación aprobada](specs/gameplay/02-coral-relieve-plataformas.md) y [evidencia](pruebas/coral-relieve/RESULTADOS.md). 26 parcelas de relieve físico de autoría (9/8/9), perfiles continuos ligados al arte, pasos de roca por distintas alturas y plataformas emergidas en 2-1 y 2-2; los tres pecios de 2-2 tienen cubierta inclinada real, escotilla y paso inferior. El mar conserva cota horizontal y el impulso de delfín V5. La fauna consulta soporte/volumen reales; Erifaro puede rodar por talud tras compromiso y un pez espada explora la rompiente sin cambiar la guarida. No se toca Corazán ni otros mundos. El diseño mantiene 3 llaves, 2 faroles, censo por especie, 74/80/86 opcionales e IDs guardados; el conjunto completo de pruebas de Actions queda manual.

## Costa de Coral V9 · aventura mixta entre las olas

[Spec aprobada](specs/gameplay/02-coral-aventura-olas-v9.md) y [autoría de recorridos](pruebas/coral-superficie-v9/AUTORIA-RUTAS.md). La nueva prioridad es **60% superficie y 40% movimiento acuático medidos por tiempo activo** de cada aventura, no por extensión en X. Alterna pozas saltables, isletas, laderas, muelles, balsas con peso, polipastos, descensos, corriente ascendente y recuperación por agua. Conserva el impulso ofensivo V5 bajo el agua, el perfil físico V8 allí donde sigue existiendo, los secretos aprobados, tres llaves, dos faroles temáticos, portón real y todos los IDs de colección. Las tres aventuras tienen variantes propias y Corazán una arena mixta; su vulnerabilidad exige pasar por un mecanismo sumergido y regresar a la plataforma para lanzar. Las reglas de fauna y tipo de ataque se ajustan a los nuevos hábitats. Los otros siete mundos son ajenos a la revisión. [Pruebas y alcance](pruebas/coral-superficie-v9/RESULTADOS.md).

## Fauna normal V8 · margen de reacción (24-12-2026)

[Especificación](specs/gameplay/fauna-carga-equilibrada-v8.md) · [Mediciones y límites](pruebas/fauna-carga-equilibrada-v8/RESULTADOS.md). La preparación aumenta 20% sobre la acelerada V6 (con tope anterior) y 100 ms en Coral. El avance y persecución, compromiso, defensa, cota de vuelo, daño, recuperaciones, 24 aventuras y jefes mantienen su contrato. Se conserva el gesto corporal sin indicadores de objetivo o de trayectorias futuras.

## Ampliación V4 de las 24 aventuras (24/12/2026)

[Contrato común y ocho especificaciones](specs/gameplay/expansion-campana-v4.md) · [Estudio previo y referencia visual](pruebas/campana-expansion-v4/ESTUDIO.md). Añadir en torno a dos minutos activos por aventura, con propuestas basadas en referencias de plataformas de cada bioma, sin copiar niveles ni añadir recorridos planos de relleno.

| Mundo | Ficha de dinámica V2 | Especificación de la ampliación |
|---|---|---|
| Bosque Esmeralda | [El bosque vivo](dinamicas/bosque_expansion_v4.json) | [Tres expediciones](specs/gameplay/01-bosque-expansion-v4.md) |
| Costa de Coral | [Costa dinámica](dinamicas/coral_expansion_v4.json) | [Olas y pecios](specs/gameplay/02-coral-expansion-v4.md) |
| Ruinas del Sol | [Cámaras y arena](dinamicas/ruinas_expansion_v4.json) | [Pirámide viva](specs/gameplay/03-ruinas-expansion-v4.md) |
| Cumbres de Hielo | [Descensos y fracturas](dinamicas/hielo_expansion_v4.json) | [Pista y grutas](specs/gameplay/04-hielo-expansion-v4.md) |
| Cuevas de Cristal | [Mina que despierta](dinamicas/cristal_mina_despierta_v4.json) | [Geodas y pulsos](specs/gameplay/05-cristal-expansion-v4.md) |
| Pantano de Raíces | [Cauces vivos](dinamicas/pantano_expansion_v4.json) | [Raíces y convoyes](specs/gameplay/06-pantano-expansion-v4.md) |
| Islas del Cielo | [Travesía de aerostatos](dinamicas/cielo_expansion_v4.json) | [Velas y maniobras](specs/gameplay/07-cielo-expansion-v4.md) |
| Volcán de Obsidiana | [Calderas y hornos](dinamicas/volcan_expansion_v4.json) | [Fundición y lava](specs/gameplay/08-volcan-expansion-v4.md) |

Las fichas distinguen estado y evidencia. El objetivo temporal es de referencia y requiere medida con controles reales; los ocho jefes y los secretos aprobados no se modifican.

## Guardianes por objetivos · diciembre de 2026

Esta revisión reemplaza las aperturas automáticas y la victoria por agotamiento de salud descritas en el historial. La arena decide el objetivo. BossRhythm rechaza lanzamientos anteriores a la apertura y cierra el paso a impactos duplicados. Un tiro válido libera el cierre intermedio. El desenlace se activa con el escenario y conserva la señal de victoria, los identificadores y el progreso. Coral V9 alterna plataformas y agua. GuardianActor presenta las poses y GuardianHUD muestra una instrucción y la fase accesible. Ver [pruebas y estado](REMASTER_JEFES_PROGRESS.md).
