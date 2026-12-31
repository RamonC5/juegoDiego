# Super Diego 0.45.0 · Seguimiento de la remasterización

## Entrada V3 · El farol de Tuti

30 de diciembre de 2026, elección de Ramón del concepto 3. Continúa la rama
`codex/remaster-arte-ocho-mundos` (base 2eae727 / APK 493), sin fusionar.
[Spec](specs/ui/portada-super-diego-v3-farol-tuti.md) ·
[Portada y comparativas reales](pruebas/portada-farol-v3/RESULTADOS.md) ·
[Mapa y selector responsivos](pruebas/entrada-v3-mapa/RESULTADOS.md).
Seis recursos originales específicos, el farol unido a la mano, ocho
biomas en perspectiva continua, Ramón en segundo plano y Tuti como
recuerdo luminoso. Bucle continuo de 16 s, reducción de movimiento, logo
y navegación conservados. Ocho mundos y cuatro destinos por mundo
totalmente visibles a 640×360. 103/103 nueva portada, 116/116 legado,
910/910 reflujo a 30 y 60 Hz; 260/260 arranques desde paquete limpio.
No se cambian niveles, guardados, progresión, música ni película de carga.
Revisar en Android físico; validación integral anterior sigue en rojo
por los defectos heredados documentados en PR 26.

## Remaster artístico V3 · ocho mundos

29 de diciembre de 2026, rama candidata desde main 6e47095 (APK 490).
[Especificación](specs/arte/remaster-ocho-mundos-v3.md) ·
[Resultados por mundo y montaje](pruebas/arte-v3/RESULTADOS.md).
Se revisaron las 24 aventuras y se integraron recursos originales en ocho
biomas, incluidos apoyos, refugios, galerías, estratos, mecanismos de cristal,
raíces, elementos de viento y lava. Se conservan las mejoras de Cielo ya
integradas (PR 24), y la portada alternativa sigue fuera de este alcance.
32/32 contratos físicos idénticos a base, 304 pares de capturas reales y
249/249 arranques desde paquete limpio. La rama debe pasar revisión, CI y
prueba física Android antes de considerarla una remasterización validada.

## Islas del Cielo V9 · maniobras, elección y contacto

24 de diciembre de 2026, encargo de las 14:52 CET sobre main e70dcdf.
[Spec V9](specs/gameplay/07-cielo-maniobras-rutas-v9.md) ·
[Resultados, comparativas y pruebas](pruebas/cielo-v9/RESULTADOS.md).
Nueve bifurcaciones con 32 islotes físicos, premios históricos por ambas
ramas y 52 campos vectoriales. La cámara lee apoyos y dirección real; el
contrato de daño de las seis variantes usa collider/cápsula y barrido,
no radio estimado al centro. 12 recorridos con fauna viva hasta portón,
42–45% vuelo por la opción aérea y 32–36% por caminos bajos. Las seis
especies aplican un corazón ante golpe válido; no se retiran protecciones.
Las pruebas completas siguen manuales. Las ilustraciones finales pendientes
de V8 y prueba física Android se conservan como tareas separadas.

## Islas del Cielo V8 · candidato 60/40 y anatomía de vuelo

24 de diciembre de 2026. Main de jugabilidad 6263896c, spec actualizada
por Ramón en a6879492. La rama `codex/gameplay-cielo-v8` separa terreno,
fauna, parapente, cámara y ensayos. [Spec V8](specs/gameplay/07-cielo-islas-nube-v8.md) ·
[Resultados y pendientes](pruebas/cielo-v8/RESULTADOS.md).

| Elemento | Defecto base | Cambio y evidencia | Estado |
|---|---|---|---|
| 7-1/2/3 suelo y paisajes | Bancos rectangulares, ritmo repetido | 47 islas con soporte convexo, 24 terrazas alcanzables, composición por capítulo. [Antes/después](pruebas/cielo-v8-terreno/RESULTADOS.md). | Física y composición validadas; raster nuevo pendiente (ImageGen 429). |
| Fauna de caída | Solo curva de caída histórica | 9 plazas de Nimbón con gravedad, barrido, recuperación y cota, tres escalas. [Pruebas](pruebas/cielo-v8/RESULTADOS.md). | Comportamiento validado; ilustración propia y poses pendientes. |
| Diego y vela | Rig de nado; suspentes terminaban en manos | Rig semi-reclinado de vuelo, carga a arnés, manetas separadas y apertura. [Paridad física y capturas](pruebas/cielo-v8/parapente/RESULTADOS.md). | Física intacta; vela ram-air raster definitiva pendiente. |
| Cámara / recorrido | Riesgo de ocultar una caída compacta | Encuadre como combinación de límites reales, 40% vuelo/60% plataformas objetivo por tiempo. | Pruebas focales y de ruta documentadas; teléfono físico pendiente. |

