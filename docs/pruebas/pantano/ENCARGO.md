# Encargo de integración · Pantano de Raíces

22 de diciembre de 2026. Rama `codex/gameplay-pantano` creada a partir de `origin/main` tras `git fetch origin`; base exacta `d51c74f7b87c44179d32bb4a8e9e74c7994a12ff`, árbol `931936ea75015bdcdc2b8ef9b3876d31beae51b5`. Motor oficial 4.7.2, SHA-512 del ZIP contrastado con `tools/godot-linux-x86_64.sha512`.

## Prompt de revisión del equipo

Construir una aventura de manglar que se sienta física y viva, no una colección de plataformas idénticas. Seguir íntegramente [06-pantano.md](../../specs/gameplay/06-pantano.md), la arquitectura y el contrato de dinámicas, el ritmo entre fases, el estándar 2.5D de la remasterización 0.45 y los requisitos posteriores de mandos clásicos con Acción separada. No rehacer los otros mundos ni el combate de Manglón. No modificar desbloqueos, versión, identificadores, secreto/actividad aprobada, guardado ni recompensas. La propuesta reciente de jefes es documental y no forma parte del encargo.

- **6-1, descubrir:** un tramo seguro enseña a gobernar con los pies. Proa: velocidad; centro: frenada; popa: retroceso. El tronco debe flotar, reaccionar al peso y mostrar una estela de velocidad real. Atracar para lograr una llave. Enseñar antes del primer riesgo.
- **6-2, decidir:** una marea visible cambia los soportes del canal, en bajamar se puede desembarcar y usar raíces, en crecida el tronco vuelve a una posición alcanzable. Un depredador del agua avisa mediante burbujas/pose y emerge en una trayectoria evitable. No introducir todos los enemigos al inicio.
- **6-3, dominar:** contrapeso y compuerta actúan sobre la navegación. Cauce rápido, techo de ramas sólido que obliga a cambiar postura, remanso de descansos con salida; ambas rutas se unen antes de una llave y se permite corregir la decisión. No castigar con desplazamientos artificiales ni activar por mera cercanía.

Pruebas: cuerpos en capa física real, sincronía del dibujo, recuperar balsa de ambos lados, frenar, retroceder, pausa, ciclo de agua, cambio de compuerta e intentos con carga real. Mantener exactamente 3 llaves, 2 faroles no curativos y 3 claros físicos, las colecciones 74/80/86 y sus identificadores históricos, secretos/tótems intactos; probar 3/4/5 especies, aviso y salida con combate activo. Pruebas independientes a 30 y 60 imágenes/s, recorridos principales de extremo a extremo desde escena normal, medición sintética sin confundirla con primera partida humana, controles táctiles normales e invertidos, teclado/mando. No desactivar ninguna comprobación que proteja contratos vigentes; las coordenadas históricas pueden cambiar solo si la nueva geometría se verifica físicamente y el ID sigue siendo el mismo. Comparar otras 21 aventuras y 8 guardianes contra una captura de referencia, no contra sí mismas. Revisar la composición con Compatibility, evitar falsa geometría, soportes invisibles, fondos con falsas plataformas o peligro fuera del encuadre. Mantener los límites de rendimiento y la claridad del primer plano. Exportar Android, probar el APK en emulador y Windows nativo cuando estén disponibles. Entregar PR hacia `main` sin fusionar (según especificación y alcance de la petición).

## Diagnóstico antes de intervenir

En la base, los RootSwamp ya distinguían centro/puntas y tenían un cuerpo animable, pero se repetían; el agua del Muelle cambiaba por un desagüe manual sin ciclo autónomo y el raudal de El corazón del pantano se accionaba con liana, no con contrapeso en la navegación. Se conservan las piezas válidas y se amplían los encuentros destacados.

| Aventura | Llaves antes de cambios (x) | Balsas/canales reales de inicio | Decisión |
| --- | --- | --- | --- |
| 6-1 | 7964, 18589, 31529 | 3 | Enseñar y atracar para alcanzar una llave. |
| 6-2 | 7994, 19719, 32669 | 3 + un canal manual x14240–14980 | Hacer que la bajamar cambie físicamente la salida. |
| 6-3 | 8844, 22144, 34024 | 5, tres largos con desagüe | Dar una elección memorable y recuperable. |

Pruebas históricas de base: `test_swamp_navigation` 64/64, `test_swamp_counterweights` 39/39, `test_swamp_volcanic_machines` 50/50, `test_biomes_crystal_swamp` 168/168 a ambas cadencias. `test_world_06_routes` 47/47 a 60; a 30 falla una comprobación histórica de cruce de cinco lianas (29 comprobaciones, 1 fallo). Su driver original usa cuentas de frames; comprobar el nuevo recorrido con tiempo físico y mantener su regresión a 60.
