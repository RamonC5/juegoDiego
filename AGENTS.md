# Trabajo en Juego Diego

Leer `docs/ARQUITECTURA.md` antes de cambiar la estructura o añadir sistemas.

Para diseñar, generar, editar o preparar personajes de Super Diego (antes Salto Heroes), utilizar el skill del repositorio:

- Nombre: `generar-personajes-salto-heroes`.
- Entrada: `.agents/skills/generar-personajes-salto-heroes/SKILL.md`.
- Cargar sus referencias según el tipo de encargo.

Para diseñar o revisar dinámicas jugables, llaves, recorridos y progresión de niveles, utilizar:

- Nombre: `crear-dinamicas-salto-heroes`.
- Entrada: `.agents/skills/crear-dinamicas-salto-heroes/SKILL.md`.
- Leer `docs/DINAMICAS.md` y contrastar su inventario con el código actual.
- Planificar tres aventuras antes del jefe de cada mundo. Conservar Bosque 1-1 en 9,2–10,94 minutos estimados por la reducción del 17-10-2026; para futuras aventuras mantener al menos 15 minutos, inicialmente 18–22 estimados, salvo instrucción posterior. Medir jugando.
- Mantener tres llaves distintas por aventura y al menos una zona secreta opcional en cada aventura nueva. Antes de implementarla, presentar y validar con el usuario dónde estará y qué se hará; señalar su acceso mediante un tótem coherente con el mundo.
- Limitar cada aventura a 100 coleccionables opcionales contando también los cristales y fragmentos; no contar llaves obligatorias ni corazones. Repartir los comunes según el bioma y favorecer salto, búsqueda y aletas de ruta sobre caminar en llano.
- Repartir los coleccionables especiales por dificultad: accesibles en nivel 1, intermedios en nivel 2 y máximos en nivel 3 (última aventura, antes del jefe). Mantener dificultad apropiada para 10 años y no exigir colección completa ni todas las hojas para avanzar o desbloquear ropa.
- Usar exactamente dos guardados jugables por aventura de campaña, en claros seguros dentro del recorrido. No curan al activarse. Conservar los tres claros físicos de autoría en los recursos existentes para no alterar orillas, nieve ni protecciones; el claro sin sensor no debe llevar farol. Entrenamiento y jefes se rigen por sus propias reglas.
- Conservar doble salto, lianas oscilantes, avance agachado, recuperación espacial por farol y colección permanente. Usar fichas versión 2 y el comprobador con `--actual` para diseños nuevos; separar propuestas, implementación y pruebas.
- Crear o mantener este skill no autoriza por sí solo añadir niveles, mecánicas ni arte al juego.

Mantener los requisitos confirmados de 2D, Android y Windows, ocho mundos, niveles rejugables, enemigos eliminables por pisotón y jefes atacados mediante objetos lanzados. No inventar el contenido de la elección artística «opción A» si su especificación no está disponible.

Una petición de mantener skills, documentación o arquitectura no pide generar arte ni añadir contenido jugable. La escena vacía solo se ampliará cuando el usuario pida desarrollar o integrar contenido.

Para diseñar o integrar recompensas, ropa, accesorios y su presentación, utilizar:

- Nombre: `crear-recompensas-super-diego`.
- Entrada: `.agents/skills/crear-recompensas-super-diego/SKILL.md`.
- Conservar IDs y guardados, verificar apariencia en el jugador real y mantener salida fija del vestuario.

## Enemigos finales · ubicación y estado

- Diseños de combate: `docs/jefes/<boss_id>.md`; [Nudor, el Roble Furioso](docs/jefes/nudor.md).
- Arte, fichas, prompts y revisión: `art/characters/<boss_id>/`. Primer concepto: `art/characters/nudor/concept_v001.svg`, contenedor del PNG raster original incrustado sin redibujado. [Ficha de Nudor](art/characters/nudor/ficha.md).
- Código de combate: `game/features/bosses/`. Texturas finales futuras: `game/assets/textures/characters/<boss_id>/`. Mantener autoría fuera de las exportaciones mediante `art/.gdignore`.
- Jefes dañados exclusivamente mediante objetos lanzados durante la vulnerabilidad; nunca por pisotón, contacto u objeto sostenido.
- Desde 0.15.0, Nudor tiene combate integrado en `game/features/bosses/` y escena `game/boot/forest_boss.tscn`, accesible tras Bosque 1-1, 1-2 y 1-3. Dos poses raster finales en `game/assets/textures/characters/nudor/poses_v001.png`, con malla de brazos y manos, avisos, apertura y derrota. Véanse `docs/jefes/nudor.md` y `docs/pruebas/bosque-1-3-nudor.md` para pruebas y límites (revisión gráfica/dispositivos pendientes).

