# Fauna V9 · Contraste en los ocho mundos — 25/12/2026

Base de auditoría: main remoto `f785d054773daaec4f02e76682ff2a8e1de8cc41`, mismo árbol que el checkout local de control. Petición: distinguir a los enemigos de sus fondos. **Solo arte/material:** no se cambia velocidad de persecución, carga, altura, sensores, ataque, plataformas, entradas, dificultad ni progresión.

## Qué se ha integrado

- 46 perfiles auditados y presentes en las 24 aventuras (958 apariciones): 40 familias, escarabajo de Ruinas, Nimbón y cuatro depredadores de Coral. 44 perfiles de material corregidos; **Dunizco y el escarabajo conservan el material anterior** porque el contraste original en sus galerías era más alto. No se repinta por sistema una criatura que ya resulta legible.
- El raster ya ilustrado y su volumen se conservan. Se calibran dos bandas cromáticas suaves por criatura sobre tono, saturación y valor, para distinguir pigmentos del cuerpo, placas, alas y acentos. Reposo/gesto/ataque comparten la misma paleta. Ejemplos: Lengüín pistacho/ciruela; Rayaleta petróleo/melocotón; Pilastrón pizarra; Geodín jade; Giravela vela carmín; Forjillo esmalte turquesa; Nimbón azul y Paracaidita rosa. La morena conserva su cuerpo amarillo verdoso por su legibilidad.
- La arista de material modula el borde interior y la luz que recibe la ilustración, con intensidad específica para fondos claros y oscuros. No añade píxeles, zonas dañinas, indicadores de detección, halo activado en combate ni advertencias de trayectoria. Se iteró hasta suavizar el aspecto en Cielo y recuperar el dorsal claro de Patifilo, Turbiona y Rayaleta.
- El [catálogo de materiales](../../../game/features/enemies/fauna/enemy_palette.gd) es explícito. El actor selecciona una sola vez el perfil en la aventura. Galería, entrenamiento y ocho guardianes no reciben el ajuste. No se incorporan ilustraciones nuevas ni se sustituyen los atlas canónicos.
- La malla visual existente no cambia. El fragment shader añade únicamente las dos máscaras y cuatro lecturas locales de alfa por fragmento de fauna corregida, limitadas a la celda original; no usa textura de pantalla ni multiplica draw passes. Los depredadores tienen una capa de raster separada de roca y efectos, con las mismas articulaciones y reloj existentes.

## Método y resultados visuales

[Inventario y coordenadas](inventario.json) · [Mediciones CSV: 184 composiciones](contraste.csv) · [Guion Godot](../../../tools/tests/capture_fauna_palette_v9.gd) · [Medidor](../../../tools/qa/fauna_palette_v9/measure_contrast.py).

Godot 4.7.2 Compatibility / OpenGL 4.5 Mesa llvmpipe en pantalla virtual; resoluciones físicas 1280×720 y 640×360. Se cargan las 24 escenas desde el catálogo real y se cuentan instancias/perfiles. Se inspecciona una plaza real por perfil. En cada plaza se congela la escena y se centra la cámara de diagnóstico, manteniendo el encuadre y paralaje del bioma. Se comparan reposo y preparación con la misma pose, posición y fondo. Solo se conmuta el material del sujeto (el resto de actores permanece igual), luego se retira su dibujo para tomar el fondo sin él. Un SubViewport transparente proyecta la misma malla o geometría deformada con la misma transformación; proporciona la máscara alfa real, no un rectángulo inferido por color. Se registran posiciones, recortes y recuentos en JSON.

Medición en espacio sRGB linealizado: píxeles opacos (alfa ≥ .85) cercanos al contorno (3 px normal/2 compacto); relación de luminancias con el fondo exacto. "Efectivo" admite una pareja de arista clara/oscura dentro de 5×5 px normal/3×3 compacto si esa pareja tiene relación ≥3:1 y al menos uno de sus miembros tiene ≥3:1 con el mismo fondo. No se mide el contraste de ojos diminutos, UI ni anillos externos; valores son medias de composiciones, no una certificación. Las tasas de comparación son sobre 92 composiciones por resolución. Las ocho muestras de las dos criaturas conservadas se repitieron aparte y se sustituyen por esas capturas/puntos en el inventario; base y candidata son píxel a píxel idénticos.

