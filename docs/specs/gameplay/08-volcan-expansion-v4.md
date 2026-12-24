# 8 · V4 — Los hornos y las calderas de obsidiana

Ficha de ampliación sobre main `afe39f6`. Complementa [Volcán](08-volcan.md), [fauna](08-volcan-fauna-v5.md), [bifurcaciones](08-volcan-bifurcaciones.md) y [contrato V4](expansion-campana-v4.md). Mantener puentes basculantes, cadenas, anclajes, válvulas, lava y refugios inferiores previos.

## Estudio

Guías oficiales de Nintendo: [New Super Mario Bros. U, 8-3](https://www.guiasnintendo.com/2b_WIIU/new_super_mario_bros_u/new_super_mario_bros_u_sp/fase_8_3.html) alterna cauce de lava que cambia de nivel con plataformas y transmisión mecánica; [castillo de alta tensión U Deluxe](https://www.guiasnintendo.com/2c-switch/new-super-mario-bros-u-deluxe/guia-new-super-mario-bros-u-deluxe/fase-8-castillo1.html) inspira ascenso con riesgo y cambios de navegación; [New Super Mario Bros. Wii, 8-7](https://www.guiasnintendo.com/2a_WII/new_super_mario_bros_wii/new_super_mario_bros_wii_sp/mundo8_7.html) combina transporte en carril con peligros verticales; [Luigi U, 8-1](https://www.guiasnintendo.com/2c-switch/new-super-mario-bros-u-deluxe/guia-new-super-mario-bros-u-deluxe/l-fase-8-1.html) combina erupción y cambios del bloque/apoyo. Tomar la idea de ritmos visibles y decisión al avanzar, no reconstruir mapas de Nintendo.

El volcán real ya ofrece 4/6/7 cruces de válvulas y física de peso, dos faroles, proyectiles altos. Base actual ensayada con `test_world_08.gd` sin combate ni reposiciones: 8-1 114,6 s; 8-2 127,6 s; 8-3 134,2 s; 110/110 comprobaciones. Se añaden capítulos con roles diferenciados y descansos, evitando otro circuito uniforme de plataformas; prolongación orientativa 29.000/27.800/27.400 px, ajustable por duración. En cada fase objetivo +120 s activos (105–135 s de referencia). No forzar espera de ciclos; una ruta alternativa de apoyos siempre permite avanzar a ritmo propio.

## Diseño

| Capítulo | 8-1 · Cantera caliente | 8-2 · Fundición bajo presión | 8-3 · Calderas vivas |
|---|---|---|---|
| 1 | Escalones de escoria de cotas distintas y primer cauce estrecho, salto medido | Cauce con cubierta de vapor y plataforma alternativa sobre banco | Plataforma caliente y cornisa de obsidiana a diferente altura, anticipar ruta segura |
| 2 | Dos respiraderos que se alternan con banco de pausa real; medir arco y vuelta | Presas de magma escalonadas: ascenso mediante pistón físicamente cargado por peso | Magma ascendente y descendente, pasar por repisa alta o recuperar en ventana baja |
| 3 | Carro de cantera que arranca al contacto; transbordo sin autoscroll | Vagoneta de acero en carril, cambio de altura, desembarco a isla fría | Tramo de vapor con cubiertas móviles a diferente compás |
| 4 | Balancín breve de piedra y anclaje real, rescate debajo como segunda oportunidad | Prensas que se alternan, no aplastan, salto corto o doble | Puente cargado por peso, anclaje frágil y rescate inferior antes de lava |
| 5 | Galería de roca fría con separaciones y fauna que persigue sobre suelo real | Descenso de escoria y trampolín mecánico hasta cornisa, ataque desde una plaza legible | Galería de respiraderos alternos, proyectiles superan altura del arco, descanso protegido |
| 6 | Marcha y salto por islotes y final de cantera | Cuenca con nivel cambiante, transbordo y salida fuera del calor | Escalada final de plataformas sobre lava y llegada al claro, sin victoria automática |

Cada capítulo contiene interacción real con apoyos y/o peligro, suelo interrumpido en lugar de colisión falsa. En escenarios sobre magma, cuenca y colisión deben tener la misma cota; una caída pierde una vida por el resolver existente y respeta reintento. Los surtidores nacen en huecos, nunca bajo la única repisa de recuperación. Avisan por respiración y silueta física, no revelan una trayectoria enemiga. La lava no invade un farol; terreno frío y señal visible. Puentes y pistones reutilizan material de la fundición original; el carro tiene raíles y base metálica, sin madera verde ni arte del bosque. Variaciones locales de fauna existente, progresión 3/4/5; no añadir sexta especie sin prueba de necesidad.

## Implementación y comprobación

Instalar nuevos cauces en `ObsidianLavaField` con su misma física de superficie, proyectil y detección de caída. Para nivel cambiante, un controlador explícito de ciclo visible con límites de altura, conectado al mismo `surface(pool)`; recuperación desde debajo de la cota alta solo si se ve y es real. No modificar gravedad, invulnerabilidad, daño ni reglas de Calderón. Carros y pistones son AnimatableBody2D; comprobar que transportan al jugador por contacto y no lo arrastran al saltar. Los puentes físicos mantienen par de peso, deformación angular del soporte y fallo previo a caída, con segunda oportunidad. Cámara tiene la geometría nueva, fondos de lava coherentes. Alargar el límite derecho y desplazar el único portón, proteger los tres viejos claros y dos faroles del nuevo recorrido, conservar las llaves. Cuatro o cinco premios opcionales del roster únicamente tras maniobra.

Verificar cada fase a 30/60: saltos continuos, daño de lava (una vida), repisa de rescate, plataformas y cámara, fase de calor pausada, avance con y sin esperar al carro, marcha atrás, tiempo activo. Diferenciar navegación aislada, con fauna y evidencia visual real. No alegar prueba en teléfono físico si no existe.

### Plano de autoría y cálculo

S = límite físico antiguo (33860/34652/36503), con banco visible hasta S. L = [29000,27800,27400] px, seis capítulos por fase. Mantener el dibujo de basalto naranja/negro y el portón singular de la fase. No crear un fondo plano que haga indistinguible una cuenca; el líquido se ve y daña.

| Escena física | Interacción verificable | Restricción geométrica |
|---|---|---|
| Escalones y respiraderos | Saltar y variar dirección entre apoyos/resto; bolas en huecos | Pasos de tierra cortos, saltos normales 70–145 px; ascensos hasta 105 px; doble si 160–300 px con recuperación |
| Carril | Subir mediante salto real, cubrir el espacio por contacto, salir sin arrastre | Trayectoria delimitada y cubierta 140–220 px; apoyo inferior o alternativa; no transportar por proximidad |
| Prensas vinculadas | Cargar una bandeja, su altura aumenta; la otra cambia en sentido contrario | Aceleración limitada, vástago anclado, no techo de aplastamiento; alternativa segura no depende de la fase de reloj |
| Puente | Llevar peso, inclinar el tablero y elegir cuándo saltar | Colisión y dibujo en un cuerpo; topes y rescate por debajo, no lava bajo el único punto de embarque |
| Caldera de nivel variable | Elegir cota segura, observar ascenso, posibilidad de volver | Rango aprox. y=650–742; banco y=600 protegido, altos y≈530 y rescate y≈610 siempre seco. No puentear con una superficie invisible. |
| Última subida | Alternar saltos y zona de descanso, atravesar portón | Banco final estable de al menos 500 px; ningún proyectil sobre los últimos 350 px. |

28k / 330 ≈ 85 s en llano hipotético. Los 20–45 s restantes se ganan con 18–30 saltos/contactos, ascensos activos, decisión de transporte, refugios y encuentros, evitando tiempos muertos. Medir a cadencia normal y compacta. El nuevo cauce puede usar un solo reloj local por cuenca, detenida en pausa y reiniciada si Diego vuelve al farol. La amenaza y el nivel del líquido comparten coordenada. Cada módulo añade sus apoyos explícitamente y registra límites; no alterar los cruces controlados anteriores. Repisas y soportes usan recortes de textura de fundición y el mismo borde físico; usar metal, piedra y cobre, no dibujos planos ni recolores de bosque.

Sondas previas en la base: 86/86 puentes (incluye rescate real al romperse), 66/66 lava (impacto una sola vez, caída, superficie variable), 110/110 recorrido aislado también con presentación a 30 FPS. No tocar este resolver ni volver a calcular la bola desde dos sistemas diferentes. Un pool nuevo debe declarar explícitamente qué hueco produce la amenaza y cómo el jugador retorna; conservar los pools, geometría y ritmos antiguos.

**Detalle de implementación que debe verificarse.** Los pools añadidos no reconstruyen el campo antiguo. Cada pool declara sus bordes y la cota consultada por el detector; los controladores de nivel cambiante se ejecutan antes del campo y en la misma pausa. Los respiraderos del par alternan en el hueco físico entre dos plataformas, nunca bajo la cara superior de una sola vía segura. Para el carro, a pie sobre la plataforma se mueve el cuerpo entero, no la posición del jugador; cuando está vacío deja accesible el muelle próximo y hay apoyos de segunda oportunidad. En las prensas, los vástagos deben cambiar según el contacto que eleva la bandeja, no al pisar un sensor pintado lejos de ella. El puente se inclina con el peso y su repisa fría de rescate no depende de la angulación. Salir hacia ambos lados, parar el motor fuera del área activa y reiniciar reloj/posición al reintentar desde el farol previo.

## Implementación calibrada después del estudio

Las pruebas de ruta inicial dieron 107,17 s (8-1) y 103,05 s (8-2), por debajo del objetivo central. La autoría final añade separaciones de salto con cauce real y cambios de recorrido, no tiempo inmóvil: **31.900/30.900/30.400 px** y seis capítulos por fase. Se verifican embarque y desembarque reales del carro, peso del puente, prensas vinculadas (sube la primera bandeja mientras baja la segunda), marea en la misma superficie de colisión, caída con una sola pérdida de corazón y recuperación. En las zonas de plataforma hay respiraderos en las separaciones; la marea alta no inunda un banco de guardado.

Resultado con el conductor integral de la aventura (fauna aislada para medida, lava y puentes funcionales): 232,3/244,5/248,0 s versus 114,6/127,6/134,2 de base. Tiempo del tramo nuevo medido 115,98/115,27/112,13 s, 134/134 en 60 y 134/134 con presentación fija 30 (misma cadencia física histórica del conductor). Las pruebas focales adicionales sí configuran 30/60 pasos físicos reales y comprueban contrapeso, puente, marea y coste de caída. La cámara compacta emplea escala estable del bioma y limita el encuadre vertical por el HUD, de manera que cabeza y pies queden visibles al subir en prensa, sin intervenir en la física.

QA independiente de fauna nueva: 366/366 a 30/60, preparación mientras persigue, ataques causales y evasión real de cinco tipos, tres salidas de cauce en cada cadencia. Las plazas aéreas nuevas de Cenizal se fijan en y500 en lugar de y475 para mejorar la accesibilidad de su cabeza sin cambiar su IA: salto con física real desde la cornisa de obsidiana en 8-2/3 a 30, y ataque desde suelo en el resto. [Evidencia específica](../../pruebas/campana-expansion-v4/volcan-fauna.md).
