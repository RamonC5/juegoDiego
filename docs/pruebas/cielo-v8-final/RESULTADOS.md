# Islas del Cielo · arte V8 final, candidato 27/12/2026

Base `origin/main` **3a664365b8d544268f609254222f110437b9caf8**, contiene V9, rutas independientes, ampliación V4 y contraste V9. Esta rama no contiene la portada B #465; se prepara para revisión independiente. El encargo V8 y 60% plataformas/40% vuelo pertenece al usuario; no se cambia física, autoría de rutas ni proporciones. La referencia privada se consultó como gramática de composición exclusivamente. Los seis originales se generaron mediante ImageGen tras restablecerse su cuota.

## Recursos e integración

- Tres ilustraciones independientes de terreno celeste, raíces y filones (768×323 cada una); cielo soleado turquesa, mediodía marfil/lavanda y roca azul tormentosa. Se aplican a `SkyCloudBank` tanto principal como rutas independientes. Recorte contra el **mismo** polígono físico; corona a y=0, UV uniformes; se mantienen apoyos, amarres, plataformas de llaves y refugios. Tres bancos de nube decorativos (768×81/88/87), detrás del borde inferior de las islas anchas, no plataformas ni oclusores de Diego; conservan fondo panorámico y parallax de 0.45.
- Nimbón: identidad propia (no Paracaidita recoloreada), cinco láminas originales de 256×256, membranas, brote y pies articulados; raíz fija. Se enlaza el estado de cada ataque a su propio raster (flotar, cargar, caída, impacto y recuperación); derrota ya existente. Mantiene tres tallas, nueve encuentros, familia y dos parejas. El material original azul petróleo/ámbar/lavanda mantiene el ribete interior de contraste. Las dimensiones físicas no cambian. `EnemyVisual` solo permite el cambio de lámina del nuevo actor de cinco poses.
- Vela ram-air raster original 768×198, tejido y bocas de admisión con volumen; diez columnas de anclaje muestreadas del alfa de la tela, líneas de carga a sockets, frenos a manos reales y asiento acolchado original (384×345) detrás del piloto. La vela se flexiona localmente con el viento y la apertura progresiva sin escalar el cuerpo; no cambia el controlador, el vestuario, Coral ni Alisol. El anclaje y encuadre consultan el propio dibujo. No introduce música ni sonido.
- Al comprobar el HUD actual 640×360 se reprodujo un defecto previo de main: el gigante de 7-3 no podía completar su preparación porque 14 px de su silueta quedaban bajo el HUD alto y el límite de pies impedía acomodarla. Cielo compacto (lienzo de hasta 400 px lógicos de altura) usa una escala fija 0,77 en vez de 0,82; no hay zoom al aproximarse, girar ni atacar. Normal y Alisol conservan escala previa. Recupera la situación sin tocar física ni bloqueo por visibilidad.
- Se preservan 52 campos, nueve desvíos V9, tres rutas independientes V2, V4, llaves/faroles, IDs, 24 aventuras y 8 jefes desbloqueados; no se cambia el contrato de daño, velocidad ni altura de los enemigos. El arte original del mar de nubes, edificios, velas y mecanismos que ya cumple calidad permanece.

[Originales y prompts](../../../art/levels/islas_del_cielo/v8-final/prompts.md) · [Nimbón, ficha y poses](../../../art/characters/nimbon/ficha.md). `python tools/authoring/pack_sky_v8_art.py . <directorio>` reproduce byte a byte los 13 recursos del juego mediante recorte/escala uniforme y compresión. Los PNG originales quedan fuera del APK (`art/.gdignore`).

## Comparativas reales Godot 4.7.2 Compatibility

Las 30 capturas de terreno de cada revisión tienen los mismos puntos y resoluciones. Las ilustraciones del suelo aparecen en las tres fases. Las capturas son de las escenas, no montaje ni partida completa. Las capturas de Nimbón se obtienen durante persecución/caída/rebote reales. Se aísla fauna ajena al ensayo para reproducibilidad, sin cambiar al enemigo de prueba. En modo compacto la cámara anticipa su silueta con HUD actual.

| Fase | Terreno antes | Terreno después | Parapente antes | Parapente después |
|---|---|---|---|---|
| 7-1 | ![](7-1-terreno-antes.webp) | ![](7-1-terreno-despues.webp) | ![](7-1-parapente-antes.webp) | ![](7-1-parapente-despues.webp) |
| 7-2 | ![](7-2-terreno-antes.webp) | ![](7-2-terreno-despues.webp) | ![](7-2-parapente-antes.webp) | ![](7-2-parapente-despues.webp) |
| 7-3 | ![](7-3-terreno-antes.webp) | ![](7-3-terreno-despues.webp) | ![](7-3-parapente-antes.webp) | ![](7-3-parapente-despues.webp) |

