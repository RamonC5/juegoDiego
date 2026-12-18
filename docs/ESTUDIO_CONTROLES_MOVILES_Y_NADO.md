# Estudio de los controles móviles y el nado de Super Diego

Fecha: 18 de diciembre de 2026. Base observada: campaña 0.24.0, revisión `e6931fe`.
Estudio de documentación y código previo a la decisión, no una encuesta ni una partida medida con niños.

## Qué enseñan otros juegos

| Referencia primaria | Qué hace | Decisión para Super Diego |
| --- | --- | --- |
| [Guía de Donkey Kong Country: Tropical Freeze, Nintendo](https://www.nintendo.com/eu/media/downloads/games_8/quick_start_guide/QuickStartGuide_WiiU_DonkeyKongCountryTropicalFreeze_EN.pdf#page=2) | La palanca se usa para la dirección en el agua y el impulso tiene acción propia. | Separar dirección y brazada. No trasladar un conjunto de varios botones a una pantalla pequeña. |
| [Super Mario Run, Nintendo](https://www.nintendo.com/en-gb/Games/Smart-device-games/Super-Mario-Run-1140496.html) | El personaje corre por su cuenta y se salta con un dedo. | Conservar el salto de un toque. No imponer avance automático: las llaves, desvíos y balsas necesitan parar y retroceder. |
| [Controles de Celeste, sus autores](https://maddymakesgamesinc.itch.io/celeste) y [notas de versión oficiales](https://www.celestegame.com/changelog.html) | Pocas acciones; se conserva un margen para saltar tras dejar el borde. | Diego ya tiene un margen de 120 ms al dejar el borde y una reserva de salto de 140 ms. No cambiarlos para arreglar un problema de gesto. |
| [Gestos de Godot](https://docs.godotengine.org/en/stable/classes/class_inputeventscreendrag.html) | La posición del toque se expresa en el lienzo; el desplazamiento físico sin escalar usa un espacio distinto. | Calcular el alcance como proporción del área segura en un solo sistema de coordenadas. Comprobar teléfono ancho y tableta 4:3 sin equiparar píxeles lógicos a dp. |

## Diagnóstico antes de cambiar el código

- Bajo el agua, el pulgar de movimiento pasa por los mismos modos excluyentes de tierra. La acción vertical normalmente es binaria y puede confundirse con trepar o agacharse. El agua tiene aceleración independiente por eje, pero el gesto no se representa como una dirección continua.
- El dibujo reutiliza caída y salto casi erguidos. Se inclina como máximo unos 16°, según velocidad vertical, sin orientar la cabeza al avance horizontal. Rotar directamente el cuerpo físico movería sensores, apoyos y contactos; cambiar solo la presentación evita ese efecto.
- En tierra, el mismo umbral compite por marcha, agachado, trepa y toque corto de objeto. La sensibilidad es configurable y las mitades se pueden intercambiar. El objetivo es que un movimiento corto sea más fácil de controlar y que invertir la marcha no obligue a levantar el dedo; conservar la diferencia entre tocar y arrastrar, también con varios dedos.

Reproducción previa con eventos táctiles de Godot, lienzo lógico 1280 × 720 y sensibilidad por defecto: un arrastre (41, 28) dio eje horizontal 0,00 y activó agachado; (41, 0) dio eje 0,58 sin agacharse; (4, 36) activó agachado, como se esperaba. Son píxeles lógicos y no una medición en mano del jugador.

## Decisión y criterios de aceptación

1. **Agua:** un arrastre flotante con el pulgar de movimiento produce dos componentes simultáneos, incluidas diagonales, con tope radial para no correr más en diagonal. El otro pulgar mantiene el toque de impulso hacia arriba; al soltar la dirección Diego flota. La corriente se mantiene y no se añade límite de aire.
2. **Cuerpo:** al avanzar a izquierda o derecha Diego se muestra horizontal, con cabeza hacia donde va; al bucear o subir, gira en esa dirección. Transición corta por el ángulo más cercano, reflejo coherente de izquierda/derecha y sin saltos bruscos al salir. Giro solo visual: no cambian la cápsula, los contactos, la recogida de llaves ni los faroles.
3. **Tierra:** conservar mitades y reasignación, un toque para salto y otro toque para el segundo. Afinar arrastres cortos, frenado/inversión y separación entre el arrastre diagonal y la orden vertical. No añadir botones fijos ni modificar geometría, velocidades máximas o físicas de salto. El modo de una sola mano con movimiento automático se descarta para esta revisión.
4. **Pruebas:** entrada desde la balsa y desde el canal, apuntar en ocho direcciones, pausas, manos invertidas, soltar y volver a tomar un contacto, reserva de salto, lianas, agacharse, recoger/lanzar y regreso por la orilla. Separar pruebas del motor, emulador y teléfono real. Para medir facilidad, observar si un jugador encuentra sin ayuda cómo bajar, tomar la llave y volver a la superficie.

Véase también la [ficha de buceo](dinamicas/buceo_de_coral.json).

## Comprobación después del cambio

En la misma simulación, (41, 28) dio eje 0,64 sin agacharse; (41, 0) dio eje 0,64 sin agacharse; (4, 36) mantuvo el agachado. El tope sigue siendo 1,00. Las pruebas en canal comprueban que se puede dirigir con el contacto que ya estaba pulsado sobre la balsa, nadar en diagonal, recoger la llave, usar la otra mano para ascender y volver a tierra, con y sin mitades invertidas. Esto verifica respuesta del motor; no mide comodidad en un teléfono ni resultados del público objetivo.
