# Super Diego · Ajustes a pantalla completa, sin scroll (V1)

**Estado:** Ramón aprobó la implementación sobre main el 24/12/2026 a las 19:20 CET. Se implementa exclusivamente el rediseño de ajustes y separación de pausa, sin nuevos sonidos ni nuevas físicas. Base auditada: `e204c54fb056c7578f271e7488eae5fde7d8d990` (0.45.0, campaña ampliada V4). El objetivo es que un niño de diez años encuentre y cambie una opción de inmediato, con un acabado de videojuego comercial y sin deslizar una lista.

## 1. Referencias y diagnóstico

Obligatorias: [remasterización gráfica definitiva 2.5D](../../PROMPT_REMASTER_DEFINITIVA.md) (especialmente §§3, 4, 6, 15, 16, 19, 20), [interfaz 0.45](../../remaster/interfaz.md), [portada V2](portada-super-diego-v2.md), [identidad de Super Diego](../../IDENTIDAD_VISUAL.md), [controles táctiles](../../CONTROLES_TACTILES.md) y [arquitectura](../../ARQUITECTURA.md). Mantener recursos aprobados y estética propia, no copiar interfaces de Mario, Sonic ni Donkey Kong.

| Evidencia en el código de partida | Problema |
|---|---|
| `game/boot/practice.gd`, `_build_menu` y `_layout_menu`: panel hasta 720×650, margen, botones, `ScrollContainer`, instrucciones extensas, 6 casillas, 2 deslizadores y 8 teclas en una sola columna. | Las preferencias compiten con reintentar/continuar; no caben a la vez. |
| `game/boot/main.gd` añade versión, objetivos, colección, entrenamiento, mapa, siguiente aventura y estados de victoria/derrota. Coral añade una explicación de buceo al padre de `_key_hint`. | Aumenta la longitud y mezcla el estado de la aventura con ajustes permanentes. Las dependencias por jerarquía son frágiles. |
| `game/boot/entrance.gd` abre un panel de hasta 380×224 que solo contiene movimiento reducido y Volver. | La portada y la pausa ofrecen posibilidades diferentes y diseños inconsistentes. |
| `game/core/services/control_settings.gd`: preferencias persistentes en `user://controls.cfg`, seis booleanos de control, sensibilidad, música, movimiento reducido, reserva de pistas y ocho acciones de teclado. | El modelo de datos ya existe; no hace falta reemplazarlo ni alterar el guardado. |
| `game/ui/touch_controls/touch_controls.gd`: gestos separados, cruceta y legado; controles en Android visibles por disponibilidad táctil. | El menú debe representar el comportamiento verdadero, incluidas las excepciones de plataforma. |

La auditoría anterior es **estática**. No constituye una inspección visual en móvil; antes de implementar se capturarán portada, pausa y ajustes actuales al mismo tamaño y estado que los nuevos.

## 2. Decisión de UX: pausa separada, ajustes a pantalla completa

- **Portada → engranaje → Ajustes.** Pantalla modal a pantalla completa, sin abrir el mapa, sin ejecutar película ni cambiar el estado de portada.
- **Partida → Pausa → Ajustes.** La pausa sigue siendo un centro de acciones: Continuar, Ajustes, Colección, Reiniciar, Entrenamiento y Mapa, con objetivo resumido y acciones contextuales que ya existen. No debe mostrar una lista de preferencias. Mantener botón de farol en derrota, victoria/siguiente aventura y guardián sin introducir un nuevo flujo de progreso.
- Un solo componente visual de ajustes, con cinco pestañas visibles **Controles, Juego, Sonido, Pantalla, Teclado**. Controles abre por defecto; no agregar una pestaña de publicidad, tienda o cuenta.
- En escritorio y tablet ancha, cada página puede utilizar dos columnas; en móvil apaisado, el encabezado compacto y una cuadrícula horizontal aprovechan toda la pantalla. Las pestañas siempre están a la vista. No hay carrusel oculto ni pestañas fuera de pantalla.
- Cambios inmediatos y persistentes; sin botón Guardar adicional. Volver regresa al origen exacto, nunca reinicia la fase. Volver desde ajustes de pausa vuelve a pausa; Continuar requiere su propia acción. No hay confirmación por ajustes ordinarios.
- Máximo dos pulsaciones desde la entrada a cualquier categoría y, en el modo compacto excepcional, una tercera para acceder a su segunda página. Ayuda contextual opcional en una pantalla propia, no texto obligatorio ni tutorial repetido. No mostrar alertas o trayectorias sobre enemigos ni tocar las reglas de portones.

