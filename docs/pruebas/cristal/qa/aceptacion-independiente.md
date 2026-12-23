# QA independiente de Cristal · segunda revisión de las dinámicas

Base del encargo `3a6d527d8252974ddca93929a2e1a76c778f3629`. [Diagnóstico reproducible antes de intervenir](diagnostico-base.md). Producción final congelada en el árbol Git `game/ = 2c602a19ef9a27b8e4b52137771d6c5ed3eec015`, incluido en `e1759e37278eb2edc52a56799a42fff48f60a9a2`. El entorno local usa Godot **4.7.2**, renderer Compatibility cuando se mide dibujo. Es un análisis de escenas reales con entradas automatizadas, no una partida de un niño de diez años ni FPS en hardware Android.

## Matriz de aceptación (mecanismo aislado de combate)

- **Geoda:** suelo/alturas reales, nota elevada no responde desde debajo, `progress` y onda única, error en la última figura sin abrir la llave, pista visual repetible al pisar el atril, pausa durante respuesta y cuatro repeticiones sin añadir nodos. Apertura conserva colisiones en los tres componentes de la geoda hasta que cada superficie se retrae. Se observan 15 muestras intermedias (a 60) y se comprueba la geometría dentro de 0,2 px. Entrada a la llave por contacto normal.
- **Puentes:** el foso cerrado no materializa nada por entrar en su orilla; partitura antigua de estación desbloquea el control, no el puente permanente. Primera recepción real, segundo pulso después de aterrizar (no basta estar en la abscisa del receptor en vuelo), fijación de cota, pausa de onda y colisiones, y canto visual contra el rectángulo real (≤0,2 px). En el puente plano WAVE todas las losas están sobre un mismo `RootBridge`; el arnés verifica **propietario de shape exacto**, normal de suelo y coordenadas del pie, no sólo el RID de cuerpo. Descarta falsos positivos de una losa vecina.
- **Retirada:** el aviso precede la desaparición en el foso vacío (1,33 s medidos en los ensayos headless, incluyendo el primer tramo de retirada). Se espera más del tiempo nominal +2,1 s sobre un receptor; no desaparece la superficie bajo Diego. Se cruzan los cinco apoyos con saltos reales, se llega a tierra firme y se recupera el estado al reaparecer por el contrato de la etapa. Los cuatro puentes de 5-3 se recorren también en dirección inversa por el arco alto, escogido con gesto táctil real incluso al invertir mandos.
- **Sincronía de geodas:** placa inicial, salto a primer cuerpo físico, encuentro de ambos apoyos, cruce caminando al segundo, aviso antes de la separación, ascenso con pasajero real. Volver detrás de la marca cancela el aviso; reaparece el plazo completo al retornar. Pausa mientras se mueve la geoda, reanudación sin expulsar al pasajero. 5-3 prueba primero la rama baja, retorna caminando a la bifurcación, asciende y completa el doble salto a la galería. El cristal histórico único `world_05_level_03/crystal/47170/266` sigue pendiente en la rama baja y se recoge en el balcón alto por contacto; sus dos comunes históricos `leaf/15140/551` y `leaf/15330/551` se recogen por separado mediante descenso/salto y quedan en el perfil. Los dos premios de cada balcón de 5-1/5-2 se siguen recogiendo arriba.
- **Recuperación sin puente:** se deja caer a Diego intencionadamente por cada uno de los siete fosos con la partitura aún cerrada, por ambas orillas. Aterriza en la repisa inferior, vuelve por salto normal a la orilla de origen y mantiene salud, llaves, farol y mecanismo sin activar.
- **Retención:** tres segundos después de extinguir la onda o cerrar el mecanismo, en reposo/dispositivo fuera de vista la observación de CanvasItem registra 0 dibujos. Las ondas y colisiones mantienen su proceso causal cuando están activas.

