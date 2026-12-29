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