### 2.1 Plano funcional (1280×720 lógico)

```text
┌──────────────────────────────────────────────────────────────┐
│  ‹ Volver             AJUSTES                     Guardado ✓ │
│                                                              │
│ [Controles ✓]     [Juego]     [Sonido]  [Pantalla]  [Teclado] │
│ ┌─────────────────────────────────┬────────────────────────┐ │
│ │   Distribución                  │   Vista previa del     │ │
│ │ [Gestos] [Cruceta] [Clásico]    │   mando seleccionado   │ │
│ │                                 │   (no mueve a Diego)  │ │
│ │ Intercambiar manos       [ NO ] │                        │ │
│ │ Tamaño / sensibilidad  100 %    │   Movimiento  Acción   │ │
│ │       ───────●─────             │     ← → ↑ ↓   Salto    │ │
│ │ Controles en Windows     [ SÍ ] │                        │ │
│ └─────────────────────────────────┴────────────────────────┘ │
│    [? Guía de controles]                  Super Diego · 0.45  │
└──────────────────────────────────────────────────────────────┘
```

Wireframe de navegación, no arte final. No utilizar estos caracteres o una recreación literal en el juego. La vista del mando será gráfica e ilustrada, sin miniatura del actor deformada. El estado Guardado se muestra brevemente solo si el almacenamiento confirmó éxito; se omite si no hubo cambio.

## 3. Inventario funcional y estados por pestaña

| Pestaña | Control visible y comportamiento |
|---|---|
| **Controles** | Selector gráfico de 3 distribuciones (Gestos separados, Cruceta, Gestos anteriores), intercambio de manos, tamaño/recorrido 80–140% con pasos de 10%, mostrar controles en Windows, esquema visual que cambia al instante. Ayuda con salto/brazada y acción diferenciados. |
| **Juego** | Carrera automática al mantener dirección, Salto completo (explicar que el ajuste se aplica a teclado/mando o cruceta según el comportamiento real, sin prometer efectos de gesto que no existan). Dos tarjetas grandes con icono y breve descripción. |
| **Sonido** | Música 0–100%, pasos de 5%, lectura numérica, botones menos/más y Silenciar/Restaurar que no confundan volumen 0 con volumen máximo. El valor cero es silencio real. No añadir controles de efectos, voces o música que no tengan implementación. |
| **Pantalla** | Movimiento reducido (menús y elementos que ya respetan la opción): activado/desactivado con ejemplo visual estático cuando corresponda. Etiqueta accesible de alcance real. No añadir brillo ficticio, gráficos de calidad o FPS si no hay servicio que los soporte. |
| **Teclado** | Las ocho acciones reales: izquierda, derecha, subir por liana, salto, agacharse, coger/lanzar, correr, pausa. Cuadrícula de 2 columnas × 4 filas de tarjetas con acción y tecla(s) actual(es); Restablecer teclas exclusivamente. Pulsar una tarjeta abre captura de tecla dedicada y cancelable, no un teclado del sistema que tape el menú. |

La denominación **Gestos anteriores** evita confundir la cruceta con los gestos heredados. En el control de selección puede usarse «Clásico» como texto corto si su nombre accesible y la descripción explican el significado.

### 3.1 Representación exacta de preferencias existentes

