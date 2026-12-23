# Cuevas de Cristal · núcleo de resonancia física y retención

Base del encargo `3a6d527d8252974ddca93929a2e1a76c778f3629` (`origin/main` tras Ruinas #18). Referencias: `docs/specs/gameplay/05-cristal.md`, reglas de fichas v2 y `docs/PROMPT_REMASTER_DEFINITIVA.md`. Se conserva el inventario histórico, el guardado espacial, la ruta principal y las tres llaves. Los siete fosos existentes (1/2/4 por aventura) reciben el cambio en lugar de añadir una nueva cadena de portones. La geoda sigue protegiendo la segunda llave, y el antiguo desvío de geodas sincronizadas sustituye su ciclo automático por dos pulsos de contacto.

## Contrato de los mecanismos

| Aventura | Primer pulso | Segunda recepción y consecuencia |
|---|---|---|
| 5-1 | Pie en la placa de la orilla estable, figura triangular | Pisar el primer apoyo físico transmite el segundo eco; las losas siguientes se despliegan sucesivamente. El primer apoyo lleva la figura del origen, y el segundo atril lleva el nuevo símbolo. |
| 5-2 | Pie en placa baja; losa receptora se eleva 66 px | Pisar la losa en su cota real la fija y despliega las restantes. No se fija al pasar debajo/encima. En el primer foso el aviso de Prismaleta se liga al pulso sin condicionar el puzle a que el enemigo viva. |
| 5-3 | De pie en placa de orilla: camino corto; agacharse: arco alto. Ambas orientaciones físicas de ida y vuelta | Segunda pisada en el apoyo receptor fija el ramal previamente seleccionado. En el desvío opcional la placa de abajo llama la geoda a la cota corta; la repisa elevada selecciona el premio alto. El peso sobre la primera geoda alinea ambas cubiertas y el paso a la segunda anuncia un transporte hacia el balcón. La secuencia de la geoda combina altura y cambio de dirección (0→2→1→0). |

- La ventana de retirada se anuncia durante **1,15 s** como mínimo, además del tiempo de retirada escalonada (0,175 s por pieza). Una recepción a punto de caer permanece mientras Diego atraviesa el foso; deja de sostenerse al abandonar el paso. La vuelta de emergencia usa los peldaños reales del foso y el mismo cristal de la orilla. La partitura nunca se vuelve a exigir para volver una vez resuelta.
- Nivel de autoridad: el primer pulso lee `is_on_floor` en la placa de orilla y el segundo, en el collider de recepción concreto; el estado no se modifica desde el dibujo, ni un arco elevado se activa desde el suelo inferior. Las formas, colores y luces están separadas de la música. La geoda usa alturas de placa 0/0 (5-1), 0/−66/0 (5-2), 0/−66/−108 (5-3), siempre respecto a la roca de base. La partitura única se sitúa en (−390,−235), fuera de las tres esquirlas de y=−170: al menos 40 px de margen entre borde inferior y centro de las piezas. Volver a la marca de repetición o equivocarse enseña la siguiente secuencia sin sonido. No se instancian ondas por pulsación; se sustituye el estado de vuelo existente (un pulso a la vez en la geoda, máximo dos pasos por puente/desvío). Las paredes y tapa de la geoda se recogen físicamente según el mismo factor de animación de aproximadamente 0,31s; no se deshabilita el cascarón entero al acertar la última nota.
- El objeto de dibujo de cada losa es hijo directo del cuerpo de apoyo. Su posición X/Y **no se recalcula** en un dibujante padre a una tasa inferior a la física. Para el desvío, las señales de recepción y salida están igualmente en sus cuerpos de geoda reales. Los atriles y partitura se retienen en CanvasItems estáticos; se invalida solo el estado discreto o el vuelo del pulso visible. Movimiento reducido conserva todas las marcas/avisos funcionales.

## Microperfil A/B de retención (Compatibility real, no FPS de móvil)

Motor oficial Godot 4.7.2, OpenGL 4.5 Compatibility Mesa llvmpipe Linux, Xvfb, `--fixed-fps 60`. Copia A: mecanismos antes de retener los CanvasItems (núcleo 545a275 + pruebas/ayuda b423845), y copia B: retención y tablero único (a990d54). **Ambas** con el mismo helper de lotes de mineral y glifos 9e464b4; las revisiones son commits locales equivalentes integrados mediante cherry-pick, no SHA remotos de una compilación. Se instrumentó únicamente un contador de llamadas `_draw` en A. El perfil fija el mismo pie/cámara y aísla el combate para que no se confunda variación del encuadre con rendimiento. No se cambiaron colisiones, posición de mecanismos o controles entre estas muestras. No mide una travesía completa ni el árbol final de campaña (que integra además la nueva cámara, fondo, fauna y recorridos).

Misma posición física y cámara en las dos copias, mismo reloj; mediana/p95 son llamadas de dibujo por frame, **no** tiempo de frame ni FPS. En B la diferencia máxima entre transform de la propia arista dibujada (`art_surface(i)`) y el apoyo real (`support_rect(i)`) durante elevación fue **0,00000 px** en ambos tamaños. En A no existía ese CanvasItem por pieza, por lo que no se atribuye esa medición a la base.

| Sitio (5-2, reposo después del pulso) | Resolución | Frames | Redibujos padre A→B | Llamadas med/p95 A→B | Objetos medianos A→B |
|---|---|---:|---:|---:|---:|
| Puente, normal | 1280×720 | 100 | 34→0 | 166/166→166/166 | 1858→1858 |
| Puente, reducido | 1280×720 | 90 | 30→0 | 166/166→166/166 | 1858→1858 |
| Geoda | 1280×720 | 90 | 0→0 | 216/216→220/220 | 2702→2706 |
| Desvío | 1280×720 | 90 | 30→0 | 140/149→140/140 | 1291→1291 |
| Puente, normal | 640×360 | 100 | 34→0 | 111/111→111/111 | 858→858 |
| Puente, reducido | 640×360 | 90 | 30→0 | 111/111→111/111 | 858→858 |
| Geoda | 640×360 | 90 | 0→0 | 154/154→158/158 | 1649→1653 |
| Desvío | 640×360 | 90 | 30→0 | 112/112→112/112 | 1003→1003 |

El hijo tampoco redibujó su geometría retenida en ninguna de las ventanas quietas de B (0 redibujos). El tablero único de la geoda mejora la separación física de premios, pero **añade 4 llamadas GPU** en el microperfil (+1,85% a 1280, +2,6% a 640) al separar las marcas en CanvasItems y representar el rebobinado. Se conserva esa lectura; no se afirma una reducción general de carga. El microperfil regresa 0 en A y B, y la prueba final de cámara y capturas reales se mantiene independiente. Las capturas internas de este perfil no acreditan el HUD jugable (la cámara y avisos se congelan deliberadamente para emparejar el mismo cuadro).

### Reproducir

La sonda [study_crystal_retained_render.gd](../../../tools/tests/study_crystal_retained_render.gd) es una herramienta independiente, no incorporada a las partidas. Preparar un perfil totalmente nuevo; no usar la carpeta real de partidas. Con un X11 o Xvfb válido y texturas importadas:

```bash
export CRISTAL_RENDER_DIR=/tmp/cristal-arte-perfil-unico
mkdir -p "$CRISTAL_RENDER_DIR"
export XDG_DATA_HOME="$CRISTAL_RENDER_DIR/data"
export XDG_CONFIG_HOME="$CRISTAL_RENDER_DIR/conf"
export XDG_CACHE_HOME="$CRISTAL_RENDER_DIR/cache"
LIBGL_ALWAYS_SOFTWARE=1 LP_NUM_THREADS=2 godot --display-driver x11 \
  --rendering-method gl_compatibility --audio-driver Dummy --path . \
  --fixed-fps 60 --script tools/tests/study_crystal_retained_render.gd
```

Para reproducir A/B, en A añadir un contador `var art_redraw_count := 0` y sumarle 1 al principio de `_draw` en `crystal_bridge.gd`, `crystal_caves.gd` y `crystal_echo_fork.gd` de la primera revisión; no cambiar otras funciones. Usar helper idéntico y perfiles separados en ambos. Las aserciones de transform/retención solo se evalúan cuando existen los nuevos CanvasItems de B. El fichero imprime la posición de Diego, la cámara, la cantidad de redibujos y llamadas mediana/p95. Los controles efectivos de movimiento/salto continúan separados de esta microsonda.

## Regresiones exactas sobre el árbol final de juego

Prueba secuencial de seis procesos del checkout de integración, iniciado `e1759e37278eb2edc52a56799a42fff48f60a9a2`, finalizado `6ef79bc894cd2a260f2a03bd8a31ad7dec55d34d`. Los commits entre ambos solo cambian documentación/test de cámara, y los tres scripts ejecutados, su conductor y el árbol `game/ = 2c602a19ef9a27b8e4b52137771d6c5ed3eec015` son idénticos. Comandos con Godot oficial 4.7.2, entrada virtual de juego y perfiles separados en Linux:

```bash
for test in test_crystal_echo_waves test_biomes_crystal_swamp test_solar_crystal_forks; do
  for fps in 30 60; do
    XDG_DATA_HOME="$(mktemp -d)" XDG_CONFIG_HOME="$(mktemp -d)" \
      godot --headless --audio-driver Dummy --path . --fixed-fps "$fps" \
        --script "tools/tests/$test.gd"
  done
done
```

| Suite | 30 | 60 | Evidencia |
|---|---:|---:|---|
| `test_crystal_echo_waves` | 204/204 | 204/204 | Siete fosos a ambas direcciones; arcos altos desde ambas orillas con gesto táctil y espejo; segunda onda por contacto; pausa, retorno, reemisión y rearme físico. Aviso hasta desactivación del primer apoyo desocupado mínimo medido 1,333 s a30 y 1,317 s a60. La expectativa del destello se toma en el tick exacto de emisión, no después de frenar. |
| `test_biomes_crystal_swamp` | 198/198 | 198/198 | Primera nota real, error y repaso sin apilar ondas, placas altas contactadas por saltos, llave física histórica y persistencia de reaparición. También se ensayan las balsas del Pantano sin modificar su lógica. |
| `test_solar_crystal_forks` | 99/99 | 99/99 | Desvíos anteriores de Ruinas y tres rutas de Cristal reales. Para 5-3, las dos gemas comunes trasladadas conservan IDs y se recogen por salto a x14320 y x15430, y el cristal histórico exclusivo de la galería alta se recoge físicamente en el recorrido, no por el ramal corto. |
| Total | **501/501** | **501/501** | **1.002/1.002**, seis exit 0. |

Estas suites focales aíslan el contacto de combate para medir los mecanismos; no sustituyen los recorridos vivos de fauna y táctil ni la aceptación Android/Windows. No se afirma una partida humana de un niño de diez años, ni un rendimiento en teléfono físico.
