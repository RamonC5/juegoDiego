# Super Diego · Juego Diego

## Película durante la carga y fases más claras · 0.45

Al abrir Super Diego, la película de Diego y Tuti acompaña la carga real de
la portada. Se puede pausar o saltar; con movimiento reducido no se inicia
automáticamente. Una vez en la portada, **Jugar ahora** abre directamente el
mapa y **Ver historia de Tuti** repite la película bajo demanda. El Mundo 0
jugable y las partidas guardadas se conservan.

Cada tarjeta de fase destaca su ilustración y nombre, sin sinopsis. Los ocho
mundos, sus 24 aventuras y sus ocho jefes se pueden elegir desde el principio.
Elegir una fase no la marca como superada ni activa su contrarreloj. El desenlace
de Tuti se abre al vencer a Calderón.
[Fuentes de la película](tools/authoring/intro_tuti/RENDER.md).

## Controles separados y lava más alta · 0.43

Los gestos de dirección se hacen a la izquierda; un toque a la derecha usa
Acción, salvo en el botón SALTO / BRAZADA. Se pueden invertir las manos, elegir
la cruceta o recuperar la distribución anterior desde Pausa. El gesto se fija
al apoyar el dedo: cruzar la pantalla no convierte un arrastre en un lanzamiento.

En Volcán, los surtidores alcanzan también los saltos sobre las plataformas
altas. Conservan el aviso, el intervalo de paso seguro y la desactivación al
drenar el canal.

## Dirección gráfica y fauna táctica · 0.42

Terreno y peligros se distinguen del fondo en los ocho mundos. Los guardianes
muestran mejor sus aperturas y una variante de fauna grande por mundo
plantea un cruce diferente. Mapa y vestuario conservan su navegación.
[Dirección gráfica y verificación](docs/worlds/direccion-grafica-042.md).

## Impulso, sorpresas y rescate · 0.41

Las 24 fases cambian qué decisión toma Diego: abre el pecio bajo el agua,
encadena peraltes en el hielo y elige una línea larga en parapente. Los
ocho guardianes reaccionan a tácticas del mundo, y el rescate se juega
también tras Calderón. Medallas y contrarreloj locales son opcionales.
[Diseño de campaña y límites de las pruebas](docs/worlds/ritmo-rutas-y-rescate-041.md).

## Una fase no se juega igual que la siguiente · 0.40

Las fases de cada mundo alternan decisiones, no solo decorados: cruza la
pirámide escapando de la arena, lee la sombra de los carámbanos o aterriza
en velas que abren corrientes de aire. Los enemigos anuncian sus entradas
con señales del entorno. Se mantienen los mandos clásicos, las llaves,
los dos guardados por aventura y el rescate de Tuti.
[Diseño y método de prueba](docs/worlds/ritmo-entre-fases.md).

## Animación y alternativas · 0.18.0

Los malvados y guardianes tienen movimientos más naturales sin cambiar colisiones ni el tiempo de reacción. Las 24 aventuras permiten elegir entre un paso firme y una variante de salto, rebote o transporte. [Estudio y guía de comprobación](docs/ESTUDIO_MALVADOS_Y_DINAMISMO.md).

## Móvil y ritmo · 0.17.1

Los gestos táctiles de movimiento, agacharse y coger/lanzar se distinguen mejor. Los 24 recorridos principales incluyen un recorte de una sección repetitiva; se mantienen las llaves, los faroles, los secretos y los ocho jefes. El objetivo es aproximadamente un minuto menos por aventura según el presupuesto de diseño, no un tiempo de primera partida medido. [Estudio y metodología](docs/ESTUDIO_MOVIL_Y_RITMO.md).

**Campaña de ocho mundos**: 24 aventuras, ocho guardianes, los 18 desvíos secretos aprobados de Ruinas a Volcán y el cierre tras Calderón. Las victorias abren los mundos en orden y las aventuras superadas conservan la opción de rejugar. [Plan y evidencia](docs/PLAN_CAMPAÑA.md).

