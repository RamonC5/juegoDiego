# 4 · Cumbres de Hielo — Bifurcaciones de velocidad y verticalidad (V7)

**Encargo de Ramón (24/12/2026, 15:09 CET), base `a888b5c`.** Amplía [Cumbres](04-hielo.md) y la dirección artística de [remasterización](../../PROMPT_REMASTER_DEFINITIVA.md). Adopta la libertad de elección de Cielo V9 sin copiar sus mecánicas. La intervención se limita a 4-1, 4-2 y 4-3, no entrenamiento ni Ventisquín.

## Diagnóstico

Hay descensos físicos con aceleración real y labio para saltar, una cresta doble en 4-1, nicho con carámbano en 4-2 y rescates de cornisa fracturada en 4-3. Cuatro claros de nieve permiten detenerse. La pista principal aún concentra la mayoría de los tramos; mejorar la variedad exige caminos simultáneos de altura/velocidad diferentes, no duplicar el descenso ni dibujar una falsa plataforma.

## Contrato de la elección

- Dos o más decisiones por aventura. Cada decisión comienza en un apoyo común, ofrece al menos dos secuencias reales de superficies, y se reúne antes de una llave, farol u otra misión. Permitir cambiar de idea; un salto corto debe poder aterrizar sobre la ruta inferior donde haya apoyo, sin teletransporte. No crear un techo que impida practicar el salto del descenso existente.
- Rama alta: repisas glaciares de perfil desigual con saltos y conservación del impulso, espolones inclinados. Valorar cuándo saltar y mantener velocidad; no agregar espera ni botón. Rama baja: pista principal de hielo y, si existe, refugio/camino de rescate con carámbanos o fractura propios de la fase. No crear quinta nieve ni pavimento oculto que detenga a Diego.
- 4-1, aprendizaje: cresta de la llave existente y opción de saltar de espolón en espolón sobre el descenso, o conservar velocidad por el fondo de la garganta. 4-2: combinar dos decisiones de altura y frenado con los carámbanos; el nicho y sus avisos físicos conservan el protagonismo y no son obligatorios para quien prefiere las cornisas. 4-3: alternar trayectorias de cornisa y pista baja, con fractura/saltos al ritmo del jugador; no convertir la ruta dinámica en una larga pasarela continua. Diferenciar las alturas e intervalos por fase.
- Los soportes nuevos usan la superficie ilustrada original de glaciar y roca, resplandor frío, perfil irregular y espesor legible; la superficie de contacto coincide con el borde visible. Nacimientos sobre estratos y nieve/hielo reales, sin rectángulos desnudos ni plataformas falsas. Señales por relieve, surcos y forma; sin cartelas de instrucciones nuevas, mismo contraste y silueta incluso con movimiento reducido y sin sonido.
- Mantener la inercia en los apoyos glaciares, distinguir contacto de simple proximidad, amortiguar conducción al invertir sentido según controlador actual. No modificar gravedad, velocidad global, cámara fuera de la zona ni controles; anticipación suave de recepción cuando proceda y visibilidad del acceso de la bifurcación en compacto. No separar Acción del comportamiento vigente ni introducir botones.
- Conservar exactamente tres llaves, dos faroles jugables, cuatro áreas de nieve, secreto/tótem/IDs existentes, colección ≤100, guardados, portón y fauna 3/4/5. Nada de caminos que eliminen la necesidad de recoger llaves o crucen el portón cerrado. No agregar secretos sin validar. La elección no queda persistida.

## Validación

Instanciar las escenas de aventura reales, no maquetas. Probar ambas trayectorias desde su banco de entrada con controles e impactos de suelo, reencuentro, velocidad e inercia cuando proceda. Contrastar 30/60 físicos, normal/compacto y espejo en muestras. Aislar fauna solo para geometría y declararlo explícitamente; mantener los ensayos existentes de mecánicas/desplazamiento y distinguirlos de una partida natural completa. Verificar número de misiones, nieve, colección y soportes; inspeccionar capturas del mismo tramo cuando sea posible. Registrar resultados y límites (sin atribuir validación física en móvil/Windows ni 60 FPS reales). No activar suite completa automáticamente.

## Zonas concretas de autoría (mapa compactado, Y de orilla 600)

| Fase | Entrada y reunión (X) | Opción superior | Opción inferior e invariantes |
| --- | --- | --- | --- |
| 4-1 | 3380 → 4250 | Cresta de aprendizaje, descenso y salto de retorno. | Pista firme antes del ascenso de la primera llave; la garganta 8890 y la cresta de la llave de 13120 mantienen sus elecciones. |
| 4-1 | 16560 → 17680 | Espolones consecutivos, aceleración al bajar y último salto corto. | Valle por debajo, antes del segundo farol y acceso secreto de 18430/6240. |
| 4-2 | 3900 → 4510 | Dos repisas a distinta altura tras el carámbano de 3695. | Pista con menor exigencia de salto; no invade el ascensor de llave 4665 ni el refugio de nieve. |
| 4-2 | 16050 → 16920 | Cresta escalonada que desciende antes del carámbano de 17070. | Pista baja entre el área de misión de la segunda llave y el carámbano; nicho 11900 y su pasarela permanecen. |
| 4-3 | 4240 → 4930 | Espolones con tramo superior quebradizo después de la primera garganta. | Valle seguro bajo fractura/caída; ambos regresan antes del ascenso de 5205. |
| 4-3 | 19870 → 20510 | Cresta estrecha con descenso en dos tramos. | Pista directa, antes del farol 20700; no altera las cornisas activas de 3205 y 18140 ni el secreto. |

Los números son ventanas de recorrido ya proyectadas y comprobadas contra las escenas de base, no nuevos puntos guardables. El principio y el final son zonas de orilla sin cambiar su colisión. Los apoyos elevados pueden perderse deliberadamente para tomar el fondo de la garganta. Los premios opcionales pueden señalar la diferencia empleando los IDs existentes.