| Pose | 7-1 pequeño | 7-2 mediano | 7-3 grande | 7-3 compacto |
|---|---|---|---|---|
| Flota | ![](7-1-nimbon-pose-0.webp) | ![](7-2-nimbon-pose-0.webp) | ![](7-3-nimbon-pose-0.webp) | ![](7-3-compacto-pose-0.webp) |
| Prepara | ![](7-1-nimbon-pose-1.webp) | ![](7-2-nimbon-pose-1.webp) | ![](7-3-nimbon-pose-1.webp) | ![](7-3-compacto-pose-1.webp) |
| Cae | ![](7-1-nimbon-pose-2.webp) | ![](7-2-nimbon-pose-2.webp) | ![](7-3-nimbon-pose-2.webp) | ![](7-3-compacto-pose-2.webp) |
| Rebote | ![](7-1-nimbon-pose-3.webp) | ![](7-2-nimbon-pose-3.webp) | ![](7-3-nimbon-pose-3.webp) | ![](7-3-compacto-pose-3.webp) |
| Recupera | ![](7-1-nimbon-pose-4.webp) | ![](7-2-nimbon-pose-4.webp) | ![](7-3-nimbon-pose-4.webp) | ![](7-3-compacto-pose-4.webp) |

[Parapente compacto, movimiento reducido](7-2-parapente-compacto.webp).

## Pruebas focales

| Ensayo | Resultado |
|---|---|
| Nimbón V8 (física, caza, visibilidad, pares, pisotón) | 161/161 normal60, 161/161 compacto30 tras ajuste de encuadre; base compacto 147/149 con las dos fallas del gigante. |
| Nueva prueba de arte y lanzamiento | Headless 27/27 × 2; GL 42/42 × 2. Se prueban las cinco láminas cuando aparecen las acciones reales. En cada fase se recoge un barril en el banco por Acción y se lanza por el marcador de animación, con un único `hit_target` y derrota efectiva; no se invoca daño directamente. El barril es un fixture de prueba, no un nuevo objeto del mapa. |
| Parapente visual | 60/60 GL normal60 y 60/60 GL compacto30/reducido, incluidas capturas; misma escena y colisión de Alisol. |
| Física del parapente | 12/12 normal60, 12/12 compacto30; 1.080 + 540 muestras pareadas sin divergencia de posición/velocidad. |
| Daño V9 | 59/59 normal60 y 59/59 compacto30, con protección y obstáculos; antes del ajuste compacto de escala, que no modifica física. |
| Ramas V9 y cámara | 147/147 cruces de ambas alternativas compacto30 espejo; 66/66 cámara V9 compacto30. |
| Rutas independientes V2 | 30/30, seis itinerarios con fauna activa y ningún avistamiento de la rama contradictoria, 30 Hz compacto/espejo. |
| Regresiones antiguas de terreno/alcance/cámara | 2736/2812 terreno, 145/256 alcance, 109/110 cámara de rescate. Los 76, 111 y 1 fallos respectivamente se reproducen con los **mismos mensajes** en main exacto; las antiguas expectativas de V8 no incluyen ampliaciones V4/V2 y rescate 18 de 7-3 ya falla en base. No se declaran resueltos ni se silencian. |

La suite completa sigue manual. La nueva prueba se incorpora al flujo `workflow_dispatch/full_validation`. No hay cambios en guardados, IDs de recompensas, audio, fuerza o colisiones de terreno; el único ajuste no puramente raster es el campo visual fijo compacto. Validación humana Android y FPS de dispositivo real pendientes.

## Rendimiento local pareado (sin fixed-fps)

Godot 4.7.2 GL Compatibility/Mesa software, 960×540, 80 fotogramas por punto, misma máquina, misma trayectoria de cámara, ejecuciones consecutivas. No es FPS de teléfono. Valores de mediana/p95 en ms; llamadas de dibujo medianas y memoria de texturas de la escena. El aumento es de unos 7 MiB de textura GPU (13 raster compartidos), no un aumento por enemigo. Cuatro llamadas menos por vista en estos puntos; los tiempos son sensibles al renderizador software y no certifican 60 FPS.

| Punto | Antes med/p95 | Después med/p95 | Llamadas A/D | Texturas MiB A/D |
|---|---:|---:|---:|---:|
| 7-1:0 | 17,958 / 32,958 | 14,590 / 20,707 | 343/339 | 258,82/265,77 |
| 7-1:1 | 13,224 / 21,500 | 10,728 / 18,350 | 290/286 | 258,82/265,77 |
| 7-2:0 | 17,970 / 32,689 | 14,032 / 19,421 | 334/330 | 260,90/267,85 |
| 7-2:1 | 11,858 / 18,405 | 10,899 / 15,242 | 275/271 | 260,90/267,85 |
| 7-3:0 | 13,816 / 20,038 | 15,694 / 26,808 | 371/367 | 276,25/283,19 |
| 7-3:1 | 13,149 / 18,574 | 13,161 / 22,445 | 312/308 | 276,25/283,19 |

El punto de tormenta 7-3:0 sube de 13,8 a 15,7 ms de mediana; mantener observación en Android. Sin promesa de rendimiento real del dispositivo. No se ha hecho una sesión de juego del público objetivo ni exportación Windows en esta revisión.

## Paquete de arranque

Exportación Android `--export-pack` desde árbol git limpio, sin ficheros locales no registrados: ZIP de recursos íntegro, las trece texturas nuevas y sus remaps están dentro, originales de autoría y evidencias fuera. Desde un directorio vacío, en las 24 aventuras y ocho guardianes, `test_packaged_level_boot.gd`: **233/233**, cero fallos. No sustituye a la compilación, firma o arranque del APK de CI.
