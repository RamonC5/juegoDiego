# 7 · V4 — La travesía de los aerostatos

Ficha de ampliación sobre main `afe39f6`. Complementa [Cielo](07-cielo.md), [vuelo V9](07-cielo-maniobras-rutas-v9.md), [fauna](07-cielo-fauna-v5.md), [bifurcaciones](07-cielo-bifurcaciones.md) y [contrato V4](expansion-campana-v4.md). Conservar las rutas y los personajes originales.

## Estudio de referencias y estado real

Guías oficiales de Nintendo (New Super Mario Bros. U, Nubes de Merengue): [7-1](https://www.guiasnintendo.com/2b_WIIU/new_super_mario_bros_u/new_super_mario_bros_u_sp/fase_7_1.html) combina el transporte entre construcciones y la opción de saltar de apoyo; [7-2](https://www.guiasnintendo.com/2b_WIIU/new_super_mario_bros_u/new_super_mario_bros_u_sp/fase_7_2.html) combina peso/longitud cambiante; [7-3](https://www.guiasnintendo.com/2b_WIIU/new_super_mario_bros_u/new_super_mario_bros_u_sp/fase_7_3.html) hace reversible el transporte al contacto; [7-4](https://www.guiasnintendo.com/2c-switch/new-super-mario-bros-u-deluxe/guia-new-super-mario-bros-u-deluxe/fase-7-4.html) invita a controlar altura y rebote; [7-6](https://www.guiasnintendo.com/2b_WIIU/new_super_mario_bros_u/new_super_mario_bros_u_sp/fase_7_6.html) combina un portador articulado con visibilidad variable. [Barco aéreo](https://www.guiasnintendo.com/2b_WIIU/new_super_mario_bros_u/new_super_mario_bros_u_sp/fase_7_barco.html): transporte gobernado por el jugador, no copiar autoscroll ni diseño.

Diego ya dispone de parapente, velas, carriles lateral/diagonal/descenso/ráfaga, 15 o más cruces, rescate, islas de contorno físico y cámara de aterrizaje. Medida base con fauna viva (driver test_sky_live_route_v5): 144,8 / 228,7 / 165,5 s; 43,5 / 42,2 / 44,4% de vuelo; 82/82 comprobaciones. No basta añadir columnas de viento; combinar decisiones a pie y aérea. Longitudes orientativas 28.800 / 22.800 / 28.800 px, ajustables por medida. Objetivo 60% superficie / 40% vuelo en el conjunto (35–45% vuelo de referencia), no impedir al jugador elegir más tierra. El tiempo activo del anexo se mide sin pausas ni carga de pantalla; 120 s objetivo, 105–135 s banda.

## Tres secuencias propias

Cada fila incluye un cambio real de terreno y navegación, y se completa con un banco de llegada que permite regresar. Las separaciones entre islas de vuelo tendrán refugio o ruta de descenso controlable, no salto ciego.

| Capítulo | 7-1 · Archipiélago del alba | 7-2 · Estación de velas | 7-3 · Frente de tormenta |
|---|---|---|---|
| 1 | Terrazas ascendentes con apoyo físico de rebote de tela, desembarco al banco alto | Muelle de aerolita embarcada por presencia, cambia de nivel sin empujar al jugador | Islas bajas a sotavento, alternar descenso y aterrizaje |
| 2 | Ascenso por mangas diagonales hacia un balcón, salida lateral | Dos islas y un transporte que se acerca al muelle ocupado, luego vuelve | Desfiladero con corriente lateral opuesta y aguja que obliga a cambiar altura |
| 3 | Plataforma que cruza al cargar su tablero; altura y soporte cambian a la vista | Vela impulsora de enlace, posición del cuerpo decide cuándo partir, rescate inferior | Relevo de velas en ráfagas con lectura del tejido |
| 4 | Travesía con dos niveles de recuperación, control de altura antes de aterrizar | Balancín entre plataformas altas, salida por ambos extremos | Portador de nubes en ruta quebrada; transbordo a refugio frío |
| 5 | Islas escalonadas con enemigos de altura alcanzable, combate en suelo firme | Garganta con manga descendente y ascenso de recuperación, descanso en cubierta | Frente escalonado: mangas diagonales y descendentes antes de frente lateral, refugio detrás de roca |
| 6 | Carrera sobre islas altas/bajas y cruce final libre con aterrizaje ancho | Ruta de contrapesos y última travesía con aterrizaje en puerto | Descenso entre islas principales y último vuelo con resguardo inferior |

Distribuir 5–8 interacciones por travesía de largo recorrido, con ventanas accesibles a mando clásico y sin límite de tiempo. Usar geometría de `sky_cloud_bank`, velas del material de Cielo, anclajes, piedras y cuerdas, no raíces de Bosque. Los transportes deben ser cuerpos animables; dibujar los mismos puntos de la cubierta que soportan al personaje. Los rebotes son impulso de contacto real; no repetir impulso si Diego no vuelve a pisar. Los cambios de viento solo afectan al vuelo sostenido. Evitar la corriente superior a los enemigos, que conservan las cinco especies y sus alturas V7. No añado especies sin necesidad.

## Implementación y prueba

Un solo `SkyFlightCourse`, ampliado con registros explícitos nuevos de pares, llegada, columnas, viento vectorial, obstáculos y bandas; el curso antiguo mantiene todos sus índices. No dos integradores simultáneos de velocidad. Soportes, velas y recuperaciones registradas para cámara antes de su inicialización; cada mecanismo próximo a Diego, no procesar toda la extensión en cada frame. Los faroles siguen siendo dos; elegir claros protegidos aproximadamente 33% y 67% de la nueva distancia, sin toberas ni fauna. Conservar llaves y sus islas, trasladar el único portón al banco final. 3–6 piezas ordinarias existentes a balcones de maniobra, mismo ID.

A 30/60: comprobar tránsito continuo por capítulos, contacto de embarque y desembarque, cambio de signo horizontal, recuperación tras perder viento, suelo firme en ambos sentidos, caída y soltado de parapente, cámara anticipada, daño real de fauna y ausencia de ataques al aparecer, proporción tierra/aire y duración adicional. Capturar con GL una vela en tensión, un cambio de altura y una salida de tormenta. No afirmar prueba humana.

### Plano de autoría y cálculo de recorrido

S = ancho histórico, no coordenada de la vieja puerta. Se construye de S a S+L, primer/último banco y zonas intermedias sobre colisión real. Cada capítulo tiene inicio y llegada al nivel y=600 para que los dos sentidos coincidan; terrazas internas varían alturas. Las travesías largas se registran en el curso nativo; los saltos cortos entre islas de plataforma no activan parapente fuera de su campo.

| Fase | L | Ancho por capítulo | Travesías aéreas (anchos orientativos, px) | Tierra aproximada |
|---|---:|---:|---|---:|
| 7-1 | 28800 | 4800 | 1500/2300/1400/2450/1200/2400 | 17550 |
| 7-2 | 22800 | 3800 | 1100/1500/1650/1400/1950/1600 | 13600 |
| 7-3 | 28800 | 4800 | 1800/2200/1500/2100/2300/1900 | 17000 |

Fase 1 y 3: 17k / 330 ≈ 51 s de carrera activa más 11–12k / 260 ≈ 43–46 s de vuelo, 20–25 s de ascensos, saltos, maniobra y lucha; fase 2 a marcha 210 y con relevos ≈ 110–125 s. Las métricas se obtendrán del conductor; si atraviesa más rápido se debe ajustar densidad, no esconder un temporizador.

La fuerza dominante se calcula a partir de las mangas ya existentes (`SkyVectorWind.sample`), limitando impulso lateral y descendente y manteniendo dirección controlable. Las plataformas embarcables se quedan accesibles desde ambos extremos, con pista articulada y apoyo de rescate bajo el recorrido; un jugador que no toma el transporte podrá cruzar con saltos alcanzables. Las zonas de rebote se representan por módulos de lona y bastidor, y su impulso se dispara al contacto de un soporte físico. Los puntos de prevención de caída y desembarco son claros, no coleccionables que obliguen al vuelo perfecto. Bandera en el viento, no flechas o avisos que delaten enemigo. Prever llegada 340 px antes (regla de cámara actual).

Sonda previa 30 Hz compacta/espejo con fauna viva: 82/82 comprobaciones; todos los registros se mantendrán como evidencia previa, no resultado de V4. En 7-1/2/3 existen 22/22/26 malvados y 74/80/86 piezas. La pared derecha coincide con el borde de la última isla y el portón está a 190 px de ella. Captura GL de referencia del final de las tres fases: atlas de caliza con hierba, nubes y ruinas profundas; se conservan exactamente estas familias de material y la iluminación del mundo.

Sondas de control previas en la misma base: 71/71 de corrientes vectoriales (60 normal), 21/21 de vuelos largos. Recorrido de compacta espejo a 30 Hz: 143,9/229,5/166,4 s, 82/82. Las proporciones se comparan con la entrada real del controlador y no mediante área de pantalla coloreada como aire. Esta evidencia justifica conservar física original y registrar nuevos campos, en lugar de un integrador paralelo.

**Detalle de implementación que debe verificarse.** Los pares nuevos tienen sus propias mangas, altura de llegada, banda artística y campo de obstáculos, con un único índice coherente en todas las colecciones del curso. No se toca el reloj de las mangas previas; el campo vectorial sigue el rumbo del mando aun en contra de una ráfaga. Los puertos a pie se escalonan y se separan por huecos de salto, sin que estos activen por error el vuelo largo. La cubierta de contacto usa cuerpo animable con arranque desde el extremo ocupado y retorno al muelle accesible al vacío; se puede bajar antes de fin y recuperar desde la repisa. La vela de rebote usa el contacto y suelta inmediatamente al personaje siguiendo el mismo contrato de rebote existente. Balancín de lona con par de peso, topes moderados y pivote debajo: no se consiente que la imagen se incline y el colisionador quede horizontal. La cámara registra apoyos nuevos al iniciar la escena y mantiene su escala compacta previa.

## Implementación calibrada después del estudio

Tras la primera pasada, las longitudes de autoría se ajustaron a **35.400/25.800/35.400 px**, con seis capítulos por fase. Se ampliaron los pasos de plataforma con escalones y nuevas separaciones cortas, a la vez que las mangas terminales y la recepción mantienen sus zonas de vuelo. No se ralentizó a Diego ni se añadió un reloj de espera. Se documenta el primer intento 7-1 (+104 s) y se corrige con apoyos y espacio de maniobra verdaderos. La prueba compacta detectó que un salto lento desde una repisa de recuperación y680 hasta y548 era demasiado exigente; la repisa se elevó a y645, dejando margen de vuelta en ambos sentidos. La última isla conserva un banco horizontal libre bajo el portón.

Resultado en las tres escenas completas, fauna viva, mando real del conductor: 256,2/357,4/278,5 s en 60 normal (base 144,8/228,7/165,5), aproximadamente +111,4/+128,7/+113,0 s. A 30 Hz compacto espejo: +111,70/+127,77/+113,33 s, 103/103, salud final 3/3. Proporción aérea de las rutas completas alrededor de 39–41%; las decisiones de carrera/parapente siguen disponibles. Los carros, rebotes y balancines se verificaron por contacto aparte del itinerario más rápido. Se conserva la física y los vientos antiguos, así como las bifurcaciones V3.
