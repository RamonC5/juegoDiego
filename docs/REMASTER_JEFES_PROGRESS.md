# Ocho guardianes · 29 de diciembre

Base verificada en GitHub y Git, 3a664365b8d544268f609254222f110437b9caf8 (0.45.0). La rama anterior quedó en d51c74f. Se repiten las pruebas sobre la versión actual. Coral V9 sustituye la arena sellada. Ver [especificación](specs/gameplay/jefes-finales.md).

| Rival | Objetivo | Estado |
|---|---|---|
| Nudor | Horquillas y balanceo | Victoria en Godot Linux |
| Corazán | Bombas y cambio de medio | Victoria en Godot Linux |
| Escaral | Espejos | Victoria en Godot Linux |
| Ventisquín | Frenada | Victoria en Godot Linux |
| Amatista | Eco | Victoria en Godot Linux |
| Manglón | Contrapeso | Victoria en Godot Linux |
| Alisol | Térmicas | Victoria en Godot Linux |
| Calderón | Forja | Victoria en Godot Linux |

## Recursos y comprobaciones

- a6b333c, b3122dc, 8f37ba3, 783e005 y 6246a4d integran los retos y el control de impactos. Se conserva Coral V9. Los siete primeros jefes cuentan con un cierre y la forja con dos.
- 3c65247 y ad1e0ea integran los mecanismos, 32 poses repartidas entre ocho atlas acting_v002 y ocho señales WAV. Los golpes reutilizan el rig articulado. Las indicaciones de fase se pueden leer sin sonido.
- 708 comprobaciones en 11 suites con Godot 4.7.2, Linux sin pantalla. Se incluyen las ocho victorias físicas, el arsenal, las poses, la táctica, el encuadre y los reintentos. Las rutas automatizadas conocidas no miden el tiempo de descubrimiento.
- 74d44be produjo 81 imágenes en Actions 52420116662. La revisión de aperturas y finales detectó que el panel cubría siete escenarios. Esta revisión desacopla la indicación del cálculo de altura del panel. Repetir las capturas antes de aceptar.
- APK local ARM64 firmado y exportación Windows completados. La ejecución 52420116535 marcó recursos retenidos al salir de la exportación. Se ha eliminado la dependencia circular entre el controlador y el tipo de la arena. Verificar de nuevo en CI.

Pendiente de aceptación completa de 4.1–4.4, hojas de modelo y expresiones, comparación en dispositivos, vídeo continuo de victorias y fallos, rendimiento, accesibilidad y pruebas observadas con público infantil. Al reanudar, ejecutar git fetch origin --prune e integrar los avances de main. Mantener la PR abierta.
## Resultado de la repetición · 791990e

El panel corregido deja visibles las ocho arenas en las capturas de apertura y desenlace. La cruceta se superpone parcialmente a Ventisquín en la derrota. Falta validar en distintas áreas seguras de móvil.