**Costa de Coral 2-3 · El faro de las mareas**: tercera aventura, con relevos de balsas, tres llaves, tres faroles y una cueva de marea opcional. Se desbloquea tras 2-2. Corazán cierra Costa al superar las tres aventuras. Los seis mundos siguientes no están disponibles todavía. [Ruta](docs/niveles/world_02_level_03.json) · [Plan de campaña](docs/PLAN_CAMPAÑA.md).

**0.15.0 · Bosque 1-3 y Nudor**: tercera aventura con tres llaves, tres faroles sin curación y cristales máximos opcionales. Tras completarla, el claro de Nudor enseña manotazo y barrido; solo recibe daño de objetos lanzados al pecho abierto. Se puede repetir sin rehacer las aventuras. El secreto de 1-3 y la revisión gráfica/dispositivos siguen pendientes. [Recorrido](docs/BOSQUE_1_3.md) · [Combate](docs/jefes/nudor.md) · [Pruebas y límites](docs/pruebas/bosque-1-3-nudor.md).

**0.14.0 · Vuelos entre lianas**: ocho murciélagos Nóctilo repiten rutas fijas en los tres barrancos del nivel 2; Diego observa, trepa y salta para esquivarlos. No persiguen y no es obligatorio derrotarlos. [Dinámica y pruebas](docs/pruebas/vuelos-0.14.0.md).

**0.13.1 · Bosque 1-2: Las copas del bosque**: recorrido principal con setas elásticas, 16 tramos, tres llaves, tres cristales opcionales y exactamente tres faroles sin curación. El mapa permite elegir aventura; superar 1-1 desbloquea 1-2. Un tótem tras el primer farol señala una liana larga: trepar manualmente permite recorrer cinco copas, recoger hojas y una vida extra por intento y bajar al camino por ramas. [Recorrido, estado y pruebas](docs/BOSQUE_1_2.md).

Versión **0.10.0**: recompensas con tarjetas y miniaturas reales, ropa más visible, contador de equipaciones obtenidas y salida fija del vestuario. **Volver**, **Seguir jugando** y **Atrás de Android** permiten salir sin cerrar el juego. Conserva las recompensas y guardados anteriores. [Reglas y diseño](docs/RECOMPENSAS.md) · [Skill de recompensas](.agents/skills/crear-recompensas-super-diego/SKILL.md).

Versión **0.8.0**: colección permanente de hojas y cristales, vestuario desbloqueable y Luci, un ayudante que despierta reuniendo tres fragmentos. Abre el icono de camiseta o **Pausa → Colección** para probar y equipar prendas. [Reglas y recompensas](docs/RECOMPENSAS.md).

Juego de plataformas **2D HD** para **Android y Windows**, con ocho mundos previstos y niveles rejugables.

