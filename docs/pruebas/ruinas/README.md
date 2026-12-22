# Ruinas del Sol · exploración, luz y mecanismos antiguos

[Encargo de revisión](ENCARGO.md) · [Especificación 03](../../specs/gameplay/03-ruinas.md) · [Matriz de aceptación](aceptacion.md) · [Óptica y física](optica.md) · [Fauna](fauna.md) · [Tolerancia táctil](tolerancia-tactil.md) · [Ocho capturas de maniobras](recorridos.md) · [Cámara y mandos](camara.md) · [Arte y rendimiento](arte.md). Base exacta `37de1a9b0786ac1c31ff861bfd52c5fd540f4552`, árbol `f1e18d715fc1bf948ea59166101a5276a334185c` (origin/main). Motor Godot 4.7.2 oficial con el SHA-512 del repositorio. La PR se entrega sin fusionar y no cambia versión ni desbloqueos.

## Tres aventuras diferenciadas

| Aventura | Qué decide Diego | Salida y recuperación |
| --- | --- | --- |
| **3-1 · El patio de los relojes** | Ver el rayo y la figura gemela; agacharse y soltar para girar el primer espejo por tres orientaciones. El haz y no el contador abre la puerta. En las galerías siguientes, alternar escalones, relevo y pasadizo bajo. | Puertas con colisión sincronizada que ascienden y permanecen abiertas. Volver por el lado opuesto, sin repetir el acertijo por obligación. |
| **3-2 · Las galerías del mediodía** | Llegar al nicho de observación; la sombra anuncia el siguiente derrame. Escoger el reflector libre, o corregir una elección tardía si la arena corta el haz. Un escarabajo patrulla por fuera, nunca dentro del nicho. | Galería abierta solo con iluminación estable. Las terrazas de arena y repisas previas siguen siendo rutas físicas; el selector se puede rectificar desde ambos lados. |
| **3-3 · El templo del último rayo** | Orientar dos espejos de figuras distintas y mantener agachado el contrapeso central: la lente se eleva físicamente hasta alinear dos haces a distinta altura. Fijarlos y ascender. | Soltar devuelve la lente hacia abajo y permite rectificar. Antes del bloqueo no se puede atravesar la puerta de la llave; después se conserva la alineación y la salida de vuelta. |

**Contrato:** 3 llaves distintas por aventura, 2 faroles jugables sin cura y 3 claros físicos, 74/80/86 piezas opcionales, secretos y tótems aprobados, 25/19/20 plazas y progresión 3/4/5 especies locales. Los 6 premios señalizados de las nuevas cámaras conservan IDs de la colección anterior. Escaral conserva arena y combate con arrojadizos; no se confunde el test de acceso con haber derrotado al jefe. El guardado v1, mandos clásicos y reversión del resto de campaña se conservan.

## Cómo repetir la revisión

Importar con `godot --headless --audio-driver Dummy --path . --import`, después usar un perfil separado:

```bash
for fps in 30 60; do
  for suite in test_ruins_optical_physics test_ruins_optical_stress test_ruins_fauna test_ruins_presentation test_ruins_camera_controls test_ruins_resize_compact test_ruins_active_switches test_world_03_routes test_solar_pyramid_routes test_solar_crystal_forks; do
    godot --headless --audio-driver Dummy --path . --fixed-fps "$fps" --script "tools/tests/$suite.gd"
  done
  for live in 0 1; do
    for alt in 0 1; do
      RUINAS_LIVE="$live" RUINAS_ALTERNATE="$alt" godot --headless --audio-driver Dummy --path . --fixed-fps "$fps" --script tools/tests/test_ruins_journey_routes.gd
    done
  done
done
```

