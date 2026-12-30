# Cumbres de Hielo · acabado de la cara glaciar

**Base comparada:** `6e47095` (APK #490). En 4-1/4-2/4-3, una sola celda cuadrada se estiraba a todo el ancho y la altura de cada apoyo. En las imágenes de las escenas se veía una barra de metal azul, incluso al doblarse en la cubeta de Ventisquín. El techo ilustrado de la aguja, las nieves mates, la gruta y el transbordador ya tenían su propio arte. No se sustituyen. La [pintura original](../../../art/levels/cumbres_de_hielo/estratos_glaciares_v003.md), recortada a escala constante dentro de la sección real del hielo, muestra bolsas de aire y capas de hielo que distinguen el pie del corte. La línea de apoyo y los avisos conservan su propio plano.

| Lugar | Intervención y límite |
| --- | --- |
| 4-1 | El frente del peralte y las pistas expone las vetas sin estirarlas en subida. La nieve de frenado sigue siendo opaca y la velocidad sigue siendo física. |
| 4-2 | El camino y las pequeñas recepciones bajo las agujas comparten el material, no la señal de peligro; se conservan el techo ilustrado, goteo, sombra y caída. |
| 4-3 | Las cornisas siguen retirándose con su cuerpo y el brillo no tapa la fisura oscura dinámica. No se cambia el transbordador V2. |
| Ventisquín | La cara curva de su pista usa la nueva pintura, tangente al apoyo real; la nieve protege los laterales y las señales de velocidad permanecen visibles. Sin cambios en jefe, vida o combate. |

**Comparar imágenes:** [mismo encuadre antes/después, cuatro escenas](comparativa.webp) · [compacto, mismos encuadres en escala de grises](compacto-gris.webp). Capturas del renderizador Compatibility de Godot 4.7.2, Mesa llvmpipe en Linux. En la revisión se abrieron 4-1, 4-2, 4-3 y la arena de Ventisquín; capturas editoriales en 1280 × 720 y 640 × 360 (19 por tamaño). Cada pareja mantiene el mismo recorte; la galería en gris conserva píxeles 1:1 de 640 × 360. Las capturas son de inspección posicional, no partidas ni una certificación de contraste.

## Comprobaciones reproducibles

Desde la raíz, con la versión declarada en `.godot-version` y el proyecto importado:

```sh
godot --headless --path . --script res://tools/tests/test_ice_strata_v3.gd
godot --headless --path . --fixed-fps 60 --script res://tools/tests/test_ice_forks_v7.gd -- --ticks=60
godot --headless --path . --fixed-fps 30 --script res://tools/tests/test_ice_forks_v7.gd -- --ticks=30 --compact --mirror
godot --headless --path . --fixed-fps 60 --script res://tools/tests/test_ice_high_pass_v8.gd -- --ticks=60
godot --headless --path . --fixed-fps 30 --script res://tools/tests/test_ice_high_pass_v8.gd -- --ticks=30 --compact --mirror
godot --headless --path . --fixed-fps 60 --script res://tools/tests/test_ice_mechanics_acceptance.gd
godot --headless --path . --fixed-fps 60 --script res://tools/tests/test_early_guardian_revision.gd
godot --headless --path . --fixed-fps 30 --script res://tools/tests/test_early_guardian_revision.gd -- --physics30 --compact --mirror
```

- **Arte: 25/25.** Un solo recurso para los sectores activos, no se precarga desde clases comunes, se libera al salir; filtro/mipmaps importados, proporción en los dos ejes, continuidad de coordenadas entre sectores, estabilidad al mover el apoyo, tres fases, cubeta a y=643 y bancos a y=600. Se comprueba la geometría por separado.
- **Desvíos: 46/46 a 60 Hz + 46/46 a 30 Hz (compacto, espejo).** Con fauna aislada, se prueban los dos caminos de cada desvío, fractura y recuperación del soporte y el censo de llaves, faroles y nieves.
- **Paso alto con fauna activa: 41/41 a 60 Hz + 41/41 a 30 Hz (compacto, espejo).** Reencuentro de las dos rutas, aguja, fractura y fauna independiente. No es una campaña completa jugada por una persona.
- **Mecánicas reales 37/37; guardianes medios 41/41 a 60 Hz + 41/41 a 30 Hz (compacto, espejo).** Peraltes/impulso/estela, fractura, transporte y combate de las arenas 3–5, incluida la victoria de Ventisquín. No se cuentan todas esas pruebas como exclusivas de este jefe.
- Un WebP de **45.988 bytes** en el juego. La imagen maestra sin pérdida está bajo `art/`, que se excluye de las exportaciones. Una sola malla de triángulos por perfil y muestreo compartido, sin luces o partículas dinámicas nuevas. No se midieron aquí FPS reales de móvil; las frecuencias de las pruebas son las de física.

**Fuera del cambio.** El fondo de montañas conserva sus elementos de paralaje anteriores. No se reivindica una ilustración nueva para la nieve, el carámbano, el transbordador, el guardián ni cada tramo de terreno debajo del material. No hay validación en teléfono real ni en Windows en esta revisión local.
