# Costa de Coral · implementación y resultados del combate submarino V5

Aprobación de Ramón, 23/12/2026, 20:20 CET. Base histórica de juego
`2ddbbd9e` (APK #435); base exacta del trabajo con las specs aprobadas:
`de3f192d4bd47492a5de3c0c0ff7e0ef36873b89`, árbol
`82769134b1604e6099b4a759f6a438d5a7360276`.
[Especificación aprobada](../../specs/gameplay/02-coral-combate-submarino.md).

## Resultado de implementación

- Impulso de delfín con el **mismo Salto/Brazada** y entrada direccional
  estando totalmente sumergido. Sin dirección, brazada ascendente
  original; en superficie/bajío/tierra, comportamiento antiguo. Sin
  tecla nueva ni doble toque. Acción conserva sus interacciones.
- Estados claros de preparación, activo, recuperación y rearme, una
  aceptación física por pulsación; 415 px/s relativos al agua en banco
  libre, preparación de 0,12 s y activo de 0,22 s (cuantizados al paso).
  Se conserva la cápsula y su orientación; la pose articulada rueda en
  360º y el punto delantero barrido sigue los brazos/cabeza. El contacto
  validado alimenta el efecto del golpe. Una defensa o pared corta la
  maniobra. Daño real interrumpe, sin invulnerabilidad de ataque.
- Un solo resolver local por aventura, dos familias de fauna:
  [catálogo](../coral-catalogue-v5/RESULTADOS.md) y
  [depredadores de ruta](../coral-depredadores-v5/RESULTADOS.md).
  Seguimiento continuo con agua, LOS, apoyo, límites y gestos de cada
  anatomía; compromiso físico al emitir, sin trayectorias predictivas.
  Escenarios con amenazas cercanas comparten turno ofensivo entre
  familias sin apagar locomoción. Tras recibir daño del tiburón, el
  rearme de ese tiburón dura 3,55 s: no deja de perseguir ni es inmune.
  Repelerlo no lo derrota y no rompe roca.
- Mantener entrada/salida de playa, misma geometría, dos faroles/tres
  llaves, los encuentros con sus refugios, pecios y corrientes. El pez
  de balsa conserva salto físico; una reserva de zambullida por
  orilla evita que el cuerpo bloquee a Diego cuando aún no se puede
  usar el impulso. La raya conserva espacio de cota/lateral.
- Vista de 720 lógica sin cambios en su ancla acuática. Alturas
  compactas adaptan el encuadre del cuerpo para evitar el recorte al
  entrar y bucear. Mantener el HUD, quitar la guía textual persistente
  de inmersión de la aventura; ayuda de mandos solo en pausa. Jefes,
  mandos ajenos, recompensas y demás biomas sin impulso.

## Evidencia focal

| Suite | Resultado local |
|---|---:|
| Impulso Diego, 8 direcciones, controles, barrido, contacto, daño y fronteras | 228/228, 30/60 físicos × normal/compacto espejo-reducido |
| Fauna catálogo, cinco especies y Pinzamarea gigante | 376/376, 30/60 físicos × táctil normal/compacto espejo |
| Patrulla medida y paso de zanja sin combatir, catálogo | 36/36 y 4/4 a 30/60 |
| Cuatro depredadores, derrota, defensa, repel, roca, persecución y doble golpe/escape | 176/176, 30/60 físicos × normal/compacto |
| Fauna oceánica histórica | 445/445 a render fijo 30 y 445/445 a 60 |
| Balsa (solo comprobación de desplazamiento corregida: máximo mientras la lleva, no regreso de fase final) | 18/18 a render 30 y 18/18 a 60; la referencia #435 fallaba el antiguo criterio de posición final en render 30 |
| Depredadores históricos | 83/83 a render 30 y 83/83 a 60 |
| Objetos, nado, orientación, orillas, controles y Corazán | 7+23+210+76+93+241+55 = 705/705 |
| Ayuda de mandos exclusivamente en pausa | 18/18 |
| Cámara compacta con transición y cambio de tamaño | 90/90, incluidas 30 comprobaciones de ancla histórica 720 |
| Superficie, contorno físico y cámara de inversión | 53+159+134 = 346/346 a render 60 |
| Aislamiento especial de Costa (130 plazas ordinarias, 41 encuentros físicos) | 7/7 |
| Censo de ocho biomas, 24 aventuras | 6.457/6.457 a render 60 |
| Alcance estricto histórico, portones, nuevos textos, mandos, 8 jefes | 1.282/1.282 a render 30 y 60 |

Los tests de jugador verifican el barrido mediante un receptor de
instrumentación; los tests de fauna verifican el impacto y la derrota
real sobre actores de campaña a través del resolver original. No se
confunden ambos tipos de evidencia. Los 130 cuerpos originales
(49/42/39), 41 encuentros (13/17/11), canales (13/9/16), orígenes,
patrullas, tallas, obstáculos, inventario, llaves y refugios coinciden
con base. El delta de textos de Coral es explícito por plaza; ningún
otro dato de autoría se normaliza. Los demás siete mundos mantienen
su identidad y geometría. No presentar una prueba aislada con actores
ajenos desactivados como un recorrido con censo completo.

La antigua guía de inmersión exigía mostrar texto en la partida; la
revisión abandona esa expectativa incompatible con la spec aprobada.
Se conserva ayuda voluntaria en pausa, no un panel superpuesto a
los mandos. El test de balsa antiguo comparaba la coordenada final del
ciclo; se mide el desplazamiento físico mientras transporta al héroe.
Ambas revisiones modifican el criterio obsoleto, no la jugabilidad para
hacer pasar un ensayo.

## Recorridos de las tres aventuras con daño real y toda la fauna

Referencia #435 con su conductor de esquiva antiguo: 119/119 a
render fijo 60; 2-3 requirió reintento real desde segundo farol.

El conductor V5 usa los mismos controles direccionales y un toque
Salto/Brazada al ver un gesto o cuerpo próximo, sin leer un objetivo
futuro ni forzar salud, estados o colisiones. Distingue defensa, pared,
golpe y maniobra normal. El paso estrecho de la zanja exige bajar
recto por la garganta físicamente existente y girar bajo Tintapop;
los ensayos de ese sector con toda la fauna conservan 3 corazones.
Las entradas abiertas de 2-1/2-2 se atrancaban antes del calado
ofensivo por Brincamar; la reserva real de orilla las desbloquea.
La calibración del tiburón deja tiempo a escapar tras un daño
aceptado, sin eliminar su capacidad de causar otro si Diego no evade.

Resultado final del **mismo árbol integrado** desde el selector y
sin recolocación en las tres aventuras (la comprobación separada de
faroles sí inicializa a Diego junto a cada farol):

| Aventura | Física 30 Hz: tiempo simulado, vida final | Física 60 Hz: tiempo simulado, vida final |
|---|---|---|
| 2-1 | 333,07 s, 1/3, 15 derrotas de fauna | 345,38 s, 1/3, 10 derrotas de fauna |
| 2-2 | 288,33 s, 2/3, 4 derrotas de fauna | 281,22 s, 2/3, 5 derrotas de fauna |
| 2-3 | 333,93 s, 1/3, 7 derrotas y 1 repelido | 335,23 s, 2/3, 9 derrotas y 3 repelidos, un reintento real desde segundo farol |

**126/126 a 30 Hz y 128/128 a 60 Hz**, todas las tres llaves, ambos
faroles, portón y victoria persistida, pausa, recompensas y
reaparición. El reintento de 2-3 no altera la salud artificialmente:
se usa el menú de derrota existente para volver al segundo farol y
cruzar el último sector de nuevo. Los ensayos de zanja y de rearme
aislados muestran alternativas sin daño; la campaña viva no simula
invulnerabilidad ni garantiza que un jugador no pierda corazones.
Las duraciones reflejan el conductor automatizado, no son tiempos
objetivo de un jugador.

## Capturas reales (Godot 4.7.2, GL Compatibility, llvmpipe)

Los bancos renderizados de catálogo (24/24 normal y compacto) y
depredadores (37/37 normal, antes de la ampliación específica de
rearme) usan el mismo Salto/Brazada y el resolver real. Las capturas
son fotogramas del juego, comprimidos a WebP, no imágenes generadas
ni maquetas. No se mide la GPU de teléfono físico.

[Brincamar, impulso](capturas/brincamar-42-impulso.webp) ·
[Pinzamarea grande, preparación](capturas/pinzamarea-106-preparacion.webp) ·
[Pinzamarea grande, impacto](capturas/pinzamarea-106-impacto.webp) ·
[Rayaleta](capturas/rayaleta-45-impacto.webp) ·
[Erifaro](capturas/erifaro-49-impulso.webp) ·
[Tintapop](capturas/tintapop-48-impacto.webp) ·
[Pez espada](capturas/sword-impulso.webp) ·
[Morena](capturas/eel-impacto.webp) ·
[Medusa](capturas/jelly-gesto.webp) ·
[Tiburón repelido](capturas/shark-impacto.webp).

![Embestida real en pantalla compacta espejo](capturas/compacto-pinzamarea-106-impacto.webp)

[Rayaleta, 640×360 espejo](capturas/compacto-rayaleta-45-impulso.webp).
Los avisos de colección o historia que aparecen en algunos fotogramas
son los existentes, no tutoriales de combate.

Reproducción: `capture_coral_catalogue_combat.gd` y
`capture_coral_predator_combat.gd` con GL, `CORAL_CAPTURE_OUT`
apuntando a un directorio escribible; `CORAL_CAPTURE_COMPACT=1`
selecciona 640×360 táctil espejo en catálogo. No usar headless para
declarar evidencia visual.

## Integración y límites

Suite completa CI sigue siendo exclusivamente manual. Se registran
las pruebas específicas del combate para ambas tasas; los 15 pasos
de construcción e integridad automáticos no cambian. Sin prueba
humana/niño de diez años, escucha en dispositivo ni medida FPS de
GPU móvil. Las duraciones simuladas no son mediciones de rendimiento.
