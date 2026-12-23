# Ruinas del Sol · segunda revisión de aventura y acabados

**Encargo de Ramón, 22/12/2026 20:38 CET.** Mejorar durante al menos tres horas las tres aventuras según [03-ruinas](../../specs/gameplay/03-ruinas.md). No repetir la implementación ya fusionada en PR #16. Tomar decisiones, probarlas y abrir una PR hacia main, sin fusionar. Base registrada mediante `git fetch origin main codex/gameplay-ruinas`: `f2a25b494c92c7a5039e77f40be47e929ac3af1d`, mismo árbol de la PR #16 `1add3b680265a1ba02a7a92019ff8f605aad0ee9`. Rama antes de editar: `codex/gameplay-ruinas`, avanzada sin sobrescribir trabajo ni forzar. Godot 4.7.2 oficial.

## Prompt de trabajo acordado antes de editar

Actuar como equipo de diseño de niveles, física y programación, arte y animación, fauna, UX y control de calidad independiente. Leer AGENTS.md, ARQUITECTURA, DINAMICAS, ritmo-entre-fases, skill crear-dinamicas, [criterios 0.45](../../PROMPT_REMASTER_DEFINITIVA.md), remaster/escenarios y mecanismos; contrastar contra escenas y pruebas actuales.

- 3-1: **descubrir y comprender**. Aprender la reflexión segura, símbolos gemelos y siguiente dirección visible antes del giro. Evitar la repetición de la misma decisión en galerías que se ven iguales. Introducir pequeñas rutas de exploración y retorno con apoyos físicos, señalización por premios existentes.
- 3-2: **observar, elegir y atravesar**. El ritmo debe alternar dunas, refugios, galería exterior y lectura de la sombra. La arena modifica el camino y el rayo, no solo el decorado. Escarabajo y otros encuentros se anuncian antes; el nicho es seguro. Rectificar desde ambos lados sin penalización injusta.
- 3-3: **preparar y ascender**. El contrapeso y los dos haces son una decisión física, visible y reversible antes de fijar. Ascender por la pirámide alternando repisas, decisiones y descansos; si se falla un salto, la salida de recuperación se ve. No bloquear al jugador tras cambiar de opinión.
- Diseñar con detalle jugable, materiales y anclaje real: piedra y bronce con iluminación superior izquierda, oclusión violeta, lente y haces que no implican colisiones falsas. Símbolos y avisos reconocibles sin color o audio, movimiento reducido. Originalidad, arte de 0.45 o raster nuevo si mejora el original, no colores planos ni deformación. Medir llamadas de dibujo liberación y comparar cuadro a igual posición, gris y compacto; no inferir rendimiento físico de una simulación.
- El criterio de diversión es la decisión que cambia, no el número de obstáculos. Evitar cadenas de precisión al píxel; enseñar, variar y combinar; sin daño desde fuera de cámara ni al emerger. Mantener mandos clásicos, móvil normal y espejo, teclado, Acción separada, salto variable y accesibilidad. Nada de secretos nuevos sin aprobación ni cambio de los ya aprobados.
- Conservar exactamente tres llaves distintas, dos faroles jugables sin cura, tres claros físicos, coleccionables opcionales 74/80/86 (máximo 100), IDs, tótems, estado de guardados, 25/19/20 enemigos y progresión 3/4/5 especies, arena de Escaral y demás 21 niveles y ocho guardianes. No cambiar prólogo, desbloqueos ni versión.

## Matriz de aceptación

1. **Base frente a candidato:** inventario de tramos y decisiones, recorrido continuo desde spawn hasta meta, tiempos sintéticos a 30 y 60, número de golpes naturales y recuperaciones. Comparar misma entrada y misma ruta; diferenciar geometría sin combate y jugador simulado vivo. La automatización no acredita diversión de una persona.
2. **Óptica:** todas orientaciones, previsualización, oclusión real dentro de arena/piedra, receptor incorrecto y correcta estabilización; puerta sincronizada y sin aplastar.
3. **Trampas y plataformas:** telegráfico por forma/movimiento y lugar real, apoyos y retornos, recuperación, pausa y colisiones. Ningún acceso ciego; conservar tres llaves y ruta alternativa.
4. **Peso:** soltar prematuramente, haces individuales, fijación completa, ascenso y retorno desde ambos lados. Rastro visual y collider exactos durante todas las animaciones.
5. **Fauna y controles:** pruebas con fauna activa, movimiento imperfecto y botón real de móvil en layout normal/espejo, 640×360 y 1200×540, sin invulnerabilidad artificial. Reversión cámara general, pausa/resize, sin cambios a física ajena.
6. **Contrato y rendimiento:** comparar 32 escenas, guardar/cargar, dos faroles y reinicio, premios anteriores, meta y acceso a Escaral. Validar fichas v2 con `--actual`, tests históricos y nativos CI (Linux, Windows, Android emulador); declarar límites de dispositivo físico y primera partida.
7. **Entrega:** cambios por fase y resultados reales, evidencia visual antes/después, commits verificables y nueva PR separada. No fusionar por petición anterior de otra PR. Seguimiento del arnés de Windows en PR #17 separado.
