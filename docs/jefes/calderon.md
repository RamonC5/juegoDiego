# Calderón · El último puente de Tuti

La salamandra de basalto guarda la forja. El encuentro conserva las tres aventuras previas y el cierre narrativo de la campaña. Tuti observa desde el balcón hasta que Diego enfría el paso.

1. Salta la brasa baja. Carga el extremo izquierdo del puente hasta levantar la pantalla opuesta. La descarga rebota. Lanza al primer cierre desde la orilla.
2. Espera agachado en la orilla derecha durante los 0,85 s de vapor elevado. Entra por el lateral con un salto hacia la válvula roja. Cruza bajo la pasarela hacia la izquierda y regresa al puesto de tiro. Lanza al segundo cierre.
3. Observa los tres respiraderos en orden. Tras el aviso, cada columna expulsa vapor durante 0,95 s. Espera fuera de la zona y cruza a pie la tapa fría. Una tapa cerrada permanece cerrada. Con el puente nivelado pulsa Acción junto a la palanca para solidificar la forja.

La fase final ignora los lanzamientos. Si se agota el tiempo de una tapa se repite solo esa descarga. El puente usa una superficie de paso unidireccional con inclinación limitada. Su cara inferior permite salir por ambos lados.

[Datos](../../game/data/worlds/world_08/boss.json) · [Controlador](../../game/features/bosses/calderon_pressure.gd) · [Puente físico](../../game/features/bosses/late_boss_elements.gd)

## Verificación de la ruta conocida

[Prueba de partida](../../tools/tests/test_play_678.gd) con Godot 4.7.2 en Linux sin pantalla. Entradas táctiles simuladas a 60 y 30 fps de renderizado, con 29,72 s y 30,38 s respectivamente. También superada con teclado simulado y movimiento reducido a 60 fps. Tres vidas al terminar, victoria única y perfil temporal actualizado. [Pruebas de recuperación](../../tools/tests/test_late_guardian_arenas.gd) para pausa, reintento, munición y cierre tras fallar.

Quedan por medir la comprensión en una primera partida y el rendimiento en Android y Windows físicos.

## Revisión de la arena · forja V2 (29/12/2026)

- Sustituye el suelo único por cuatro bancos sólidos, tres cauces de magma a y=680 y dos estribos inferiores a y=648. Se puede caer al apoyo y remontarlo con un salto. Una caída real al magma resta exactamente un corazón y vuelve al último banco pisado; no adelanta el reto, no reinicia las tapas enfriadas, ni recupera la vida perdida. La muerte completa reinicia los mecanismos como antes. Los arrojadizos perdidos en el cauce regresan a su fuente, incluida la recompensa desplazada de x=452 a x=405.
- El tablero es el cuerpo basculante real: carga proporcional a la distancia al eje, resorte amortiguado, topes de ±0,39 rad (~22,3°), deslizamiento progresivo desde 0,25 rad (~14,3°) y crujido de la fundición. Dos cadenas de proporciones constantes se fijan al pórtico y al extremo del tablero, con holgura y junta del pasador según carga. El puente se enclava al sostener la pantalla durante 0,36 s. No se rompe definitivamente un anclaje en este reto para no invalidar la maniobra obligatoria. Los apoyos inferiores mantienen una segunda posibilidad de salto.
- La válvula de la segunda fase reconoce el cruce barrido de los pies por la boca x=700, incluso cuando los fotogramas de física a 30 Hz caen a ambos lados de la altura válida. Después se debe bajar al banco central, atravesando realmente el cauce. El vapor de las tapas solo permite continuar si se evita; al recibir un impacto se repite ese respiradero y se conservan las tapas ya cerradas. Las estaciones se centran sobre roca real, con tapones a ras, sin vapor dibujado en las inactivas.
- La jaula de Tuti tiene guías y cadenas fijas, plataforma animatable con colisión y puerta deslizante. Descienden simultáneamente Tuti y su soporte real; tras tocar suelo y abrirse, Tuti camina hasta la salida. El ajuste de movimiento reducido conserva ese recorrido, sin vibración. Saltar voluntariamente el desenlace lo completa antes de emitir la misma victoria.
- Conservar los dos impactos reales a los cierres y los tres objetivos previos. No aumentar la salud ni introducir esperas de relleno.

[Controlador de la forja](../../game/features/bosses/calderon_pressure.gd) · [Arena física](../../game/features/bosses/calderon_arena.gd) · [Jaula y cabrestante](../../game/features/bosses/calderon_tuti_hoist.gd) · [Pruebas físicas V2](../../tools/tests/test_calderon_forge_v2.gd).

**Validación focalizada** con Godot 4.7.2: 17/17 comprobaciones en cada modo aislado (60 Hz a 1280×720 y 640×360; 30 Hz de física real a 640×360 tanto táctil como teclado con movimiento reducido). Repetidas 17/17 en la integración conjunta a 60 Hz normal y 30 Hz de física real compacto; 15/15 adicionales del tramo de Calderón en la suite de recuperación de guardianes tardíos sobre la revisión aislada. Una ruta GL Compatibility de la arena aislada produjo 13 capturas y terminó con 5/5 comprobaciones. La prueba recorre con entradas táctiles un estribo, un regreso por salto, una caída de magma con recuperación sin avance de fase, y una victoria completa con tres corazones, dos tiros y las manos vacías. Comprueba además el descenso de Tuti alineado con el cuerpo físico de principio a fin. No implica medición de rendimiento en Android, partida en Windows o prueba infantil observada.
