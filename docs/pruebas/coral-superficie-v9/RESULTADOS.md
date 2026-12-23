# Costa de Coral V9 · entrega y verificación

Base exacta de la revisión: main `72fd00616ccdef8354930c0565f606fa6b9ed0f3` (APK #439). [Spec aprobada el 23/12/2026, 23:07 CET](../../specs/gameplay/02-coral-aventura-olas-v9.md). Se cambió el diseño principal de las tres aventuras y de Corazán; la distribución ya no depende de la longitud submarina V8.

## Cambios de juego

- Trece ensenadas principales, once pozas saltables de superficie, dieciocho perfiles secos y trece parcelas submarinas físicas, con trece corredores principales y once alternativas horneadas. El mar horizontal conserva cota y respuesta de nado.
- Playa y rompiente (2-1), muelles, balsas con peso y polipastos, pecios inclinado/navegables (2-2), acantilados, surgencia y remontada al faro (2-3). Variación de apoyos, saltos y profundidad. Los mecanismos tienen consecuencias físicas, no se limitan a una animación. [Autoría](AUTORIA-RUTAS.md) · [Mecanismos y capturas](MECANISMOS.md).
- Se conserva el impulso ofensivo V5. Fauna terrestre, anfibia y submarina asociada a terreno real; ataques de pez emergente desde el agua hacia apoyos, perseguidor en profundidad, rodadura del erizo sobre pendiente. La densidad especial se revisó al acortar los sectores acuáticos (13/17/11 → 8/12/9); todas las especies y los 49/42/39 normales, tallas y refugios permanecen. [Fauna y pruebas](FAUNA.md) · [Alcance](ALCANCE.md).
- Corazán tiene cuatro cornisas de roca, dos bombas sumergidas, corriente de ascenso, pinza/oleada, dos fases y seis impactos reales mediante objetos lanzados desde seco, con munición renovable y protección contra un tiro antes de vulnerabilidad. [Corazán V9](../coral-v9-jefe/RESULTADOS.md).
- Máscara de unión irregular arena/roca, roca y madera originales sin estiramiento alto, apoyo coralino proporcionado, agua pintada y cámara que anticipa la recepción sobre el mar. Se suprime sólo el aviso introductorio genérico de colección en estas aventuras (los premios reales se siguen notificando). Historia y progreso intactos.

## Recorridos completos

Los seis recorridos completos reales pasaron **158/158**, con 64.965 muestras de cápsula, cero penetraciones de sólidos y cero poses de nado seco no válidas. Las seis partidas cruzaron el portón, recogieron las tres llaves, activaron ambos faroles y conservaron los guardados. Se corrigió un atasco reproducible de 16 muestras en un extremo del pecio de 2-3: bisel físico y visual coordinado, sin mover el lecho ni cambiar daño; los recorridos finales de ambas tasas no reprodujeron el defecto.

| Fase | Superficie / nado 60 Hz | Superficie / nado 30 Hz compacto | Duración activa 60 / 30 | Ciclos completos |
|---|---:|---:|---:|---:|
| 2-1 | 62,58% / 37,42% | 63,14% / 36,86% | 251,87 / 248,97 s | 6 / 6 |
| 2-2 | 56,26% / 43,74% | 57,17% / 42,83% | 245,15 / 245,17 s | 6 / 6 |
| 2-3 | 63,31% / 36,69% | 64,40% / 35,60% | 225,75 / 225,83 s | 4 / 4 |

Ver [RECORRIDOS-QA.md](RECORRIDOS-QA.md) y [métricas reproducibles](METRICAS-RUTAS.json) para tiempos registrados por el estado físico de Diego, reintentos, pausas, muestras y ciclos. La meta 60% superficie / 40% nado se verifica con tolerancia ±5 puntos, no por porcentaje de terreno. Se distingue nado con cuerpo completamente bajo el agua del nado superficial; el modo acuático real cuenta como nado. La entrada voluntaria desde balsa se cuenta como superficie hasta que los pies entran al agua; a 30 Hz hubo un paso de 1,77px sobre la lámina con cuerpo en caída y rig de nado apagado, seguido de inmersión real inmediatamente. No equivale a una partida humana.

## Evidencia local focal

| Contrato | Resultado |
|---|---|
| Colisión de relieve emergido y sumergido, claros, agua | 86/86 a 30 Hz, 86/86 a 60 Hz |
| Rescate físico en cada isla, contacto lecho, flujo y brazada | 33/33 a 30 compacto y 33/33 a 60 |
| Cámara al saltar e invertir (1280 y 640) | 18/18 a cada reloj; perfil focal de V5 90/90 |
| Rompiente, balsa, cabrestante, cascada | 46/46 a 30 y 46/46 a 60 |
| Pecios 2-2, dos rutas, rueda, premio, reset | 43/43 a 30 compacto y 43/43 a 60 (banco geométrico sin fauna, que se prueba aparte) |
| Contornos naturales, secretos, labios físicos | 117/117 |
| Materiales y soporte original | 64/64 |
| Identidad de los ocho biomas | 145/145 |
| Corazán en sus dos fases | 65/65 a 30 mirroring y 65/65 a 60; victoria real desde reinicio, 3 corazones |
| Corazán: arsenal, roles, tácticas | 16/16, 13/13, 23/23 |
| Historial de colección y ámbito de Coral | 167/167 |
| Aislamiento global 24 aventuras y 8 guardianes | 2047/2047 |
| Secretos, cristales, balsas y guardados anteriores 2-1/2-2/2-3 | 112/112 |
| Fauna: censo y hábitat real | 650/650 a cada tasa |
| Fauna: persecución, ataque, defensa y brazada | 132/132 a cada tasa |
| Depredadores: refugios, ventanas y ataque real | 56/56 + 44/44 a cada tasa |
| Corazán: doble pulgar real, normal y espejo | 10/10 en compacto30 |

Comandos de cada banco y metodología en los informes enlazados. Las tasas fijas son de simulación, no un benchmark de FPS de un móvil. Las pruebas aisladas de geometría no sustituyen partida completa con fauna activa. No se hizo playtest humano de un niño de diez años ni comprobación física en un teléfono. CI conserva exportación, firma e integridad automáticas y suite completa manual.

## Comparativas gráficas

Capturas reales A/B tomadas en las mismas coordenadas de cámara a 1280×720 y 640×360. Ver [ALCANCE.md](ALCANCE.md). En particular, los puntos de superficie de V8 eran espacio acuático o plano, mientras V9 dispone de terreno físico y apoyos.

- 2-1: [normal](2-1-ab-1280.webp) · [compacto](2-1-ab-640.webp)
- 2-2: [normal](2-2-ab-1280.webp) · [compacto](2-2-ab-640.webp)
- 2-3: [normal](2-3-ab-1280.webp) · [compacto](2-3-ab-640.webp)

La ejecución [comparativa de rama previa](https://github.com/RamonC5/juegoDiego/actions/runs/51452108834/artifacts/17711289209) verificó la técnica de captura en GitHub con un candidato intermedio, no es la comparación del árbol final. Las láminas de este directorio son las recapturas locales de los puntos finales.
