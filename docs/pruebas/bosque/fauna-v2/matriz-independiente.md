# Fauna del Bosque v2: verificación independiente de decisiones y barrancos

Fecha: 23/12/2026. Godot 4.7.2, Linux, ejecución automatizada headless. Base exacta de contraste: `74d5c7bd60ec57345044012be9d9acd6fbb8deb7` (incluye la corrección de Coral). Estos resultados son del motor real y mandos reproducibles, **no** de una primera partida humana ni de un teléfono físico. Tampoco son una medición de FPS.

## Diagnóstico físico, previo a cambiar el código

La primera matriz se ejecutó en la base con las posiciones reales de las criaturas y de Diego. En cada plaza se comprobó primero suelo y cápsula libre; la prueba base no contaba como éxito las nuevas condiciones v2 que todavía no existían. Resultados a 60:

| Plaza real | Salud de Diego al ignorar aviso (izq./der.) | Alcance/recorrido comprobado | Reajuste previo al compromiso |
|---|---:|---|---|
| 1-1 Lengüín x8640 (50 px) | 2 / 2 | lengua 143 px hacia ambos lados | no |
| 1-1 Velaluz x16640 (58 px) | 3 / 3 | misma diagonal, 241,42 px, pese a cambiar el objetivo | no |
| 1-1 Bananeco x9430 (84 px) | 2 / 2 | proyectil con parábola; el destino se congelaba al empezar | no |
| 1-2 Avellanín x21100 (76 px) | 2 / 3 | lanzamiento fijo; falla la plaza derecha | no |
| 1-3 Trompiz x29360 (62 px) | 3 / 3 | charge falla ambos carriles pese al aviso | no |

En las cinco especies se reprodujo el comportamiento al mover al jugador durante la preparación: el compromiso comenzaba inmediatamente (0/5 reajustes antes de fijar). El montaje de la prueba no congela la posición posterior de Diego; las evasiones se ensayan con sus mandos y su física. La disposición inicial está comprobada, no puesta dentro de un sólido. Únicamente para esta matriz aislamos otras criaturas de la plaza, sin cambiar al enemigo seleccionado, a Diego ni al terreno.

## Resultado de la matriz v2

`test_forest_fauna_v2_decisions.gd` examina las cinco especies en escenas originales, los dos lados de cada plaza, distintos alcances y cotas, desplazamiento anterior a fijar y evasión posterior, los proyectiles/cuerpo/lengua reales, la pausa del aviso, cinco oclusiones de terreno, refugio, cámara y pérdida de visión. En la matriz final ambas posiciones inmóviles de cada especie provocan exactamente un corazón; todas las evasiones conservan los tres. Se verifica la geometría del plan, aviso fijo, no reorientación del destino/final y comparación efectiva del proyectil emitido con su origen anatómico.

- `d6b41c0` + prueba de esquiva tardía: 334/334 a 30 y 60 en 1280×720 y 334/334 a 30 y 60 en 640×360 lógico, mando táctil espejo (eventos reales ScreenTouch/ScreenDrag).
- Repetición posterior a las correcciones de lianas y daño único, código `9d66d50`: **334/334** a 60 normal y **334/334** a 30 en 640×360 con gesto táctil espejo.
- Lengüín mediano en el carril derecho: traza real de 143,00 a 182,00 px. En la izquierda la pared/posición puede recortarla; no se confunde alcance máximo con una distancia necesariamente recorrida en cada ataque.
- Bananeco: antes del compromiso, un desplazamiento horizontal de Diego dentro de la rama modifica su destino. En el ensayo separado, Diego baja físicamente detrás de la roca (x9180→9313, y515→600); se conserva el último avistamiento, la memoria cae de 0,9s a 0 y no se renueva por la posición invisible. El aviso que ya no es viable se cancela sin golpe.
- Avellanín de x21100 elige rodadura en suelo común. La plaza elevada x43760 lanza un arco hacia Diego sobre una rama de y515 (centro real de cápsula y466); un disparo real recorre 176,87 px hasta quitar un corazón, y en la repetición el salto esquiva con salud 3.
- En la cámara baja, alejarse muy pronto del ataque produce la cancelación de seguridad correspondiente. Para medir también la ejecución efectiva del golpe anunciado, se ensayó la evasión tardía sin sacar al enemigo del encuadre antes de su lanzamiento. No se suprimió ninguna aserción de daño, geometría o compromiso.

## Lianas y contrajuego vivo: de la reproducción al arreglo

En la primera ejecución del cruce desde suelo real, todos los 66 enemigos de las aventuras 1-2/1-3 estaban vivos, con sus máscaras, HP3 e inmunidad0. En 1-2 Velaluz (x11240) acertó durante el cuarto paso físico tras agarrar la primera liana; volvió a acertar durante la segunda espera. En 1-3 el Velaluz x16025 hizo lo mismo tres pasos después del agarre inicial. No se necesitó adivinar la causa: la prueba registró el plan de picado y la pérdida de vida/desenganche.

