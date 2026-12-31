# Originales de los faroles · prólogo V4

La portilla, el reflector, el resguardo y el nudo son cuatro encargos de ilustración raster originales generados el 31-12-2026 para este proyecto. La única referencia de imagen para la portilla fue el primer farol ya aprobado de Bosque, tomado del atlas propio `game/assets/textures/environments/campaign/markers/faroles_v002.webp` (primera celda 192 × 220). Los demás encargos comparten la dirección escrita y los materiales del Bosque; no se usó arte de otros juegos, fotos, fuentes de red ni hojas de terceros. Herramienta: generación nativa de imágenes; los ficheros de instrucciones, maestros y SHA-256 se conservan aquí. No se asigna al generador una versión de modelo que su resultado no identifica.

| Hoja maestra PNG con transparencia real | Tamaño | Piezas conservadas |
| --- | ---: | --- |
| [Portilla](masters/portilla.png) · [encargo](portilla_prompt.txt) | 1774 × 887 | El mismo tronco de raíces bajas; puerta cerrada / abierta hacia la derecha, mecha apagada. |
| [Reflector](masters/reflector.png) · [encargo](reflector_prompt.txt) | 2172 × 724 | Soporte en madera, plato de latón con eje y pedal de madera con bisagra deprimible. |
| [Resguardo](masters/resguardo.png) · [encargo](resguardo_prompt.txt) | 1536 × 1024 | Farol de cobre y cristal sobre raíz y piedra; pantalla de esmalte con remache independiente. |
| [Cinta y llama](masters/cinta.png) · [encargo](cinta_prompt.txt) | 1774 × 887 | Nudo pequeño, dos tiras desiguales (marfil y siena); llama separada de la mecha. |

**Preparación:** cada fuente conserva su alfa sin recorte por croma. [prepare.py](prepare.py) extrae las piezas, remuestrea una sola vez en alfa premultiplicado con escala uniforme, fija los pivotes y escribe nueve WebP sin pérdida en `game/assets/textures/story/faroles_v4/`. Solo el nudo se gira 17° para que cuelgue del mismo punto con las puntas separadas. [atlas.json](atlas.json) registra caja fuente, eje, rotación, escala, apoyos y SHA por recurso. Los nueve WebP de producción pesan en total 192.222 bytes; no se introducen spritesheets del tamaño de los maestros en el juego. La carpeta `art/` tiene `.gdignore` y los dos presets de exportación excluyen `art/*` y `docs/*`.

**Aceptación visual:** [medidas y capturas reales](../../../docs/pruebas/prologo-faroles-v4/arte/RESULTADOS.md). Para repetir la preparación, desde la raíz:

```sh
python3 art/mechanisms/prologo_faroles_v4/prepare.py
python3 art/mechanisms/prologo_faroles_v4/verify.py
python3 art/mechanisms/prologo_faroles_v4/sheets.py
```

Requisitos de autoría: Python con Pillow (WebP), NumPy y SciPy para las pruebas. No se usan en tiempo de ejecución. La prueba opcional con fotogramas reales se describe en el informe enlazado; los archivos de prueba y rótulos de las láminas tampoco se empaquetan.
