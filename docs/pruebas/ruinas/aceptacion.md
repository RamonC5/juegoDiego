# Ruinas del Sol · Matriz independiente de aceptación

Base revisada: `37de1a9` (`origin/main` al comenzar), especificación `docs/specs/gameplay/03-ruinas.md` y criterios de remasterización 0.45. No es una partida humana ni una certificación de un dispositivo físico. El diseño conserva las 24 aventuras de campaña, sus controles y sus contratos de progreso. Solo se interviene en las tres Ruinas del Sol.

## Diagnóstico antes de cambiar

| Aventura | Evidencia en la base | Motivo de la intervención |
| --- | --- | --- |
| 3-1 | `SunRuinsStation` incrementa `aligned` al mantener agacharse 0,30 s en el disco activo. El collider se desactiva inmediatamente y la animación de recogida llega después; `_draw` encadena líneas predefinidas. | Un reflejo debe ser una elección concreta de dirección: origen, giro, tramo anunciado, polvo iluminado, símbolo gemelo y recepción del mismo rayo. No premiar el contador de pulsaciones ni atravesar la puerta mientras aún parece cerrada. |
| 3-2 | `_rain` de `solar_sand_room.gd` carga una duna una única vez, abre el paso alto al terminar y entierra el paso bajo cuando está libre. | El derrame debe alternar entre dos reflectores, anunciarse mediante silueta y dejar leer, elegir, rectificar y volver desde un nicho real; un rayo que termina en arena no puede abrir el receptor. |
| 3-3 | `_counterweights` inicia una elevación automática tras 0,17 s de presión. La segunda losa abre la galería al alcanzar su cota sin verificar dos haces. | Una carga parcial no debe equivaler al éxito. Elevar realmente la lente, llegar a dos alineaciones visibles, fijarlas mediante cierre mecánico y solo entonces comenzar el ascenso. Si Diego se equivoca, recuperar sin agotar herramientas ni cerrar una puerta sobre su cuerpo. |

## Encargo comprobable

Usar la misma geometría para trazo visible, trayecto evaluado y señal de recepción; los avisos no dependen de color, sonido o indicadores flotantes. La piedra, las poleas y las lentes deben parecer ancladas y las zonas de apoyo dibujadas deben coincidir con su colisión. Ningún decorado puede fingir un apoyo. Los cambios se integran en la ruta real, no en una sala de demostración libre. Conservar movimiento clásico normal y espejo, teclado, mando, salto corto/completo y Acción separada. Enseñar primero en firme y después combinar. Si se alcanza tarde a una señal, ofrecer retirada, descanso o reintento sin pérdida irreversible de llave.

## Matriz de pruebas

