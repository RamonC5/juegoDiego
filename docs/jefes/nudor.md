# Nudor, el Roble Furioso

Jefe del Bosque Esmeralda, ID `nudor`. Integrado en 0.15.0 como encuentro posterior a las tres aventuras. La petición del 20-10-2026 de crear Bosque 1-3 con su enemigo final autoriza cerrar el recorrido con este combate; se reutiliza el concepto archivado.

## Identidad y arena

Roble corpulento de corteza, raíces y musgo, rostro ceñudo, manos grandes y bellota dorada protegida por placas del pecho. [Ficha e imágenes](../../art/characters/nudor/ficha.md). Claro de 1280 px con suelo continuo y extremos cerrados, sin barrancos ni esbirros. Diego entra en (250,600); Nudor espera en (1010,600). Piñas renovables en (310,574) y (760,574). El zoom adapta el claro completo al ancho de pantalla.

## El nudo del bosque

La entrada dura 3 s y se puede omitir. Diego debe saltar el barrido anunciado durante 1,6 s. La raíz avanza a 440 px/s a ras de suelo con 55 px de altura. Al pasar por encima, la horquilla derecha (x756) permite atraer la raíz de Nudor. Al pisarla se fija la grieta. El jugador tiene 1,6 s para alejarse lateralmente al menos 105 px. La grieta se fija exactamente a la horquilla visible (no a un punto cambiante donde estaba Diego). La raíz alcanza 120 px en 0,19 s, deja de atacar al cabo de 0,6 s y se queda atrapada solo si Diego esquivó el golpe. Los golpes comprueban la cápsula física actual del protagonista, incluyendo su altura de agachado y el último paso del ataque.

La bellota admite un único lanzamiento válido iniciado durante la apertura de 5,6 s. Una piña desde el puesto derecho basta. No hay daño por contacto, pisotón u objeto sostenido. Al fallar el tiro se conserva el anclaje y basta repetir el barrido. Dos fallos del mismo tramo amplían el plazo un 30 %. Las tres piñas básicas reaparecen en 1,6 s al perderlas y los premios por hojas siguen siendo opcionales.

Al soltar el cierre queda pendiente la horquilla de x372. Atraer la segunda raíz y apartarse activa un contrabarrido **de izquierda a derecha**, anunciado durante 1,6 s: 126 px de ancho, 50 px de altura y 455 px/s, con margen para cruzarlo con un salto sencillo o doble. Las dos raíces quedan fijadas; si se falla el salto, solo se repite ese barrido. Un salto al otro lado de la arena o quedarse de pie no libera la liana.

Superar el barrido libera la liana de x586. Si lleva un objeto, Diego lo suelta al acercarse. El contacto de las manos activa el péndulo de campaña al saltar. El nudo se tensa en dos maniobras relacionadas con sus dos anclajes: con el extremo realmente agarrado, impulsar a la izquierda durante al menos 0,13 s y cruzar x518 fija la primera amarra; invertir el impulso hacia la derecha durante al menos 0,13 s y cruzar x686 tensa la segunda. El sentido, el contacto y el recorrido del péndulo se comprueban en física. Colgarse pasivamente, saltar sin agarre, tirar primero hacia la derecha o trepar hasta arriba no basta. Soltar accidentalmente la liana permite regresar y continuar desde la primera amarra ya fijada: no hay cronómetro adicional ni se exige otro lanzamiento. La lluvia de bellotas y el desenlace duran 1,9 s; se conserva una sola victoria.

### Revisión del acabado 29/12

La raíz usa las ilustraciones de madera de dosel: sección creciente recortada con escala uniforme y barrido de rama orientado en la dirección del ataque. Los troncos fijados conservan su raster y nudo en la horquilla correspondiente, sin estirar la textura durante la apertura. La liana tiene una rama de apoyo visible conectada al tronco central desde la carga de la arena. Los dos cordajes reutilizan el raster de la liana con perfil combado y UV continuas, anclados a las horquillas y al extremo de la liana oscilante. La forma del nudo y la comba distinguen el avance incluso sin color ni sonido. La tensión representa el desplazamiento del péndulo de campaña; los cordajes dibujados no son plataformas ni una segunda simulación elástica. En el desenlace se conserva el farol narrativo de Tuti, sin volver a superponer el puente simbólico rotatorio de la escena antigua sobre Nudor vencido.

## Recuperación y comprobación

La pausa congela el péndulo y los peligros. El reintento reinicia las dos raíces, las amarras, la rama de rebote, el péndulo, la munición y la fase dentro de la arena. El progreso de campaña y el equipo se conservan.

La prueba `tools/tests/test_nudor.gd` verifica el selector, el perfil, la pausa, un reintento y el recorrido sin recolocaciones durante las victorias, inmunidad artificial ni activación directa de mecanismos. La ruta ganadora utiliza controles virtuales de movimiento, salto y recogida; los tirones finales se hacen con eventos de toque reales en el mando visible, incluidos los botones en espejo en el modo compacto.

- Godot 4.7.2, 60 Hz a 1280×720 y 30 Hz a 640×360 con lienzo lógico 1280×720 y mando zurdo: **40/40** comprobaciones en cada modo, sin perder corazones. Duración medida de la ruta conocida: 30,53 y 30,60 s, respectivamente (incluye 4,5 s de prueba deliberada sin impulsar).
- Con `NUDOR_NEGATIVE=1`, **44/44** por modo: salir del carril sin saltar no resuelve el contrabarrido; conserva ambas raíces. Tirar primero hacia la derecha no completa el objetivo. La pausa, soltar y recuperar la liana conservan el primer nudo. La ruta completa termina con los tres corazones. No son primeras partidas de jugadores infantiles.
- La ruta normal compacta también pasó **40/40** con Compatibility gráfico en Linux; se inspeccionaron las capturas reales de [contrabarrido](../pruebas/nudor-guardian-v2/03-raices-y-contrabarrido.webp), [anclaje de liana](../pruebas/nudor-guardian-v2/04-liana-anclada.webp), [primera amarra](../pruebas/nudor-guardian-v2/05-nudo-izquierdo.webp) y [desenlace](../pruebas/nudor-guardian-v2/06-desenlace.webp). Capturas de evidencia comprimidas en WebP, sin alterar el encuadre ni el contenido de la partida. `test_tuti_story.gd` pasó 56/56 (incluida la escena narrativa única y la ruta de rescate).
- No se ha medido rendimiento en Android ni ejecutado en teléfono físico. No se ha aumentado la salud ni añadido esperas artificiales.
