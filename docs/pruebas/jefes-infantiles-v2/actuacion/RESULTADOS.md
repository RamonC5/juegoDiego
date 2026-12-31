# Pruebas · locomoción anatómica de los 8 guardianes

[Auditoría por criatura antes de los cambios](AUDITORIA.md). Sin nuevos píxeles de personaje: misma lámina HD V002, dimensiones, luces, cuatro poses especiales y una única malla por jefe. El rig especializado usa 9–13 articulaciones (capacidad 16); la fauna ordinaria conserva el mismo shader de ocho articulaciones, material, coste de su lazo y sombras. El movimiento de la raíz, las colisiones lógicas, los controles y las arenas no se reescriben.

En cada tic se mide el desplazamiento del actor en coordenadas de mundo. Aceleración y frenada amortiguan la amplitud, el sentido local invierte el apoyo al retroceder y un teletransporte no cuenta como paso. Suelo: fase de apoyo larga seguida de una recogida más rápida con elevación. Vuelo: batida con desfase entre hombro y punta (1,28–2,47 Hz), garras recogidas al subir y extendidas al bajar. Hielo: apoyo deslizante más largo. El modo reducido atenúa la amplitud, no suprime el gesto ni el aviso. La abertura/derrota cesa la locomoción; joya y contacto siguen al atlas original. Detalles de pivotes por cada celda, longitud de paso, frecuencia límite y amplitudes: [código del rig](../../../../game/features/bosses/guardian_stride.gd).

## Dos comprobaciones visuales distintas

1. **Arena real:** cuatro muestras espaciadas al menos siete tics, en los encuentros distribuidos, a 1280×720. No se mueve el jefe desde la prueba; solo se recorta alrededor de su posición visible en el framebuffer. Se guarda también una vista de contexto por arena. No se interpretan los cambios de fondo como movimiento de las extremidades.
2. **Raíz inmovilizada:** ocho muestras en un viewport transparente a escala de pantalla 640×360. La prueba alimenta la misma malla con desplazamientos conocidos, pero el centro, la escala y el giro de la raíz se mantienen fijos al renderizar. **Pigmento**: máximo número de píxeles que varían frente a la primera muestra por encima del umbral RGBA premultiplicado 0,23. **Silueta:** máximo número que entra o sale del contorno de alfa > 0,5. Son cambios de dibujo medidos, no un porcentaje perceptivo ni una medición de FPS.

| Guardián | Evidencia en juego | Acción/articulación revisada | Pigmento | Silueta | A raíz fija |
|---|---|---|---:|---:|---|
| Nudor | [Arena](world_01-arena.webp) · [4 fotogramas](world_01-marcha.webp) | Raíz delantera levantada; la opuesta recibe el peso; los puños se cruzan respecto de los apoyos. | 1723 | 289 | [8 muestras](nudor-compacto.webp) |
| Corazán | [Arena](world_02-arena.webp) · [4 fotogramas](world_02-marcha.webp) | Las palas delanteras se recogen hacia la concha mientras las traseras empujan; contrapeso en las dos pinzas. | 1085 | 208 | [8 muestras](corazan-compacto.webp) |
| Escaral | [Arena](world_03-arena.webp) · [4 fotogramas](world_03-marcha.webp) | Dos trípodes se alternan; al perforar la arena se recogen las patas y al emerger se despliegan. | 1155 | 412 | [8 muestras](escaral-compacto.webp) |
| Ventisquín | [Arena](world_04-arena.webp) · [4 fotogramas](world_04-marcha.webp) | Un patín sale hacia atrás y vuelve bajo la cadera mientras el otro desliza; se contrapesa con la bufanda y aletas. | 670 | 162 | [8 muestras](ventisquin-compacto.webp) |
| Amatista | [Arena](world_05-arena.webp) · [4 fotogramas](world_05-marcha.webp) | Batida desde la base del ala, membrana retrasada y garras recogidas durante la subida. | 951 | 170 | [8 muestras](amatista-compacto.webp) |
| Manglón | [Arena](world_06-arena.webp) · [4 fotogramas](world_06-marcha.webp) | Alternancia de garras y brazos; la maza acompaña la muñeca, la cola va con retraso respecto de la cadera. | 1026 | 208 | [8 muestras](manglon-compacto.webp) |
| Alisol | [Arena](world_07-arena.webp) · [4 fotogramas](world_07-marcha.webp) | Las remeras responden después del hombro, se recoge la garra al subir; en picado se amortigua la batida y se extienden las garras. | 1038 | 182 | [8 muestras](alisol-compacto.webp) |
| Calderón | [Arena](world_08-arena.webp) · [4 fotogramas](world_08-marcha.webp) | Despegue con los brazos hacia arriba y patas recogidas; desciende estirando pies y absorbe el impacto sin caminar en el aire. | 1264 | 127 | [8 muestras](calderon-compacto.webp) |

La comparación A/B en reposo a igual iluminación (shader anterior de fauna de 8 articulaciones y variante nueva de 16) no detectó ningún píxel por encima del umbral en las ocho criaturas. Los recortes muestran apoyos discretos a tamaño real en los más pequeños: las extremidades de Corazán y los patines de Ventisquín ocupan menos pantalla que las raíces de Nudor; no se exageró el desplazamiento de toda la criatura para disimularlo.

## Resultados reproducibles

Godot 4.7.2 estable; Linux. GL Compatibility, Mesa llvmpipe 25.0.7 para los fotogramas y las comprobaciones de píxel. Pasar `--path .` desde el repositorio:

- `--headless --script tools/tests/test_guardian_stride.gd`: **312/312**. Ocho especies, 30/60 Hz y movimiento normal/reducido; vértices pintados locales de pie/garra, ala o brazo, diferencia de apoyos, continuidad de fase, frenada a cero, pausa, espejo, teletransporte y cierre abierto.
- `--headless --script tools/tests/test_boss_pose.gd`: **150/150**. Aviso→impacto, dos ataques diferentes, apoyo/escala, cierre y cola. Se detectó y corrigió un salto del ala de Alisol al arrancar el planeo: la reducción de batida entra progresivamente durante 0,3 s.
- `--headless --script tools/tests/test_enemy_motion.gd`: **334/334** de regresión de fauna normal. `--headless --script tools/tests/test_guardian_touch_readability.gd`: **120/120**. `--headless --script tools/tests/test_guardians_swamp_sky_v2.gd`: **36/36** a 60 Hz en Pantano/Cielo (colisión por segmento, victorias reales mediante controles).
- `--rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 60 --disable-render-loop --script tools/tests/test_guardian_stride_render.gd`: **32/32**, métricas en [JSON](medidas-raster.json). Esta prueba **requiere** una pantalla y un renderer; headless no valida la imagen.
- `--rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 60 --disable-render-loop --script tools/tests/capture_guardian_stride.gd`: **8/8 arenas**, 32 recortes, ocho vistas de contexto. Se han revisado las muestras, con fondo visible independiente, sin pérdida de identidad ni cambio global de escala. No es una prueba en móvil físico ni certifica rendimiento o jugabilidad humana; la aprobación personal del propietario sigue pendiente.