El arnés adversario usa un único montaje focal en suelo o placa física para iniciar cada caso; la geoda focal también reubica al actor entre algunas pruebas de nota. El movimiento de cruce, las pisadas del control, la recuperación, la carga/descarga y recogida son física/entrada real; no invoca `_play_note`, no activa manualmente una partitura ni ajusta colliders. Se aíslan los enemigos para medir la física de mecanismos; la comprobación de fauna viva y el recorrido continuo son independientes.

## Resultados de pruebas

Se conserva la referencia de 32 escenas de la base, no se reescribe al cambiar el candidato. El alcance abre realmente 24 aventuras y ocho guardianes, verifica identidad de llaves, 2 guardados, 3 claros, máximo 100 opcionales, familias de fauna 3/4/5, premios por ID y tipo, secretos, recuperación de perfiles v1 y huellas de física, rutas, mandos, plazas y arenas ajenas. Todos los ID históricos siguen presentes.

| Suite | Cadencias / configuración | Comprobaciones |
|---|---|---:|
| `test_crystal_revision_scope.gd` | 30/60 | 826/826 |
| `test_crystal_revision_adversarial.gd` | 30/60 × 1280 normal, 640 espejo | 1.152/1.152 |
| `test_crystal_revision_negative.gd` | 30/60, 640 espejo y movimiento reducido | 680/680 |
| `test_crystal_bridge_recovery.gd` | 30/60, 640 espejo, todos los fosos y ambas orillas | 140/140 |

La primera matriz de alcance/adversaria/negativa se completó antes de ajustar retención del actor de fauna en `90dcb32`. **Repetida la matriz completa de ocho procesos sobre el árbol final exacto `e1759e3`: 2.658/2.658**, rc=0 en todos, ningún mensaje ERROR ni SCRIPT ERROR. Sumando recuperación 140/140 medida también sobre este árbol: **2.798/2.798**. Al principio se obtuvieron 283/283 por configuración en `54fc6c3`, y se repitió después de corregir el propietario de shape y de apartar tres gemas comunes del área de la partitura/cristal. Se añadieron cinco aserciones, no se relajaron las anteriores. Las suites miran las cadencias de simulación, no el rendimiento físico del teléfono.


```
# En perfil XDG temporal limpio, Godot 4.7.2 oficial
for fps in 30 60; do
  godot --headless --audio-driver Dummy --path . --fixed-fps "$fps" --script tools/tests/test_crystal_revision_scope.gd
  godot --headless --audio-driver Dummy --path . --fixed-fps "$fps" --script tools/tests/test_crystal_revision_adversarial.gd
  CRISTAL_QA_COMPACTO=1 CRISTAL_QA_ESPEJO=1 godot --headless --audio-driver Dummy --path . --fixed-fps "$fps" --script tools/tests/test_crystal_revision_adversarial.gd
  CRISTAL_QA_COMPACTO=1 CRISTAL_QA_ESPEJO=1 CRISTAL_QA_REDUCIDO=1 godot --headless --audio-driver Dummy --path . --fixed-fps "$fps" --script tools/tests/test_crystal_revision_negative.gd
  CRISTAL_QA_COMPACTO=1 CRISTAL_QA_ESPEJO=1 godot --headless --audio-driver Dummy --path . --fixed-fps "$fps" --script tools/tests/test_crystal_bridge_recovery.gd
done
```

## A/B de costes y acabado de los seis tramos nuevos (no estaciones)

[Panel 1280×720](rutas-ab-1280.webp) · [panel 640×360](rutas-ab-640.webp). La comparación usa en ambas ediciones **los mismos X/Y físicos** sobre suelo firme en la entrada de cada tramo, fauna real y salud 3/3, 48 fotogramas de render por posición (288/288 comparables por tamaño, 576/576 en total, no se omite ninguno). Los píxeles muestran el juego, no un render Photoshop; el perfil focal puede mostrar el aviso narrativo inicial al reubicar hacia un tramo tardío, no acredita que el texto continúe en una partida normal.