- [81 capturas de las rutas reales](https://github.com/RamonC5/juegoDiego/actions/runs/52462741767). Se revisaron avisos, ataques, aperturas y finales en Linux con Compatibility. No equivalen a vídeo continuo ni a ejecución nativa de Windows o Android.
- [APK de pruebas 0.45.0-ci.486](https://github.com/RamonC5/juegoDiego/actions/runs/52462741742). Compilación correcta, ARM64, código 1486. Verificados SHA-256 y firmas v2 y v3. Exportación de Windows x64 verificada como archivo, sin partida física.
- 817 comprobaciones, 15 suites, cero fallos. Poses 80, encuadre 6, Nudor 36, Corazán 49, Coral táctil 10 y arsenal mixto 16, rutas 3–5 y 6–8 con 25 y 15, tácticas 31, guardianes 123, roles 12, arenas finales 45, arsenal 286, cometa 27 y parapente 56.
- El acabado artístico y las comprobaciones físicas de los apartados 4.1–4.4 siguen abiertos. Revisar la lectura de la fase, especialmente durante los ataques que comparten rig, y contrastar los tiempos de rutas conocidas con primeras partidas observadas.

## Revisión V2 tras la auditoría #489 · 29 de diciembre

Ajustes aprobados por Ramón sobre main. [Especificación V2](specs/gameplay/jefes-finales-revision-v2.md). Se mantienen los ocho guardianes, dos fases (tres en Calderón), cierres, objetos renovables, victoria ambiental, equipo, guardados y selección libre.

- La actuación usa los ocho atlas `acting_v002` durante todos los estados: perfiles de articulaciones y ataques explícitos por criatura, cierre en coordenadas del arte y silueta estable (sin alternar el horno de Calderón con el rig antiguo). La cola de Manglón se mide en vértices de su propia malla. No se han generado nuevos modelos raster: se reutiliza el arte aprobado.
- Nudor: segunda horquilla, contrabarrido y tensión izquierda/derecha de la liana. Corazán: una onda requiere una evasión real, con salto seco, cambio voluntario de profundidad o protección física; conserva el combate mixto. Fallar repite solo esa maniobra.
- Escaral: reflejos coherentes, pedales y ejes anclados; Ventisquín: pista cóncava física y apoyos de nieve, suelo y carga a cota real; Amatista: secuencias variables reconocibles sin sonido, perchas y respuesta sin postura de ataque falsa.
- Manglón: lecho de fango, apoyos y tronco, cola con masa y contacto; Alisol: islas convexas separadas, corrientes vectoriales, anilla agarrada y rescate aéreo recuperable. Tras un tiro fallido, la apertura concede el cruce físico adicional entre islas.
- Calderón: tres cauces reales de magma, dos repisas inferiores, tablero basculante y válvulas. Caer al magma resta un corazón y retorna a la última isla tocada sin regalar avances. La jaula de Tuti baja mediante plataforma, guías y anclaje visible y se abre en el suelo.
- Los cinco coleccionables históricos de cada arena 3–8 conservan sus IDs y el progreso anterior; se recolocan sobre apoyos alcanzables en vez de generar premios al dividir el suelo.
- El mando conserva sus regiones, esquema clásico, cruceta y espejo. Solo reduce el relleno visual de los botones superpuestos a Diego o al guardián; la lectura vuelve gradualmente, sin desplazar cámara ni zonas táctiles.

### Evidencia visual

[Ocho arenas desde el código final, capturas de entrada](pruebas/guardianes-v2/arenas.webp) (Compatibility 1280×720, montaje reducido sin modificar el contenido). Las partidas reales de 3–5 y 6–8 también se completaron en GL, 25/25 y 15/15, respectivamente; las capturas de Nudor muestran el desenlace sin la pasarela narrativa duplicada.

### Comprobaciones dirigidas

Motor Godot 4.7.2 exacto del repositorio. Las rutas reproducibles exitosas usan escenas reales y controles; las sondas aisladas de geometría, vulnerabilidad o fallos no se cuentan como victorias humanas.

| Suite | Resultado |
| --- | --- |
| Actuación, perfiles y puntos de cierre | 150/150 |
| Lectura táctil, dimensiones 1280×720, 640×360 lógico, 20:9 y 4:3, normal/espejo | 120/120 headless, 120/120 Compatibility |
| Encuadre histórico, roles iniciales, tácticas y progresión | 6/6, 12/12, 31/31, 123/123 |
| Arsenal: recolección real y los 24 premios lanzables contra los guardianes | 286/286 |
| Ruinas, Hielo y Cristal, geometría/óptica/cápsula y tres victorias | 41/41 a 60 Hz; 41/41 a 30 Hz físicos compactos/espejo |
| Pantano y Cielo, terrenos, rescate, cola y dos victorias | 36/36 a 60 Hz; 36/36 a 30 Hz físicos compactos/espejo |
| Arenas finales y rutas reales 3–8, repetidas tras remapear los premios | 45/45 adversas, 25/25 y 15/15 rutas |
| Manifiesto de colección de las seis arenas: cinco IDs anteriores por arena y apoyos accesibles | 54/54 |
| Nudor, victoria normal y adversarial (incluido soltar y volver a tomar la liana) | 40/40 a 60 y 30 Hz compactos; 44/44 adversariales a ambos ritmos |
| Corazán, victoria completa / contraola / entradas táctiles / arsenal mixto | 49/49, 22/22, 10/10 a 60 y 30 Hz; 16/16 arsenal |
| Forja V2, repisas, magma, puente, tres tapas y rescate de Tuti | 17/17 a 60 Hz normal y 17/17 a 30 Hz físicos compactos |
| Historia de Tuti, victoria única y guardados | 56/56 |
| Arranque de las 32 escenas, música, HUD, controles y atlas de los ocho jefes | 249/249 desde proyecto y 249/249 desde ZIP de exportación Android preflight en directorio vacío |

La duración de las rutas automatizadas conocidas **no equivale a una primera partida**. No se ha aumentado salud artificialmente; el objetivo de 60–100 s de descubrimiento (hasta 150 s en Volcán) requiere observación con público de la edad objetivo. No se han certificado FPS ni jugabilidad en un teléfono físico ni Windows. La validación completa de CI queda manual; el APK rápido conserva las verificaciones de exportación, contenido y arranque.


## Guardianes infantiles V2 · 31/12/2026

Rama candidata `codex/jefes-infantiles-v2` desde main `260b028a5e0498e49d005e308623c0bd73dab310`, 0.46.0. No fusionada. [Auditoría, 19 apartados, comparativa, continuidad y pruebas](JEFES_JUGABILIDAD_INFANTIL.md). Ocho ciclos distintos con 3/4/5 impactos reales, barra gráfica de vida y retrato por guardián. 48 victorias automatizadas de las 24 variantes a 30/60 Hz con entradas reales. Arte original, física y progresión preservadas. Actions de esta rama genera APK y Windows x64; los informes y enlaces de ambos artefactos se registran en la PR. Validación con niños y dispositivos físicos pendiente.

## 0.46.1 · Actuación anatómica y arsenal por bioma

Revisión de los ocho guardianes solicitada por Ramón tras probar 0.46.0. [Spec](specs/gameplay/jefes-infantiles-v2-actuacion-arsenal.md). La marcha animada depende del desplazamiento real, articula entre 9 y 13 puntos según anatomía y respeta las poses especiales, las colisiones y los cierres de vulnerabilidad. Se incorporan 32 objetos originales por bioma (uno básico y tres premios), con miniaturas coherentes con el objeto recogido, tiro y ventana de daño, manteniendo roles e IDs de guardado y umbrales 12/24/36. [Actuación y capturas GL](pruebas/jefes-infantiles-v2/actuacion/RESULTADOS.md) y [arsenal y capturas](pruebas/jefes-infantiles-v2/arsenal-tematico/RESULTADOS.md); [ayuda ilustrada](pruebas/jefes-infantiles-v2/arsenal-tematico/INFORMACION-UI.md). Matrices locales completas a 30 y 60 Hz concluidas sin fallos; zancada 312/312, enemigos normales 334/334, arsenal temático 210/210 y UI 778/778 en cada matriz. Preflight Android 260/260 desde paquete exportado. Pendiente Action de versión 0.46.1 y prueba personal de Ramón; sin fusionar.

## 0.46.2 · Reto de arenas y refuerzos (V3)

Sobre la candidata #500, se aplicó la [spec de reto V3](specs/gameplay/jefes-infantiles-v3-reto-arenas.md), aprobada por Ramón. Las ocho arenas tienen ambos bordes sin muros y rescate físico; Corazán combate en suelo seco, conserva objetos de Coral y su apertura permite salto y lanzamiento. Cada jefe llama a un refuerzo de su propio entorno, con arte/poses originales y pisotón real. Se conservan 3/4/5 impactos, ayudas, marcha de guardianes 0.46.1, 32 suministros y premios, y las 24 aventuras. [Resultados y rutas de prueba](pruebas/jefes-infantiles-v3/RESULTADOS.md). Las dos matrices locales terminaron sin fallos; los fallos de alcance históricos de Coral están diferenciados por contraste con #500. APK y Windows del nuevo commit se verificarán a través del Action de la rama, sin fusionar.