| Indicador | Normal base → V9 | Compacto base → V9 |
|---|---:|---:|
| Fracción media de borde directo ≥3:1 | 23,7% → **36,0%** | 24,4% → **35,4%** |
| Fracción media de contraste efectivo | 55,9% → **73,2%** | 48,0% → **66,3%** |
| Composiciones con ≥80% de borde efectivo | 10/92 → **34/92** | 7/92 → **23/92** |
| Diferencia de contraste efectivo >0,5 pts | 82 mejoran, 4 iguales, 6 bajan | 79 mejoran, 6 iguales, 7 bajan |
| Media de las medianas de relación directa | 2,06 → 2,52 | 2,08 → 2,48 |

El umbral interno V9-C2 todavía no es universal. En particular Cascarisco, Resonajo y ciertas poses de Prismaleta o Pinzamarea mantienen contraste parcial; el tiburón tiene ligera regresión en las dos muestras compactas. Mantener el acabado de los raster y evitar una arista negra invasiva ha tenido prioridad frente a forzar cifras. No declarar contraste certificado. Es una mejora de lectura, no una conclusión sobre todos los fotogramas de las rutas.

### Comparativas a tamaño real

Los paneles contienen los recortes sin ampliar de las 46 criaturas (dos estados, A/B). Las etiquetas son de la evidencia, no del juego.

- [Color normal](normal-color.webp) · [Gris normal](normal-gris.webp)
- [Color compacto](compact-color.webp) · [Gris compacto](compact-gris.webp)
- [Simulación protanopia compacta](compact-protanopia.webp) · [Simulación deuteranopia compacta](compact-deuteranopia.webp)

Se inspeccionaron color, gris y compactos; se adjuntan aproximaciones de deficiencia cromática (matriz de transformación sobre RGB lineal) como muestras adicionales. No se hizo evaluación humana con niños.

## Controles funcionales focales y límites

- Auditoría GL completa antes de preservar las dos paletas: 1051/1051 en cada resolución, 276 capturas por resolución (A/B/fondo, además de máscara alfa). Inventario final de 958 actores y 46 perfiles en ambas.
- Repetición posterior Ruinas, las dos paletas preservadas: 100/100 en cada resolución, ocho comparaciones A/B idénticas SHA256. El conjunto final de métricas usa esas ocho muestras repetidas.
- `test_fauna_acting.gd`: 621/621 comprobaciones en la última versión de la malla, gesto, pivotes, UV, vuelta al reposo y movimiento reducido.
- `test_coral_v9_predator_combat.gd` a 60 FPS fijos: 49/51, dos fallos **idénticos** reproducidos en el checkout base sin cambios (la salida del tiburón por límite de agua no pierde visión y la huida normal no conserva el corazón restante). No se tocó la física.
- Advertencias de entorno GL: el driver software no admite modificar VSync y Godot no crea su caché de shaders en la ruta aislada; no hubo errores de compilación de shader ni fallos del guion. No se interpreta `--fixed-fps` como medición de rendimiento.
- Sin pruebas completas de CI, sin jugar cada ruta desde su entrada ni afirmar estabilidad de FPS o consumo eléctrico en Android. Se inventariaron todas las plazas, pero la captura usa una muestra por perfil y no todas las tallas, rutas alternativas o posiciones. Falta prueba de teléfono físico, resolución ultrapanorámica/4:3 y un benchmark comparativo real de GPU/memoria/APK. La parte de persecución de la spec sigue pendiente.

## Integración conjunta

La corrección se integró con el [fondo continuo del Bosque](../bosque-fondo-continuo/RESULTADOS.md). Exportación Android ZIP desde el árbol limpio de archivos versionados; 1.201 archivos runtime comparados sin diferencias, shaders y controlador de campaña presentes. Montado el paquete en directorio vacío con perfil aislado: **233/233 comprobaciones de arranque de las 32 escenas**, sin errores de ejecución. No equivale a una instalación ni prueba gráfica/física del teléfono.
