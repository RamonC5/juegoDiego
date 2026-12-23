# Costa de Coral V8 · entrega del relieve

**Base:** main `fd09cbb348bc155923096addbce953078e335fd6` (documentación sobre #438), spec aprobada a las 21:33 CET del 23/12/2026. Fetch de `github/main` y árbol de base verificados. Cambios sólo de aventuras Coral y consultas compartidas con opt-in/fallback; otros siete mundos y Corazán protegidos. No se cambia versión, firma, mandos, persistencia, jefe o nº de llaves/faroles.

## Qué se ha implementado

- 26 parcelas de autoría (9/8/9) sobre ≈14.050 / 9.210 / 7.975 px de trazado, retirando el suelo plano anterior dentro de sus spans; pendientes y normales físicas suaves, recovecos, arcos, escalones, apoyos y depresiones. Las columnas genéricas restantes reciben contornos realmente erosionados; mecanismos de ancla, redes y esclusa conservan sus formas de contacto. No es un fondo inclinado pintado sobre colisión plana.
- 2-1: rompiente con apoyos emergidos, terrazas/jardín, arco y cascada de burbujas; 2-2: muelles escalonados, tres pecios con tablones en pendiente, carga/rueda y remansos; 2-3: cañón de arrecife, cambios de profundidad y ascenso al faro. 12 corredores alternativos comprobados por cápsula y horneados (4 por fase), 3 recorridos alternativos completos con fauna y mandos.
- Lecho local interpolado y consultado con búsqueda binaria, superficie horizontal, salida voluntaria mediante brazada junto a apoyo real. Se conservan nado 360°, impulso de delfín, Acción y cámara suave; sin poner texto de ayuda nuevo en aventuras fuera de Bosque 1-1. El perfil físico nunca mueve a Diego por coordenadas.
- Fondos, materiales y cimientos originales 0.45 recortados al perfil y reusados con UV local, sin estirar. Arco posterior de pecio anclado visualmente al fondo sin collider falso. Las comparativas A/B reales se realizaron con cámara idéntica (ver ARTE.md).
- Se preservan exactamente censo de fauna normal por especie 49/42/39, predadores 13/17/11, tallas, refugios, 3 llaves, 2 faroles, secretos, 74/80/86 manifest de premios e IDs. Un espada extiende su corredor izquierdo con comprobación anatómica real; el resto de predadores no pierde plazas. Brincamar/Pinzamarea/Rayaleta/Erifaro/Tintapop respetan hábitat, colisión y ataque V5. Erifaro rueda al comprometer un ataque en talud apto, sin variar daño.

## Validación física y visual local

| Banco específico | 60 Hz | 30 Hz |
|---|---:|---:|
| [Rutas y física real](RUTAS-QA.md) | 264/264 · 26 ida/vuelta | 155/155 · 7 en compacto, 9 comprobaciones táctiles |
| [Agua y apoyos](AGUA.md) | 28/28 | 28/28 compacto con mando virtual |
| [Pecios inclinados](../coral-pecio-relieve/RESULTADOS.md) | 43/43 | 43/43 compacto táctil |
| [Fauna física y censo](FAUNA.md) | 66/66 | 66/66 |
| Dinámica Pinzamarea/Erifaro/Rayaleta | 13/13 | 13/13 |
| Espada entra en rompiente | 8/8 | 8/8 |
| Alcance Coral V8 | 71/71 | — |
| Alcance global 24 aventuras + 8 arenas | 1560/1560 | — |
| Arte y soportes | 64/64 headless, 64/64 GL materiales; 12 comparativas A/B, 2 recapturas del cimiento | láminas compactas incluidas en A/B |

Rutas locales de QA: todas las maniobras validadas con 3 corazones, cero penetraciones de sólidos y 3.786 rayos de perfiles/144 muestras de sólidos por modalidad. Las pasadas de una sola cara antiguas son legítimas (contadas aparte, no se excluye relieve nuevo). La ruta baja de Costillas requiere más habilidad; la alternativa alta se cruza físicamente ida/vuelta sin daño. Sin simulación de victoria, cambios de posiciones durante recorridos, inmunidad artificial ni colisiones deshabilitadas en recorridos vivos. Las pruebas aisladas de geometría/pecio separan la fauna explícitamente.

## Campaña completa, todo el censo activo

`test_coral_swim_combat_route.gd`: desde la aparición y aguas originales, sin recolocar a Diego durante la aventura, recogida 3 llaves, portón real, persistencia, pausa, ambos faroles y reintentos, acceso a Corazán. El conductor elige microtramos físicamente libres y la alternativa alta de Costillas; el carril inferior del pecio se prueba a su cota real. Las muertes, cuando ocurren, usan el menú y farol real. No se modifica la IA ni la salud durante el recorrido.

| Fase | Base #436 60 Hz | V8 60 Hz | Resultado 60 | Base #436 30 Hz | V8 30 Hz | Resultado 30 |
|---|---:|---:|---:|---:|---:|---:|
| 2-1 | 345,38 s | 330,23 s | 42/42 | 333,07 s | 331,23 s | 42/42 |
| 2-2 | 281,22 s | 300,78 s | 34/34 | 288,33 s | 289,97 s | 34/34 |
| 2-3 | 335,23 s | 325,60 s | 50/50 | 333,93 s | 416,23 s (1 reintento desde farol) | 59/59 |

Total 60: 126/126, 30: 135/135. La revisión no alarga la longitud del mundo. En 60 Hz las tres aventuras quedan dentro de ±10% de la duración registrada en #436; las dos primeras también a 30. La tercera a 30 incluyó un tramo repetido por derrota, no se atribuye el tiempo adicional a alargar geometría; no hay una medición sin reintento a 30 de esa fase. La proporción de longitud en aguas oceánicas medida es 71,89%, 73,01% y 64,87%, conserva mayoría submarina y largos tramos de agua; no se ha medido la proporción temporal de nado activo ni certificado el objetivo orientativo 75–85% temporal de 2-3.

## Rendimiento y límites

- Comparaciones A/B de escenas reales, material retenido y cálculo de rutas offline. Se eliminaron del montaje habitual ~104/103/80 ms de búsqueda de corredores en esta máquina (medición aislada, no FPS). En [autoría](AUTORIA.md) consta el bake de las 26 rutas principales y 12 alternativas, verificadas contra cápsula y terreno.
- [ARTE.md](ARTE.md) detalla llamadas de dibujo a cámara fija, 1280/640, límites y cimiento recapturado. No se afirma una mejora universal de FPS ni que el título sostenga 60 FPS en todo teléfono. Las tasas fijas de simulación no equivalen a rendimiento de dispositivo. Pendientes: perfil de GPU/CPU sostenido en móvil real y prueba de un jugador; tampoco se presenta como remaster total de todos los activos.
- Se actualizaron exclusivamente los contratos de scope V5 y global con deltas autorizados, manteniendo referencias históricas. Se adaptan conductores de pruebas antiguos, no el daño ni las aserciones de victoria. Primera simulación directa del pecio chocó con la inclinación, y fue corregida para usar la ruta físicamente abierta; primera ruta baja de Costillas tuvo bloqueo de combate y se validó la alternativa alta. Las pruebas completas de Actions (incluido emulador Windows/Android) quedan manuales. La APK automática comprueba exportación, firma y recursos.

### Evidencias reproducibles

[Autoría](AUTORIA.md) · [Agua](AGUA.md) · [Fauna](FAUNA.md) · [Pecios](../coral-pecio-relieve/RESULTADOS.md) · [Rutas](RUTAS-QA.md) · [Alcance](ALCANCE.md) · [Arte](ARTE.md). Capturas [2-1](2-1-ab-escena.webp), [2-2](2-2-ab-escena.webp), [2-3](2-3-ab-escena.webp).

Regresión adicional de combate submarino V5: **302/302** (impulso 57/57 a cada tasa; catálogo 94/94 a cada tasa, incluido táctil espejo, defensa, caza y derrota física). Tres plazas cambiaron de home con el relieve y la toma de contacto se valida desde su lado libre; no se redujo ninguna aserción. Ver ALCANCE.md.