| Clave del servicio | Regla |
|---|---|
| `classic_touch`, `legacy_touch_zones` | Gestos separados = verdadero/falso; gestos anteriores = verdadero/verdadero; cruceta = falso. Conserva el valor latente de legado si se activa cruceta; los dos modos gestuales escriben ambos valores coherentemente y juntos. No migrar automáticamente a un modo diferente. |
| `left_handed` | Intercambia exclusivamente las zonas reales y su vista previa. |
| `show_touch` | Solo da la opción de mostrar/ocultar donde el servicio lo permite. Android con pantalla táctil lo muestra como «Controles táctiles activos» y explica el estado; no ofrecer un interruptor engañoso. |
| `gesture_scale` | Se mantiene en 0.8–1.4; presentar 80–140%, actualizar al arrastrar, guardar al terminar / paso discreto; no modificar física. |
| `automatic_run`, `full_jump` | Conservar sus valores y los efectos actuales. No cambiar las dinámicas de los mundos, el doble salto o el impulso submarino. |
| `music_volume` | Conservar 0.0–1.0, actualizar el bus existente en tiempo real cuando haya música. No arrancar una canción para la vista previa; no cambiar melodías. Si Silenciar/Restaurar se añade, guardar 0 y recuperar el último volumen positivo de la sesión o un valor explícito claro si el usuario ya estaba a 0; el deslizador siempre funciona. |
| `menu_reduced_motion` | Conservar, aplicar también desde la pausa. El botón de portada actual pasa a la misma pantalla. |
| `show_gesture_hints` | Conservar en el archivo para compatibilidad. Verificar consumidores antes de exponerlo; la mera existencia del campo no justifica un nuevo interruptor. No reintroducir ayudas automáticas. |
| `keys`, `touch_layout_revision`, `button_scale` antiguo | Respetar migración, métodos de reasignación, valores y eventos de mando. Restaurar teclas vuelve a los valores definidos por el proyecto, no a las preferencias de otro perfil ni a una instantánea ya reasignada. |

No borrar claves desconocidas de configuración. No trasladar preferencias al archivo de progreso ni tocar recompensas, llaves, faroles, desbloqueos, puertas, estadísticas o tiempos. Mantener identificador Android y ubicación de datos. No hay «restablecer partida».

### 3.2 Reasignación y feedback

- Al seleccionar una acción, abrir una capa centrada con el nombre/tecla actual, «Pulsa una tecla» y Cancelar; Escape/Atrás cancela (sin salir de pausa o del juego).
- Mostrar conflicto de asignación en el lugar de captura; conservar ambas asignaciones anteriores hasta cambio válido. Ignorar repeticiones y entradas de mando como nueva tecla. El mando sigue mapeado sin alteraciones.
- Restablecer teclas muestra una confirmación corta de alcance exclusivo teclado; cancelar deja la configuración intacta. Tras guardar o cancelar, devolver foco a la tarjeta.
- Disponer de acceso directo a la información de controles: una infografía del modo seleccionado, tres gestos básicos visibles, ilustración del botón SALTO/BRAZADA, acción y dispositivo físico; detalles adicionales por páginas con Atrás, no por scroll.
- Mensaje de éxito discreto; error de escritura legible y opción de reintentar. No mostrar «Guardado» al fallar, aunque el servicio actual solo registre advertencias. Si se amplía la señal/resultado de `save()`, conservar compatibilidad con sus consumidores.

## 4. Dirección de arte

**Concepto: «El cuaderno de aventuras de Diego».** Pantalla gráfica moderna, no un formulario Android ni una ventana gris. Familia material de la portada V2 y la remasterización: azul noche/carbón esmeralda, placas de esmalte redondeadas, marcos finos de latón cálido, pequeños biseles y luz superior izquierda. Paleta de partida de `adventure_paper.gd`: fondo #14273D, botón #1D3950, borde #E4B66E, texto crema #FFF8DF, activo #215662, foco #FFF3A8; ajustar contraste mediante comprobación real. No convertir esto en un panel de madera recargado.

