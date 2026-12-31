# Super Diego · El farol de Tuti (portada V3)

> La [V4 aprobada](../gameplay/prologo-y-portada-faroles-tuti-v4.md) añade el subtítulo editorial «y los faroles de Tuti» a la marca aprobada. El resto de la composición y contratos continúa vigente.

**Elección confirmada:** concepto 3 «El farol de Tuti». Base `2eae7271f544824d3a19d71b897fbda2a21fccfd`, PR 26. Continúa [V2](portada-super-diego-v2.md) y [remasterización](../../PROMPT_REMASTER_DEFINITIVA.md). La V2 utiliza una vista recortada del mapa y terreno/actores de juego; esta revisión requiere arte específico de portada. La marca 3D multicolor y distribución ya aprobadas se conservan. Se publica exclusivamente en la rama de revisión gráfica.

## Composición

Una sola ilustración original panorámica de ocho biomas que se enlazan naturalmente en una geografía de aventura: copas y raíces, costa turquesa, ruinas de arenisca, glaciar, veta geoda, manglar, islas y cascadas aéreas, volcán lejano. No usar la maqueta de mapa como paisaje, ni dividir en ocho tarjetas. Cielo, paisaje, promontorio vegetal con sendero, recuerdo luminoso de Tuti y los dos actores son recursos independientes. Diego, pequeño explorador con farol en mano, protagoniza en la cresta del promontorio; rostro y ropa auténticos. Ramón es su compañero humano, bearded explorer, no dinosaurio; Tuti es memoria afectuosa, no aparición fúnebre. El farol guía visualmente el camino por el paisaje. Luz dorada superior izquierda, jerarquía clara de planos, formas naturales y sombras conectadas al apoyo. El paisaje se compone para 16:9, 20:9, 4:3 y zona compacta. El logo no tapa caras ni se incrusta en imagen. JUGAR grande abajo; historia y ajustes pequeños, foco y toque de 48px mínimo.

## Movimiento y entrada

Bucle continuo de **16 s** con cámara lenta (sin cortes), capas originales separadas y desplazamiento discreto. Diego alterna poses coherentes de impulso, llegada y alzar la luz. El farol se pinta junto a la mano en cada pose válida (sin un sprite flotante de objeto). Ramón acompaña con gestos y apoyo independiente. Los fotogramas de pose deben conservar ropa, anatomía, escala y raíces; sin estirar al personaje entero para fingir extremidades. Sombra en suelo, no pegada a pies durante saltos. El recuerdo, halo y nubes se mueven poco y sin destellos. El ciclo se congela completamente con reducción de movimiento, durante ajustes y al abrir mapa, historia o escenas. No preparar animación ni vídeo de manera que bloquee botones.

Conservar película durante carga fría, saltar/retorno, historia bajo demanda, mapa, selector 24 aventuras y 8 guardianes desbloqueados, prólogo opcional y repetición/medallas. Unificar acabado cromático y jerarquía visual de menú y mapa, sin convertir paisaje de portada en mapa jugable. Fases: imagen y nombre predominantes, insignias discretas; navegación, retorno y guardados intactos. Nada nuevo en niveles, personajes jugables o música.

## Aceptación y pruebas

Capturas base y después de portada completa, mapa y selector, a 1280×720, 640×360, 20:9 y 4:3; ciclos en varios instantes, lectura en gris y movimiento reducido. Revisar manos/farol, contactos y sombras. Verificar inicio y navegación real con tacto, foco, historial, reproducción/salto de película, ajustes y preferencia persistida; asegurar acceso a 8 mundos y 24 fases. Verificar paquete exportable y rutas de recursos. Registrar llamadas de dibujo y tiempo real si el entorno permite ventanas GL; no confundir simulación fija y rendimiento Android. Documentar origen y prompts de arte, sin imágenes ajenas; comprobar alfa verdadero. Si ImageGen rechaza un recurso, no afirmar que quedó producido. El dispositivo físico permanece pendiente hasta que pueda probarse.

## Implementación verificada

[Resultados y capturas reales](../../pruebas/portada-farol-v3/RESULTADOS.md). Seis recursos raster originales generados, incluido un segundo intento de Diego para corregir continuidad de mano/farol. 103/103 comprobaciones propias; se mantiene además el contrato V2 anterior (116/116). No se presenta la animación como película o como prueba de FPS de un móvil físico.
