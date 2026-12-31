# Guardianes V3 · integración y control de calidad · 0.46.2

Candidata **sin fusionar**, a partir de `b4af4a605f4af1761dd63b7a70d0dce000746c93` (0.46.1 / APK #500). La [spec aprobada](../../specs/gameplay/jefes-infantiles-v3-reto-arenas.md) se publicó separadamente en main `c94485e39ce6f9510e05902c23ef4fc76cbd9e64`. Se trabajó con seis especialistas GPT-6.2 Astra con esfuerzo máximo, durante la implementación real. No se modifica la jugabilidad de las 24 aventuras de campaña: el selector, IDs, 32 arrojadizos por bioma, historia, guardados y versión de controles siguen siendo los originales de la candidata.

## Cambios realizados

- Los dos bordes exteriores de cada arena son precipicios físicos, no topes. La repisa permite recuperar el salto; el límite inferior resta un solo corazón por incidente, conserva segmentos del rival y repone los objetos. Calderón comparte ese árbitro con la lava interior. Si se pierde el último corazón existe un reintento local en el mismo grado. La cámara encuadra precipicios y recepción sin cambiar de dirección de forma brusca.
- Corazán recorre una terraza de caliza seca del faro. La pinza encuentra una argolla/noray sólido, el gesto abre la perla alcanzable desde fuera del agua. Las conchillas rebotan en la roca y pueden obligar a cambiar de lado. El combate no activa nado, corriente ni impulso submarino; los puestos y cuatro objetos de su bioma siguen siendo utilizables.
- Ocho invocaciones originales (Brotecaz, Cáscaro, Escarabote, Bolín, Prismín, Raizón, Nubillo y Escorín): llamada visible del propio jefe, boca física, preparación y movimiento según anatomía y grado, retiro natural o un solo pisotón válido con rebote. Se limita la presión a un ayudante y se reserva un aterrizaje alcanzable. La derrota del ayudante no concede un segmento ni recompensa ni obliga a vencerlo. Sus 48 poses, ocho bocas y ocho formas de retirada/derrota se reconstruyen desde los maestros sin variar sus bytes. [Arte y control de siluetas](../../../art/characters/guardianes-refuerzos-v3/runtime-v001/README.md).
- Los tres grados tienen trayectorias y riesgos diferentes, conservando 3/4/5 impactos reales, margen de aviso, asistencia y HUD gráfico.

## Pruebas y evidencia

Godot 4.7.2; cadencia física **30 y 60 Hz reales**, 640×360 en prueba compacta y 1280×720. Las rutas completas usan entradas reales (táctiles, teclado o control virtual equivalente); las sondas dirigidas de caída y contacto se declaran como tales. No sumamos las capturas a las victorias.

| Alcance | Resultado |
| --- | --- |
| 8 jefes × 3 variantes × 2 frecuencias | 48 victorias automatizadas con ataques, invocaciones y entradas reales; pruebas mixtas adicionales de lanzamientos y esquiva. |
| Bordes comunes, dos labios × 24 variantes | 384/384 a 30 Hz y 384/384 a 60 Hz. Carrera al borde, pérdida de apoyo, aterrizaje sin pérdida, retorno con salto, caída con un solo corazón y reintento. Los tests aíslan la geometría del ataque, no los cuentan como victorias. |
| Evidencia gráfica de bordes | 128/128 en cada pasada Compatibility, 16 vistas por resolución. [Compacto](bordes/compacto/) · [Grande](bordes/grande/). |
| Director/ayudantes | 366/366 contratos y 96/96 en las ocho arenas reales, en cada frecuencia; el sensor sigue el dorso y se comprueba que un lanzamiento no elimina al refuerzo. Las sondas de producción aíslan la convocatoria; los pilotos de victoria verifican las llamadas durante el combate completo. |
| Bosque | [Informe y 30 capturas GL](bosque/RESULTADOS.md). 6 victorias; 3 corazones, refuerzos esquivados o pisados, rescate con segmentos del jefe ya ganados, lianas físicas opcionales. |
| Coral | [Informe y 15 capturas GL](coral/RESULTADOS.md). 12 victorias por pisotón/lanzamiento, ningún paso de modo nado ni de patas del rival fuera de apoyo en 12.328 pasos muestreados. |
| Ruinas, Hielo, Cristal | [Informe y 36 capturas GL](RESULTADOS-W345.md). 144/144 por cadencia, 18 victorias táctiles + 9 por teclado, 6 rutas mixtas con tiro aceptado y cuatro pisotones reales al jefe; en cada una un refuerzo pisado y otro evitado. Hielo puede restar corazones. |
| Pantano, Cielo, Volcán | [Informe y 14 vistas](tardios/RESULTADOS.md). 36 victorias por dos rutas, 144/144, 27/27, 25/25 arbitraje, 36/36 regresión W6/7 y 17/17 forja/Tuti por cadencia. |
| Selección, pausa, guardados, controles y reintentos | 721/721 a 30 y 60 Hz; HUD 888/888, UI arsenal 778/778, zancada guardianes 312/312, enemigos ordinarios 334/334, arsenal temático 210/210, Tuti 56/56 por frecuencia en matriz de integración. |
| Paquete de datos Android | 260/260 desde directorio vacío, no desde los recursos del editor. Se verifica la inclusión de los 24 WebP de refuerzos y el JSON de dorsos. |

Las matrices locales ampliadas se ejecutaron con `tools/ci/test_guardian_candidate.py` a 30/60, sin fallos; la última revisión de cada especialista se comprobó también focalmente. El Action de la rama vuelve a ejecutar las matrices del commit final y genera APK Android firmada y Windows x64, con ejecución del APK en emulador y captura Compatibility. **No se declara verde la batería histórica completa:** los 33 fallos de instantáneas de alcance de Coral (167 comprobaciones) también se reproducen con las mismas etiquetas en la base #500, y no se ha tocado la campaña acuática para ocultarlos. Las regresiones de nado, superficies y geometría de campaña sí pasan.

La valoración de dificultad por Ramón y niños de 5–10 años, la ergonomía en un teléfono físico y los FPS en GPU móvil requieren observación real. No se identifican pruebas automáticas con una partida humana.

### Rendimiento A/B y comprobación visual

[Comparativa medida](rendimiento-comparado.md) y [1.920 frames en JSON](rendimiento-comparado.json) desde los dos checkouts: mediana de FPS por mundo −4,4 % en 640×360 y +5,7 % en 1280×720, p95 +2,0 % y −9,3 %, respectivamente; incremento de memoria estática inferior a 0,85 MiB en las entradas. Render por CPU llvmpipe: no equiparar a Android físico. Los refuerzos añaden aproximadamente 662 kB WebP totales (24 imágenes); sólo se cargan los tres recursos de la especie activa. [Evidencia GL de la llamada, aparición, preparación, seguimiento, impacto y retirada en ocho escenarios](refuerzos/RESULTADOS.md): 160/160 a cada frecuencia y 128 PNG capturados; se publican las 16 láminas de secuencia para revisión.