La versión **0.7.2** integra un tótem raster de corteza y musgo, un túnel transitable bajo el bosque con brote de vida y ascensor en otro extremo, lianas texturadas con impulso conservado y una marcha de enemigos ligada a su velocidad. [Recorrido y reglas actuales](docs/ARQUITECTURA.md#tótem-y-recorrido-bajo-el-bosque--072). Las referencias a versiones anteriores que siguen son históricas.

La versión **0.5.1** estrena el nombre **Super Diego** y un icono original con el protagonista, sus gafas y el Bosque Esmeralda. Conserva las partidas y ajustes de Salto Heroes cuando se instala como actualización con la misma firma. [Diseño del icono y compatibilidad](docs/IDENTIDAD_VISUAL.md).

La versión **0.5.2** permite que Terrón y Moflete bajen de estructuras al perseguir, presenta energía, llaves, hojas y cristales con **iconos y cantidades**, aumenta el impulso del salto a **680 px/s** y sincroniza la cámara vertical con Diego. [Cambios y validación](docs/PULIDO_0.5.2.md).

La versión **0.5.3** anima los miembros de los enemigos: brazos y manos de Moflete y Remiendo, apoyos y raíces según su anatomía, ala de Plumín y aleteo armónico de Nóctilo con flexión de puntas. Terrón y Moflete lo utilizan en el bosque; los otros cinco se pueden revisar en el visor de animación y conservan pendiente su IA de nivel. [Animación y pruebas](docs/ANIMACION_ENEMIGOS.md).

## Bosque Esmeralda 1-1 · versión 0.5.3

El primer bosque se amplía a **19 tramos y tres rutas de llaves**, con **81 enemigos**: 41 Terrones y 40 Mofletes. Todos detectan, avisan y persiguen a Diego. Desde 0.5.2, los 38 que nacen en plataformas también pueden bajar a terreno inferior durante la persecución; las patrullas tranquilas respetan los bordes. Se conservan pisotones y lanzamientos.

El recorrido combina terrazas, barrancos, ocho puentes, ocho troncos móviles y 19 pasos de dos dianas. Las rutas posteriores cambian el orden y las alturas, e incluyen viajes diagonales. Los 21 faroles recuperan energía al activarse. Piñas y apoyos permiten volver a intentar cada reto; los pasos resueltos permanecen abiertos hasta perder todas las vidas y reaparecer.

Las llaves están separadas en las tres rutas. La duración prevista de **18–22 minutos** es una estimación de autoría, pendiente de medir con el público objetivo. No hay un reloj que retrase la salida y los secretos son opcionales. [Recorrido, recuperación y límites de validación](docs/BOSQUE_ESMERALDA.md).

Para completar cada intento hay que recoger **tres llaves de ramas** y abrir la puerta del bosque. El HUD y los tres cerrojos muestran el progreso; volver al farol conserva las llaves y reiniciar las repone. [Diseños temáticos y reglas de las llaves](docs/LLAVES_Y_PUERTAS.md).

Diego mantiene sus movimientos, 14 estados de animación y controles por gestos sin botones fijos. Los enemigos se eliminan saltando encima y reciben impactos de objetos lanzados. La meta guarda el resultado y permite rejugar para mejorar tiempo y coleccionables. Desde Pausa puedes volver al entrenamiento anterior, con los seis objetos, o regresar al bosque.

![Bosque Esmeralda con árboles de musgo y luz entre la vegetación](game/assets/textures/environments/bosque_esmeralda/forest_backdrop_v001.png)

[Diseño del nivel, recorrido y controles](docs/BOSQUE_ESMERALDA.md).

## Descargar el APK e instalarlo

1. Abre [Actions → Validar y generar APK Android](https://github.com/RamonC5/juegoDiego/actions/workflows/validate.yml) y entra en la ejecución verde del commit más reciente.
2. Descarga el artefacto `super-diego-android-<número>`, descomprime el ZIP y abre `super-diego.apk` en el móvil Android ARM64.
3. Si Android lo solicita, permite instalar aplicaciones desde el navegador o gestor de archivos utilizado.

El APK es una compilación de pruebas firmada, con versión y commit en `build-info.json`, y se conserva durante 30 días. La compilación automática comprueba su firma, recursos empaquetados y arquitectura, sin ejecutar la batería de pruebas. Para validar el juego completo, pulsa **Run workflow**, selecciona la rama y marca **full_validation**; las capturas de esa ejecución manual se descargan en `bosque-esmeralda-capturas-<número>`. Las claves y binarios no se incluyen en Git.

## Jugar y abrir el proyecto

- **Táctil:** arrastra a la izquierda para moverte, mantener abajo para agacharte o mantener arriba para trepar. Toca en la derecha para coger, lanzar o interactuar, excepto en **SALTO / BRAZADA**. Toca SALTO una segunda vez en el aire para el doble salto. Admite varios dedos e intercambio de lados.
- **Teclado:** A/D o flechas, Espacio, S/flecha abajo, E y Escape. También admite mando.
- **Pausa:** sensibilidad, lados intercambiables, salto completo, carrera, guías y teclas reasignables. Foco visible y textos de energía y coleccionables.

Importa `project.godot` con **Godot 4.7.2 estándar** y pulsa F5. Usa GDScript tipado, renderizador Compatibility, vista base 1280×720, orientación horizontal y física a 60 Hz. Los perfiles de exportación son Android ARM64 y Windows x86_64.

## Verificación

```sh
godot --headless --path . --editor --import --quit
godot --headless --path . --quit-after 3
godot --headless --fixed-fps 60 --path . --script tools/tests/test_player.gd
godot --headless --fixed-fps 60 --path . --script tools/tests/test_throwables.gd
godot --headless --fixed-fps 60 --path . --script tools/tests/test_forest.gd
godot --headless --fixed-fps 60 --path . --script tools/tests/test_bridges.gd
godot --headless --fixed-fps 60 --path . --script tools/tests/test_moving_platforms.gd
godot --headless --fixed-fps 60 --path . --script tools/tests/test_forest_expansion.gd
godot --headless --fixed-fps 60 --path . --script tools/tests/test_forest_route.gd
godot --headless --fixed-fps 60 --path . --script tools/tests/test_gameplay_polish.gd
godot --headless --fixed-fps 60 --path . --script tools/tests/test_enemy_motion.gd
```

La validación 0.5.1 reunía **474 comprobaciones**; 0.5.2 añade y actualiza las regresiones de persecución, salto y HUD. La base anterior incluía: 88 de protagonista, 63 de objetos, 61 de bosque, 55 de puentes, 27 de troncos, 105 de ampliación/persecución, 70 de ruta continua y cinco de los datos binarios extraídos del APK. Instala el APK ARM64 en emulador Android API 35 y conserva capturas y auditoría.

Las suites antiguas de mecanismos usan un fixture estable; las nuevas cargan el bosque completo. La ruta geométrica continua usa controles y lanzamientos reales y excluye la colisión enemiga para aislar geometría; el combate se prueba aparte. Su tiempo simulado no mide una primera partida del público objetivo. `capture_forest.gd` captura móvil, tablet, panorámico y viaje diagonal. El tacto, el objetivo de 60 FPS y la duración con un niño de 10 años requieren comprobación física.

## Estructura y documentación

| Ruta | Contenido |
| --- | --- |
| `game/boot/` | Composición del nivel y base del entrenamiento, pausa y opciones |
| `game/features/levels/` | Construcción del bosque, terreno, coleccionables y fondo |
| `game/features/enemies/` | Percepción, persecución, bordes y contratos de combate |
| `game/features/player/` | Diego, animaciones, entrada y entrenamiento |
| `game/features/objects/` | Seis arrojadizos y sus definiciones |
| `game/core/services/` | Ajustes y progreso local separado |
| `game/data/worlds/world_01/level_01.tres` | Datos del primer nivel; quedan reservados los otros mundos |
| `game/assets/` | Recursos finales usados por el juego |
| `art/` | Conceptos, fichas, prompts y revisión; excluidos del APK |

- [Arquitectura](docs/ARQUITECTURA.md).
- [Desarrollo y exportación Android](docs/DESARROLLO.md).
- [Catálogo de personajes](docs/PERSONAJES.md).
- [Protagonista y animaciones](docs/PROTAGONISTA.md).
- [Gestos táctiles](docs/CONTROLES_TACTILES.md).
- [Objetos arrojadizos](docs/OBJETOS_ARROJADIZOS.md).
- [Skill de personajes](.agents/skills/generar-personajes-salto-heroes/SKILL.md).
- [Diseño de dinámicas y progresión](docs/DINAMICAS.md).
- [Troncos viajeros: segunda dinámica del nivel 1](docs/dinamicas/troncos_viajeros.md).
- [Skill de dinámicas](.agents/skills/crear-dinamicas-salto-heroes/SKILL.md).

Los otros cinco enemigos tienen animación visual en el visor, incluido [Nóctilo, el murciélago volador](art/characters/noctilo/ficha.md); su integración jugable sigue pendiente. Los siete reutilizan sus PNG mediante malla 2D articulada; no son hojas de fotogramas nuevas. Los otros niveles, mundos, jefes y audio quedan para entregas posteriores.










### Música y reintentos · 0.6.0

Bosque Esmeralda incluye música instrumental original en bucle y volumen ajustable desde pausa. Los enemigos derrotados desde el último farol reaparecen al morir; se conservan llaves, coleccionables y mecanismos. La partida usa iconos y números, con las instrucciones escritas en pausa. Contratos y procedencia en [Arquitectura](docs/ARQUITECTURA.md#música-por-nivel-reaparición-y-señales-visuales--060).


### Dianas y música · 0.6.1

Nueva música de plataformas de estilo electrónico moderno, sin iconos flotantes en el escenario. Las dianas se rompen al recibir un lanzamiento y se reconstruyen al morir, conservando llaves y pasos abiertos. Contratos y pruebas en [Arquitectura](docs/ARQUITECTURA.md#rotura-y-reconstrucción-de-dianas--061).


### Animaciones legibles en el móvil · 0.6.2

Corregidas las coordenadas de recorte de las mallas y ampliado el recorrido de extremidades de Terrón y Moflete para que se aprecien durante la partida. Los otros cinco enemigos siguen en el visor de animaciones y todavía no aparecen en el bosque. La CI comprueba que cambian píxeles de las extremidades, no solo los ángulos o el balanceo del cuerpo. Instala el nuevo APK desde la ejecución más reciente de Actions. [Detalle y pruebas](docs/ANIMACION_ENEMIGOS.md#corrección-de-legibilidad-en-android--062).


### Diana de cristal, puentes reiniciados y nueva zancada · 0.6.3

Las dianas se rompen en 19 fragmentos irregulares de aspecto vítreo con destello y caída. Al volver al farol tras perder toda la energía, puentes y barreras se cierran y las dianas vuelven a estar intactas para repetir los lanzamientos; se conservan llaves y coleccionables. Moflete alterna el apoyo y la elevación de sus dos pies al patrullar y perseguir. [Arquitectura](docs/ARQUITECTURA.md#cristales-irregulares-reinicio-de-puentes-y-pisada-de-moflete--063).


### Movimiento de Diego · 0.7.3

Pulsa en la mitad izquierda para saltar y otra vez durante el vuelo para hacer un doble salto. Arrastra en la derecha para moverte; desliza abajo para agacharte o da un toque corto para coger/lanzar. Puedes intercambiar los lados en pausa. Diego se agarra a las lianas con ambas manos y conserva una corrección aérea al soltarse. [Controles](docs/CONTROLES_TACTILES.md) · [Animaciones y pruebas](docs/PROTAGONISTA.md).

### Correcciones de recuperación · 0.7.4

Diego puede salir de un techo avanzando o retrocediendo agachado, también con un único arrastre táctil. La reaparición conserva lo resuelto antes del farol y reconstruye solo lo posterior, agrupando cada diana con su puente o portón. Incluye regresiones físicas y de reinicio espacial en CI. [Reglas y validación](docs/pruebas/recuperacion-0.7.4.md).

### Plataformas y regreso por los portones · 0.7.5

Ponerse de pie respeta las plataformas atravesables y admite deslizar arriba con el mismo dedo. El farol consolida las aperturas anteriores y restaura sus colisiones, dianas y marcas al reaparecer; los puzzles posteriores vuelven a estar pendientes. La regresión recorre físicamente los nueve portones con farol posterior. [Validación y límites](docs/pruebas/recuperacion-0.7.5.md).