| Prueba | Entrada física / error deliberado | Resultado exigido |
| --- | --- | --- |
| A1 · Orientaciones 3-1 | Abrir la aventura desde su selector; acercarse al primer espejo, probar cada orientación mediante mandos normales (no editar su índice). Interrumpir una presión/giro y reanudarla. | Las orientaciones erróneas no iluminan receptor ni quitan el collider. El rayo previo y el siguiente se distinguen durante el giro, el símbolo correcto coincide en ambas piezas. El estado correcto activa solo su receptor. |
| A2 · Primer cierre 3-1 | Avanzar mientras empieza a recogerse la puerta; cruzar y volver. | Una transición visual no permite pasar antes del hueco físico ni desplaza/aplasta al jugador. La puerta final permanece transitable por ambos lados sin repetir el reto. |
| A3 · Relé interior 3-1 | Probar el giro de un relé, ascender hasta el rombo bajo, escogerlo, dejar caer a Diego a firme, soltar abajo dentro del arco y volver a cruzar. | Cada escalón visible tiene su recorte físico; la vía baja apaga el relé de escalera y la recoge sin daño. Solo abre su hoja; el arco no permite ponerse de pie hasta salir. La llave pendiente sigue alcanzable por las repisas de retorno. Fuente y receptor se ven juntos antes de decidir. |
| B1 · Arena 3-2 | Desde nicho esperar la secuencia completa, probar ambas rutas en cada estado de arena y leer su aviso antes de la caída. | Se ven sombra y respiradero antes de descarga, ambos reflectores alternan. La traza bloqueada termina en la arena; el receptor no carga ni se abre. El nicho tiene apoyo y permite esperar un nuevo ciclo sin daño del mecanismo. |
| B2 · Rectificación 3-2 | Elegir tarde la ruta obstruida, cambiar al reflector libre, cruzar y cambiar otra vez desde la orilla contraria. Mantenerse bajo el cierre en el momento de una transición. | La corrección funciona en ambos lados, el rayo libre ilumina físicamente el receptor y la abertura transitable corresponde a su arte; el cierre espera o conserva la salida de quien esté en su volumen. |
| B3 · Fauna 3-2 | Observar la patrulla exterior y el nicho con fauna/sensores activos; responder al aviso con salto o retirada. | El escarabajo no ocupa la zona de decisión segura ni daña fuera de cuadro o al emerger; no se deshabilita salud ni máscara para el caso de combate. |
| C1 · Peso incompleto 3-3 | Presionar el contrapeso y soltarlo a mitad de subida; saltar o salir de su apoyo. Repetir con cada orientación errónea (un haz correcto, el otro incorrecto y viceversa). | El mecanismo no se declara fijado ni deja abierta la puerta, la lente desciende por física, el retorno es alcanzable. Un solo receptor no abre el paso. |
| C2 · Alineación fijada 3-3 | Alinear ambos haces a su altura, aplicar el peso hasta el cierre, soltarlo y ascender a la llave por los apoyos físicos. | Ambos receptores se iluminan en la misma configuración válida; un anclaje reconocible conserva la alineación sin mantener el gesto. Solo entonces abre el paso y permite subir; volver no borra el avance. |
| C3 · Recuperación 3-3 | Detenerse bajo o sobre mecanismo en movimiento, equivocarse de altura, invertir la marcha y reaparecer por el menú tras una caída real. | Ninguna puerta o losa aplasta, retira un apoyo utilizado o bloquea la vuelta necesaria para llaves pendientes. El farol recupera geometría anterior y rearma la posterior sin perder colección ni llaves previas. |
| D · Recorrido y alcance | Las tres escenas completas desde el inicio hasta la meta, pausa en un mecanismo, ambos faroles reales, recarga de perfil y entrada a Escaral. Repetir a 30 y 60 imágenes. | Tres llaves, dos faroles jugables, tres claros físicos, salida y victoria persistida, no cambio de desbloqueos/versión/secretos/tótems, 3/4/5 especies locales. Conservar IDs y ≤100 opcionales por etapa. |
| E · Presentación/accesibilidad | Capturas comparables en puntos idénticos, color y grises, 1280×720 y compacto; probar normal, espejo y pausa/movimiento reducido. | El receptor, la traza activa, el aviso de caída y el hueco físico son legibles juntos en el campo útil. Movimiento ornamental reducido no elimina señal funcional. Sin cargar atlas nuevos de otros mundos. No inferir rendimiento de `--fixed-fps`. |

## Método

Para pruebas focales solo preparar posición inicial de cada caso independiente sobre suelo firme; atravesar, variar el gesto, saltar, esperar, abrir, caer y reintentar mediante entradas reales. No escribir posición del mecanismo, su reloj, su orientación o su estado de puerta durante la maniobra. Aislar el combate únicamente en pruebas de geometría declaradas; ejecutar por separado los casos de daño con fauna y máscaras completas y sin invulnerabilidad de prueba. Medir segundos simulados y daños observados, no minutos de primera partida. Registrar manifiesto de colección e IDs previos sin inventar una nueva validación de secretos. No publicar ni fusionar desde la revisión independiente.

## Resultado independiente

Snapshot integrado `fa162f3` · Godot 4.7.2 oficial · guion `tools/tests/test_ruins_optical_stress.gd` (commit local de verificación `24d4cc1`). Lienzo lógico compacto 1200×540. Dos ejecuciones independientes, **76/76 comprobaciones a 30 imágenes y 76/76 a 60**, sin errores de scripts ni triangulación. Se aísla fauna en este guion para medir colisión y óptica; las pruebas específicas de fauna y las rutas con combate activo se registran aparte.

