# Super Diego · Bifurcaciones de campaña (24/12/2026)

[Especificación de campaña](../../specs/gameplay/bifurcaciones-campana.md). Base main `a888b5cda98320cb51771cfc34748ab7e3c86765`; Islas del Cielo V9 ya se había publicado y queda intacto.

## Decisiones de recorrido

Siete implementaciones independientes y una integración común. 45 decisiones nuevas en las 21 aventuras revisadas, más las seis cámaras alternativas previas certificadas en Cristal: **51 bifurcaciones** registradas; cada fase tiene dos o tres decisiones de recorrido, cada una con dos itinerarios. Las nueve decisiones anteriores del Cielo no se cuentan dos veces.

| Mundo | Nuevas | Diferenciación | Evidencia |
|---|---:|---|---|
| 1 Bosque | 9 | Raíces y suelo vs. copas, ramas de rebote, lianas trepables | [Resultados](../bosque-bifurcaciones/RESULTADOS.md) |
| 2 Coral | 6 | Plataformas emergidas, pilares erosionados, barcas o buceo bajo relieve | [Resultados](../coral-bifurcaciones/RESULTADOS.md) |
| 3 Ruinas | 6 | Galerías y mecanismos históricos vs. azoteas/terrazas de pirámide | [Resultados](../ruinas-bifurcaciones/RESULTADOS.md) |
| 4 Hielo | 6 | Pista y valle vs. espolones con pendiente física y fractura | [Resultados](../hielo-bifurcaciones/RESULTADOS.md) |
| 5 Cristal | 3 | Cornisa de amatista, geodas diagonal/horizontal, además de 6 cámaras anteriores | [Resultados](../cristal-bifurcaciones/RESULTADOS.md) |
| 6 Pantano | 6 | Balsas dinámicas vs. recorrido de raíces y dosel | [Resultados](../pantano-bifurcaciones/RESULTADOS.md) |
| 8 Volcán | 9 | Banco de obsidiana vs. cornisas, pistones de vapor y planchas inestables | [Resultados](../volcan-bifurcaciones/RESULTADOS.md) |

## Alcance e invariantes

Comparación de las 32 escenas reales contra la referencia `tools/tests/fixtures/campaign_forks_base.json` capturada en la versión publicada anterior. **313/313 comprobaciones**: 24 aventuras y 8 jefes accesibles en perfil nuevo; todos los IDs y presupuestos de colección (74/80/86), posiciones de llave, faroles, claros, tótems, secretos y portón conservados; censo/plazas/especies y tallas de fauna idénticos; las tres escenas de Cielo y las ocho arenas idénticas en el manifiesto. 51 decisiones con IDs únicos, inicio, salida y dos itinerarios; la metadata no sustituye las pruebas físicas por bioma.

Las pruebas focales usan posición inicial diagnóstica, entradas reales del controlador y colisiones originales. Las partidas completas y los ensayos con fauna viva se distinguen en cada informe. Se comprobaron capturas GL Compatibility y se usó arte 0.45 original, sin incorporar recursos de otros juegos. No se afirma medir FPS físicos por fijar `--fixed-fps`; falta validación humana en teléfono y Windows.

Siete fichas v2 válidas con `--actual` y 24/24 unit tests del validador. El paso nuevo en Actions exige `workflow_dispatch` + `full_validation`; la compilación automática sigue generando APK sin ejecutar la suite completa.

Para lanzar desde Linux: `GODOT_BIN=/ruta/a/godot bash tools/ci/run_campaign_forks.sh`. 
