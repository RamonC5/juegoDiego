# Bosque Esmeralda · enlazar rebotes sin perder altura

Esta revisión parte de `origin/main` en `28ba148aa5666289ef3a6dcdd239f46e9fa4a77d` y desarrolla la [especificación de jugabilidad](../specs/gameplay/01-bosque.md). Respeta el acabado gráfico de 0.45 y no cambia los mandos.

| Aventura | Decisión | Recuperación |
|---|---|---|
| 1-1 · El despertar del bosque | Saltar mientras la rama, que se arqueó al aterrizar, vuelve a su posición. El impulso alcanza una copa sobre el claro. | Un salto normal vuelve al sendero inferior, sobre suelo firme. Se puede repetir de inmediato, sin perder una llave. |
| 1-2 · Las copas del bosque | Con Ramón, acertar con la lengua al fruto que retiene la rama. Elegir entre saltar al atajo o esperar en el tronco hasta que pase el patrullero. | Fallar no desmonta ni bloquea el sendero. La fruta y la rama se rearman al perder el salto, sin reiniciar la aventura. |
| 1-3 · Las raíces de Nudor | Enlazar rama, liana y copa tras leer la trayectoria del ave anunciada por su sombra. | Si Diego se suelta pronto, una red de hojas lo recibe y se puede volver andando o saltando hasta el pie del árbol. |

## Los tres tramos

Las coordenadas se expresan en píxeles de la escena jugable.

- **1-1:** la rama de aprendizaje está en (438, 526); el suelo firme está a y=600 y la primera copa, entre x=407 y 585 a y=346. El hombro de la rama permanece unido al árbol; la punta flexible y los brotes ilustrados señalan su recuperación. Solo un salto desde contacto real, entre 0,13 y 0,53 s tras aterrizar, transforma el salto normal en uno de 1070 px/s. No se repite el impulso por mantener pulsado ni por usar la corrección aérea. La hoja `world_01_level_01/leaf/2115/470` pasa a (465, 293).
- **1-2:** el origen de la maniobra es x=7210; el fruto está en (7477, 371), la rama desplegada en x=7455–7673 a y=384 y el tronco seguro en x=7687–7835 a y=408. La rama se inclina hacia un apoyo físico visible; la fibra trenzada termina en el fruto, y el tronco de espera se apoya en una raíz visible. Bananeco conserva la plaza existente y patrulla x=7976–8104; el refugio permite esperar sin que la patrulla alcance el tronco. La ruta de liana a pie no depende del fruto. La rama tarda 0,60 s en desplegarse, y perder el salto baja al sendero y habilita otro intento. Sigue la misma hoja de salida del salto sobre Bananeco, `world_01_level_02/leaf/7550/551`, ahora en (8002, 282) en lugar de (7989, 274). La hoja de la copa no cambia.
- **1-3:** la cadena empieza en x=11580. Dos ramas en (11686, 518) y (11931, 354) acercan a Diego a una liana de 150 px, anclada en (12040, 54). La copa está entre x=12137 y 12353, a y=193; la red de hojas da apoyo entre x=11966 y 12337, a y=505–557. Plumín, del repertorio local, es un peligro del escenario y no suma una plaza de fauna. Se descubre la entrada desde el sendero inferior, sin cerrar esa vía. La sombra cenital se proyecta en la rama de decisión y en la copa; la alcanza la cámara normal incluso cuando la red queda fuera de campo. Se anuncia durante 0,94 s; el vuelo dura 0,84 s, con 2,45 s de descanso tras cruzar. Si la trayectoria no está en cámara no causa daño. Este cruce visible no es una nueva zona secreta. La hoja `world_01_level_03/leaf/12785/385` pasa a (12063, 265) para señalar el nudo. La red usa arte raster original generado para este tramo (WebP 800×159 con transparencia); la ilustración nunca reemplaza su colisión.

Los avisos se leen por silueta, movimiento y posición, no solo por color o sonido. Pausar detiene los mecanismos. La remodelación reutiliza la física de apoyo, el agarre de lianas y la montura existentes; las ramas y la red no introducen controles ni cambios en los otros mundos.

## Contrato de campaña

- Las escenas de las tres aventuras y de Nudor siguen accesibles desde el selector, también con un perfil nuevo. No se escribe ninguna victoria por entrar. Nudor conserva el combate con objetos lanzados, no pisotones.
- Tres llaves distintas abren la puerta. Las ramas, copas y la red de hojas no sustituyen ninguna. Siguen existiendo dos faroles jugables sin curación y tres claros físicos por fase. Se conservan los mandos clásicos, su espejo y el progreso entre partidas.
- El presupuesto de opcionales sigue en 74/80/86 piezas, incluidos cristales y fragmentos. Los desvíos señalan premios existentes sin cambiar los ID de la colección. Continúan las 3/4/5 especies locales. Los tótems y los secretos ya aprobados de 1-1 y 1-2 no cambian.
- La gruta bajo las raíces de 1-3 sigue siendo una propuesta sin validar y desactivada. No debe confundirse con el cruce alto visible ni con su red de recuperación.

## Capturas

