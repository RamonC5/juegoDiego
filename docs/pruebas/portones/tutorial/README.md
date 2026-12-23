# Portones sin instrucciones repetidas · 23/12/2026

**Alcance:** presentación, no cambio jugable. Suprimidas las etiquetas de
mundo «ACCIÓN»/«SIGUE», los textos imperativos del HUD de las aventuras y
los mensajes repetidos de proximidad al portón. Pausa mantiene el motivo
del rescate y estados reales; los botones de los mandos mantienen nombres.
La placa conserva tres alojamientos y contador de llaves insertadas.

En 1-1, Ramón explica el cierre al llegar a él con retrato procedente
de su ilustración ya aprobada. Ocupa un recuadro pequeño bajo el HUD, no
tapa el personaje, el portón ni los controles, no detiene la partida ni
recibe entradas. La tarjeta no aparece en los otros 23 niveles. Se
oculta durante la inserción/apertura, pausa y al alejarse o completar.
La introducción del personaje jugable en 1-2 permanece intacta.

**Evidencia GL Compatibility (emulador gráfico de escritorio, no móvil):**
- [1-1 1280×720](ramon-1280.webp)
- [1-1 640×360 en gris, espejo y sin sonido](ramon-640-gris.webp)
- [1-1 abierto, antes del cruce](1-1-abierto-640-gris.webp)
- [1-2 sin mensaje ni etiqueta](1-2-sin-ordenes-640-gris.webp)

Mismos puntos que las capturas aprobadas
[anteriores de 1-1](../evidencia/normal/world_01_level_01-3-recogidas.webp)
y [compacta](../evidencia/compacto/world_01_level_01-3-recogidas.webp).
Veinte capturas en dos fases, 2 resoluciones; todos los encajes y cruces
de las cuatro sesiones visuales pasaron. Es una prueba local que prepara
la llegada al cierre: no simula que se hayan jugado las 24 fases enteras.

**Pruebas deterministas Godot 4.7.2:** 30/60, 376/376 objetivos/guía
incluida pausa/retorno, tamaño y rostro; 963/963 encuadre; 6.457/6.457
matriz de las 648 combinaciones y 144 órdenes, 86/86 acción,
697/697 cruce (24/24 salidas reales locales) por cadencia.
Total 17.158 comprobaciones positivas. No se toca el juego
físico, llaves ni geometría; se mantienen las aserciones de cruce
y apertura. Pendiente APK/CI de la nueva rama.

### Action #426

La suite histórica de prioridad de avisos seguía esperando un objetivo
imperativo visible a 1280×720, precisamente retirado por la revisión
aprobada. Se actualiza esa expectativa para exigir ausencia de órdenes
en ambas resoluciones, manteniendo las otras aserciones de colocación,
narrativa, pausa y premios. 48/48 a 30 y 48/48 a 60 local.
Windows #426 terminó las aserciones de alcance de fauna y registró
0xC0000005 al cerrar el proceso; se conserva el control del código
de salida. Pendiente nueva Action.