| Aventura · modo de entrada | Resultado adversarial observado | Segundos simulados (30 / 60) |
| --- | --- | --- |
| 3-1 · toque clásico | Puerta cerrada bloquea el avance, presión breve no activa nada, tres orientaciones físicas, vista previa en mitad de giro y pausa congelada; la forma de piedra reduce su collider exactamente con la recogida visible. Vuelta y mando opuesto sin daño. | 8,97 / 8,42 |
| 3-2 · toque espejo | Nicho alcanzado por salto real. Al elegir tarde el reflector que aún está libre, el receptor se ilumina **0,90 s**, menor que los 1,35 s exigidos; el derrame interrumpe la traza (`kind=sand`, `hit=-1`) sin abrir. Se desciende al mando de suelo, se rectifica hacia el lado libre y se vuelve por la galería desde su mando de salida. | 22,70 / 22,07 |
| 3-3 · teclado | Peso parcial vuelve a y535; se puede abordar la lente inferior, saltar para inspeccionar el umbral cerrado y retirarse sin atravesarlo. Las dos orientaciones erróneas de cada lente fallan incluso con la otra correcta a cota alta. Soltar al ver dos luces, antes de enclavar, también falla de manera recuperable. Tras la fijación correcta se conserva y378, se pisa la lente real y se alcanza la tercera llave. | 49,80 / 47,20 |

Salud 3→3 hasta la caída deliberada posterior en 3-3, sin invulnerabilidad de prueba. Se camina de vuelta a la bancada del pozo x40000, se espera a que el transporte deje libre el barranco y se provoca una caída normal. El menú «Volver al farol» responde al toque y devuelve a Diego a (34865,600), conserva la tercera llave y dos premios recogidos por sus IDs, y rearma la lente/puerta posteriores al farol. La colección se verifica al abrir de nuevo el perfil. El inicio de cada prueba focal se prepara en tierra firme; ni las orientaciones, ni la arena, ni el movimiento de lente ni el progreso del cierre se escriben directamente.

La primera pasada en `0e05a60` encontró un contorno de arena degenerado al iniciar el derrame que provocaba `Invalid polygon data, triangulation failed` aunque las colisiones siguieran funcionando. Se coordinó su corrección con arte, incluida la silueta que corta la óptica, y se repitieron ambos ensayos sobre el integrado indicado arriba.

```sh
for fps in 30 60; do
  XDG_DATA_HOME="$(mktemp -d)" godot --headless --audio-driver Dummy --path . --fixed-fps "$fps" \
    --script tools/tests/test_ruins_optical_stress.gd || break
done
```

Estos tiempos incluyen errores provocados y pausas/esperas sintéticas de la maniobra (el reloj de etapa se congela en pausa); no son una medida de FPS del hardware ni de minutos de aventura de un niño. La CI verifica la revisión final de integración. El análisis visual, recorridos completos, fauna activa y exportación/instalación se identifican en los demás guiones e informes; el teléfono y Windows físicos siguen sin certificar.

### Ampliación de relés interiores, tras la primera revisión

Snapshot `f235664`: la misma suite independiente se amplió a **101/101 comprobaciones a 30 imágenes y 101/101 a 60**, sin errores, incluyendo el desvío de `GaleriaSolar07` de 3-1. La presión breve no despliega escalones; durante el giro válido cada recorte de losa visible coincide con el cuerpo físico. Antes de decidir, la fuente alta, la lente y el receptor de la alternativa concreta se comunican a la cámara y se ven dentro del campo útil. Al seleccionar rombo bajo, el recorte de los peldaños disminuye y su receptor se apaga: solo queda alimentado el relé inferior (`[false,false,true]`). Diego cae desde el selector a suelo firme sin perder salud. La hoja alta permanece cerrada, el arco bajo bloquea la postura erguida y soltar abajo dentro conserva correctamente la cápsula agachada. Puede volver por la misma abertura, cruzar de nuevo y saltar por las repisas derechas hasta la segunda llave, sin reposicionarlo ni abrir la salida con una sola llave. Esta ampliación mantiene los ensayos del umbral, arena tardía, peso parcial y retorno del farol anteriores.
