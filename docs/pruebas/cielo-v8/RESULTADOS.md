# Islas del Cielo V8 · revisión candidata de diciembre

Base jugable `6263896c0f1258a37ddcca749a3c2cc9d1c51f08`; [spec V8 actualizada](../../specs/gameplay/07-cielo-islas-nube-v8.md) en main `a687949202004baf87cdf2fd83132beb29c66e51`. Rama de revisión `codex/gameplay-cielo-v8`. **Candidato, no arte definitivo ni fusión automática a main.**

## Resultado de juego

- 47 islas con contorno convexo físico y acabado raster original 0.45; 24 terrazas nuevas en tres composiciones, 46 travesías reales, alturas y refugios distintos. Tres velas de enlace de 7-2, cinco frentes y rescates de 7-3, balcón de precisión de 7-1 y vuelos largos conservados. Se conservan tres llaves, dos faroles interiores, portón, secretos, 74/80/86 opcionales e IDs históricos. El premio del balcón y las velas tienen prioridad sobre la lista de terrazas en el presupuesto de recogibles.
- Nimbón: 2/3/4 encuentros con tres tallas y sin añadir una sexta familia; se conservan las 3/4/5 familias. Persigue y corrige su objetivo, se compromete solo tras un gesto visible, cae con gravedad, barrido de collider, rebote real sobre suelo y recuperación vulnerable a pisotón. Sombra sobre apoyo, una sola pérdida por caída, visión con HUD y avisos temporales, sin trayectoria predictiva. Se autoran parejas 7-2 y 7-3 en bancos de 1.252/1.159px, dos celdas separadas 640px, con turno compartido de TELL/STRIKE y sin IDs adicionales. El arte provisional es el raster propio atribuido a Paracaidita; **no equivale al nuevo diseño aprobado**.
- Diego tiene presentación específica de vuelo: asiento, cadera y rodillas adelantadas, bandas de carga distintas de las manetas, giro amortiguado y apertura. Misma cápsula, velocidad, colisión, sustentación, controles y vestuario. Alisol conserva el rig anterior. Véase [parapente y física comparada](parapente/RESULTADOS.md).
- Cámara de amenaza solo en Cielo: ajusta por silueta activa de caída y apoyo físico, no dedica el cuadro a un enemigo lejano ni dibuja trayectoria. En banco compacto no fuerza una vista remota de vuelo, mantiene pies en pantalla. El ataque espera si el cuerpo o Diego quedan ocultos por interfaz.

## Proporción 60/40 por tiempo real de recorrido

Pruebas con las tres aventuras completas y fauna viva, entradas virtuales a través del controlador normal, sin teletransporte durante el recorrido, tres llaves, dos faroles, portón y victoria guardada. La prueba mide tiempo jugable sin pausa ni secuencia final; vuelo cuenta el tiempo en una travesía real sin apoyo, incluyendo ascenso/descenso. Los valores son objetivos de autoría con tolerancia de ±5 puntos, no una restricción de tiempo para cada jugador. No se añadió espera artificial para alcanzar una cifra. La ruta compacta usa el mismo canal de entrada y ajustes espejo; los ensayos focales de cámara y fauna sí ejercitan ScreenTouch.  

| Fase | Vuelo 60 normal | Vuelo 30 normal | Vuelo 60 compacto/espejo | Vuelo 30 compacto/espejo |
|---|---:|---:|---:|---:|
| 7-1 | 43,2% | 43,3% | 43,4% | 43,5% |
| 7-2 | 42,5% | 42,4% | 42,5% | 42,4% |
| 7-3 | 44,8% | 44,4% | 44,8% | 44,5% |

Se repiten las rutas de 7-2/7-3 después de la priorización del premio y las parejas; mantienen las proporciones, el censo, la salida y salud documentadas. La tabla de 7-1 corresponde a la calibración inmediatamente anterior a la priorización del premio. La proporción horizontal es otra magnitud (47,5/45,8/48,2%). Se completaron 15/15/16 cruces y 82 comprobaciones por configuración, 328/328 en los cuatro recorridos de referencia. Se terminaron con salud 3/3 excepto 7-2 a 30 Hz (2/3). No se exigió derrotar toda la fauna. Se corrigió el conductor de esquiva: soltar de forma sostenida ante bloqueo real del ave, y si queda bajo la cota de llegada, recuperar altura en la última columna visible antes de avanzar. Sin cambiar la física del piloto ni la colisión del enemigo.

