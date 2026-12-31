# Jefes infantiles V2 · Auditoría y ejecución

Base verificada (git fetch origin, 31/12/2026): `260b028a5e0498e49d005e308623c0bd73dab310`, origin/main y rama nueva codex/jefes-infantiles-v2 iguales inicialmente. Versión de partida 0.45.0 (último APK de main #495); la rama no se fusiona. Especificación aprobada: [19 apartados](specs/gameplay/jefes-infantiles-v2.md).

## Auditoría previa (antes de implementar)
Los ocho jefes comparten un encuentro autónomo tras tres aventuras; las 24 aventuras tienen identidades permanentes, llaves, faroles y recompensas. Sustituirlas por 24 arenas duplicadas rompería ese contrato y los guardados. Se conservan las escenas, IDs y secuencia; cada guardián tiene tres variantes de dificultad seleccionables (aventura 1/2/3). El paseo natural tras aventura 3 mantiene el tercer reto. La selección desde el mapa permite empezar por la variante sencilla incluso sin jugar las aventuras.

| Jefe | Antes (base 0.45) | Transformación V2 propuesta |
|---|---|---|
| Nudor · Bosque | Barrido, encajar raíces, tiro al cierre, tirones opuestos de liana | Esquivar raíz/choque en tronco, rebote sobre copa mareada o tiro |
| Corazán · Coral | Contrarrestar ola, bomba/rueda sumergida, tiro seco, invertir tomas | Esquivar pinza bajo el agua, atasco visible, impulso de nado o tiro a perla |
| Escaral · Ruinas | Pedal del medio sol y cambio de dos espejos | Salto sobre enterramiento expuesto; zona y salida anticipadas |
| Ventisquín · Hielo | Frenado, hebilla, inversión exacta y repisa | Evitar patinaje, aprovechar choque y tambaleo |
| Amatista · Cristal | Secuencia de figuras y tres notas | Leer huecos y onda/rebote visible, núcleo expuesto sin memoria de secuencia |
| Manglón · Pantano | Contrapeso, cola en cesta, pivote y pestillo | Evitar coletazo y aprovechar desequilibrio y agotamiento |
| Alisol · Cielo | Encadenar térmicas, cruzar aro y agarrar anilla | Esquivar picado, aterrizaje visible, rutas de rescate y viento conservadas |
| Calderón · Volcán | Puente cargado, tiro, tapas, vapor, válvula, agua | Saltos sobre ondas/brasas, enfriamiento, combinaciones graduales y rescate Tuti |

El HUD anterior pide leer 1–2 frases largas (incluyendo segundos y fases), no representa vida real. Los atlas articulados V002, fondos/terrenos V3, mandos, música, coleccionables y IDs siguen siendo valiosos. Los objetos son renovables pero la ventana se pierde si la persona no conoce las acciones. La derrota vuelve a la arena: no repetir una aventura. La nueva especificación autoriza contragolpes físicos sencillos en vulnerabilidad (incluye salto y brazada); los arrojadizos siguen siendo válidos, no se acepta contacto lateral ni golpe invulnerable.

Auditorías específicas y evidencias: [Bosque](pruebas/jefes-infantiles-v2/auditoria-bosque.md), [Coral](pruebas/jefes-infantiles-v2/auditoria-coral.md), [Ruinas/Hielo/Cristal](pruebas/jefes-infantiles-v2/auditoria-345.md), [Pantano/Cielo/Volcán](pruebas/jefes-infantiles-v2/auditoria-678.md), [HUD](pruebas/jefes-infantiles-v2/auditoria-hud.md), [QA](pruebas/jefes-infantiles-v2/auditoria-qa.md).

## Resultado local de la implementación (0.46.0 candidata)

Se implementaron los ocho ciclos reales en las arenas de producción, no en escenas de muestra. Selección de tres grados indicando una, dos o tres estrellas, con foco, controles táctiles existentes y retorno. En caso de fallo no se repite ninguna de las aventuras. La vida máxima es 3/4/5 en cada guardián; en cada apertura se acepta un golpe y solo uno. Los cambios en los guardianes no crean recompensas obligatorias, no cambian progreso ni retiran los arrojadizos que ya se habían desbloqueado.

| Guardián | Ventanas y golpe que aprende | Evidencia |
|---|---|---|
| Nudor | Árbol frena la embestida, copa mareada y bellota expuesta; la rama del camino se alza al ganar. | [Resultados](pruebas/jefes-infantiles-v2/auditoria-bosque.md) |
| Corazán | Contacto real contra una de dos rocas, esquiva libre y brazada/tiro a la perla. | [Resultados](pruebas/jefes-infantiles-v2/resultados-coral.md) |
| Escaral | Duna anticipada, aparición y caparazón vulnerable. | [Resultados 3–5](pruebas/jefes-infantiles-v2/RESULTADOS-W345.md) |
| Ventisquín | Patinaje, choque con banco de nieve y coronilla accesible. | [Resultados 3–5](pruebas/jefes-infantiles-v2/RESULTADOS-W345.md) |
| Amatista | Gema que rebota sobre el relieve o se devuelve saltando; baja a la altura de Diego. | [Resultados 3–5](pruebas/jefes-infantiles-v2/RESULTADOS-W345.md) |
| Manglón | Golpe de cola, desequilibrio y cesta que amplía opcionalmente la apertura. | [Resultados 6–8](pruebas/jefes-infantiles-v2/RESULTADOS-678.md) |
| Alisol | Picado anunciado y aterrizaje sobre una isla física; viento y rescate opcionales. | [Resultados 6–8](pruebas/jefes-infantiles-v2/RESULTADOS-678.md) |
| Calderón | Salto y brasas, vuelco y enfriamiento; escoria adicional, puente de lava y rescate de Tuti. | [Resultados 6–8](pruebas/jefes-infantiles-v2/RESULTADOS-678.md) |

Primeras oportunidades ilustradas y se retira la ayuda al aprender. Los intentos fallidos alargan aviso/apertura y reducen la presión; si Diego pierde corazones, el componente compartido puede ofrecer uno en una ventana segura, **sin curación completa** ni aumento de máximo ni escritura de juego. A partir de la primera victoria, repetir no exige nuevas llaves ni ropa.

Nuevas ilustraciones originales: 32 expresiones y ocho pares de fichas llenas/vacías, en un atlas de 595.734 bytes. El retrato cambia al recibir golpes y en el último segmento; el marco respeta el bioma, la vida no muestra números y el movimiento reducido elimina rebote/pulsos. El contador numérico que permanece a la derecha corresponde a los corazones de Diego, no al guardián. Pausa y vestuario conservan blancos de al menos 48 px, sin interceptar entrada táctil. [HUD final, metodología y capturas](pruebas/jefes-infantiles-v2/hud-resultado.md). [Selector 640×360](pruebas/jefes-infantiles-v2/selector-640.webp).

### Pruebas observadas antes de publicar

Godot 4.7.2; 48 victorias automatizadas auténticas (8 guardianes × 3 variantes × 2 frecuencias). Los pilotos controlan al héroe; no escriben vida del monstruo para ganar. Pruebas separadas falsan contactos laterales, reintentos, arsenal, mecanismos y guardados.

| Sistema | Verificación |
|---|---|
| Nudor | 90/90 a cada frecuencia; 95/95 en cada tamaño GL, 9/9 táctica/arsenal |
| Corazán | 60/60 a 30 y 60 dos pulgares; 72/72 y 69/69 GL; 16/16 arsenal, 5/5 refugio/ayuda por cadencia |
| Escaral, Ventisquín, Amatista | 144/144 a cada frecuencia; adicional 19/19 a cada frecuencia (geometría/gema); 18 victorias; seis derrotas y reintentos |
| Manglón, Alisol, Calderón | 149/149 por frecuencia GL (incluye 34 capturas); 18 victorias; 113 comprobaciones regresión específicas y 14 nuevas en táctica |
| HUD y accesibilidad | 888/888 headless, 584/584 GL; 16 vistas completas y gris |
| Selector, guardados, mando, pausa y reintento | 721/721 a 30 y 721/721 a 60; 24 combinaciones por frecuencia |
| Corazón de asistencia compartido | 32/32 a 30 y 60 en sonda de componente (no una victoria) |
| Portada, selector, IDs y animaciones históricas | 910/910 responsive, 172/172 tarjetas, 54/54 IDs, 150/150 poses, 120/120 lectura táctil, 56/56 historia y 3935/3935 entrada |
| Regresiones focales conjuntas | 28/28 tácticas, 10/10 roles, 123/123 guardianes de campaña |
| Windows exportación local | PE32+ x64 con PCK incrustada; 260/260 arranque desde paquete aislado y 721/721 integración desde el EXE empaquetado. No equivale al lanzamiento nativo. |

No se declara verde toda la batería histórica: 33/167 fallos de alcance de Coral previo reproducidos exactamente en el commit base y en candidato, ninguna diferencia pertenece al nuevo combate. Las pruebas antiguas que exigían una sola pieza, memoria, válvulas o puzles obligatorios se migraron a las nuevas reglas conservando pruebas de colisiones/guardado. [Auditoría del CI](pruebas/jefes-infantiles-v2/auditoria-qa.md).

Las rutas rápidas conocidas de W6–8 son más cortas que los tiempos orientativos (23,7–42,9 s); no añadir esperas artificiales. W1–W5 se acercan a 30/45/60 s. Debe medirse con niños cuánto tardan en descubrir la primera apertura y si las variaciones son divertidas. La física 30/60 no certifica FPS. La [sonda local de rendimiento](pruebas/jefes-infantiles-v2/rendimiento-local.json) ejecutó 120 presentaciones por guardián y tamaño desde un PE prepublicación, Mesa llvmpipe con dos hilos y sin reloj impuesto: 42,25–94,85 FPS medios en 640×360 (6 de 8 alcanzan 60), 26,27–39,18 en 1280×720. No se afirma 60 FPS en dispositivos físicos; el workflow medirá el paquete final, que se contrastará con main. Queda una prueba física en móvil/Windows de Ramón.

### Revisión de los 19 apartados

| # | Estado al publicar |
|---|---|
| 1 | GPT-6.2 Astra, xhigh, seis agentes especializados y coordinación de integración. |
| 2 | Git fetch; base y rama comprobadas exactamente en 260b028a. |
| 3 | Ocho reglas intuitivas y variantes independientes, campaña y arte preservados; validación infantil posterior. |
| 4 | Auditorías previas individuales y comparativa arriba. |
| 5 | Aviso, esquiva, fallo del guardián, apertura, un daño, reacción, ronda. |
| 6 | Ocho mecánicas temáticas y variaciones separadas. |
| 7 | Vida 3/4/5 y tiempo base 1,8/1,5/1,2 y 4/3,5/3; duración orientativa medida y límites anotados. |
| 8 | Asistencia progresiva, menor presión/velocidad, corazón opcional. |
| 9 | Vida no numérica, retratos y fichas ilustradas; señales de intro/impacto/fin. |
| 10 | Avisos corporales y de terreno, trayectoria comprometida, debilidad y primera oportunidad visual. |
| 11 | Actuación propia (mareo, desequilibrio, volcadura, choque, caída, sorpresa). |
| 12 | Jugabilidad continua, impactos genuinos y suministro renovable; sin dependencia de secretos. |
| 13 | Reintento local, invulnerabilidad, recuperación y estabilidad del perfil. |
| 14 | Animaciones de desenlace, efectos originales, apertura temática, rescate y continuación existentes. |
| 15 | Tres originales raster, ocho medallones, expresiones, efectos; 120 capturas de juego más selector. |
| 16 | Seis agentes en paralelo, integración y contratos comunes. |
| 17 | Pruebas locales indicadas; medición CI y pruebas físicas/infantiles pendientes. |
| 18 | Rama 0.46.0; los artefactos Android/Windows y registro de Actions se enlazan en PR tras aprobar las verificaciones. Vídeo de juego real entregado por separado: MP4 silencioso 44,0 s, 640×360, 30 fps, 1.320 fotogramas, SHA-256 `629ffde81a11ae84b5d32c0baf5a627e738aad69cd2dffe4c4d95fe70782194c`; reproducción con `tools/ci/record_guardian_demo.py`. |
| 19 | Aceptación técnica local: impactos, lectura, derrota y reintentos verificados; experiencia infantil y de dispositivos requieren prueba de Ramón. |

### Actions #498 · evidencia y corrección

- APK firmado [0.46.0-ci.498](https://github.com/RamonC5/juegoDiego/actions/runs/52930816341/artifacts/18316315651): versionCode 1498, mismo paquete y firma de #495, 260/260 desde el APK real. [Windows x64](https://github.com/RamonC5/juegoDiego/actions/runs/52930816341/artifacts/18315861077): arranque nativo verificado en Windows 2022 más arranque del paquete. Ambos entregados. No confundir con una primera partida en dispositivo físico.
- Matriz 60 Hz en Actions completa y correcta; 30 Hz las 24 arenas, victorias, HUD y guardados pasan. Una aserción narrativa de Tuti falla por esperar fotogramas en vez de segundos (reproducida también en main). El emulador Android abre portada y mapa, pero la captura auténtica muestra el aviso superpuesto del sistema «Viewing full screen / Got it», de modo que no se confirma la pulsación sobre Bosque. Se corrigen la medición temporal y el arnés de prueba (no el combate).
- [Comparativa A/B](pruebas/jefes-infantiles-v2/rendimiento-comparado.md) y [datos completos](pruebas/jefes-infantiles-v2/rendimiento-comparado.json): 7.680 frames reales en 64 procesos alternados, mismo renderer. Mediana de FPS por mundo −4,5% a 640×360 y +0,7% a 1280×720. Corazán y Alisol requieren atención en móvil real; no reducir la calidad para conseguir una cifra sintética.
- **Action #499: correcto.** La corrección de la prueba de Tuti pasa 56/56 a 30/60, las matrices 721/721 a 30/60 y el emulador Android confirma portada → Bosque → Nudor grado 1 con tres piezas y salto. [Action verde](https://github.com/RamonC5/juegoDiego/actions/runs/52932426450). Las correcciones son de prueba/diagnóstico, no cambia la jugabilidad de #498.
- Nueva revisión aprobada por la petición de Ramón a las 09:40 CET del 31/12: [Actuación natural y arsenal temático](specs/gameplay/jefes-infantiles-v2-actuacion-arsenal.md), desde el candidato `dc6171a`, versión 0.46.1. No fusionar.

**No fusionar a main ni develop antes de que Ramón juegue la versión y lo autorice.**

### Revisión V3 (0.46.2) · después de la prueba de Ramón

Se mantiene lo aceptado en V2 y se añade dificultad espacial: caídas recuperables por ambos laterales, refuerzos que se pueden pisar o eludir y ataques encadenados con salidas justas. El único cambio de modalidad obligatoria es el combate **terrestre** de Corazán; la campaña submarina queda intacta. [Especificación V3](specs/gameplay/jefes-infantiles-v3-reto-arenas.md) · [comprobaciones, 24 variantes y capturas](pruebas/jefes-infantiles-v3/RESULTADOS.md). El proyecto sigue en PR candidata sin fusionar; la valoración personal y los dispositivos físicos continúan pendientes.
