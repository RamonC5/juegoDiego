# Ruinas del Sol · navegación activa y retención (segunda revisión)

## Qué verifica el ensayo independiente

El fallo referido por el jugador (el juego empieza a quedarse trabado al avanzar después de cada fase) obliga a no limitar la aceptación a una escena aislada. `tools/tests/test_ruins_legacy_active_switches.gd` carga el mapa real de `entrance.tscn` y toca la isla Ruinas, su tarjeta, el botón de pausa y «Mapa de mundos». No reemplaza una aventura con `queue_free` ni invoca directamente la rutina de retorno. Ocho idas y vueltas recrean 3-2/3-3, alternando mandos táctiles normal/espejo, y dejan un gesto de movimiento/agachado mientras se abre el menú cuando procede. El actor sólo se coloca en un apoyo físico al preparar cada caso; desplazamiento, salto, espera, palancas, contrapesos, pausa y premios usan entradas reales o el reloj físico. La fauna conserva sus nodos y recursos, pero se aísla su daño para medir una variable (geometría, memoria y navegación). No es una partida humana ni un ensayo de rendimiento máximo con todos los enemigos activos.

Orden reproducible:

1. 3-2: salir durante movimiento de duna/vaciado avisado (en base, relleno original).
2. 3-3: salir con peso de primer torno parcial.
3. 3-2: recoger físicamente un sol histórico en repisa, persistirlo y salir (en base, pieza ordinaria ya existente y arena en movimiento).
4. 3-3: elevar primera losa, alcanzar la segunda y salir con segundo peso parcial.
5. 3-2: salir mientras la nueva pesa opcional avisa (en base no existe la pesa; usar arena activa).
6. 3-3: volver al primer peso, demostrar que no hereda carga.
7. 3-2: salir durante oscilación real de la pesa (base: arena activa).
8. 3-2: repetir arena activa tras las reentradas.

Se exige que el mecanismo siga activo después de medir sus cuadros, que la pausa conserve reloj/estado, posiciones físicas y salud, que al volver se liberen las escenas anteriores, personaje, mecanismo, cuerpos y reproductores mediante referencias débiles, que no haya nodos huérfanos y que el mapa mantenga exactamente el recuento inicial de nodos. Las texturas exclusivas `mural.webp`, `sun_relief.webp` y `solar_lens.png` dejan de estar en caché de recursos al salir. En la reentrada hay exactamente tres corazones, llave/farol/puerta de intento inicial, mandos neutros y el premio ya recogido no reaparece. La colección se verifica también desde disco (`world_03_level_02/leaf/43350/551` en la revisión, ID no inventado, contacto físico real). Un resultado v1 sintético de Bosque prepara una referencia anterior; cada retorno compara diccionario y **bytes exactos** de `progress.json`. No se marca ninguna victoria de Ruinas ni se llama a un método de colección para fabricar el premio.

## Contraste medido durante la iteración

- Referencia de producción `f2a25b494c92c7a5039e77f40be47e929ac3af1d` (main tras primera revisión). Se copia sólo el ensayo a un checkout de esa referencia. `RUINS_SWITCH_BASELINE=1` adapta la prueba a la ausencia de la pesa y a los mecanismos antiguos; no compara como idénticas las zonas donde la revisión diseña contenido nuevo.
- Revisión intermedia de producción `5dd0ee6`, más el nuevo ensayo (`dc341f02ed169aa1f37600f6359ce76d9eceae96` en checkout QA). Este contraste no pretende certificar una futura revisión o un APK distinto.
- Godot oficial 4.7.2 x86_64, Linux, sonido Dummy; GL Compatibility real Mesa 25.0.7/OpenGL 4.5 sobre llvmpipe LLVM 19.1.7, Xvfb TCP, `LIBGL_ALWAYS_SOFTWARE=1`, `LP_NUM_THREADS=2`, mismo servidor, 1200×540 y perfiles completamente separados. Reloj fijo de simulación 30 para reproducibilidad, no limitación ni medida del FPS de un móvil. Se ejecuta primero base y luego revisión, sin solapar las dos comparaciones GL.
- Una muestra en mapa inicial y cuatro por vuelta (inicio, mecanismo activo, pausa, mapa tras volver): 33 muestras en cada ejecución. Ocho cuadros de estabilización y doce cuadros dibujados medidos por muestra (mediana/pico del contador Godot de draw calls, textura y vídeo; intervalos de reloj real entre señales `frame_post_draw`). Es una sonda de los estados indicados, no monitorización continua de todos los cuadros de toda la fase.
- Resultado GL: **158/158 base y 158/158 revisión**, ambos exit 0, sin `SCRIPT ERROR`/`ERROR`. Las ocho vueltas reales acabaron definitivamente en mapa, con cero nodos huérfanos y referencias viejas descartadas. Headless sobre mismo código de revisión: **158/158 a 30 y 60** con 1200×540, sin errores. La guardia adicional de perfil se valida separadamente.