Se comprobó por separado la maniobra correcta de contrajuego (`test_forest_fauna_v2_vines.gd`): esperar compromiso en la orilla, esquivar el picado desplazándose a la izquierda >90 px, entrar durante la recuperación, agarrar físicamente la cuerda y oscilar durante tres segundos. No hay un nuevo aviso mientras está ocupado el carril obligatorio, aunque la criatura lo ve; el contador de ataques permanece 1→1 y salud3. La suelta y aterrizaje a la izquierda permiten que el mismo Velaluz vuelva a avisar; no es un refugio permanente ni se cambia inmunidad alguna. **24/24 a 30 y 60**, incluso después del ajuste de envolvente física de lianas (`daa854d`).

La prueba de cruce completo `test_forest_fauna_v2_crossings.gd` usa las siete plazas auténticas. Únicamente se coloca el héroe una vez, en suelo libre 300 px antes de cada orilla; el resto son órdenes de andar, saltar, agarrarse y trepar con las cuerdas del juego. Para no confundir un golpe con una caída geométrica, la prueba espera el agarre estable, usa la intercepción del siguiente nudo y, al soltar la última cuerda, utiliza la trepa real (≥160 px), impulso hacia delante y segundo salto si precisa superar el labio alto. Solo cuenta final sobre un sólido de terreno auténtico, no sobre un cuerpo de enemigo.

| Barranco | Agarradas distintas | Coordenadas reales de aterrizaje (30 y 60 iguales) | HP, golpes |
|---|---:|---|---|
| 1-1 #1 | 5 | (27916,60; 599,98) | 3, 0 |
| 1-2 #1 | 5 | (13280,85; 599,93) | 3, 0 |
| 1-2 #2 | 5 | (42170,85; 599,93) | 3, 0 |
| 1-2 #3 | 5 | (61370,85; 599,93) | 3, 0 |
| 1-3 #1 | 5 | (17971,96; 344,93) | 3, 0 |
| 1-3 #2 | 5 | (32452,70; 344,93) | 3, 0 |
| 1-3 #3 | 5 | (46868,34; 344,93) | 3, 0 |

**43/43 en cada cadencia**, código `9d66d50` + prueba `c40832d`; 7/7 cruces completos, 35 agarres distintos por ejecución, 0 golpes, sin inmunidad, reposicionamiento durante la maniobra, cura ni alteración de la fase de las lianas. En 1-1 la señal de derrota normal registró un pisotón real contra el ejemplar 28 al descender (27869,85; 568,86); Diego rebota y la prueba espera hasta tierra firme. En las otras seis plazas no se elimina ninguna criatura. Se preservan las máscaras, el censo y las señales del juego.

Esto es evidencia de todas las travesías **localizadas**, no de las tres aventuras completas de inicio a meta con fauna viva. Las pruebas de campaña y el conductor experimental de recorrido vivo son complementos distintos; no presentar el paso de estas plazas como una partida humana.

## Alcance entre mundos y guardados

`test_forest_fauna_v2_scope.gd` captura un fixture de la base formada por las 24 aventuras y 8 arenas reales, con censo de enemigos, diseño, alturas/anchuras, colisiones y patrullas, llaves, faroles, premios e IDs de persistencia. El único cambio permitido por el manifiesto es el perfil de combate en 1-1/1-2/1-3. En los 29 escenarios fuera del alcance no se permite adoptar el perfil inteligente; sus inventarios, geometría y diseños comparados son iguales. También se ensayan guardados v1 reales del Bosque, preservando mejor marca, completación, secreto, colección y equipamiento y sin reaparecer recompensas ya recogidas.

- Base exacta: 636/636 a 30 y 60 una vez capturada la referencia.
- Repetición en implementación `7ee1552`: **636/636 a 30 y 60**.
- Compatibilidad de Ramón (`test_forest_fauna_mount_size.gd`): **14/14 a 30 y 60**, montura y comida por toque normal/espejo, derrota única, crecimiento sin cambiar cápsula, recuperación de plaza por reintento.

Los manifiestos no sustituyen una partida humana por los 29 escenarios ni demuestran rendimiento; son un contrato objetivo de aislamiento de la modificación.

## Reproducción

Desde el proyecto con los recursos importados; cambiar el binario por la ruta del ejecutable Godot 4.7.2 disponible en el equipo:

```sh
godot --headless --path . --fixed-fps 60 --script tools/tests/test_forest_fauna_v2_decisions.gd -- --fps=60
godot --headless --path . --fixed-fps 30 --script tools/tests/test_forest_fauna_v2_decisions.gd -- --fps=30 --compacto --espejo
godot --headless --path . --fixed-fps 30 --script tools/tests/test_forest_fauna_v2_vines.gd -- --fps=30
godot --headless --path . --fixed-fps 60 --script tools/tests/test_forest_fauna_v2_vines.gd -- --fps=60
godot --headless --path . --fixed-fps 30 --script tools/tests/test_forest_fauna_v2_crossings.gd
godot --headless --path . --fixed-fps 60 --script tools/tests/test_forest_fauna_v2_crossings.gd
godot --headless --path . --fixed-fps 30 --script tools/tests/test_forest_fauna_v2_scope.gd -- --fps=30
godot --headless --path . --fixed-fps 60 --script tools/tests/test_forest_fauna_v2_scope.gd -- --fps=60
```

Estas pruebas no afirman que una compilación Android concreta esté instalada o jugada en el emulador. La validación del APK y de la calidad gráfica final corresponde a sus pruebas y evidencias específicas.
