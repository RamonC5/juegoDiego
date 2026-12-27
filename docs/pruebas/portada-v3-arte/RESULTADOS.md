# Portada B · arte original de Diego (27/12/2026)

Base main `3a664365b8d544268f609254222f110437b9caf8` (APK #464). Ramón aprobó logo, distribución, botones y paisaje de B y pidió cambiar solo cómo aparece Diego. ImageGen pudo generar la nueva ilustración frontal tras el límite anterior. [Originales y prompts exactos](../../../art/characters/diego/portada-v3/prompts.md).

- Cuatro poses nuevas: salto con perspectiva frontal 3/4, caída, recepción y saludo. Farol integrado anatómicamente en la mano en todas las poses, identidad y vestuario de Diego conservados. Atlas RGBA 1280×1664, cuatro celdas 640×832, mínimo 13 px de margen real, raíz (320,810). La colocación mantiene escala 0.45 de la altura segura y el arco anterior; el reloj de portada, la carrera articulada de Ramón, fondo, Tuti, poste, controles, logo y película no cambian. Sin reemplazar el atlas jugable. La animación editorial usa cuatro poses discretas, no se afirma interpolación anatómica de todos los miembros entre cuadros.
- Validación del atlas `validate_sprite.py` correcta; 116/116 en `test_title_v2.gd` a 30 y 60 Hz (4 tamaños y 961 muestras por ciclo por tamaño); 112/112 en `test_title_v3_art.gd` a 30 y 60 Hz (celda, raíz, escala, logo, botones, núcleos de caja y aterrizaje). Se revisaron las siluetas reales también a 4:3 (cajas tienen alfa vacío, no son contornos). Render real Godot Compatibility Mesa llvmpipe con Xvfb a 1280×720, 640×360, 1440×648 y 1024×768; cuatro poses y movimiento reducido. 141 llamadas de dibujo observadas antes y después, no medición de rendimiento Android. No suite completa ni teléfono físico.

## Comparativas a reloj de escena 0,45 s
- Normal: [Antes](antes-1280.webp) · [Después](despues-1280.webp).
- Compacto: [Antes](antes-640.webp) · [Después](despues-640.webp).
- [Caída](caida.webp) · [Aterrizaje](aterrizaje.webp) · [Saludo](saludo.webp).
- [Movimiento reducido](reducido-640.webp) · [Aterrizaje 4:3](aterrizaje-4-3.webp) · [Panorámico](panoramico.webp).

La variante queda como candidata, no se declara aprobada por el usuario ni probada físicamente en Android.

## Paquete limpio
Exportación Android ZIP desde el árbol versionado, comparación de 1.203 archivos de ejecución sin diferencias; nueva textura importada y controlador de portada incluidos. Abierto en un directorio vacío con perfil aislado: 112/112 comprobaciones del nuevo arte y 233/233 del arranque básico de las 32 escenas, sin errores de ejecución. No equivale a una instalación en teléfono físico.
