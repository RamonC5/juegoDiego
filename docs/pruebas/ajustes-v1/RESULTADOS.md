# Super Diego · Ajustes V1 — revisión 24/12/2026

Base `b3ef3a8534285079e975455c715a5f4d456bf430` (APK #462). [Spec aprobada](../../specs/ui/ajustes-super-diego-v1.md). Se mantiene el estilo del juego y la separación de acciones del menú de pausa de las preferencias del jugador.

## Comparativa visual real

| Antes | Después |
|---|---|
| [Portada: ajustes de un solo botón](antes-portada-1280.webp) | [Controles a 1280×720](1280x720-normal-0-0.webp) |
| [Pausa compacta, contenido fuera de pantalla](antes-pausa-640.webp) | [Pausa compacta sin scroll](despues-pausa-640.webp) · [Pausa amplia](despues-pausa-1280.webp) |
| [Controles compactos: distribución y zonas](640x360-normal-0-0.webp) | [Manos, visibilidad y sensibilidad](640x360-normal-0-1.webp) · [Comprobación en grises](640x360-controles-gris.webp) |
| [Juego](640x360-normal-1-0.webp) · [Sonido](640x360-normal-2-0.webp) | [Pantalla](640x360-normal-3-0.webp) · [Teclado 1/2](640x360-normal-4-0.webp) · [Teclado 2/2](640x360-normal-4-1.webp) |
| [Derrota: regreso al farol](despues-derrota-640.webp) | [Victoria: acción siguiente](despues-victoria-640.webp) · [Vista 4:3](1024x768-normal-0-0.webp) |

Capturas Godot 4.7.2 Compatibility, Xvfb/Mesa llvmpipe. Los estados de derrota y victoria de las capturas son de inspección de interfaz, no partidas puntuadas. Revisión humana de composición, legibilidad y jerarquía. Se utilizan los atlas y fondos de la remasterización, más iconos vectoriales originales y un tema de control esmaltado. No se generaron nuevos personajes, fondos ni audio. Los controles de alternancia tienen marca y palabra Sí/No, no solo color. Cálculo de contraste de paleta plana (no auditoría completa de cada píxel): texto crema sobre fondo azul y sobre esmeralda, dorado de encabezado y texto secundario superan 4.5:1; la textura de fondo queda fuera del cuerpo principal. Verificación del modo reducido y muestra en grises.

## Pruebas focales

| Ensayo | Resultado |
|---|---|
| `test_settings_screen_layout.gd`, siete tamaños (1280×720, 1600×720, 1920×1080, 1024×768, 640×360, 800×360, 1200×540), insets asimétricos, páginas y rectángulos esenciales | 4.353/4.353 sin ventana y 4.375/4.375 con renderer GL y capturas. No hay `ScrollContainer`; objetivos de toque ≥48 unidades lógicas en los lienzos probados. |
| `test_settings_navigation.gd`, entrada de portada, toque real inyectado en viewport, pausa y retorno en 24 aventuras y 8 guardianes, panel de información, derrota y victoria de inspección | 491/491 sin ventana y 30/30 en una muestra GL de Bosque 1-1 con capturas. Verifica foco, conservación de intento, movimiento bloqueado tras abrir y restituido al continuar. La pausa cabe en 640×360. |
| `test_settings_persistence.gd`, perfil antiguo `button_scale`, modos, mano, opciones de escritorio/juego, música, movimiento reducido, las ocho teclas, conflicto, reset, secciones desconocidas y fallo/reintento de escritura | 31/31 en paquete aislado. El error de escritura se provoca deliberadamente y no se muestra como guardado. |
| `test_title_v2.gd` | 116/116 tras actualizar la navegación al panel compartido. La portada no pierde su ciclo de ilustraciones ni los ocho mundos abiertos. |
| `test_swamp_resize_compact.gd` | 36/36. `test_coral_swim_guidance.gd`: 18/18. |
| `test_ruins_resize_compact.gd` | 35/36: la única comprobación pendiente es la posición visual de héroe, reflectores y receptor al llegar a 3-2. Reproducida **idéntica** en copia base anterior a ajustes; todos los checks de pausa, acceso a ajustes y continuidad son correctos. No se modificó cámara/escenario en este encargo. |
| Arranque del contenido exportado, desde directorio sin fuentes, ZIP Android generado a partir de `git archive` del árbol candidato | **233/233** (32 escenas), música iniciada, HUD, cámara, input y V4. La comprobación de recursos Android pasó; los tests de layout y persistencia ejecutados también con ese ZIP pasaron 4353/4353 y 31/31. |

Comprobación de 20 aperturas/cierres con perfil aislado: llamada de apertura mediana 3,485 ms, máximo 51,78 ms, nodos 36→36, huérfanos 0→0, memoria estática del motor 36.142.487→36.173.835 bytes. Godot sin ventana en el entorno de desarrollo; no es una medición de FPS o memoria GPU en Android, ni tiene valor de rendimiento en teléfono físico. No se arrancan mundos adicionales desde portada y no hay actualizaciones de interfaz por frame mientras está cerrada.

**Compatibilidad:** `user://controls.cfg`, claves y `touch_layout_revision` se conservan; las secciones desconocidas se preservan y las teclas se restablecen según la configuración original, sin alterar los eventos de mando ni datos de partida. Los tamaños lógicos no equivalen a dp físicos; quedan pendientes lector de pantalla, comodidad de toque, percepción de animaciones, música audible y pruebas de instalación/uso en teléfono físico. Se mantiene la suite completa en modo manual. La nueva verificación de paquete de #462 sigue ejecutándose en cada compilación rápida.