En 1280 la cámara está a zoom 1 en ambos casos. En 640 la base también estaba a 1 y cortaba las superficies de juego; la revisión usa zoom 0,56 para que las placas/receptores sean visibles; **no** se atribuye el incremento de objetos dibujados en compacto a una carga por mecanismo aislada. El encuadre del jugador abarca ahora entorno adicional.

| Tramo | 1280 llamadas mediana / p95 base→final | 640 mediana base→final | 640 p95 base→final |
|---|---:|---:|---:|
| Mica hendida | 123→128 / 123→128 | 64→127 | 64→127 |
| Arco de amatista | 120→161 / 120→161 | 61→156 | 61→157 |
| Estratos gemelos | 118→137 / 118→137 | 58→135 | 58→135 |
| Ascenso diagonal | 130→156 / 130→156 | 58→145 | 58→152 |
| Tridente de cuarzo | 114→136 / 114→136 | 55→132 | 55→132 |
| Coda de cornisas | 109→136 / 109→136 | 58→135 | 58→135 |

Existe coste gráfico añadido para los anclajes e itinerarios nuevos; no se afirma una reducción general de carga. El punto de ascenso diagonal de la versión intermedia `2e138be` registraba 174 draw calls mediana a 1280 (p95 174) y p95 170 a 640; el acabado/consolidación final baja a 156 y 152 respectivamente. El perfil final de memoria de texturas en escena se mantiene (249,25/249,21 MiB a 1280; ~244 MiB a 640), y **después de salir de cada escena hay 2 nodos y 0 huérfanos**. Se detectó una retención única de 6,75 MiB en `2e138be`, coincidente con el atlas W5 precargado por script; no era acumulativa entre fases. El trabajo dejó el atlas como referencia de instancia, y el perfil final verifica al cerrar la tercera fase **236,686749458313 MiB** a 1280 y **231,413311958313 MiB** a 640, exactamente los valores de la base. No se pierde atlas necesario mientras la cueva está abierta.

Datos reproducibles: [base 1280](perfiles/base-1280.csv), [final 1280](perfiles/final-1280.csv), [base 640](perfiles/base-640.csv), [final 640](perfiles/final-640.csv). Se incluyen objetos/nodos, memoria, posiciones, zoom, tiempos y llamadas por fotograma. `tools/qa/crystal/compare_route_profiles.py` rechaza campos incompletos y no compara posiciones/salud/estado suelo distintos. Las medianas de tiempo de cuadros del backend software dependen de la concurrencia del host; son descriptivas, no una medición de 60 FPS en móvil.

```
# Ejecutar con GL Compatibility (X11 virtual, llvmpipe), directorios nuevos
LIBGL_ALWAYS_SOFTWARE=1 LP_NUM_THREADS=2 godot --audio-driver Dummy --rendering-method gl_compatibility --fixed-fps 30 --path . --script tools/tests/study_crystal_route_profiles.gd -- /tmp/cristal-rutas-1280
CRISTAL_COMPACTO=1 LIBGL_ALWAYS_SOFTWARE=1 LP_NUM_THREADS=2 godot --audio-driver Dummy --rendering-method gl_compatibility --fixed-fps 30 --path . --script tools/tests/study_crystal_route_profiles.gd -- /tmp/cristal-rutas-640
python3 tools/qa/crystal/compare_route_profiles.py base/perfil.csv final/perfil.csv
```

### Contraprueba en compacto con la entrada en reposo

[Panel A/B adicional](rutas-ab-640-reposo.webp), [datos base](perfiles/base-640-reposo.csv) y [datos final](perfiles/final-640-reposo.csv). Se esperaron 480 ticks (16 segundos a 30) en la entrada natural de cada aventura, hasta confirmar que tanto el aviso de bienvenida como el toast de recompensa habían finalizado por sus propios temporizadores. Después se midieron los mismos seis puntos, sin ocultar interfaz ni forzar ninguna pista. La reubicación focal puede disparar una señal narrativa de Tuti al cruzar el umbral correspondiente, por eso aparece en algunas capturas; las zonas donde un jugador llega sin ese aviso tienen el campo más libre.