No se copió arte ajeno. Las pruebas completas se mantienen manuales y
la APK rápida separada; no declarar finalizado el arte ni fusionar un
candidato provisional por el mero éxito de compilación.

## Bosque · coherencia de tamaño, impacto y apoyo físico

Sobre main 888e87b se conserva el raster 0.45 y se diferencia tamaño de
cuerpo, contacto y animación de cinco especies con 48 plazas ajustadas.
Los mecanismos aprovechan los materiales ilustrados existentes: fragmentos
sin halo de alfa, amarres individuales, puente que asienta su colisión,
raíces altas que se retiran y bajas que se hunden. No se modifican las
otras 21 aventuras, la historia, las posiciones y los identificadores
de premios, las llaves o los faroles. Ver comparativas reales
[fauna](pruebas/bosque/tamanos-fauna/README.md) y
[mecanismos](pruebas/revision-bosque-mecanismos/README.md);
los tamaños y estados se contrastan con las pruebas físicas.
El rendimiento móvil físico permanece pendiente.

## Base y alcance

20 de diciembre de 2026. Se ejecutó `git fetch origin` en RamonC5/juegoDiego. Rama `codex/remaster-definitiva-045` creada desde el último main verificado `b6f491f827f37d059a883136f55d663a8b955ec3`. Integración por avance rápido hasta `26b718fe48158c44fc192b5feaf7efb5e69b6235`. La [PR 7](https://github.com/RamonC5/juegoDiego/pull/7) seguía abierta. El árbol de juego incorpora la primera revisión de `e69e8d3`, el modo de inspección de `26e4bdd` y los [26 apartados](PROMPT_REMASTER_DEFINITIVA.md).

Permanece activo `super_diego/preview_routes` para los ocho mundos y 24 aventuras. Los guardianes requieren las victorias reales de sus tres aventuras. F12 y captura nativa de Android permanecen habilitadas. Las pruebas usan directorios temporales. Nunca se prepara el perfil del jugador.

## Auditoría inicial

Se verificó SHA-512 del motor 4.7.2 y se importó y arrancó la base en Linux. El entorno de ejecución carece de pantalla y no admite el socket de Xvfb. Para la inspección previa se recuperaron los PNG de [Actions 308](https://github.com/RamonC5/juegoDiego/actions/runs/50646023363) de la primera pasada, con las mismas ilustraciones. Los dos commits posteriores solo agregan la herramienta de capturas, el ajuste de revisión y el encargo. El modo de prueba altera el foco. [Actions 311](https://github.com/RamonC5/juegoDiego/actions/runs/50653958180) se detuvo en la selección de la montura de 1-2. Se debe contrastar el foco con y sin desbloqueo.

Los cinco agentes solicitados en paralelo devolvieron límite de uso antes de aportar cambios. Se continúa con integración directa, capturas, importaciones y pruebas por lotes. La escritura remota utiliza el conector de GitHub con cotejo de árboles, por falta de autenticación de escritura en la consola.

[Inventario por archivo](remaster/inventario.md) · [Aventuras y dirección de arte](remaster/escenarios.md). Cada estado se refiere únicamente al trabajo descrito. Las pruebas de puntos aislados no equivalen a completar una partida. Hasta contar con evidencias posteriores, la aceptación visual, las mediciones y las plataformas quedan pendientes.

## Dirección de arte

Se registran las 24 composiciones previstas, paletas, legibilidad de apoyos, raíces de animación y jerarquía. El inventario inicial contiene 189 scripts, 48 escenas y 15 shaders.

## Regresión de selección y capturas previas

En la base, seis suites fallaron al ejecutar los bloqueos con revisión activa. El selector saltaba a la última opción abierta. Ahora empieza en la primera pendiente, conserva el acceso a las tres y no altera datos. Se han aislado los casos que requieren progresión normal, añadido una captura del mapa abierto y adaptado el recorrido Android para comprobar que Ruinas se abre y permite volver. El registro del mapa ya consulta el catálogo. La comprobación local test_graphics_preview.gd valida 64 combinaciones de acceso y ocho focos de inicio sin crear guardado.

## Instrumentación

Los seis casos que fallaban en la base pasan en Godot 4.7.2. Nuevo guion de 168 puntos de cámara de campaña y 57 estados de arena de autoría. El guion no concede victorias. Se distingue de las pruebas con física de la CI estándar. En mediciones se separan diez fotogramas de calentamiento de 90 intervalos de reloj real por mundo. Los monitores del motor no representan por sí solos la memoria residente del proceso.

## Producción del paisaje

Ocho atlas WebP con transparencia de 1152 × 1152, divididos en tres filas de tres motivos a 384 px. Total de 72 ilustraciones. Registros de generación en art/levels/remaster. Horizonte original conservado por su amplitud y detalle, corroborado en las 24 vistas anteriores. En el atlas de Cristal se ajustó el umbral de alfa durante la preparación para evitar el halo rectangular alrededor de las luces.

## Composición en Godot

ForestBackdrop y PaintedScenery cargan el atlas del mundo actual. El horizonte y las tres filas ilustradas se desplazan a 0,045, 0,105, 0,255 y 0,52 por píxel horizontal. El plano de juego conserva la cámara física. La bruma atenúa los apoyos falsos, las islas flotan y el lecho marino añade jardines en Coral. El modo reducido y la pausa fijan el movimiento. Las arenas reducen la presencia de las capas. Pendiente comprobar composición y costuras en las vistas nuevas.

## Comprobación adicional del selector

La ejecución 313 detectó que un perfil antiguo con 1-2 superada y sin 1-1 enfocaba la primera pendiente. Se recomienda ahora la aventura siguiente a la victoria más avanzada. Las tres siguen abiertas en revisión. Se añaden los perfiles discontinuos a la verificación.

## Android y evidencia de la primera tanda

[Comparativa 1](https://github.com/RamonC5/juegoDiego/actions/runs/50656481700) generó 225 pares en 1280 × 720 con Godot 4.7.2. Se han revisado los 24 encuadres de mecanismos. Resaltan la costa poco poblada en profundidad y los marcos solares pequeños. El render por software llvmpipe quedó por debajo de 60 FPS. [Validación 314](https://github.com/RamonC5/juegoDiego/actions/runs/50656481668) compiló, instaló y capturó en Android, luego falló. El registro muestra una conversión imposible de Callable a JavaObject y que Atrás en Ruinas abrió mapa y portada simultáneamente. Se conserva la ventana capturable por defecto, sin la llamada Java, y se difiere la nueva escena hasta finalizar la notificación nativa. Se mantienen F12 y la comprobación real con Atrás. Pendiente repetir la prueba en el emulador.

## Apoyos y terreno

Ocho cornisas ilustradas en terrain.webp. El atlas aporta extremos de raíz, coral, arenisca, hielo, amatista, madera atada, piedra alada y basalto remachado. Se alinea por la mediana del primer píxel opaco (25, 25, 19, 21, 24, 23, 19, 24). Las juntas de tramos anchos solapan los extremos y las piezas estrechas conservan el ornamento central. Se mantienen bases y estratos, los avisos del hielo y la onda de cristal. Sin cambios en dimensiones ni tiempos de colisión. Prueba local de troncos móviles, 27 comprobaciones correctas. Faltan vistas posteriores de continuidad, cantos y sombras.

## Pinceladas compartidas

Se ha importado fx.webp, con 16 imágenes transparentes. PaintedFX selecciona una región de 160 px por referencia. Se comparte entre escena, desplazamiento y combate, sin emitir nodos. Se retoman en paralelo fauna, guardianes, actores, mecanismos, menús y galería. Las importaciones locales incluyen los atlas de galería, retirada, piezas móviles e interfaz.

## Regreso en el emulador

[Validación 315](https://github.com/RamonC5/juegoDiego/actions/runs/50694454789) ya no muestra errores de Java ni vuelve a la portada. El mapa reaparece y después se registra OnGodotTerminating. Estaba activa la salida automática del motor al pulsar Atrás además de los controladores de cada pantalla. Desactivar la salida automática permite que cada pantalla gestione Atrás. Se agrega una comprobación de configuración y se mantiene el recorrido de Android con el mismo evento físico.

## Materiales de mecanismos compartidos

Dos atlas transparentes con piezas individuales de espejo, pedales, contrapesos, poleas, cierres y símbolos de resonancia. El material de mecanismos contiene también una esfera de presión con aguja dinámica. Sirve tanto a los puzles como a las arenas y el reencuentro. Los componentes ilustrados se superponen a los cuerpos físicos originales.

## Guardianes y arenas

[Poses y señales de los ocho combates](remaster/guardianes.md). Diecinueve ilustraciones nuevas, incluidos ocho repliegues y tres ataques propios de Calderón. Las pruebas aisladas de pose y las otras ocho suites de combate suman 834 verificaciones. Quedan la lectura en secuencia con render y el contraste en dispositivo.

## Reparto e historia

[Actuación y compatibilidad](remaster/actores.md). Diego y Tuti disponen de ocho poses nuevas. Se añadió trepa articulada y se revisaron las intervenciones de Luci, la montura, los diálogos de ruta, el prólogo y el rescate. Pasan 13 suites aisladas, con 824 comprobaciones numeradas. La verificación de píxeles en todas las prendas necesita el trabajo con render.

## Actuación de la fauna

[Registro de las 50 criaturas](remaster/fauna.md). Se integraron 40 anticipaciones de bioma, 10 gestos de galería, 12 proyectiles y cuatro ondas en seis atlas. Se verificaron los márgenes transparentes de las 50 poses y 12 suites locales con 8.750 comprobaciones, incluida la suspensión de actualizaciones fuera de cámara. Pendiente cotejar los fotogramas de movimiento y detección con render.

## Segunda revisión del encuadre

La [comparativa 2](https://github.com/RamonC5/juegoDiego/actions/runs/50694454824) mostró uniones simétricas de palmeras, montañas y rocas a mitad del recorrido. El horizonte de campaña pasa a un único panorama de escala uniforme, con avance gradual y acotado. Se alternan estructuras intermedias y se atenúa el horno de Obsidiana. El agua de Coral incorpora ruina, pecio y templo, tres jardines y tres grupos de fauna acuática detrás de las rutas. Se corrigió el alfa del fondo de la hoja antes de importarla. Las burbujas de las salidas y los destellos ambientales usan el atlas compartido.

## Interfaz, mapa y navegación

[Revisión de pantallas](remaster/interfaz.md). Veinticinco ilustraciones de acciones y marcos, itinerario entre islas, hitos de aventuras, secretos, selección, emblemas y controles táctiles. El mapa respeta el perfil y la revisión permite probar las 24 rutas. Se mantiene la salida desde la portada en Android. Pasan 14 suites seleccionadas. La siguiente tanda incluye seis vistas adicionales de progreso, controles, pausa, derrota y victoria.

## Objetos y recompensas

La hoja treasure.webp incluye dieciséis celdas. Se asignan las primeras ocho al recorrido y al contador del mundo, con la misma referencia por objeto. Las siguientes tres aportan cristal, corazón acuático y amuleto incompleto. Las cinco de premio y regalo quedan disponibles para composiciones de interfaz. Se conservan las ilustraciones de las llaves numeradas, los faroles y los tótems propios de cada mundo por sus siluetas diferenciables. Se añade gesto de llave, lectura de farol encendido y destello de proximidad. Se mantienen el nombre interno leaf, los identificadores y los requisitos de desbloqueo. Pruebas de identidad, recompensas, objetos acuáticos y señales correctas en perfil aislado.

## Efectos de movimiento

El desplazamiento usa polvo, hielo o salpicaduras según el contacto. La recogida mayor añade una onda, las estelas secas tienen chispas y las sumergidas burbujas. Se mantiene la cola de 18 marcas por jugador y el control de movimiento reducido. Pasan las pruebas de lanzamientos, movimiento, retención de dibujo, natación y recorrido oceánico.

## Ruinas del Sol

El espejo dispone de marco de bronce con cristal independiente, reflejo en movimiento, presión indicada por el pedal y engranaje ligado a la activación. Se ha trabajado también el emisor, la cámara de arena, los contrapesos y las compuertas. Los primeros ensayos de pirámide completaron 71 comprobaciones. Pendiente lectura de las salas y del contraste del haz en las comparativas.

## Comparativa reproducible

[Guía del visor accesible](remaster/galeria.md). Se eliminó el halo artificial en los puntos de cámara de campaña. Se toma el apoyo más cercano a los tercios en lugar de atravesar el relieve con una recta. Se distinguen el mecanismo y la segunda llave si el agua y el mecanismo coinciden. En la arena se separan espera y aparición. El total pasa a 233 pares más una secuencia de veinte cuadros de fauna y dos láminas de vestuario y actuación. Las capturas son de autoría y las pruebas de recorrido se ejecutan por separado. Faltan contrastar los resultados del render más reciente, validar la instalación Android y comprobar exportación Windows.

## Interiores y mecanismos por mundo

21 de diciembre de 2026. Nueva sincronización de main y de la rama de partida sin cambios de SHA. El atlas mural añade cuatro fondos de cámara para Ruinas y portals incorpora ocho portadas de salida. Se actualizan el pestillo de fruta, el pecio, la resonancia, los contrapesos, la vela, las válvulas, los pistones y los accesos secretos. Las primeras pruebas detectaron una constante heredada duplicada en RootBridge. Se corrigió y las tres pruebas afectadas pasaron al repetirse. Los seis agentes pudieron reanudar las tareas y aportar los cambios de fauna, guardianes, reparto, mecanismos, interfaz y galería. Pendiente comprobar la integración del conjunto en Android y revisar las nuevas imágenes.

## Comprobación de los heliostatos

[Registro de mecanismos](remaster/mecanismos.md). La prueba de Ruinas exigía que el heliostato no tuviera ningún hijo y omitía los saltos al encontrar la nueva lente. Se comprueba ahora que su único hijo es la lente ilustrada, sin objetos ni formas de colisión, y que las dos máscaras físicas son cero. El ensayo conserva los aterrizajes, activaciones, controles de guardado y victoria originales. Pasaron 107 comprobaciones en Godot 4.7.2.

## Revisión de resultados del 21 de diciembre de 2026

La [PR 8](https://github.com/RamonC5/juegoDiego/pull/8) se mantiene abierta contra main. Se verificaron de nuevo b6f491f y 26b718f. En a0c69e1 pasaron las 121 ejecuciones locales de Godot 4.7.2, las 17 comprobaciones de preparación Android, música y ritmo de rutas. Las 276 celdas de los 29 atlas contenían imagen y se revisaron sus márgenes. La exportación Windows x64 se cargó en Linux. Se añade al flujo de comparación el arranque del ejecutable en Windows sin pantalla.

[Comparativa de a0c69e1](https://github.com/RamonC5/juegoDiego/actions/runs/50788500566) con 233 parejas en coordenadas coincidentes, 20 fotogramas de fauna y dos láminas de actores. Las pruebas sin reloj fijo de las ocho aventuras centrales a 1280 × 720 con llvmpipe dieron 84,4 FPS de media entre mundos en la base y 65,1 en esta revisión. Bosque y Cumbres bajan de 60. Se traslada la proyección de haces al vértice y se agrupan los coeficientes del color. Pendiente medir de nuevo. No extrapolar a GPU móvil.

Los ensayos Android 314 y 315 revelaron un problema al invocar la interfaz Java y dos rutas de retorno. Se conserva la captura nativa y se procesa una sola vez la vuelta en Android. Falta certificar la instalación y la navegación de la última revisión. Los resultados y enlaces de cada compilación se registran en la PR para evitar invalidar el SHA medido con otro cambio de documentación.

## Segunda revisión visual independiente

Tras revisar las 65 parejas de guardianes, los escenarios y las secuencias de fauna se corrigen las superposiciones de raíces en las tres salidas del Bosque y el corte vertical y la vista de arena bajo las cámaras de Ruinas. Se separan las cestas del fondo. La placa de Carbonujo y el disco de Solrueda se articulan durante el golpe. La extensión de la pose se interpola al cambiar de dibujo para suavizar los saltos de Prismaleta y Turbiona. Se refuerzan la luz inferior de Trompiz y Obsidionte y las señales de Escaral y Ventisquín. El ribete de los guardianes se atenúa.

Las fotos de impacto, cambios de fase y retirada ahora notifican la salud al HUD en ambas revisiones sin conceder una victoria. Las pruebas específicas pasan con 224 comprobaciones de escenarios, 193 de guardianes y 621 de fauna. La prueba de roles tempranos requiere los 60 Hz de la CI. Con 30 Hz se reproducen cuatro fallos de tiempo tanto aquí como en la base. La comparación visual usa 30 Hz solo para fijar las poses, nunca para medir fluidez. Pendientes las pruebas completas sobre este árbol, la inspección de la nueva serie y la estabilidad a 60 FPS en hardware físico.

## Revisión comparativa · Bosque, Hielo y Volcán

Consulta la [auditoría de las últimas tres PR](pruebas/revision-diseno/README.md).
La matriz separa problemas visibles, física, capturas comparables y rendimiento medido.
El estado histórico anterior de los candados no describe la versión actual: los ocho mundos, 24 fases y sus jefes permanecen disponibles desde el selector.

## Ritmo dentro de cada aventura · Bosque, Cumbres de Hielo y Volcán

La [matriz previa](pruebas/ritmo-aventuras/matriz-base.md) compara los encuentros
instanciados de las 24 aventuras con la ficha de cada mundo. La [revisión de ritmo](pruebas/ritmo-aventuras/README.md)
sustituye repeticiones de la ruta habitual de nueve fases. No añade coleccionables,
secretos ni un segundo requisito para salir. Se revisan controles normales y espejo,
espacio visible antes de elegir, apoyos reales, avisos por forma, recuperación y retorno.

La lectura compacta encontró un refugio de 4-2 que solo aparecía al caer; el encuadre
local anticipa la entrada sin cambiar el lienzo ancho ni los controles. La comprobación
del Bosque con Ramón también encontró una referencia a fauna ya liberada, corregida
y verificada al reaparecer. Son problemas que no se detectan contando únicamente pasos
completos, dianas o metros. El APK en emulador y el juego en dispositivo físico se
distinguen de las comprobaciones a 30 y 60 imágenes simuladas.

## Cuevas de Cristal · acabado local de la resonancia

El [diagnóstico de la base](pruebas/cristal/qa/diagnostico-base.md) separa las
losas y símbolos físicos de la decoración. El [encuadre comparado](pruebas/cristal/camara.md)
comprueba pies, puntos de acción reales, huecos, pausa y mandos a tres tamaños.
Se elimina de la ilustración de mapa la calzada que parecía suelo falso en
los fosos, conservando el raster original de sus bóvedas, cascadas y lago.
Los receptores y soportes usan los materiales originales 0.45, relieves y
formas reconocibles sin sonido o color; el brillo no sustituye la colisión.
Se documentan muestras y carga medidos en Compatibility, no en hardware móvil.

## Portones de salida de las 24 aventuras · remasterización 0.45

[24 conceptos aprobados](pruebas/portones/arte/APROBACION.md) con ocho
familias originales, las hojas y herrajes de Fantasy Door Kit y la amatista
CC0 como complementos. Arte de marco y material propios, 24 perfiles tipados
cargados por fase, ranuras encontradas/recogidas/insertadas diferenciadas por
forma, animación de bisagra/corredera/elevación y marco permanente. El encuadre
de la salida se adapta localmente; no sustituye los mandos ni la cámara de la
ruta. Véanse [cámara y control](pruebas/portones/camara.md) y
[validación del retorno al mapa](pruebas/portones/retorno-mapa.md). La
[especificación](specs/gameplay/portones-final-de-fase.md) separa autoría,
pruebas de lógica/física, capturas Compatibility y verificación Android/Windows.

## Indicador ilustrado de avance v1.1 (23/12/2026)

[Especificación](specs/gameplay/avance-dentro-de-fase.md) y
[aprobación/evidencia de 24 fases](pruebas/avance-fase/README.md):
placas individuales, faroles del arte efectivo, ruta de hitos y retrato
con posición real independiente de las llaves. Se sustituyó la línea
lineal x/meta y se corrigió el recorte histórico de pies y botones en
lienzo compacto sin cambiar zoom ni física. Arte 0.45 reutilizado con
formas propias; aprobación explícita de Ramón. Resultados y mediciones
de host, exportación de datos y limitaciones quedan registrados.

## 24/12 · Ampliación de las 24 aventuras por bioma (V4)

Estudio documentado previo de más de media hora y [ocho specs por bioma](specs/gameplay/expansion-campana-v4.md). Mantener los atlas, materiales y personajes de la remasterización 0.45, añadir mecanismos físicamente anclados y dinámicas propias, no recortes de mapas ni arte de otros juegos. La comparativa real 1280/640, gris, los tiempos y límites se documentan en [resultados V4](pruebas/campana-expansion-v4/RESULTADOS.md); evidencia visual por mundo vinculada. En Cielo y Volcán se detectó y corrigió localmente el encuadre compacto del apoyo de llegada o de Diego en una prensa alta. Pruebas focales 30/60, sin afirmar partida humana ni rendimiento de teléfono físico. Se mantiene la configuración de APK automática y suite completa manual.

## 27/12 · Cielo V8 arte original

- Tres materiales/terrazas y tres nubes de capítulo, Nimbón original de cinco poses y articulaciones, vela inflada, asiento y amarres reales. Rama candidata desde main actualizado. Se conserva la física y el arte anterior de los fondos. Compacto arregla lectura del gigante bajo HUD sin zoom dinámico.
- [Inventario, comparativas de antes/después, verificación y costes de GPU](pruebas/cielo-v8-final/RESULTADOS.md). Pendientes evaluación física Android y aprobación de la rama; no se marca toda la remasterización como completada.


## Guardianes infantiles V2 · 31/12/2026

Rama candidata `codex/jefes-infantiles-v2` desde main `260b028a5e0498e49d005e308623c0bd73dab310`, 0.46.0. No fusionada. [Auditoría, 19 apartados, comparativa, continuidad y pruebas](JEFES_JUGABILIDAD_INFANTIL.md). Ocho ciclos distintos con 3/4/5 impactos reales, barra gráfica de vida y retrato por guardián. 48 victorias automatizadas de las 24 variantes a 30/60 Hz con entradas reales. Arte original, física y progresión preservadas. Actions de esta rama genera APK y Windows x64; los informes y enlaces de ambos artefactos se registran en la PR. Validación con niños y dispositivos físicos pendiente.

## 31/12 · Guardianes 0.46.1: locomoción anatómica y objetos propios

Ocho guardianes articulados por anatomía, respetando su actuación especial previa. 32 objetos originales distribuidos por bioma con arte, miniatura y física coherentes; [continuidad y verificación](REMASTER_JEFES_PROGRESS.md#0461--actuación-anatómica-y-arsenal-por-bioma), [spec](specs/gameplay/jefes-infantiles-v2-actuacion-arsenal.md). Candidata sin fusionar; la valoración personal y el rendimiento en teléfono físico siguen pendientes.

## 31/12 · Guardianes 0.46.2: reto de arenas V3

Continuidad sobre la candidata #500, con [spec V3](specs/gameplay/jefes-infantiles-v3-reto-arenas.md) publicada en main por separado. Arena seca para Corazán, ambos labios de las ocho arenas abiertos físicamente, repisas de salvamento propias, refuerzos originales pisables y combinaciones espaciales de los tres grados. El mapa, las 24 aventuras, colección, controles y narrativa conservan sus contratos. [Pruebas y estado verificable](pruebas/jefes-infantiles-v3/RESULTADOS.md). Pendiente la decisión de Ramón sobre la fusión de la rama candidata.

## 31/12 · Prólogo y película 0.46.3

Sobre la candidata #501 se corrigen las tres intervenciones de Diego («Tuti» en voz y subtítulo), se conserva su registro original y se actualizan las ocho actuaciones narrativas a los guardianes de 0.46.2, incluido el Calderón de la presentación abreviada del Bosque. Se recompone la película con los dos guardianes y las voces nuevas; [informe](pruebas/prologo-v3/RESULTADOS.md), [capturas de la escolta](pruebas/prologo-guardianes-v3/RESULTADOS.md) y [procedencia del doblaje](../tools/authoring/intro_tuti/VOZ.md). Sin alterar campañas, combates, guardados ni fusión a main.

## 31/12 · Prólogo y portada 0.46.4 · faroles de Tuti

[Spec V4](specs/gameplay/prologo-y-portada-faroles-tuti-v4.md) aprobada a las 16:39 CET, sobre la base documental `f70bd61358164bc3cb25a8ac48bc4db23378cc62` y código #502. Interacciones distintas para los tres faroles, pista visible dejada por Tuti, continuidad del nombre en todo el producto y título editorial adicional. Estado y validación en [informe de ejecución](pruebas/prologo-faroles-v4/RESULTADOS.md). PR #27 no fusionada, a la espera de evaluación personal.