### Retención y liberación

| Métrica en GL | Base | Revisión intermedia |
|---|---:|---:|
| Nodos vivos mapa inicial y todas las vueltas | 52 | 52 |
| Nodos huérfanos máximo | 0 | 0 |
| Nodos aventura 3-2 (cada recreación) | 880 | 906 |
| Nodos aventura 3-3 (cada recreación) | 909 | 929 |
| Recursos mapa inicial / primera vuelta / octava | 284 / 395 / 395 | 286 / 402 / 402 |
| Memoria estática mapa primera → octava (MiB) | 82.856 → 82.867 | 84.453 → 84.482 |
| Textura mapa inicial / primera / octava (MiB) | 230.189 / 256.472 / 256.389 | 230.189 / 256.472 / 256.389 |
| Vídeo mapa inicial / primera / octava (MiB) | 236.617 / 263.152 / 263.119 | 236.617 / 263.152 / 263.119 |
| Draw calls mapa (mediana/pico, todas las muestras) | 64/64 | 64/64 |
| Pico textura observado (MiB, cualquier muestra) | 278.631 | 278.631 |
| Pico vídeo observado (MiB, cualquier muestra) | 286.705 | 287.078 |

Existe una calentada inicial del mapa/recursos al cargar una primera aventura en **ambas** versiones. Desde la primera hasta la octava vuelta la memoria estática sólo aumenta 0.011 MiB en base y 0.029 MiB en revisión; los nodos y recursos quedan estables. El trabajo añadido de la versión se refleja en un coste estable de aproximadamente 1.615 MiB de memoria estática adicional y siete recursos retenidos al volver al mapa, no un crecimiento acumulativo de texturas o escenas. Los contadores de textura/vídeo del mapa tras la segunda vuelta coinciden entre ambos. No se afirma que cualquier posible fuga esté descartada por ocho reentradas.

### Complejidad visual en la maniobra activa

Mediana/pico de llamadas de dibujo; pico de memoria de vídeo en cada muestra; intervalo real mediana/pico en milisegundos. La latencia real de llvmpipe en un host compartido **no** es rendimiento Android, FPS objetivo ni comparación atribuible sólo al código. Las escenas sustituidas por la pesa no tienen equivalente exacto anterior. Las muestras de `spawn` (mismo punto inicial y fase en ambas versiones) oscilan 121–143 llamadas en base y 127–157 en revisión; ninguna acumulación al volver a la misma fase.

| Vuelta | Calls base | Calls revisión | Vídeo pico base/rev. MiB | Tiempo cuadro base ms | Tiempo cuadro rev. ms |
|---|---:|---:|---:|---:|---:|
| 1 · 3-2 arena | 275/288 | 316/316 | 286.007/286.403 | 152.3/250.3 | 85.0/204.0 |
| 2 · 3-3 peso 1 | 279/279 | 288/288 | 284.308/284.766 | 77.4/116.7 | 110.1/165.6 |
| 3 · 3-2 premio* | 275/288 | 206/206 | 286.266/286.513 | 62.9/76.8 | 67.0/98.7 |
| 4 · 3-3 peso 2 | 231/231 | 221/221 | 284.302/284.735 | 106.1/159.0 | 108.8/139.2 |
| 5 · 3-2 aviso* | 273/286 | 156/156 | 286.248/286.508 | 108.3/246.5 | 62.6/171.3 |
| 6 · 3-3 peso 1 | 277/277 | 286/286 | 284.290/284.748 | 77.6/119.3 | 85.0/97.3 |
| 7 · 3-2 oscilación* | 273/286 | 148/148 | 286.248/286.496 | 89.8/146.4 | 71.0/197.9 |
| 8 · 3-2 arena | 273/286 | 313/313 | 286.248/286.643 | 175.2/206.5 | 82.7/109.8 |

