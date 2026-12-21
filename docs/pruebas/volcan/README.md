# Volcán de Obsidiana · Puentes basculantes

Base al iniciar el encargo: `d68cad0d97270d28cd43a792654fa6fb2aa6c0f4`, `origin/main`.
[Especificación](../../specs/gameplay/08-volcan.md) · [Ficha de dinámica](../../dinamicas/puentes_basculantes_obsidiana.json).

| Aventura | Decisión que comprobar | Recuperación |
| --- | --- | --- |
| 8-1 | Aprender el equilibrio del puente desde una repisa fría; saltar antes de la pendiente crítica. | Resbalar hacia el apoyo inferior y remontar a la salida. |
| 8-2 | Esperar cerca del eje, leer la tensión de la cadena y sincronizar el salto con el pistón de vapor. | Apoyo inferior visible antes de saltar. |
| 8-3 | Desviar magma, cruzar el puente con carga enemiga y saltar antes de que el segundo pierda un anclaje. | Apoyo frío arriba o recuperación por abajo. |

La prueba documental no certifica el recorrido físico. Las fichas de aventura
mantienen las tres posiciones de autoría que exige el comprobador histórico:
solo dos claros activan realmente el guardado y ninguno cura. El tercero
conserva su geometría de resguardo sin sensor activo.

## Capturas reales de los cruces

Godot 4.7.2 Compatibility en Linux (OpenGL, llvmpipe), con la cámara, la
colisión y la animación reales. Se colocó a Diego en el tramo para encuadrar
la maniobra; el tablero se inclinó en respuesta a su peso y al mando,
no a una rotación preparada para la captura.

- [8-1: el extremo baja y se ve la repisa de rescate](puente-8-1.jpg)
- [8-2: cadena tensa, pistón y géiser de salida](puente-8-2.jpg)
- [8-3: segundo puente tras desviar el cauce](puente-8-3.jpg)
- [8-3: el anclaje cede y queda visible la repisa de rescate](puente-8-3-rotura.jpg)

## Comprobación documental realizada

```bash
python3 .agents/skills/crear-dinamicas-salto-heroes/scripts/validar_dinamicas.py \
  --actual docs/dinamicas/puentes_basculantes_obsidiana.json docs/niveles/world_08_level_0*.json
python3 -m unittest discover -s .agents/skills/crear-dinamicas-salto-heroes/scripts -p 'test_*.py'
```

Pasaron las cuatro fichas versión 2 y los 24 tests del validador. El presupuesto
de 18,01–21,56 min de cada ficha se conserva como estimación de autoría; no se
presenta como duración medida ni como resultado de primera partida.

## Integración en las escenas reales

Coordenadas compactadas, en píxeles. En cada pareja `(x, y)`, Y crece hacia
abajo. El cruce final de cada aventura sustituye un tramo repetido antes de
la tercera llave. 8-1 también ofrece ensayo sobre suelo firme.

| Aventura | Tramo X | Ejes y mecanismo |
| --- | --- | --- |
| 8-1, ensayo | 1710–2497 | Eje en (2112, 490), con piso firme debajo. |
| 8-1, lava | 24980–26320 | Eje en (25540, 548); repisas inferiores de rescate. |
| 8-2 | 25122–26462 | Eje en (25544, 544); pistón de vapor en (25866, 592), carrera vertical de 149 px. |
| 8-3 | 26323–27663 | Válvula fría en x=26223; ejes en (26695, 559) y (27212, 548). El Obsidionte existente (índice 7) carga el primer puente, el segundo pierde un anclaje. |

## Arte original

Atlas lateral 2.5D generado con ImageGen específicamente para Super Diego:
basalto frío con bordes azul pizarra, hierro forjado y remaches de bronce. Sin
texto ni referencias ajenas. Se recortaron cinco siluetas del PNG de autoría
para obtener WebP con alfa; el atlas fuente no es necesario en el APK.
Los recortes utilizados se encuentran en
[`game/assets/textures/environments/volcan_de_obsidiana/`](../../../game/assets/textures/environments/volcan_de_obsidiana/).

| Recorte | Píxeles | Referencia de dibujo |
| --- | ---: | --- |
| `deck.webp` | 1711 × 77 | Borde superior alineado con la cara sólida; rota con el tablero. |
| `pivot.webp` | 309 × 275 | Centrado en el eje, con el perno a un 37 % de altura del recorte. |
| `chain.webp` | 105 × 468 | Eslabones sobre el eje longitudinal entre los anclajes. |
| `piston.webp` | 287 × 455 | Base visual fija; la bandeja de contacto sube físicamente. |
| `shelf.webp` | 702 × 185 | Borde superior alineado con la repisa de rescate. |

## Regresiones automatizadas observadas

