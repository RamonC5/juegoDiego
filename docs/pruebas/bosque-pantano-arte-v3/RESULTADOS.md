# Bosque y Pantano · revisión gráfica V3

**Ámbito.** Rama de arte basada en `main` `6e47095`. Esta intervención cambia las ilustraciones de soportes y cómo se proyectan sobre los mismos cuerpos. No cambia control, daño, colisiones, física, llaves, faroles, bifurcaciones, música, progreso o guardianes. Las fotos y cifras de esta página son focales; no equivalen a completar las 24 fases ni a probar con un teléfono.

## Deuda confirmada y resultado

- **Bosque.** En las tres aventuras, pulso, transporte, flexión, presión y balance reutilizaban la misma rama. Los cuatro dibujos originales nuevos distinguen el resorte de madera por su arco hueco, la barquilla por sus ojales unidos a la guía, el contrapeso por su bellota y el balancín por el muñón central. El rebote temprano y las bifurcaciones mantienen el injerto antiguo donde nace la rama: sólo cede la parte elástica con su cuerpo físico. Se preservan las lianas, los robles y la continuidad del fondo, y el guardián Nudor. [Encargo, hashes y composición](../../../art/levels/bosque_esmeralda/mecanismos-v3.md).
- **Pantano.** Había constancia concreta de [cuota agotada](../pantano/arte.md). La raíz usaba un corte de rama del Bosque, el manto era una cornisa con nudos y los rodillos eran círculos dibujados con anillos. Dos cortes originales diferentes muestran ahora la rotación física, el mangle húmedo recibe corteza propia y el manto de juncos revela su flexibilidad por forma. Muelles y techos siguen sus límites; el bajo de una rama maciza se recorta al paso real. No se rehacen los panoramas, niveles de agua, amarres ni Manglón. [Encargo, hashes y composición](../../../art/levels/pantano_de_raices/flotacion-v3.md).

## Evidencia en el motor

[Comparación de apoyos del Bosque](bosque-materiales.webp) · [comparación de materiales del Pantano](pantano-materiales.webp) · [contraste de forma en gris](lectura-sin-color.webp) · [tres fases de Pantano en normal y compacto](pantano-tres-fases.webp).

Las columnas «V4 anterior» son las capturas históricas publicadas de los mismos ensayos; no se presentan como una comparación píxel a píxel contra el commit base. La otra columna y la comparación entre resoluciones proceden de las escenas de juego en Godot 4.7.2 Compatibility (Mesa llvmpipe), con recorte común centrado en el plano jugable para que se distinga el material. La versión en gris es una conversión de esos mismos fotogramas, sin redibujar elementos.

| Ejecución | Alcance y resultado |
|---|---|
| `tools/tests/test_canopy_floatwood_art_v3.gd` | 15/15 sobre los recursos realmente importados: cuatro siluetas de Bosque diferentes (más del 7 % de máscara), contacto óptico superior y radio de las dos cortezas. En 72 direcciones, desviación radial máxima 4,79 % / 4,27 %: la rugosidad de corteza no aplana ni cambia el círculo. |
| `tools/tests/test_forest_expansion_v4.gd -- --mechanics` | 111/111 a 60 Hz en 1-1/2/3: recuperación, resortes, presión en parejas, apoyo/guía, liana y guardado. |
| `tools/tests/capture_forest_expansion_v4.gd` | 6/6 imágenes reales: pulso, guía, presión; 1280×720 y 640×360. Diego sostenido por colisión en cada una. |
| `tools/tests/test_swamp_v4_mechanics.gd` | 17/17 a 60 Hz normal y 17/17 a 30 Hz compacto, 8 imágenes: rodar, corregir y saltar; raíz de marea, descenso por carga, agarre de liana; sin conceder llaves ni abrir la salida. |
| `tools/tests/capture_mangrove_floatwood_v3.gd` | 6/6 imágenes: desde tierra firme, salto real al rodillo de 6-1, la raíz de 6-2 y el manto de 6-3; contacto efectivo en normal y compacto. Fauna aislada para el ensayo de la superficie. |

Son dos recursos WebP con alfa: 289.662 bytes de fuentes de ejecución en conjunto; se cargan al pintar el mecanismo de su propio bioma. La física sigue siendo la autoridad para el movimiento. La revisión de capturas a reloj fijo **no mide FPS**, GPU móvil, tamaño del APK ni experiencia de un jugador real. Un primer render local se interrumpió por el sistema durante concurrencia (137); el reintento secuencial por fase completó todo el lote. Un prototipo de captura que colocaba directamente a Diego en medio del cauce no demostraba contacto: se sustituyó por el salto desde la orilla del ensayo de juego. No se confundió ese fallo del conductor con un ajuste al nivel.

**Reproducción breve:** usar Godot 4.7.2, importar y ejecutar los scripts anteriores con `--path . --script`. Para capturas usar `--rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 60`. Bosque acepta `-- <carpeta> --phase=1`; Pantano, `-- <carpeta> 1` (sustituir por 2 o 3). La suite funcional de Pantano admite `PANTANO_V4_HZ=30 PANTANO_V4_COMPACT=1 PANTANO_V4_CAPTURE_DIR=<carpeta>`.