## Evidencia focal

- [Terreno, contornos y comparativas](../cielo-v8-terreno/RESULTADOS.md): 649/649 a 30 y 60 físicos; 42/42 presentación en ambas tasas; 30 capturas de base y 30 candidata en dos formatos; mediciones de draw calls y muestras sin FPS fijo (Mesa llvmpipe, no teléfono).
- Nimbón: cuatro configuraciones (30/60 normal y compacto espejo) con nueve plazas y tres pisotones reales; 148/148 por ejecución antes de agrupar parejas, extensión 151/151 a 60 compacto con giro y cancelación de visibilidad; finalmente 161/161 a 60 normal y 161/161 a 30 compacto/espejo con ambas parejas: dos compromisos exclusivos, dos impactos únicos y Diego 3/3 corazones; ver imágenes reales [gesto](nimbon-temporal-gesto.webp), [caída](nimbon-temporal-caida.webp), [apoyo](nimbon-temporal-apoyo.webp). Se verifica aceleración, cota, recorrido, gravedad, impacto, rebote, recuperación y un golpe; se conserva Paracaidita histórica. 230/230 pruebas históricas de cruces 60 normal con censo ajustado.
- 56/56 pruebas rig a 30 y 60 y 60/60 en render compacto; 1.620 pares comparativos de posición/velocidad, error 0,0000 px. La prueba aísla fauna exclusivamente para comparar presentación; la ruta viva está medida por separado.
- Cámara: 86/86 a fixed-fps 30 y 60 con entrada táctil real; 24/24 de encuadre matemático en cuatro formatos. Techos aéreos 10/10; ráfagas/velas 34/34; frente/controles 14/14; puertos/balcón 23/23 tras recuperar prioridad histórica del premio. Recorridos sin contacto de fauna (para aislar geometría y reintentos de farol) 85/85 a 30 y 60 Hz. Regresión de persecución V5 56/56 a 60: nuevos bancos cambiaban el fixture antiguo; prueba selecciona espacio físico abierto y exige las mismas aceleraciones, giro, rearme y límites de apoyo.
- Alcance: referencia recapturada de las 32 escenas de base 6263896c y candidata, 256/256 checks; las 21 aventuras de otros mundos y los ocho guardianes tienen snapshots idénticos. Cielo conserva misión, guardados, IDs opcionales y recuentos; cambios de ruta y cuerpo exclusivos de 7-1/2/3. Las fases permanecen desbloqueadas y no marcadas completadas en nuevo perfil.
- Las pruebas V8 se han añadido al flujo manual de CI `workflow_dispatch` + `full_validation`; las compilaciones de APK siguen separadas de la suite completa, según preferencia de Ramón.

## Pendiente antes de considerar V8 definitiva

ImageGen devuelve HTTP 429 con reinicio anunciado el 27/12/2026 a las 18:08 CET. No se publican sprites de Nintendo ni la captura privada del usuario. Mantener el candidato en rama de revisión: faltan la ilustración original final de roca y nubes celestes, la anatomía/poses propias de Nimbón, la nueva vela ram-air con celdas, tejido y arnés raster, y la validación visual y de rendimiento de esos recursos. Pendiente comprobar el ataque por objeto lanzado directamente contra Nimbón en la nueva plaza (contrato de colisión conservado). Las pruebas de jugador físico Android, la lectura humana por el público objetivo y la prueba nativa de Windows no están realizadas en esta revisión; no se confunden con simulación Godot ni APK compilada. La ejecución de todo el conjunto de pruebas se mantiene manual.

**27/12:** ImageGen disponible de nuevo. Se generó la candidata independiente de los recursos definitivos pendientes, incluidos los estados de Nimbón y el arrojadizo verificado. Véanse [resultados y capturas actualizados](../cielo-v8-final/RESULTADOS.md). Este documento conserva los resultados históricos de aquella revisión.
