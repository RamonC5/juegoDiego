# Cielo y Volcán · evidencia V4

## Cielo

Seis capítulos por aventura: aerolitas de contacto, muelles, balancines, rebotes de lona, terrazas, velas y campos de viento vectorial, recuperación visible y tormenta. Se mantuvo un único integrador de vuelo, 21/21/22 cruces del curso completo. Las islas tienen terreno con colisión física y mangas con corriente real, no desplazamiento de Diego por teletransporte.

| Perfil | 7-1 total / adicional | 7-2 total / adicional | 7-3 total / adicional | Vuelo |
|---|---|---|---|---|
| 60 normal, fauna viva | 256,2 / +111,4s | 357,4 / +128,7s | 278,5 / +113,0s | 39,3% / 40,8% / 40,7% |
| 30 compacto espejo, fauna viva | +111,70s | +127,77s | +113,33s | alrededor de 39–41% |

100/100 recorrido vivo 60 normal, 103/103 30 física compacta espejo (incluye los tres controles de duración). Las tres fases completas con 3/3 corazones, llaves, faroles y cruce del portón; la pausa detiene la navegación. La primera iteración no liberaba bien la entrada del portón y el añadido de 7-1 era corto; se corrigió el banco final, las islas y la densidad de maniobra. En compacto el salto inverso de una repisa y680 a isla y548 era demasiado exigente; repisa de rescate quedó y645. Prueba de caída y embarque focal independiente: el cuerpo de lona transporta más de 200px; el balancín gira físicamente y una caída sobre el rebote da impulso real. En compacto se anticipa la cara de llegada también fuera de los grandes cauces aéreos, con ajuste de cámara suave y fijo por tamaño de lienzo.

## Volcán

Seis capítulos por aventura, 18–21 cauces nuevos por fase, prensas vinculadas, carro de carril, balancín con peso, galerías, respiraderos y marea de lava. Recorrido completo con fauna aislada para medida, peligros y mecanismos activos: **134/134** a 60 y **134/134** a 30 FPS de presentación (este último conductor conserva la física histórica a 60). La fase 8-2 inicialmente duró 103,05s adicionales; se incorporaron saltos reales adicionales, no tiempo de espera.

| Fase | Total 60 | Añadido medido | Diferencia vs base |
|---|---:|---:|---:|
| 8-1 | 232,3s | 115,98s | +117,7s |
| 8-2 | 244,5s | 115,27s | +116,9s |
| 8-3 | 248,0s | 112,13s | +113,8s |

Las tres completan 3 llaves, dos faroles sin curación, dos reapariciones focales verificadas, cruce físico y victoria persistida; Calderón accesible e intacto. Sondas nuevas: 9/9 a 60 normal, 11/11 a 30 compacto con pasos físicos reales; se verificó embarque y carga, pausa, rebote real, prensa de 648 a507px y contrapeso de 530 a648px en contacto, superficie de lava compartida con dibujo, un corazón por caída y puente inclinado. No se afirma una partida completa con combate en Volcán a partir de la medida aislada.

## Arte y cámara

- [Las seis escenas nuevas en 1280×720](cielo-volcan-v4-1280.webp).
- [Las seis en 640×360 más contraste gris](cielo-volcan-v4-640-gris.webp).
- [Base antes, misma resolución](cielo-volcan-base-1280.webp) y [compacta gris](cielo-volcan-base-640-gris.webp).

Capturas GL Compatibility de diagnóstico en las posiciones de mecanismos, con cuerpo real y estado físico; colocación inicial declarada. Revisión: cable y argolla siguen la aerolita, el tablero comparte dibujo/colisión, los apoyos de lava emplean piedra y metal del atlas original (sin render de geometría de prueba). En compacto se detectó que un encuadre que priorizaba lava recortaba la cabeza de Diego bajo el HUD. Se corrigió con zoom fijo por lienzo del Volcán y límites de cabeza y pies sin afectar el rumbo ni el colisionador. Comprobación focal tras la corrección: actor totalmente visible en el pistón.

## Reproducción

- Godot headless, test_sky_live_route_v5.gd, fixed-fps 60; para 30 compacto espejo: fixed-fps 30 y argumentos --compact --mirror --ticks=30.
- test_world_08.gd con fixed-fps 60 y 30 (presentación), selección opcional SUPER_DIEGO_TEST_LEVEL_08.
- test_sky_volcan_expansion_mechanics.gd con --compact --ticks=30 para física real de 30, y normal a 60.
- capture_sky_volcan_expansion.gd con GL Compatibility; carpeta de salida como argumento.

No se ejecutó una suite universal ni se acredita rendimiento/dispositivo físico. Las comprobaciones de V4 complementan las antiguas, conservan sus identificadores y separan la ruta aislada de la viva. No se añadió música ni contenido protegido de Nintendo.

Última revisión tras inspección: en la aerolita corta se añadió la unión visual de la polea con el cable superior anclado, y la cámara compacta anticipa la cara de recepción de las islas fuera de las gargantas largas. Vuelta a capturar las seis vistas de Cielo. 11/11 focales física 30, cabeza y pies sin HUD en el pistón de Volcán y borde de la isla en cámara durante el transporte de Cielo.

[Fauna nueva de Volcán: QA independiente](volcan-fauna.md), 366/366 (184/184 física30 compacto espejo +182/182 física60 normal). Las 21 plazas nuevas conservan persecución, preparación y ejecución; cinco tipos de ataque con daño causal, saltos de lava y Cenizal vencible realmente en las tres fases y ambas cadencias. Se bajó únicamente la cota de nacimiento de las seis nuevas plazas aéreas de Cenizal a y500 y se comprobó el ataque desde la cornisa real en 8-2/3 a 30 Hz; no se modificaron sus límites de persecución, daño ni la fauna antigua.