- Fondo oscuro opaco, con silueta atmosférica discreta de los ocho mundos o el mundo actual como guiño decorativo; texto siempre sobre superficie estable. No cargar ocho escenarios ni renderizar un segundo mundo. Si hay arte específico reutilizable, emplear una sola capa o atlas del juego; en pausa no se reanuda el escenario al cerrar ajustes.
- Jerarquía: encabezado con retorno claramente reconocible; texto «Ajustes» grande; cinco pestañas ilustradas, seleccionada con borde, marca breve y relieve, no solo color; contenido protagonista y footer ligero. Evitar demasiadas tarjetas anidadas, párrafos, texto de depuración o duplicar títulos.
- Iconos originales: mando/guante, bota, nota musical/altavoz, sol o pantalla, teclado; usar atlas remasterizados y `phase_picker_icon.gd` / `adventure_paper.gd` cuando sirvan; producir iconos nuevos cohesivos únicamente si faltan. Evitar emoji, texto como sustituto de iconos, figuras básicas como arte final y miniaturas estiradas. Texto incluso junto a iconos, reconocible para niños y accesible.
- Interruptores con «Sí/No» o «Activado/Desactivado», posición del pulgar y forma diferenciada. Deslizadores con carril contrastado, marca de valor y maneta grande. Estado normal, hover, pulsado, seleccionado, foco, desactivado y error con tratamiento coherente. No depender del color.
- Animación sutil 120–180 ms para pulsación/cambio de pestaña (fundido corto sin desplazamientos grandes); con movimiento reducido, cambio inmediato, sin paralaje ni partículas. Nada que retrase el toque. El diseño mantiene identidad al desactivar decoración o reducir movimiento.

## 5. Contrato responsive: cero scroll, de verdad

Godot 4.7.2 Compatibility; viewport base 1280×720, `canvas_items` y aspecto expand. Orientación actual apaisada; respetar insets Android y el tamaño disponible de escritorio. Los tamaños siguientes son una retícula de partida, no posiciones rígidas.

- Usar `Control` a rectángulo completo, contenedores adaptables, márgenes seguros extraídos con la transformación del viewport existente. Cabecera y pestañas fijas, cuerpo solo de la página visible, pie accesible. Nunca ubicar controles bajo notch/bordes gestuales.
- Retícula normal: márgenes 24–32 unidades lógicas, cabecera ~80, pestañas ~68, cuerpo ~470–500, pie ~52, separaciones 12–16. Tamaño de texto normal orientativo 22–26 lógico, títulos 30–38; no reducir hasta crear texto ilegible. Verificar escala de salida real, no confundir píxeles lógicos con dp.
- En pantallas compactas, utilizar encabezado y navegación combinados, icono/texto corto y cuerpo de dos columnas. Cada objetivo táctil efectivo al menos 48 dp cuando el dispositivo permita medirlo; en pruebas de escritorio compactas, registrar tamaño del hitbox en píxeles de salida y en lienzo (objetivo ≥44 px con separación). Priorizar blancos táctiles y tipografía frente a adorno. No reducir toda la interfaz con una transformación global para «hacerla caber».
- Cuando no caben cuatro filas de teclado con tamaño/legibilidad adecuados, dividir en dos páginas explícitas («Teclado 1/2», «2/2») con flechas y cuatro acciones por pantalla. Lo mismo para Controles si hace falta: página 1 distribución + vista previa, página 2 manos/tamaño/visibilidad. Paginación solo si la medida real lo exige. En esta excepción las otras pestañas siguen accesibles, la página es visible y Atrás nunca queda oculto. No realizar paginación con gesto de arrastre obligatorio.
- 1280×720, 1600×720, 1920×1080, 1024×768 y 640×360; añadir 800×360, 20:9 e insets asimétricos. En todos: sin desplazamiento vertical/horizontal, textos completos en español sin truncar valores, ningún elemento debajo de otro, foco dentro de safe area. Recalcular al redimensionar, conservar categoría y preferencia seleccionada sin guardar por error. En una ventana de escritorio menor al mínimo soportado, aplicar política de tamaño mínimo explícita, no clipping.
- Prohibido `ScrollContainer` en la nueva pantalla de ajustes y sus ayudas/captura de teclado, incluso si se oculta la barra o usa scroll interno. No sustituir por rueda, arrastre de lista ni recorte de contenido. Las áreas desplazables de colección/armario ya existentes quedan fuera del encargo.

