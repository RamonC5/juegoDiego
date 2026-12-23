# Fauna natural v3 · ejecución y validación de Bosque

Autorización 23/12/2026, 15:51 CET. Base del código `cc99b920` (`git fetch origin`), con la spec v3 ya en main; la publicación incorpora también, sin alterar, el commit documental `3c44eb30` de Ruinas. Solo world_01, aventuras 1-1, 1-2, 1-3. [Spec v3](../../specs/gameplay/01-bosque-fauna-v2.md).

## Decisiones de implementación

- La percepción a 10 Hz, memoria, acercamiento por soporte y límites/turnos de PR20 se conservan. Se comprueba de nuevo la visión al ejecutar; si no hay ataque posible o requeriría girar de golpe, cancela y recupera. La primera aventura no extrapola; en las siguientes se conserva una corrección local de velocidad observada hasta 0,18 s/45 px, sin resolver intercepciones perfectas.
- `TELL` es solo preparación corporal con poses pintadas y articulaciones existentes. Cero capas de flechas, dianas, anillos, exclamaciones y arcos predictivos tanto en los cinco perfiles normales como en los ejemplares grandes de Bosque. No se modifica la rama de render de otros mundos. El bloqueo interno se inicia en STRIKE, tras el gesto real, sin tiempo de fijación anticipado. La sombra de Velaluz sigue la posición del cuerpo actual y se corta sobre apoyo real.
- El plátano y el arco de avellana salen desde la mano real con potencia discreta y ángulo limitado, no por una intercepción exacta; continúan con gravedad hasta suelo/obstáculo o el límite físico. La rodadura ajusta el primer contacto al suelo. Velaluz acelera y frena durante el picado comprometido; Trompiz elige potencia y recorre el suelo, conservando el freno físico. No se vuelve a calcular el destino tras el compromiso. Lengüín mantiene raíz, sección y daño anatómicos. No se cambian HP, daño, cuerpos, censo, niveles, faroles, controles, jefes o montura.
- La etiqueta histórica `fixed_warning`/`windup_lock` se conserva en las fichas para compatibilidad de auditoría, pero v3 la interpreta solamente como margen de preparación. Las pruebas antiguas que exigían tiempo bloqueado durante TELL comprueban ahora margen completo, ausencia de bloqueo prematuro, estabilidad del plan durante STRIKE, contacto/daño, evasión y recuperación. Los bancos no eliminan ninguna aserción de alcance, colisión, vida o persistencia. El recorrido vivo experimental conserva su conductor histórico para una comparación A/B honesta.

## Pruebas en Godot 4.7.2, Linux

Datos de usuario aislados, 30/60 `--fixed-fps` (cadencias simuladas, **no** rendimiento medido). Se distinguen los bancos de encuentros reales aislados del recorrido con toda la población activa.

| Comprobación | 30 | 60 |
|---|---:|---:|
| Matriz v3: último gesto, ausencia de dibujo táctico y estabilidad tras iniciar | 32/32 normal + 32/32 compacto espejo/reducido | 32/32 normal + 32/32 compacto espejo/reducido |
| Decisiones, evasión y daño natural en plazas reales, normal / tacto espejo | 334/334 + 334/334 | 334/334 + 334/334 |
| Alcance físico desde boca/mano/cuerpo, normal/tallas, lado, impacto/esquiva | 278/278 | 278/278 |
| Anatomía de Lengüín y mano | 3909/3909 | 3909/3909 |
| Tamaños, daño real, pisotón y reaparición | 718/718 | 718/718 |
| Perfiles de 177 plazas y progresión 3/4/5 | 1273/1273 | 1273/1273 |
| Aislamiento, geometría, IDs y guardados de 24 aventuras y 8 arenas | 636/636 | 636/636 |
| Primera liana en 1-2/1-3, sin nuevos ataques mientras está agarrado | 24/24 | 24/24 |
| Siete barrancos con fauna activa | 43/43 | 43/43 |
| Presión de fauna local (techo, liana, Trompiz) | 24/24 | 24/24 |
| Encuentros del rescate | 155/155 | 155/155 |
| Aceptación geométrica, tres aventuras y acceso a Nudor (fauna aislada) | 176/176 | 176/176 |

En conjunto, 15.936 comprobaciones positivas focales y de regresión a través de las tandas locales de desarrollo; los incidentes del conductor completo se registran aparte. Se comprobó importación sin errores GDScript y consistencia `--actual` de fichas de dinámica y los tres niveles. El cierre nativo Windows se sigue en la Action; no se cubre mediante supresión de códigos. Se mantiene la retirada de audio probada en PR17 para cerrar la suite de alcance.

### Evidencia visual