\* En base, no existe la nueva pesa; son puntos de flujo comparables dentro de la fase, no posturas/cámaras idénticas. Los pesos/arena conservan su ubicación física principal pero tienen animaciones/estados rediseñados, por lo que tampoco se usa esa diferencia para atribuir un aumento de FPS. El pico de llamadas observado en pausa sube de 316 a 340 (carga gráfica visible nueva), mientras el pico de textura no cambia. Duraciones totales de estas ejecuciones GL: aprox. 154 y 171 s respectivamente; la espera de pulsos y la ruta opcional son parte de la diferencia.

### Hallazgo de rendimiento adicional

Sonda independiente sobre `SolarSandRoom._redraw`: un actor quieto, salud 3, sobre el primer pedal 3-3 variante 0 en (9102, 600), antes de activar el peso, sin agacharse, durante 180 ticks físicos/3 segundos. El estado (`_fill`, `_left_charge`, `_right_charge`, `passage`) permanece (0,0,0,0). La base cambia el hash de invalidación 0 veces, la revisión intermedia 41 veces, por el reloj de partículas aunque en ese estado no hay granos en movimiento. En 3-2 manual revisada se observan también 41 invalidaciones; no se compara con el antiguo automático, que comienza a rellenar en ese punto. Es trabajo innecesario de regeneración de dibujo, no un FPS medido. Se requiere invalidar la decoración sólo cuando su animación cambia, conservando actualización/colisión de apoyos y pausa. Repetir después del ajuste antes de darlo por resuelto.

## Ejecución segura (perfil desechable obligatorio)

El ensayo escribe una partida sintética real y un ID recogido por el jugador simulado. No debe apuntarse a una carpeta del juego instalado. El arnés comprueba antes de escribir que `RUINS_SWITCH_PROFILE_ROOT` identifica exactamente el directorio padre real de `user://` (separadores normalizados y case-insensitive sólo en Windows). Rehúsa si detecta `progress.json`, `collection.json`, `replay.json`, `controls.cfg`, `tuti_story.cfg` o sus `.tmp`/`.bak`. No borra ni resetea esos archivos. Los perfiles de base, revisión, GL y ambas cadencias se crean por separado.

Desde la raíz del checkout, con el motor exacto en `$GODOT_BIN`:

```bash
profile="$(mktemp -d)"
export XDG_DATA_HOME="$profile"
export RUINS_SWITCH_PROFILE_ROOT="$profile"
export RUINS_SWITCH_HEIGHT=540
"$GODOT_BIN" --headless --audio-driver Dummy --path . --fixed-fps 30 \
  --script tools/tests/test_ruins_legacy_active_switches.gd
```

Para 60 usar **otro** `mktemp`; para GL otro perfil y:

```bash
LIBGL_ALWAYS_SOFTWARE=1 LP_NUM_THREADS=2 xvfb-run -a "$GODOT_BIN" \
  --rendering-method gl_compatibility --audio-driver Dummy --path . \
  --fixed-fps 30 --script tools/tests/test_ruins_legacy_active_switches.gd
```

En Windows usar un `%APPDATA%` temporal distinto de cualquier perfil habitual, igualar `RUINS_SWITCH_PROFILE_ROOT` a ese directorio y restaurar variables al terminar. No se afirma haber ejecutado Windows nativo ni haber jugado en teléfono físico. Capturas y emulador Android complementan, no sustituyen, una futura sesión en dispositivo y evaluación con jugadores de diez años.