Godot 4.7.2, pruebas locales en Linux. Reproducir desde la raíz con
`godot --headless --path . --fixed-fps 60 --script tools/tests/NOMBRE.gd`.

| NOMBRE | Comprobaciones | Fallos |
| --- | ---: | ---: |
| `test_act_finales_swamp_volcano` | 39 | 0 |
| `test_campaign_dynamics_contract` | 171 | 0 |
| `test_campaign_pickup_routes` | 209 | 0 |
| `test_fauna_entrances` | 389 | 0 |
| `test_swamp_volcanic_machines` | 50 | 0 |
| `test_volcano_lava` | 71 | 0 |
| `test_world_transport_identity` | 189 | 0 |

Estos resultados no son una medida de duración, ni una prueba en móvil físico.

## Recorridos a 30 y 60 imágenes por segundo

Dos ejecuciones de `test_world_08` hacen los tres recorridos con los mandos
habituales a ritmo de física, sin recolocar a Diego hasta después de ganar.
El combate está aislado para que el resultado mida los saltos y la ruta.
Se activan los dos faroles sin recuperar vida, se obtienen las tres llaves,
se llega a meta y se recargan los guardados desde disco. Tras la victoria se
ensaya por separado la recuperación desde ambos faroles y se abre la arena
de Calderón con los tres resultados persistidos. La sonda local
`test_volcan_tilting_bridges` sí usa el obsidionte activo para medir el par
sin Diego encima (5,2° al llegar a la inclinación de control).
Pasaron 108/108 comprobaciones por recorrido y 78/78 por sonda física a cada tasa.

| Aventura | 30 FPS, segundos simulados | 60 FPS, segundos simulados |
| --- | ---: | ---: |
| 8-1 | 113,5 | 113,5 |
| 8-2 | 124,1 | 124,1 |
| 8-3 | 129,1 | 129,1 |

En 8-1 el eje quedó a 0° con el peso centrado; tras cargar cada lado durante
diez pasos físicos se midieron −5,8° y +3,6°. Mantener el extremo sin
contrapeso supera los 17° de deslizamiento; la repisa de rescate y el salto
de vuelta a la salida funcionan sin perder vida. En 8-2 la repisa inferior
central también cede 18 px con el peso: es una segunda oportunidad estable
al llegar al tope, no otra caída sin aviso.

```bash
for fps in 30 60; do
  godot --headless --path . --fixed-fps "$fps" --script tools/tests/test_volcan_tilting_bridges.gd
  godot --headless --path . --fixed-fps "$fps" --script tools/tests/test_world_08.gd
done
```

GitHub Actions repite estas pruebas y comprueba la instalación del APK en
emulador Android y la inclusión de los cinco recortes en el paquete. El
trabajo Windows ejecuta las mismas pruebas con Godot nativo x64 sin pantalla.
Una partida completa en teléfono real y una primera partida humana siguen
pendientes; los segundos de arriba no son tiempos de un jugador.

## Revisión de jugabilidad y diseño tras la PR #10

Revisión de la entrega integrada `cae751f`. Se conservan el par,
amortiguación, pérdida de agarre, rotura, colisión de una vía, apoyos y
progresión; se corrigieron la anticipación y la lectura de las rutas.

- **8-1:** pórtico de ensayo bajo sobre roca, con eje fijo y canto del
  tablero alineado al apoyo físico. Los extremos del puente sobre lava
  señalan la bajada; los apoyos de rescate son piedra fría, no copias del
  tablero. Se verificó la reincorporación desde abajo sin perder vida.
- **8-2:** el bastidor de la chimenea distingue el eje de espera y la
  salida alta. Un cilindro fijo, vástago móvil, bandeja y manómetro
  sustituyen el solapamiento de dos representaciones. La nube sale de
  la toma del cilindro antes del ascenso. La repisa de rescate conserva
  su hundimiento físico de hasta 18 px y marca sus fallas en la roca.
- **8-3:** cuando el canal está cerrado, se ven los bastidores y sus
  cierres, pero no se dibujan tableros ni repisas sin contacto sólido.
  Al terminar el drenaje, vista y colisión se habilitan juntas. El
  desagüe entra en el muro de salida, no atraviesa la senda de rescate.
  La carga del Obsidionte permanece física. En el anclaje del segundo
  puente la abrazadera se abre antes de romper; después se ven separados
  sus dos tramos de cadena. Son cambios de forma, legibles en gris. Se
  verificó además aterrizaje en la repisa tras la rotura y salto de
  reincorporación a la salida alta sin perder vida.