Vistas de la escena real con Godot 4.7.2, Compatibility, 1280 × 720:
[rama al recuperar](../pruebas/bosque/1-1-rama.jpg) ·
[salto sincronizado](../pruebas/bosque/1-1-impulso.jpg) ·
[fruto con la rama tensada](../pruebas/bosque/1-2-fruto-tensado.jpg) ·
[rama desplegada](../pruebas/bosque/1-2-fruto.jpg) ·
[sombra desde la rama de decisión](../pruebas/bosque/1-3-sombra.jpg) ·
[vuelo de Plumín](../pruebas/bosque/1-3-vuelo.jpg) ·
[contacto con la red](../pruebas/bosque/1-3-red.jpg).
[Origen y recorte del arte](../pruebas/bosque/arte.md).
La captura coloca a Diego cerca de la maniobra: no es una pasada completa.

```bash
godot --rendering-method gl_compatibility --fixed-fps 60 --path . \
  --script tools/tests/capture_forest_gameplay.gd -- /tmp/bosque
```

## Verificación

Las [fichas v2](../DINAMICAS.md#bosque-esmeralda--rebotes-lianas-y-copas) expresan el orden del diseño y los tres claros del esquema documental. No imponen prerrequisitos al selector ni convierten el claro intermedio en un tercer guardado.

```bash
python3 .agents/skills/crear-dinamicas-salto-heroes/scripts/validar_dinamicas.py --actual \
  docs/niveles/world_01_level_0{1,2,3}.json \
  docs/dinamicas/{ramas_elasticas,fruta_tensada_bosque,cruce_copas_ave_bosque}.json
python3 -m unittest discover -s .agents/skills/crear-dinamicas-salto-heroes/scripts -p 'test_*.py'
for fps in 30 60; do
  godot --headless --fixed-fps "$fps" --path . --script tools/tests/test_forest_mechanics_acceptance.gd
  godot --headless --fixed-fps "$fps" --path . --script tools/tests/test_forest_campaign_acceptance.gd
done
```

Pasaron las seis fichas y las 24 pruebas unitarias del validador. Validar estos datos no prueba que una copa sea alcanzable ni mide la duración real. En 1-1 se mantiene el objetivo de **9,2–10,94 minutos estimados**; los cronómetros de pruebas con entradas simuladas no equivalen a una primera partida del público objetivo.

El recorrido de aceptación usa las tres escenas cargables desde el catálogo real y conduce al personaje con entradas normales simuladas, sin colocarlo directamente en la meta. Se excluye el combate para que mida la navegación. Tras tocar cada farol con dos corazones, el guion confirma que no cura, inyecta la derrota y llama al reintento normal para comprobar que se recuperan posición y llaves del intento. También congela un salto durante la pausa, guarda el tiempo y las tres llaves al llegar, vuelve a leer el perfil y carga la arena de Nudor sin escribir una victoria.

`test_forest_campaign_acceptance.gd` pasó **184/184 a 30 FPS** y **184/184 a 60 FPS** en Linux. Estos son los tiempos de la simulación con el combate aislado, no tiempos objetivo de una primera partida.

| Aventura | A 30 FPS | A 60 FPS |
|---|---:|---:|
| 1-1 | 260,48 s | 260,48 s |
| 1-2 | 424,30 s | 424,30 s |
| 1-3 | 460,23 s | 460,23 s |

La suite `test_forest_mechanics_acceptance.gd` pasó **50/50** a 30 y a 60 FPS con Godot 4.7.2 Linux. Comprueba el fallo y el reintento sin recargar, el impulso único incluso con doble toque, el salto del tronco a la copa y la salida desde la red, incluidos un solapamiento forzado fuera de cámara que no causa daño y el rearme seguro por reaparición. También se ejecutaron estas sondas focales a ambas tasas:

- **1-1:** 4/4 por tasa. Saltos prematuro y tardío, velocidad vertical de salida de ≈−652 px/s; el sincronizado en 0,15 s da ≈−1067 px/s y alcanza la copa. Una segunda consulta del impulso en el mismo salto devuelve cero; otro aterrizaje permite repetir.
- **1-2:** `test_forest_mount_targets.gd`, 30/30 por tasa. Fallar la lengua desde el suelo, activar con un salto, aterrizar sobre la rama y probar tanto el salto directo a copa como la espera sobre el tronco; caída al sendero y rearme sin muerte.
- **1-3:** Desde el sendero, la comprobación sigue la bifurcación por contacto, con la cámara por defecto. Confirma la sombra en la rama con la red fuera del encuadre a 1280 × 720 y que la pose del ave se congela al pausar. Contacto con ramas y liana, suelta corta y salida a pie desde la red, repetición hasta la copa, ciclo de aviso/cruce, protección fuera de cámara y restauración en la reaparición.

En esta revisión se repitieron a 30 y 60 FPS las llaves de las copas (40/40), las dianas de Ramón (30/30) y las remontadas del Bosque (33/33). El ensayo transversal de rutas de elección pasó 218/218 a 60 FPS. A 30 FPS presenta dos fallos previos en Costa de Coral 2-3, reproducidos en la base sin esta revisión; las comprobaciones del Bosque en esa suite pasan. Las comprobaciones de Linux no sustituyen la ejecución en Windows ni la prueba Android; ningún resultado automatizado demuestra la dificultad de una primera partida en un teléfono físico.
