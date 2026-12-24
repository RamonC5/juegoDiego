# 5 · Cuevas de Cristal V2 — Dos galerías, dos aventuras

**Corrección de Ramón, 24/12/2026 16:23 CET; base cc2ffd2.** La V1 prolongaba cornisas sobre el recorrido normal y no producía la sensación de «dos fases diferentes». No considerar una repisa elevada, un premio o una geoda de vuelta al mismo suelo como una nueva aventura. Prevalece en este alcance sobre 05-cristal-bifurcaciones V1; respetar [05-cristal](05-cristal.md), [Remaster 0.45](../../PROMPT_REMASTER_DEFINITIVA.md), cámara y fauna de Cristal.

## Corrección de diseño

En cada aventura, reservar una sección larga, con bifurcación y reunión en dos puntos de misión compartida. Entre ambos, una formación continua de cristal y roca forma el techo del túnel inferior y el suelo de la caverna superior. No se atraviesa desde abajo ni se cae a otra rama por un salto fallido; sólo se cambia de ruta volviendo al cruce o reuniéndose al final. No utilizar teletransportes, cambio de escena, pantalla de selector ni marcar como completado un tramo sin recorrerlo. Las dos galerías tienen enemigos ordinarios independientes, obstáculos, maniobras propias, salida común y recompensas no obligatorias. Los seis desvíos pequeños históricos siguen siendo parte de la variedad local, **no sustituyen** las dos subaventuras.

| Aventura | Tramo compacto | Galería superior | Túnel inferior |
|---|---|---|---|
| 5-1 | x 6000–9330, antes de la primera llave | Acceso escalonado, tercios de crestas de amatista, saltos entre cambios de cota y fauna de vetas altas (Prismaleta/Geodín). | Túnel bajo el macizo, peldaños bajos de cuarzo donde saltar sin golpearse con el techo, guardias de suelo que pueden pisotearse bajo el techo. |
| 5-2 | x 27700–31780, tras el puente resonante y antes de la segunda llave | Embarcar en la geoda ascendente real y elegir el momento de desembarcar en repisas; caverna con escalones y encuentros de altura. | Pasaje de geodas inferiores, obstáculos a ras de suelo y Resonajo/Geodín; avanzar y combatir sin tener que montar el transporte. |
| 5-3 | x 27400–31280, después del portón y antes del puente resonante | Geoda diagonal, corredor escalonado con crestas alternas; Esquirlín y adversarios propios en los bancos altos. | Fisura profunda con distintos saltos bajos y fauna a ras de suelo; superar los encuentros de la galería baja antes del umbral común. |

Los 3330/4080/3880 px de cada recorrido, aproximadamente 3 anchos del encuadre normal, deben recorrerse físicamente por cualquiera de las dos alternativas. Los primeros y últimos bancos son compartidos; las partes centrales son dos territorios distintos. Las especies son las mismas autorizadas del mundo (3/4/5), con instancias y territorios independientes. Limitar raycasts, persecución y proyectiles por colisión; un enemigo jamás debe reaccionar al paso del jugador por la galería ajena o atravesar el muro para seguirlo. No falsear su derrota ni desactivar el daño durante la prueba. No inventar una sexta especie, ataques nuevos de jefe, llave u objeto obligatorio. Preservar todos los IDs de colección, guardados, posición de 3 llaves, 2 faroles, 3 claros físicos, secretos y portón; dejar todas las placas/puentes obligatorios fuera de las bifurcaciones y conservar su resolución sin sonido.

## Arte y mecánicas

Cada macizo debe leerse como roca mineral anclada, con caras facetadas, cantos pronunciados, texturas originales 0.45 y apoyos físicos congruentes. Usar material existente si no se puede generar raster nuevo. Las repisas de entrada y descenso ofrecen oportunidad justa de recuperación, con techos y superficies reales. Las geodas son transportes animables con carga al permanecer quieto, señal visual y ciclos observables. Evitar flechas, textos y líneas de rumbo de adversarios, no cambiar controles, sistema de cámara, narración ni audio. La diferencia se lee desde el dibujo del túnel y la entrada de la galería, no desde un aviso.

## Aceptación

Contrastar datos de misión y manifiestos base/candidata. Cada sección por ambos carriles con controles táctiles: contactos reales, encuentro de fauna propia y ausencia de ataques cruzados a través del macizo, salida al mismo suelo, reentrada sin bloqueo; 30/60, normal y espejo compacto. Ensayar sin audio; conservar pruebas de resonancia obligatoria y puertas. Comparar GL en mismos puntos, documentar cantidad de fauna propia y por qué cambia la experiencia, no confundir una colocación focal con una partida completa, ni simulación con FPS o dispositivo real. Metadata `campaign_fork_routes_v2` con las dos envolventes disjuntas, waypoints, encuentros, origen y reunión. Las decisiones no se serializan. CI APK rápido sin suite completa automática.

**24/12 17:26:** aplicar [entradas y composición independiente V3](entradas-rutas-independientes-v3.md) a cada boca de las expediciones de este mundo.