## Guardianes infantiles V2 · especificación posterior (rama candidata)

La petición del 31/12 y `docs/specs/gameplay/jefes-infantiles-v2.md` reemplazan el requisito histórico de puzles obligatorios y de daño exclusivamente por lanzamiento para los ocho guardianes. Mantener el lanzamiento válido durante vulnerabilidad, añadir pisotón físico desde arriba o impulso de nado en Coral; no daña el contacto lateral ni el estado protegido. Cada apertura permite un impacto; 3/4/5 impactos según la variante accesible desde la tarjeta del jefe (una arena/ID tras tres aventuras; no duplicar las 24 aventuras). Preservar el arte V3, la geometría V2, los guardados, recompensas, controles y rescate de Tuti. El HUD de vida es solo gráfico y muestra segmentos reales. No fusionar la rama candidata hasta autorización humana. Ver `docs/JEFES_JUGABILIDAD_INFANTIL.md` y `docs/REMASTER_JEFES_PROGRESS.md`.

En las revisiones posteriores de los guardianes, aplicar también `docs/specs/gameplay/jefes-infantiles-v2-actuacion-arsenal.md`: no basta trasladar una pose. El apoyo de patas, brazos, alas, garras o aletas debe corresponder al desplazamiento y a la anatomía, además del gesto especial del ataque. Mantener el contacto real del cierre y los roles físicos de todos los objetos; cada arena debe usar suministro y premios ilustrados del propio bioma sin mutar el catálogo de aventuras o entrenamiento.

## Guardianes V3 · reto de arenas (0.46.2)

Aplicar `docs/specs/gameplay/jefes-infantiles-v3-reto-arenas.md` sobre la candidata infantil 0.46.1. Ambos labios exteriores tienen caída real, con una única repisa recuperable por cada extremo y un corazón por caída no recuperada, sin reiniciar la vida de un jefe salvo derrota/reintento. Corazán combate exclusivamente en tierra; reemplazar el impulso submarino de su arena por el pisotón físico desde arriba, manteniendo el lanzamiento en apertura. No cambiar el buceo ni los enemigos de las tres aventuras de Costa de Coral. Los ocho refuerzos son específicos del guardián, derrotables por pisotón y nunca dañan al guardián al ser derrotados. Conservar movimiento anatómico, arsenal por bioma, guardados, accesibilidad y 3/4/5 impactos reales. La rama candidata sigue sin fusionarse hasta autorización tras prueba personal.

## Continuidad de la historia de Tuti

La [spec V4](docs/specs/gameplay/prologo-y-portada-faroles-tuti-v4.md), aprobada por Ramón el 31/12, sustituye la excepción de la V3: usar **Tuti** exclusivamente en toda presentación del juego, incluido nombre de hablante, objetivos, accesibilidad y vídeo. Conservar IDs internos de guardado y audio, voces correctas y sincronía. El doble título editorial es «SUPER DIEGO» + «y los faroles de Tuti»; el paquete, icono, nombre de aplicación y capítulo singular no cambian. En Mundo 0, portilla, reflector y mecha resguardada son tres interacciones con consecuencias visibles y apoyo físico; ofrecer asistencia sin lectura, sonido ni tiempos estrictos, conservar omisión/repetición y marcador separado de campaña. El secuestro muestra las ocho identidades y mallas vigentes, pies/agarres reales y una pista de Tuti que continúa en Bosque. No iniciar combates ni modificar la progresión. No fusionar la candidata hasta autorización humana tras prueba.
