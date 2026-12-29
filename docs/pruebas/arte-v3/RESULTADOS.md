# Remaster artístico V3 · verificación de los ocho mundos

Base exacta: main 6e47095b5706af7a739a6a823f9416bc7e41d9b0 (APK 490).
[Especificación previa](../../specs/arte/remaster-ocho-mundos-v3.md).
Rama candidata independiente, sin incorporar portada alternativa ni fusionar main/develop.

## Revisión por mundo

| Mundo | Cambios y evidencia | Pruebas focalizadas |
|---|---|---|
| Bosque Esmeralda | Copas, cortezas, lianas, soportes integrados en paisaje | 111/111 |
| Costa de Coral | Refugios y uniones naturales entre arena y roca | 482/482 |
| Ruinas del Sol | Galerías ilustradas, sedimentos y muros de pirámide | 277/277 |
| Cumbres de Hielo | Estratos glaciares, contacto y textura continua, incluido guardián | 318/318 |
| Cuevas de Cristal | Taller, soportes y dispositivos de resonancia originales | 52/52 GL, 52/52 headless, más regresiones |
| Pantano de Raíces | Balsas y raíces, tres familias visuales húmedas | 34/34 |
| Islas del Cielo | Manga de viento, rampa con apoyos reales, corrección del triángulo que ocultaba cielo | 32/32 compartidas con Volcán, más 184 corrientes y 27 Nimbón |
| Volcán de Obsidiana | Superficie de lava y escoria ilustradas, coherencia física | 160/160 lava, 86 puentes y 53 guardián |

Informes detallados:
- [Bosque y Pantano](../bosque-pantano-arte-v3/RESULTADOS.md)
- [Costa](../coral-arte-v3/RESULTADOS.md)
- [Ruinas](../ruinas-arte-v3/README.md)
- [Hielo](../hielo-arte-v3/RESULTADOS.md)
- [Cristal](../cristal/arte-v3.md)
- [Cielo y Volcán](../arte-cielo-volcan-v3/RESULTADOS.md)

## Comprobaciones transversales

- 152 escenas/posiciones comparadas antes y después a 1280×720 y otras 152 a 640×360: 304 pares de capturas reales de Godot. Revisión dirigida de los detalles además de las panorámicas. [Montaje de las 24 aventuras](24-aventuras.webp).
- Integridad física: 32/32 escenas, huella exacta de cuerpos, formas, transformaciones, llaves, faroles y objetivos respecto a la base. No se modifican los datos de las fases.
- Arranque limpio desde paquete exportado: 249/249 comprobaciones. Paquete local ~114 MB frente a ~109 MB de la base. Incluidos recursos importados y scripts nuevos.
- CI: comprobación estática de 16 operaciones de compilación/integridad y 68 validaciones explícitas; 22/22 preparación Android. Marcador de validación completa limitado a esta rama.
- Dos grupos históricos de Ruinas presentan los mismos 7/173 y 12/43 fallos en base y candidato; no se atribuyen a este cambio ni se ocultan.
- Lava: la aserción histórica de altura confundía 8-1 con 8-3. Se corrigió para comprobar el mínimo de cada fase y el valor físico real sin tocar la simulación; 160/160 tras la corrección.

Arte original, sin recursos de Nintendo. Las texturas se usan en elementos físicamente anclados; no se cambian controles, música, reglas, recompensas ni balance. Pendiente el Action remoto y la prueba humana en un teléfono Android real; no se certifican 60 FPS móviles.
