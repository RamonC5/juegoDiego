# Fauna v5 · caza continua durante la preparación

Referencia de reproducción: `main` `d2f26117f92b32f53cb4c8d16bb396704f735d5a`,
árbol `b004f1d8ef29a4319d7942d00651e642ebbca707` (APK rápido #433).
Ramón comunicó que en la versión que probó los enemigos todavía no lo seguían
a su satisfacción. No consta qué dispositivo o compilación instalada utilizó.
La reproducción sí está vinculada al árbol exacto del #433.

## Causa reproducida

La v4 medía el desplazamiento sobre todo en ROAM/RECOVER, a veces con
un eje deliberadamente lento. El estado TELL llamaba `_hold`: cuando
la criatura comenzaba a preparar el golpe, se quedaba quieta aunque
Diego se alejase visiblemente. La velocidad normal de patrulla era
muy inferior a la de Diego (marcha 210, carrera 330 px/s).
Los límites de la persecución mezclaban un radio alrededor del hogar,
A/B y soporte físico.

Prueba independiente en escenas reales del selector, **todos los enemigos
activos**, una colocación física de Diego, sin cambiar ataques ni estados:
20 de 22 ensayos alcanzaron TELL en la referencia. Los veinte mostraron
**0 px de movimiento del enemigo** mientras Diego se movía 53–238 px
durante la preparación todavía visible, con entrada normal a marcha
o carrera. En los dos ensayos restantes otra amenaza alcanzó a Diego
antes del gesto de Solrueda: no se cuentan como evidencia de TELL.
Esto reproduce el defecto observado y explica que las pruebas anteriores
de detección o movimiento a ritmo lento no fueran suficientes.

## Cambios de comportamiento

- La locomoción de caza aumenta por especie, con aceleración y frenada,
  distinguiéndose de la patrulla tranquila. La preparación continúa
  mientras el cuerpo persigue a Diego y busca distancia de ataque real.
  El origen y destino se recalculan antes de soltar; si no hay acción
  viable todavía, el cuerpo sigue persiguiendo. La trayectoria ya
  comprometida permanece física, sin teledirección.
- El enfriamiento regula cuándo vuelve a atacar, no obliga a quedarse
  inmóvil hasta el final de la recuperación. Mantiene memoria limitada
  si pierde visión, y no abandona al objetivo legítimamente visible por
  alcanzar un extremo de patrulla o la distancia a su origen. La anticipación de cámara
  compacta puede recortar al enemigo que sigue a Diego: la persecución
  previamente adquirida se conserva mediante visión física y alcance,
  sin permitir que ataque invisiblemente desde fuera de cuadro.
- El terreno, las ramas, los apoyos, las posiciones de desembarque,
  las zonas protegidas de las lianas, los faroles, portones y nichos
  de Ruinas conservan excepciones físicas de equidad. El mono no vuela
  fuera de una rama y una vasija auténticamente anclada no cambia de pedestal.
  No se aumentan puntos de vida, daño, número de ejemplares o tamaño.

## Contraste visual y físico integrado

[Comparativa a 640×360 en OpenGL Compatibility](comparativa.webp);
ambos lados muestran el mismo tiempo de 0,85 s tras empezar la
preparación, en escenas con toda la fauna viva, con input táctil clásico
simulado a carrera real de 330 px/s. La distancia cambia por la conducta
física, no por una recolocación de depuración ni un icono.

| Escena | Enemigo en TELL, base | Enemigo en TELL, v5 | Pico real v5 |
|---|---:|---:|---:|
| 1-1 Lengüín x8640 (45 actores activos) | 0 px | 201,93 px | 305,04 px/s |
| 3-2 Pilastrón x37205 (19 actores activos) | 0 px | 185,11 px | 285 px/s |

Los dos mantuvieron los tres corazones durante esta muestra de preparación.
[Datos medidos por desplazamiento real](medicion-compatibility.json).
Este ensayo usa la versión de desarrollo en Godot 4.7.2; no es una
instalación APK en Android ni una prueba humana en teléfono. La marcha
de 210 y la carrera de 330 se contrastan separadamente en las suites físicas.

La sonda `tools/tests/probe_fauna_v5_live.gd` se ejecuta en el árbol
referencia/candidato con `FAUNA_V5_OUT=/tmp/registro.json` y
`-- --fps=60`. `FAUNA_V5_TOUCH=1` manda arrastres reales de pantalla
simulados; su arrastre completo activa carrera. `FAUNA_V5_FILTER`
limita especies; `FAUNA_V5_CAPTURE` guarda fotogramas si hay pantalla.
El diagnóstico no acredita en sí el paso de ninguna aventura completa.

## Aceptación focal v5

- [Bosque](../bosque-fauna-v5/RESULTADOS.md): base #433 63/100;
  candidato 100/100 en 30 y 60 Hz físicos normales y 102/102 en 30 y
  60 Hz compactos con toque espejo. El recorrido a velocidad real, el
  movimiento durante TELL y la inversión antes de emitir se miden por
  posiciones físicas. También pasan 334/334 de decisiones, 86/86 de
  persecución anterior adaptada a límites físicos, 32/32 de lectura,
  24/24 de lianas y 43/43 de barrancos a ambas cadencias.
- [Ruinas](../ruinas-fauna-v5/RESULTADOS.md): base #433 32/49;
  candidato 49/49 en las cuatro combinaciones físicas 30/60 normal y
  compacto. Incluye persecución de Arcilón a más de 830 px de su
  aparición y movimiento inversor de Dunizco/Solrueda durante TELL,
  junto a ocho regresiones de ataques, esquiva, cámara, pausa y
  desembarcos. Sin ataques simultáneos en la recepción compartida.
- En la vista compacta, el adversario previamente detectado continúa
  si conserva visión física aunque su cuerpo se recorte unos pasos
  por anticipación de cámara; se mantiene la seguridad: sin iniciar
  una preparación o golpe no legible desde fuera de cuadro.
- Motor 4.7.2, importación de recursos y scripts correcta. No equivalen
  a una prueba humana en el teléfono del usuario.

## Aislamiento y portones

- Alcance de las 24 aventuras y ocho guardianes: 786/786 a 30 y 60.
  Conserva las plazas, diseños, anatomía, distribución, recursos, rutas,
  secretos, guardados, geometría, llaves y portones.
- HUD de avance y portones de las 24 fases: 288/288, a 60.
- Catálogo de fauna de las 24 aventuras: 6457/6457 a 60, incluida
  progresión, plazas, identidad y regeneración.
- Salida terminal de Bosque con fauna viva: 22/22 a 30/60, espera de
  cinco segundos en el portón y cruce sin daño, sin inmunidad o máscaras.
  Se corrigió una expectativa histórica de esta prueba que esperaba
  `forest_plan_locked` durante TELL, aunque desde v3 no se compromete
  hasta ejecutar. El criterio correcto también pasa 22/22 en la
  referencia #433; no se relajaron las comprobaciones físicas.
- Compilación automática, integridad y firma conservadas. Las pruebas
  completas de GitHub Actions se ejecutan solamente por instrucción
  de Ramón; las comprobaciones de esta revisión son focales locales.