Resultado: 288/288 nuevos pares con idénticos pie físico, suelo y salud; ningún error ni huérfano. Mediana de llamadas en compacto, base→final, en orden de la tabla anterior: 62→127, 59→154, 56→133, 56→150, 53→130, 56→133. Se mantiene la misma conclusión sobre el cambio de campo de visión y la memoria final: 231,413311958313 MiB en ambas ediciones después de cerrar tercera aventura. La opción de arnés es `CRISTAL_PERFIL_REPOSO=1 CRISTAL_COMPACTO=1`; no se modifica producción.

## Monocromo, accesibilidad y límites de GL

La sonda `capture_crystal_grayscale_adversarial.gd` instala únicamente en el arnés un filtro de viewport con luminancia BT.601 sobre la imagen final, incluidos HUD y figuras; los mandos y colisiones no se modifican. Con audio Master silenciado y controles espejo/reducido, verificó 27 capturas (cromaticidad máxima medida 0,00000, rango de luminancia útil >0,45 cada una). [Ocho capturas de la versión final](gris-final-640.webp) dejan ver las siluetas triángulo/rombo/hexágono, la marca de error, recepción, aviso y bifurcación, sin oír ni reconocer colores. Primera pasada a 30 en GL: **242/242** aserciones físicas y de imagen; segunda repetición con espera posterior a la pausa: **242/242**. En ambas, el motor reportó `Condition "p_elem->_root" is true` (self_list.h:46) al salir de pausa en geodas 5-2/5-3. Se conserva este dato, no se presenta esa salida como registro sin errores.

Para distinguir el diagnóstico preexistente de una regresión, se añadió `study_crystal_pause_probe.gd` y se ejecutó sobre base y versión final en el mismo host (GL software, 640×360, 30; idénticas opciones de entrada y aislamiento de fauna).

| Acción al reanudar | Mensajes nativos en base | Mensajes nativos en final | Aserciones fallidas |
|---|---:|---:|---:|
| Reubicación focal inmediata | 11 | 11 | 0 |
| Caminar/saltar físicamente a la segunda placa | 11 | 11 | 0 |
| Recuperación por el farol activado de verdad | 11 | 11 | 0 |
| Reposo, ninguna entrada ni reubicación | 11 | 11 | 0 |
| Pausa desde menú de juego, caminar/saltar | 11 | 11 | 0 |
| Pausa desde menú de juego, permanecer en reposo | 11 | 11 | 0 |

También aparecieron los once mensajes al esperar un cuadro y dos ticks tras reanudar antes de reubicar (final). Todos los procesos rc=0. En las variantes de entrada real se recibe la segunda placa (progreso 2), en reposo se conserva el progreso 1, y en recuperación se vuelve al farol guardado con progreso 0; en todos Diego está vivo 3/3. Por tanto **no se atribuye el diagnóstico nativo únicamente al montaje focal** ni se afirma erradicado: aparece con el código base bajo el mismo ensayo y no hay evidencia de agravamiento ni cambio de comportamiento jugable en la revisión. No se determina la causa interna del motor/renderer a partir de este registro. Véanse [marcadores y mensajes de las trece ejecuciones](perfiles/pausa-gl.txt).

Por separado se ejecutó el recorrido vivo automatizado completo de las tres fases en GL monocromo (167/167 comprobaciones, 23.132 frames) sobre el mismo árbol de producción final, sin reubicación focal ni máscara de combate, sin ningún mensaje `p_elem->_root`. No reemplaza una prueba humana en un teléfono; el comportamiento de pausa de la versión final debe contrastarse también en los runners oficiales y en dispositivo.

```
# En las dos revisiones locales con GL real y misma ventana de X11
for mode in focal natural farol idle ui-natural ui-idle; do
  CRISTAL_PAUSE_MODE="$mode" LIBGL_ALWAYS_SOFTWARE=1 LP_NUM_THREADS=2 godot --audio-driver Dummy --rendering-method gl_compatibility --fixed-fps 30 --path . --script tools/tests/study_crystal_pause_probe.gd
done
```
