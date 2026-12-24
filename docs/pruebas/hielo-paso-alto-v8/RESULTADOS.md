# Cumbres de Hielo · Dos fases dentro de cada fase (V8)

Base `cc2ffd2` (APK #458), [spec V8](../../specs/gameplay/04-hielo-bifurcaciones.md). No se contabilizan como rutas autónomas los espolones V7. Cada aventura ahora tiene un paso alto completo separado del valle: cuatro accesos escalonados, tres bloques independientes de altura y tres recepciones graduadas de vuelta, con apoyos de rescate dentro del corredor alto. Las dos opciones entran y salen por los mismos hitos, sin cambiar las tres llaves ni los faroles.

| Aventura | Longitud horizontal entre encuentro y reencuentro | Pista del valle (fauna original vinculada) | Paso alto (plazas nuevas) |
| --- | ---: | --- | --- |
| 4-1 | 3.230 px | 3 nativos | Patifilo y Copalud. Cresta de pendientes y saltos con recepciones. |
| 4-2 | 3.720 px | 2 nativos | Balumba y Copalud. Aguja propia de hielo que responde por aproximación al corredor alto. |
| 4-3 | 3.770 px | 3 nativos | Ventón y Balumba. Fractura por peso, aviso y salida de rescate dentro de la cornisa. |

El desnivel central es aproximadamente 600–740 px respecto al valle, con regiones disjuntas de fauna y dos apoyos estables para enemigos por ruta alta. El primer salto es voluntario, no una selección de texto; caminar de frente mantiene el curso histórico. El helper común liga las plazas originales de las ventanas al valle y agrega exactamente dos nuevas de especie ya introducida por fase. El roster sigue 3/4/5 y los índices de fauna anteriores permanecen. La inercia se verifica por el controlador y el mismo contacto físico de pie; siguen cuatro zonas de nieve, sin crear quinta pausa de frenado. El portón y los secretos quedan fuera de las ventanas escogidas.

Las recompensas no se generan otra vez: se mueven dos piezas `derrape` de la ventana local (entrada y parte central), conservando el identificador persistente histórico:

- 4-1: `15330/525`, `17510/551`.
- 4-2: `18520/551`, `21250/490`.
- 4-3: `9560/551`, `12000/490`.

Las cuatro áreas de nieve, faroles y llaves mantienen su autoría. El resto de los premios no se vuelve a distribuir.

## Ensayo real de rutas y fauna

Se cargan las tres escenas reales de aventura. La colocación diagnóstica inicial se hace únicamente sobre la entrada común del paso; toda la subida, descenso, combate/evitación, contacto de apoyos y salida ocurre mediante el controlador real. **Fauna viva, colisión y daño normales**, sin invulnerabilidad de ensayo ni recolocación intermedia. Ambas ramas llegan al mismo punto de valle con vida; el test registra dos o más criaturas propias distintas por rama, adquisición reactiva real y ausencia de alerta cruzada. La aguja de galería de 4-2 se activa solo en la rama alta, y en 4-3 el contacto de peso arma y rompe la cornisa propia, sin activación desde el valle. Una sonda adicional, iniciada deliberadamente sobre la costra real reconstruida, comprueba los cuatro casos del fallo de salto: aviso por peso, pausa sin avanzar el reloj, caída recogida sobre la repisa intermedia del mismo corredor y reencuentro físico conservando corazones. No se contabiliza esa colocación como parte de un cruce completo.

| Variante | Aserciones |
| --- | ---: |
| 60 Hz normal | 41/41 |
| 30 Hz normal | 41/41 |
| 60 Hz compacto espejo | 41/41 |
| 30 Hz compacto espejo | 41/41 |
| **Total** | **164/164** |

En las cuatro variantes de la prueba, 4-1 y 4-3 conservaron 3/3 corazones en ambos caminos. En 4-2 el valle conservó 3/3 en las cuatro variantes al leer la caída visible del carámbano y saltar las esquirlas; el paso superior llegó con 3/3 a 30 Hz y 2/3 a 60 Hz en ambos formatos. Se documentan los daños legítimos; el primer conductor sin esa lectura llegó a perder dos corazones en compacto, por lo que se repitió con la evasión visible, no ajustando la inmunidad. No hubo derrotas ni sustitución del control por teletransporte. Las rutas cuentan con márgenes y esquirlas de aviso, no daño invisible ni la obligación de pelear al enemigo del otro corredor.

La prueba geométrica previa a activar fauna (27/27) sirvió para calibrar apoyos, **no** se contabiliza como cruce con fauna. La primera pasada con fauna detectó un acceso de array tipado de colisión contra un cuerpo enemigo; se añadieron guardas de tipo tanto al paso nuevo como al espolón V7 y se repitió sin esos errores.

## Regresiones

- Microdesvíos V7: 46/46.
- Ritmo previo de Hielo: 38/38.
- Aventura completa por su camino histórico, recogiendo las llaves, faroles y portón: 106/106 a 60 Hz.
- El censo del ensayo histórico de fauna pasa de 12/15/16 a 14/17/18 exclusivamente por las dos plazas nuevas de cada paso: se actualiza esa aserción exacta, el recorrido vivo íntegro queda **82/82**.

Comandos principales (binario Godot 4.7.2, Linux):

```sh
godot --headless --path . --fixed-fps 60 --script tools/tests/test_ice_high_pass_v8.gd -- --ticks=60
godot --headless --path . --fixed-fps 30 --script tools/tests/test_ice_high_pass_v8.gd -- --ticks=30
godot --headless --path . --fixed-fps 60 --script tools/tests/test_ice_high_pass_v8.gd -- --ticks=60 --compact --mirror
godot --headless --path . --fixed-fps 30 --script tools/tests/test_ice_high_pass_v8.gd -- --ticks=30 --compact --mirror
godot --headless --path . --fixed-fps 60 --script tools/tests/test_ice_forks_v7.gd -- --ticks=60
godot --headless --path . --fixed-fps 60 --script tools/tests/test_ice_rhythm_replacements.gd
godot --headless --path . --fixed-fps 60 --script tools/tests/test_ice_campaign_acceptance.gd
godot --headless --path . --fixed-fps 60 --script tools/tests/test_ice_live_route_v5.gd
```

No se atribuye a un teléfono real, test humano, Windows, ni una medición de rendimiento. La ruta principal completa se ensayó aparte; no se sustituyen los recorridos focales vivos por una afirmación de partida completa con todas las combinaciones posibles.

## Lectura gráfica

18 capturas GL Compatibility (Xvfb/software) en 1280×720 y 640×360. Presentación del encuentro con recompensa sobre el primer escalón, más captura del valle y cresta a la misma X central y distinta altura; se espera antes de la entrada para que caduque la señal narrativa. El jugador, terreno y fauna son nodos reales de la aventura. La colocación diagnóstica en las capturas no acredita por sí sola el cruce, que comprueba el ensayo de control descrito arriba. Los espolones usan hielo del atlas y raíz ilustrada de la gruta original, contacto físico según su propio perfil, sin bloque rectangular pintado. Se ve el salto inicial y la pista inferior en el encuentro; durante el tramo central, cada ruta queda en su propio encuadre con nativos distintos.

| Fase | Encuentro | Valle | Paso alto |
| --- | --- | --- | --- |
| 4-1 | [normal](4-1-encuentro-normal.jpg) · [compacto](4-1-encuentro-compact.jpg) | [normal](4-1-valle-normal.jpg) · [compacto](4-1-valle-compact.jpg) | [normal](4-1-cresta-normal.jpg) · [compacto](4-1-cresta-compact.jpg) |
| 4-2 | [normal](4-2-encuentro-normal.jpg) · [compacto](4-2-encuentro-compact.jpg) | [normal](4-2-valle-normal.jpg) · [compacto](4-2-valle-compact.jpg) | [normal](4-2-cresta-normal.jpg) · [compacto](4-2-cresta-compact.jpg) |
| 4-3 | [normal](4-3-encuentro-normal.jpg) · [compacto](4-3-encuentro-compact.jpg) | [normal](4-3-valle-normal.jpg) · [compacto](4-3-valle-compact.jpg) | [normal](4-3-cresta-normal.jpg) · [compacto](4-3-cresta-compact.jpg) |