## 6. Pausa y navegación: integridad del juego

Diseño de hub de pausa separado, con máximo 2×3 acciones (cuando las seis son pertinentes) y objetivo compacto. Si aparece «Siguiente aventura», sustituye una acción no pertinente o utiliza una página «Resultados» explícita sin ocultar datos; no abre una lista. Mantener todos los flujos existentes y nombres accesibles. Detalles de objetivos, ayuda Coral/lianas, arsenal y resultados pueden tener una pantalla de información propia, conservando el contenido útil y el contexto, no añadirse al árbol de ajustes. La fase y el objetivo deben ser legibles a primera vista, sin instrucciones de juego sobre el escenario.

- Al abrir ajustes, liberar contactos existentes mediante `touch.release_all()`, suspender controles físicos, consumir eventos de interfaz y mantener `get_tree().paused` cuando proceda. No lanzar, saltar o nadar detrás. La propia interfaz procesa mientras pausa.
- Mantener foco inicial (pestaña o primer ajuste), navegación Tab/flechas/teclado/mando, confirmación y retorno por botón B/Escape/Atrás Android. Capa de reasignación tiene prioridad sobre Atrás. Definir vecinos explícitos por retícula y devolver foco al control invocador. Ocultar pestañas no activas del recorrido de foco, no solo volverlas transparentes.
- Portada: conservar `_cover.set_suspended`, botones ocultos/no interactivos y restauración de foco; no reiniciar película ni destapar acciones durante la transición. Mantener película con sus ajustes de volumen y movimiento en su siguiente uso.
- Pausa: al cerrar ajustes sigue pausado; al continuar, restaurar estado mediante flujo existente, bloquear teclas que permanecían pulsadas hasta su liberación. Derrota, checkpoint, victoria y guardián conservan sus retornos válidos. Perder foco de aplicación no reinicia navegación ni fuerza avance.
- Prologue: no insertar un nuevo menú en una cinemática donde Atrás tiene otra semántica. Hereda ajustes almacenados; si ya ofrece acceso a configuración, reutiliza la pantalla común respetando navegación. No cambiar la historia de Tuti.

## 7. Implementación prevista (tras aprobación)

1. Sincronizar con origin/main; leer AGENTS.md y referencias. Capturar antes los accesos de portada, pausa viva, derrota y victoria. Medir marco y recortes, documentar inventario de iconos e inputs.
2. Crear componente `game/ui/menus/settings_screen.gd` (y escena/tema compartido si conviene), páginas con claves estables, API de entrada/salida y servicio `ControlSettings` inyectado. Una sola instancia de almacenamiento por host, no dos configuraciones en competencia. Reutilizar widgets de esmalte y atlas remaster.
3. Separar `practice.gd` (hub y preferencias), `main.gd` (objetivo, colección, resultados), `coral_level.gd` (guía contextual), `entrance.gd` (mismo componente) y revisar herencia de bosses, niveles y entrenamiento. Sustituir referencias a `_key_hint.get_parent()` y otros hijos posicionales por puntos de extensión semánticos. No arreglar UI rompiendo estado de partida. Establecer controles y nombres accesibles estables, revisando herramientas de captura y localizadores de tests previos.
4. Rediseñar activos gráficos necesarios, integrar estados UI, adaptar layouts y comprobar rutas de entrada y salida. No regenerar portada ni personajes si su arte es bueno.
5. Validar funcionalidad focal, accesibilidad, capturas comparables y guardados. Mantener workflow de APK rápido; pruebas completas de CI solo bajo orden expresa de Ramón, sin dispararlas por este documento. No alterar workflows para ocultar regresiones. No declarar 60 FPS sin medir.
6. Entregar spec, imágenes de antes/después, informe de resultados por tamaño, commit y APK con enlace GitHub. Revisar física/controles de juego solo para verificar que no cambian.