`RUINS_CAMERA_TINY=1` selecciona el lienzo lógico 640×360 en la suite de cámara; `SUPER_DIEGO_RUINS_FAUNA_COMPACT=1` selecciona el encuadre 1200×540 del escarabajo. `RUINAS_SUITE=1|2|3` permite focalizar una aventura completa. El fixture de `test_ruins_revision_scope.gd` se generó por un auditor desde la base, antes de integrar cambios de producción, sobre 32 escenas. El archivo bloquea diferencias ajenas a las tres aventuras y comprueba el guardado antiguo. Los tests de estrés preparan al personaje cerca de la maniobra y usan controles, no flags de victoria; los tests continuos empiezan en spawn y registran meta/guardado reales.

## Medición de partida y rendimiento

La base antigua completa las aventuras en 178,9 / 222,9 / 248,8 s sintéticos a 60 imágenes/s sin combate; el driver mezclaba ticks con frames y obtenía 196,2 / 245,3 / 277,0 a 30. Se corrige el reloj de las pruebas específicas a los ticks físicos, sin alterar la velocidad del personaje. Los tiempos se comparan como instrumentación de ingeniería y no son una medida de primera partida de un niño. No se agrega tiempo artificial de espera para cumplir una estimación histórica de 18–22 minutos.

La generación de imágenes adicional devolvió límite de cuota. Se aplica arte raster original 0.45, material diferenciado, mallas de luz y polvo y animaciones vinculadas a la geometría. No se utilizan imágenes de terceros ni se estira la ilustración del personaje. Las métricas se contrastan en Compatibility con cuadros renderizados reales, no se confunde el reloj de simulación fijo con rendimiento físico. Los resultados detallados, capturas y límites se documentan a continuación en la revisión final. Android empaquetado y emulado se valida en Actions; Windows nativo se verifica por separado. Prueba humana en teléfono físico pendiente.

## Resultados locales al cierre de mecánicas

Las pruebas de cada especialidad se ejecutaron sobre el árbol integrado de producción (cámara `66b77b5`; último acabado agrupado `be3a694`), antes de la validación externa. Solo se hicieron cambios posteriores de pruebas/evidencia. La comparación de cuadros no acredita FPS de un dispositivo físico.

| Comprobación | 30 imágenes/s | 60 imágenes/s |
| --- | ---: | ---: |
| Física óptica, todas las orientaciones y oclusión dentro de piedra, 5 rutas de 4 galerías | 103/103 | 103/103 |
| Estrés independiente, giro/luz tardía, bajo/alto y caída del peso, derrota y reintento | 101/101 | 101/101 |
| Presentación, 99 coberturas de arena, marcas gemelas, pausa/reducido y descarga de recursos | 133/133 | 133/133 |
| Alcance 32 escenas, geometría ajena y guardado v1 | 407/407 | 407/407 |
| Contrato de dinámica y colección de campaña | 173/173 | 173/173 |
| Regreso al mapa con giro, derrame y lente activos | 130/130 | 130/130 |
| Cámara, controles y retorno, normal/compacto | 263/263 | 263/263 |
| Cámara, controles y retorno en lienzo real 640×360 | 188/188 | 188/188 |
| Redimensionado, pausa, botones y ajustes | 36/36 | 36/36 |
| Escarabajo normal y compacto, aviso/contrajuego | 35 + 35 | 35 + 35 |
| Gestos reales normal y espejo del escarabajo | 12 + 12 | 12 + 12 |
| Gestos imprecisos, toque corto, rectificación y salto fallido | 29/29 | 29/29 |
| Recorridos continuos aislando combate; principales/alternativos | 102 + 106 | 102 + 106 |
| Recorridos continuos con fauna y daño activos; principales/alternativos | 96 + 100 | 96 + 100 |
| Galerías y desvío de balcón históricos | 78 + 75 | 78 + 75 |

