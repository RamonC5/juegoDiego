# Prólogo y portada V4 · resultados de implementación

Versión **0.46.4**. Implementación autorizada el 31/12/2026 a las 16:39 CET, candidata `codex/jefes-infantiles-v2` (PR #27, sin fusionar). Base documental exacta `f70bd61358164bc3cb25a8ac48bc4db23378cc62` y código #502 `ebd92624a1a832280e82ddbefe2580f8c6ae7179`. Main permanece `c94485e39ce6f9510e05902c23ef4fc76cbd9e64`. [Spec V4](../../specs/gameplay/prologo-y-portada-faroles-tuti-v4.md). Estudio e implementación con agentes especializados en GPT‑6.2 Astra y razonamiento máximo. No se modifican las 24 aventuras ni los ocho combates: la pista de Bosque y nombre del Vivero de Tuti son presentación, sin IDs nuevos de guardado.

## Resultados locales reproducibles

| Requisito | Resultado y evidencia |
|---|---|
| Tres faroles con gestos y ayuda | Portilla contextual, pedal con apoyo físico, mecha resguardada y cinta. Dos miradores físicos, retroceso y avance, sin penalización ni lectura obligatoria. [Recorrido y capturas reales](jugabilidad/RESULTADOS.md). 59/59 por cadencia; 640×360, 1280×720, 960×720. Cámara revisada también para zurdo. |
| Ritmo y ruta integral | [QA independiente](integracion/RESULTADOS.md): 469/469 en 14 recorridos fuente; 74,37/74,32 s directa a pie 30/60 Hz incluyendo secuestro, 126,37/126,57 s explorando y escuchando voluntariamente los diálogos. No hay temporizador obligatorio. Perfil nuevo, viejo, atajo, omisión y repetición. |
| Captura y continuidad | [Pista y ocho guardianes](captura/RESULTADOS.md): 60/60 en tres geometrías GL; historia 63/63 30/60. Tuti suelta cinta desde mano, contacto en rama y pista en primer mojón sin repetir secuestro. |
| Arte y lectura sin sonido | [Nueve piezas originales](arte/RESULTADOS.md) 192.222 B WebP, cuatro maestros fuera del APK, 87/87 comprobaciones de arte y 72/72 de visibilidad en escenas. |
| Marca accesible | [Portada](portada/RESULTADOS.md): 223/223 por frecuencia; V2 116/116, navegación 3.935/3.935 por frecuencia; 50/50 OCR de subtítulo en render; contraste 11,247:1 color, 11,555:1 gris; no invadir personajes ni cambiar JUGAR. |
| Nombre canónico y película | [Copia](copia/RESULTADOS.md): 40/40 + 43/43 por frecuencia, desenlace 17/17 por frecuencia. 23 OGG (8 voces y 15 músicas) byte a byte idénticos; PCM de película idéntico. OCR de OGV real y MP4 final en tres tiempos. Película 34 s, 816 fotogramas, 640×360 24 FPS. 22/22 GL reproducción, retorno, error y movimiento reducido. Solo el ID interno histórico `vivero-abuela` permanece en dos referencias técnicas. |
| Objetivos de campaña intactos | `test_tuti_objectives.gd`: **376/376** a cada frecuencia, 24 fases reales, llaves, cierre, mandato narrativo y tutor de portón. |
| Exportación aislada | ZIP de datos Windows (no es el EXE entregable) final SHA256 `feb8873d5b32c1d4b42cdff49223b22e03702bd1f2cbedae819138197dcd4669`: arranque **262/262** en directorio vacío incluidas 24 fases, 8 arenas, selectors y doble título accesible; manifest y nueve texturas presentes; **134/134** de integración 30/60 con perfiles y rutas distintos, **166/166** de copia/diálogo desde el mismo ZIP. Ver [prueba de integración](integracion/RESULTADOS.md) y [copia](copia/RESULTADOS.md) para comprobaciones específicas del paquete. |
| Automatización GitHub | Matrices 30/60, GL de la ruta, comprobación de perfiles desde APK, arranque Android y EXE nativo: pendientes de ejecución remota al publicar el commit. |

## Criterios de aceptación y límites reales

- Mantenidos controles clásicos, gestos, salto/Acción independientes, autoayuda, modo reducido, silenciamiento y guardados. La asistencia se activa por contacto local, no por una coordenada remota que enciende todas las luces.
- Hay capturas comparables, perfiles y métricas de Godot 4.7.2 GL software. Los cambios de portada añaden aproximadamente dos llamadas de dibujo; el prólogo suma unos 1,8 MiB en memoria de textura medida y cinco llamadas en compacto; las cifras de FPS del host no son las de Android. No se afirma 60 FPS en dispositivo físico.
- Las pruebas humanas de comprensión 5–10 años y accesibilidad TalkBack/Narrador, la valoración en teléfono físico y la autorización de fusión siguen pendientes. No se presenta la medición automatizada como prueba infantil. La CI no sustituye la decisión de Ramón después de probar personalmente.

Los seis informes parciales conservan métodos, capturas y límites. No se fusiona a main.