## 8. Criterios de aceptación verificables

| ID | Prueba exigida |
|---|---|
| UX-01 | Portada y pausa abren el mismo menú a pantalla completa; todas las categorías se alcanzan sin scroll; no hay `ScrollContainer` en el subtree, y la rueda/arrastre no desplazan su contenido. |
| UX-02 | Matriz de tamaños §5, safe areas simuladas, 5 pestañas y todas sus subpáginas: 100% de rectángulos esenciales dentro del área útil, sin colisión de texto/hitbox, con botón de vuelta siempre accesible. Capturas reales Compatibility de normal, 640×360, ultrapanorámico y 4:3. Inspección humana de imágenes, no solo coordenadas. |
| UX-03 | Cada modo de control y mano muestra y aplica la asignación real; probar simultaneidad de movimiento/acción/salto-brazada dentro de fase antes/después, Android y teclado/mando. Cambiar opciones no mueve a Diego bajo el menú. |
| UX-04 | Cambiar valores, salir y volver desde ambas entradas; reiniciar aplicación con perfil antiguo, `button_scale`, distribuciones, teclas y ajustes existentes. Mantener valores y datos de progreso idénticos salvo preferencias cambiadas. Error de escritura simulado no indica éxito ni borra guardado. |
| UX-05 | 0% música silencia; 5/60/100% se guardan y aplican al servicio; movimiento reducido deja transición estática y no altera ritmo de juego. Vista previa no añade audio ni altera nivel. |
| UX-06 | Reasignar las ocho acciones, rechazo de conflicto, cancelar, restaurar solo teclado. Eventos de mando intactos. Escape/Android Atrás desde captura vuelve a tarjeta; desde ajustes vuelve al origen, nunca directamente a juego. |
| UX-07 | Foco visible y coherente con teclado/mando; lector de pantalla (nombres de pestañas, estado de switches, valores, acciones), contraste objetivo 4.5:1 texto normal y 3:1 controles/estados, comprobación en escala de grises. Revisar dispositivos reales aparte de emulación y no presentar ésta como prueba humana. |
| UX-08 | Pausa durante marcha, salto, buceo, Ramón montado, planeo, derrota, farol, victoria, guardián y colección: sin entradas fantasma ni pérdida de intento; acciones anteriores siguen presentes en sus contextos. |
| UX-09 | Comparación de tiempo de apertura/cierre, memoria, frames y atlas; sin cargar los mundos a la vez ni recursos ajenos. Abrir/cerrar 20 veces y verificar ausencia de nodos, señales o tweens acumulados. Documentar resolución/equipo/método. |
| UX-10 | Reutilizar/prorrogar `test_player.gd`, `test_adventure_paper_layout.gd`, `test_title_v2.gd`, `test_entrance.gd` y pruebas de controles/guardado; crear regresión focal `test_settings_screen_layout.gd`, `test_settings_navigation.gd`, `test_settings_persistence.gd`. Capturas nuevas en `docs/pruebas/ajustes-v1/`. Verificación de APK instalable y firma sin afirmar que se ejecutó suite completa ni prueba física si no se hizo. |

**Definición de terminado:** visualmente pertenece a Super Diego, no a un menú administrativo; no hay scroll en ningún ajuste; todos los ajustes anteriores son accesibles desde los dos orígenes, la partida y los controles permanecen intactos, la interfaz responde en tamaños pequeños y el resultado se demuestra con capturas y pruebas. Si algo no se puede comprobar, documentarlo como pendiente. Esta spec no cambia por sí sola el APK.