- [Comparativa en 1280×720, mismo punto/cámara](comparativa.webp): captura real de la preparación de las cinco especies en las mismas plazas. Se compone en dos columnas a escala 50% de la captura original. No es concept art: en v2 Velaluz, Avellanín y Trompiz muestran un indicador; la v3 conserva el gesto, no el gráfico. Las cámaras y pies de Diego coinciden; la pose puede variar algunas centésimas.
- [Modo compacto 640×360 en gris, silencio, reducir movimiento y espejo](compacto.webp): preparación y ataque real de las cinco especies; shader a pantalla completa con muestreo RGB y contraste. 62/62 en la sesión GL, 15 capturas. 42/42 sesión GL normal anterior; estados locales verificados, no dispositivo físico.

### Recorrido con toda la fauna activa (estudio, no puerta verde)

Se utiliza `study_forest_live_journey.gd`, con mandos públicos, daño, vidas y guardado originales. Ni el actual conductor ni el histórico acreditan vencer las tres aventuras. La victoria en 1-2 y las comprobaciones parciales en 1-1/1-3 no equivalen a aceptación íntegra en móvil. El conductor repite determinadas maniobras, no reacciona siempre al plátano real y puede quedarse quieto en una copa; se debe seguir revisando el juego con partidas completas. La comparación A/B es con el mismo conductor original, no con el prototipo alternativo de conducción ensayado durante la revisión.


| Ruta | Base v2 a 60 | Candidato v3 (mismo conductor, pruebas del desarrollo) |
|---|---|---|
| 1-1 | No completa; muerte repetida x7734, sin farol | No completa; llega a x10531; otro ensayo instrumental con conductor adaptativo llegó a x18817, 1 farol, 2 corazones pero fallo de acceso a diana. |
| 1-2 | Completa, 3 llaves/2 faroles, salud 1/3, 11 impactos | Completa y repetida en el candidato final: 15/15, 612,73 s simulados, 11 impactos, salud 1/3, 3 llaves/2 faroles y victoria persistente. El tiempo no representa una primera partida humana. |
| 1-3 | No completa; x37163, 1 llave, 1 farol | No completa; x17872, el conductor se queda quieto sobre la copa durante el armado y lanzamiento de Bananeco observado por trazas reales, sin bloqueo físico artificial. |

Se mantuvieron los límites de las lianas originales tras ensayar una ampliación de su envolvente que no resolvía dicho fallo. No se modificaron puertas, mecanismos, colisiones de Diego, máscara o inmunidad para forzar una victoria. Quedan pendientes el recorrido completo vivo de 1-1/1-3 y la validación humana. Los resultados parciales de la ruta 1-3 aconsejan revisarla en partida real antes de afirmar que el nivel es más fácil de jugar.

## Perfil puntual en el mismo encuadre

Cinco escenas A/B de preparación, GL Compatibility Mesa llvmpipe 1280×720. Draw calls por especie, base→v3: Lengüín 108→101; Velaluz 125→106; Bananeco 99→78; Avellanín 103→84; Trompiz 115→96. Mediana 108→96. Memoria de texturas en las mismas escenas idéntica (257.152.005 bytes para las tres primeras; 273.877.035 y 276.737.891 en las restantes). Se conservan todos los raster. La cifra de CPU instantánea es variable y aumenta en algunos fotogramas bajo carga concurrente; **no** se afirma una mejora universal de rendimiento o 60 FPS en móvil. Son cinco muestras puntuales, no un perfil sostenido de teléfono.

### Seguimiento CI #423 (23/12, 16:40 CET)

El APK no se exportó: Linux falló 4 de 24 comprobaciones de presión (los
saltos prematuros en 1-3 pisaban accidentalmente a Trompiz; Diego conservaba
3 corazones, pero el contrato exige que el enemigo siga vivo). En V3 la
preparación todavía permite reajustar/cancelar la carga: disparar el salto
por el reloj de TELL ya no representa una maniobra válida. Se reprodujo
con los seis retrasos/modos en Godot 4.7.2. La sonda espera el compromiso
STRIKE y la misma distancia física de 164 px, sin editar ninguna aserción,
inmunidad, alcance, geometría, enemigo ni control del juego.

Resultado local con la sonda corregida: **24/24 a 30 y 24/24 a 60**;
seis cruces de Trompiz por cadencia con tres corazones, recuperación
observada, enemigo vivo y destino superado; techo y liana conservan
los resultados. Windows #423 había terminado las 12/12 aserciones
de liana pero salió con 0xC0000005 al cerrar el proceso; se reutiliza el
helper de retirada de audio ya empleado en Ruinas para desasociar
los streams mientras los nodos siguen vivos. Sin ignorar el código de
salida; queda confirmar Windows y APK en nueva Action. Solo pruebas
y este informe cambian; no es una nueva implementación jugable.
