# Entrada V3 · mapa y selector de fases

Base exacta `2eae7271f544824d3a19d71b897fbda2a21fccfd` (APK #493). Auditoría en Godot 4.7.2, renderer Compatibility llvmpipe, no teléfono físico.

Capturas reproducibles con `tools/tests/capture_entry_flow_v3.gd` (ruta de salida como argumento).

[Comparativa lógica 640×360](comparativa-640.webp) · [Comparativa 1280×720](comparativa-1280.webp).

- Antes, a 640×360 los rótulos de las ocho islas se solapaban y el control de movimiento tapaba el encabezado. La parte inferior del selector estaba oculta por scroll y el nombre de fase se cortaba.
- Reflujo específico de mapa: cabecera y prólogo en filas propias, ocho tarjetas con recorte proporcional de ilustración por bioma, fondo oscuro esmaltado oro, nombre completo medido, blancos táctiles independientes y orientación serpenteante 1–8. Progreso con engastes; la corona disponible no se presenta como un candado.
- Selector: cuatro tarjetas con imagen y nombre predominantes, guardián con borde oro y foco visible; reflujo en columna 2×2, sin scroll obligatorio en tamaños de referencia. Conserva insignias de medalla, contrarreloj y retorno. Estado de carga/error accesible.
- Se mantienen los identificadores, ocho mundos y 24 fases + ocho guardianes abiertos, prólogo opcional, guardados, navegación y señalización Android.
- Pruebas independientes a 640×360 lógicos, 1280×720, 1440×648 y 1024×768: 910/910 verificaciones; cada tarjeta y su ilustración dentro de la pantalla y el contenedor, rótulos medidos y no truncados, blancos 48px mínimo, sin intersecciones, sin desplazamiento obligatorio, perfil efímero con contrarreloj y desenlace.
- Regresiones del flujo: entrada 3935/3935, tarjetas 169/169, película 21/21, navegación de ajustes 491/491. El selector histórico tenía tres fallos porque intentaba dar foco a un botón oculto de movimiento de mapa al volver a portada; el nuevo ensayo navega con Shift+Tab desde JUGAR hasta Historia y de vuelta con Tab, comprobando foco real visible y sin modificar las reglas, 164/164.
- Pendiente verificar la integración final de portada y los recursos en el paquete remoto; no se repite el Action completo histórico salvo petición explícita.