Los tiempos sintéticos no son tiempos de primera partida humana. La ruta principal viva de las tres escenas completas en el árbol integrado se recorrió en 185,25 / 233,78 / 266,40 s simulados, con 1/1/0 impactos naturales y salud 2/2/3: ni colisiones ni salud se desactivaron, la inmunidad máxima observada fue 1,2 / 1,2 / 0 s, la real del juego tras recibir daño. Se recogen las tres llaves, los dos faroles, los seis premios históricos señalizados y se conserva la victoria al recargar; se abre la arena de Escaral con su resistencia íntegra. La ruta alternativa añade paso bajo y retorno para la llave (3-1), reflector opuesto (3-2) y peso soltado y recolocado (3-3). En la variante de geometría hay además seis reintentos reales, sin curación por activar farol. No se pretende que un niño juegue con las correcciones automatizadas de cada tick.

El ensayo de tolerancia introduce desviaciones físicas de aproximadamente 20–27 px en el punto de apoyo, arrastres breves, salto fallido, giro demasiado temprano y contrapeso soltado antes de enclavar. Puede recuperar la entrada o reorientar el reflejo sin perder el progreso; una criatura puede alcanzar a Diego si se ignora su aviso. Las pruebas de apariencia conservan fuente, receptor, símbolos y apoyos en el encuadre.

Los seis documentos v2 pasan `--actual` y los 24 tests unitarios del comprobador. Las 21 comprobaciones Python de preparación Android también pasan. La exportación **local de recursos** Android (no APK instalable) contiene los nuevos scripts, raster de espejo/arena/relieve/fresco y los datos de las escenas: 123/123 en extracción. La instalación con firma y el juego dentro del emulador Android, y la ejecución Windows nativa, se verifican en Actions.

La cámara de Ruinas conserva el seguimiento horizontal compartido y el zoom 1.0 en 1280×720. En lienzos bajos, usa una escala fija según tamaño (0.88 en 1200×540 y 0.52 en 640×360), sin pulsos al acercarse/girar ni modificar mandos. El nicho es el punto de lectura: los centros ópticos quedan visibles al aterrizar y la placa alta completa se asienta en hasta 0,033 s medidos. Los avisos temporales cambian a banda lateral cuando podrían cubrir el actor o la fuente. En pausa confirmada, centro efectivo, posición, zoom, paisaje y estado físico permanecen exactamente congelados. La descarga de escena deja cero nodos huérfanos.

La optimización final de anclajes agrupó las formas de los conductos y ménsulas: en el foco wide 3-2 la revisión preliminar de 365 llamadas de dibujo baja a 271, frente a 250 del foco antiguo con una mecánica distinta (+8,4%). No se extrapola esto a FPS de un móvil. En GL la memoria de texturas de Ruinas activa fue 260,87 MiB frente a 258,83 MiB de base; al salir, 236,81 MiB frente a 240,33 MiB, sin fresco/relieve/lente retenidos ni huérfanos.

Comprobación de las rutas completas con eventos reales del HUD táctil separado (no eje/acciones virtuales; fauna y daño activos; control automatizado por tick):

```bash
RUINAS_TOUCH_MIRROR=0 RUINAS_ALTERNATE=0 RUINAS_LIVE=1 godot --headless --audio-driver Dummy --path . --fixed-fps 60 --script tools/tests/test_ruins_touch_journeys.gd
RUINAS_TOUCH_MIRROR=1 RUINAS_ALTERNATE=1 RUINAS_LIVE=1 godot --headless --audio-driver Dummy --path . --fixed-fps 30 --script tools/tests/test_ruins_touch_journeys.gd
```

El recorrido táctil principal en la producción final be3a694 pasó 99/99 a60, con 184,50/233,77/266,17 s simulados, un impacto natural y dos corazones en cada aventura, y victorias persistidas. La ruta alternativa táctil en la revisión integrada anterior al agrupado de dibujo pasó 103/103, conservó tres victorias y acceso real a Escaral, con un impacto natural y dos corazones en cada aventura. Las entradas virtuales se comprobaron vacías cada tick. La nueva ejecución en CI contrasta el árbol final a ambas configuraciones. El estrés independiente, además de 101/101 a ambas cadencias headless, pasó 101/101 en una ventana GL Compatibility (llvmpipe) con los mecanismos y reintentos reales, sin error de script ni triangulación durante la partida.