En el ensayo de Diego en el extremo, el aviso normal anterior llegaba
**17 ms** antes de superar la pendiente de deslizamiento; con la
revisión se mide **200 ms** en el entrenamiento, el puente de lava de
8-1 y el de vapor de 8-2 (ambas cadencias simuladas). Es el intervalo
mecánico de la sonda, no el tiempo de reacción de un jugador. La prueba
con la entrega anterior reprodujo cuatro fallos: los tres márgenes de
aviso insuficientes y los apoyos visibles sin colisión en 8-3.

| Verificación local con Godot 4.7.2 | Resultado |
| --- | ---: |
| `test_volcan_tilting_bridges`, `--fixed-fps` a 30 y 60 | 86/86 en cada pase |
| `test_world_08`, `--fixed-fps` a 30 y 60 | 108/108 en cada pase |
| `test_act_finales_swamp_volcano` | 39/39 |
| `test_volcano_lava` | 71/71 |
| `test_campaign_pickup_routes` | 209/209 |
| `test_biome_fauna` | 6199/6199 |
| Validador documental de Volcán `--actual` | 4/4 fichas |

[8-2: aviso de vapor y apoyos, antes y después](revision-8-2-vapor.jpg) ·
[8-3 en gris: aviso (arriba) y rotura (abajo), antes y después](revision-8-3-anclaje-gris.jpg).
La izquierda es la entrega anterior; la derecha, esta revisión.
Godot Compatibility (llvmpipe), 1280 × 720, comparación reducida a
640 × 360 por lado. Las capturas son sondas locales con los apoyos y
actores reales: no sustituyen al recorrido hilado de `test_world_08`.

Se reutilizan los cinco WebP originales generados para este mundo,
el material de mecanismos y la celda volcánica del atlas de terreno.
Los cinco recortes de autoría mantienen escala y origen; los eslabones
comparten una escala y la ola de vapor reutiliza partículas del juego. La generación de pies
alternativos no se incorporó: el servicio de imagen devolvió límite de
cuota y la revisión aprovecha los materiales originales del paquete.

```bash
# En un ordenador con pantalla o servidor X; --reducido es opcional.
godot --path . --rendering-method gl_compatibility --resolution 1280x720 \
  --audio-driver Dummy --fixed-fps 60 \
  --script tools/tests/capture_volcan_polish.gd -- /tmp/volcan --reducido
```

El modo reducido conserva el aviso, el movimiento de los cuerpos
físicos y la rotura. Usa una señal de vapor fija y omite temblores
ornamentales y chispas. Se congelaron ángulo y aviso durante la pausa
en 8-3 y la rotura prosiguió al reanudar; las siete capturas se
obtuvieron tanto en modo normal como reducido. El recorrido a 30/60 FPS mantiene los tiempos
simulados de la tabla anterior; no son una medida de FPS del dispositivo ni
una partida en teléfono físico. Sigue pendiente esa partida.

### Perfil local y caché de geometría fija

Tras comparar la primera corrección visual (B) con el estado anterior
(A), se compusieron **fuera del juego** los bastidores y repisas estáticos
a partir de los mismos comandos de material y escala, con alfa sin
pérdida. Los tres WebP derivados (696 KiB en total) se cargan de uno en
uno, según la aventura. No hay un `SubViewport` ni readback en partida.
Durante el descenso del magma, la fundición dibuja la profundidad
intermedia exacta; el tablero, las cadenas, el pistón, la colisión, el
aviso y la rotura mantienen su lógica y transformación físicas.

Godot 4.7.2 Compatibility, software Mesa llvmpipe 1280 × 720, sin VSync
ni `--fixed-fps`; 120 fotogramas por encuadre tras calentamiento. A3 es
la entrega anterior `cae751f`; B2, la revisión integrada con los atlas.
No es una medida de FPS en Android.

| Aventura | Llamadas medias: A3 → B → B2 | Tiempo p95, ms: A3 → B → B2 |
| --- | ---: | ---: |
| 8-1 | 181,7 → 356,3 → 258,3 | 31,25 → 38,20 → 38,00 |
| 8-2 | 185,7 → 450,6 → 286,0 | 36,63 → 39,06 → 35,80 |
| 8-3 | 244,5 → 353,1 → 213,0 | 32,40 → 34,31 → 26,08 |

En esa muestra, el coste p95 de 8-1 no vuelve a la referencia; la caché
evita trabajo de dibujo en las tres tomas y mejora especialmente 8-2 y
8-3 respecto a B. El atlas activo se calcula en 1,91–5,55 MiB en RGBA;
el pico total de texturas de B2 fue de 286,4–291,5 MB y no se atribuye
todo su incremento al atlas. Queda medir el rendimiento en hardware móvil.

Para reproducir el derivado con Godot y pantalla Compatibility:

```bash
godot --path . --rendering-method gl_compatibility --resolution 1280x720 \
  --audio-driver Dummy --fixed-fps 60 --script tools/authoring/volcan_foundry/bake.gd
```
