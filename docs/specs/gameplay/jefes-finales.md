# Super Diego · Ocho guardianes, ocho formas de vencer · Rediseño visual y jugable

> **Revisión específica de Corazán:** [Costa de Coral V9](02-coral-aventura-olas-v9.md), aprobada el 23/12 a las 23:07 CET, sustituye la cámara totalmente sellada de su ficha por un combate mixto con plataformas emergidas, buceo y arrojadizos. No cambia la planificación de los otros siete guardianes.

> **Revisión aprobada el 29/12:** [Guardianes V2 tras la auditoría #489](jefes-finales-revision-v2.md) conserva el sistema de cierres y concreta actuación, terreno, visibilidad, mecanismos, reintentos y ola de Corazán.

**Especificación de diseño y producción · 22 de diciembre de 2026 · Propuesta para revisión**

Base consultada en [RamonC5/juegoDiego, main · deaf71d7](https://github.com/RamonC5/juegoDiego/tree/deaf71d78e0ef5726d43fc5181e071b7a03fdb7b), versión 0.45.0. Destino sugerido en el proyecto `docs/specs/gameplay/jefes-finales.md`. El documento define cambios futuros. Las cifras de ajuste requieren partidas de prueba.

## 1. Qué tiene que cambiar

Al salir de cada arena, Diego debe poder contar qué hizo para ganar. «Le engañé para que golpeara sus raíces», «nadé contra el remolino» o «le devolví la luz». Si basta con esquivar hasta que se abra el pecho y repetir lanzamientos, el encuentro falla la revisión.

En la base consultada, Nudor y Corazán tienen controladores propios. Los demás comparten CampaignBoss. BossRhythm asigna 6, 6, 6, 7, 7, 7, 8 y 9 puntos de salud. La cadena de ataques da paso a la apertura. Algunos elementos de la arena ya influyen en la pelea, pero el reflector de Ruinas y el tronco del Pantano son opcionales. Se conservarán esas interacciones físicas y se cambiará lo que consiguen.

**Decisión propuesta.** Sustituir el desgaste por objetivos de fase. Habrá dos fases por guardián y tres para Calderón. Las fases intermedias requieren resolver la mecánica y acertar un lanzamiento al cierre expuesto. En la última, Diego vence con una acción del escenario. Solo los objetos lanzados causan daño directo al guardián. El desenlace libera, desarma o inmoviliza al rival y activa la victoria sin simular un impacto.

| Mundo | Qué aprende Diego | Qué decide la victoria | Aciertos mínimos |
| --- | --- | --- | --- |
| Bosque Esmeralda | Provocar y esquivar | Tensar una liana que ata las raíces | 1 |
| Costa de Coral | Nadar a distintas profundidades | Invertir la succión del faro | 1 |
| Ruinas del Sol | Dirigir la luz | Devolver el haz al sello solar | 1 |
| Cumbres de Hielo | Controlar la inercia | Frenar y dejar pasar la carga | 1 |
| Cuevas de Cristal | Reconocer una secuencia | Contestar al eco | 1 |
| Pantano de Raíces | Equilibrar pesos | Atrapar la cola con el tronco | 1 |
| Islas del Cielo | Encadenar corrientes | Desplegar la vela de rescate | 1 |
| Volcán de Obsidiana | Leer presión y pendiente | Enfriar la forja y liberar a Tuti | 2 |

## 2. Reglas para los ocho encuentros

- Conservar los ID, el mapa, el acceso de campaña tras las tres aventuras, los modos de prueba, las partidas existentes, los premios y la rejugabilidad. Mantener el arsenal por hojas de cada aventura. Toda victoria debe ser posible con el equipo inicial y sin recoger hojas.
- La presentación, saltable y de unos 3 segundos, enseña la relación física decisiva. En la primera demostración el jugador puede observar sin sufrir daño. A continuación recupera el control en terreno seguro.
- Cada ataque fija su dirección al terminar el aviso. Mostrar postura, límite de peligro y salida. Nunca apuntar de nuevo a mitad de la esquiva. Separar las amenazas dañinas. Durante la resolución final detener los ataques ajenos a la acción principal.
- Cumplir el objetivo intermedio bloquea la agresión y revela el cierre. La ventana comienza cuando Diego puede actuar y dispone de una línea de tiro real. Garantizar una fuente básica a cada lado o a dos alturas en Coral. El objeto reaparece en un máximo propuesto de 2 s si se pierde o queda inaccesible.
- Si falla el tiro, mantener resuelto el mecanismo. Tras una pausa y una evasión sencilla, reabrir el cierre. Al acertar, cancelar los proyectiles pendientes contra ese objetivo y pasar de fase una sola vez. Un lanzamiento previo a la apertura, el contacto, el pisotón y el objeto sostenido no cuentan.
- La fase final no consume munición. La entrada de acción debe priorizar la interacción señalada si comparte botón con recoger. Soltar automáticamente el objeto sin daño cuando impida agarrar una liana. Usar los controles actuales en pantalla y teclado, sin añadir botones ni secuencias de pulsaciones rápidas.
- Al fallar una maniobra se repite solo su tramo pendiente. Al perder la vida, reiniciar la arena completa y restaurar mecanismos, cámara, munición y jefe. No repetir aventuras ni consumir coleccionables. La pausa congela también corrientes, física de apoyos y temporizadores.
- Objetivos iniciales para 10 años. Avisos de 1,2 s al enseñar y al menos 0,9 s después. Ventana de tiro de 4 s, ampliable según distancia real. Entre 60 y 100 s por primera victoria sin muertes y hasta 150 s en el volcán. Si se gana antes, evitar esperas artificiales. Tras dos fallos del mismo paso señalar el recorrido con huellas o burbujas y ofrecer un 30 % más de tiempo.

## 3. Fichas de combate y dirección artística

### 01 · Nudor, el Roble Furioso — El nudo del bosque

**Escena.** Un roble impaciente de hombros robustos y cejas de musgo. Una liana cruza dos horquillas de madera. En la entrada, Nudor tira de una rama y sus propios dedos quedan enredados un instante. Las vetas del brazo continúan por la raíz que va a golpear.

**Fase 1.** Salta el barrido cuando retraiga el brazo. Colócate sobre la horquilla hendida hasta que se fije la grieta y sal por un lateral. La raíz queda encajada y deja de dañar. Lanza una piña a la bellota expuesta para soltar la liana.

**Final.** Atrae la segunda raíz a la horquilla opuesta. Salta hacia la liana central y balancéate hacia el lado marcado por la rama doblada. Al cruzar la muesca, la cuerda se tensa y anuda las raíces. Nudor se sienta desconcertado y abre el sendero.

**Recuperación y prueba.** Si golpea fuera, vuelve a marcar sin soltar el primer anclaje. Si Diego cae, puede volver a agarrarse. Comprobar que saltar bajo la cuerda o quedarse colgado sin desplazarse nunca completa el nudo. Pista «Haz que golpee la horquilla».

### 02 · Corazán, guardián del faro — A contracorriente

**Escena.** Cámara submarina sellada. Caparazón de nácar con incrustaciones de coral, pinza pesada y antenas que se inclinan con el flujo. Dos rompientes, una toma baja a la izquierda y otra alta a la derecha. Las cintas de algas indican hacia dónde empuja el agua.

**Fase 1.** La pinza se abre y señala una franja. Cambia de profundidad para esquivarla. Cuando vibre la campana, nada al remanso tras la roca y mantente dentro durante el paso de la onda. La onda mueve el rotor protegido por Diego y destapa la perla. Desde el remanso, lanza por el pasillo sin rocas para liberar la bomba.

**Final.** Corazán aspira agua. Nada por el aro de la toma baja, cruza el remanso central y asciende en diagonal hasta la toma alta. Cada aro abre una compuerta al atravesarlo en el sentido de las burbujas. La segunda invierte la corriente, devuelve a Corazán a su concha y enciende el faro.

**Recuperación y prueba.** La succión arrastra hacia una poza lateral con salida vertical. Mantener abierta la primera toma. Validar que se sale con controles táctiles incluso desde la pared y que ninguna ruta exige nadar más rápido que la corriente máxima. Permanecer a una sola profundidad no permite vencer. Pista «Sigue las burbujas hasta arriba».

### 03 · Escaral — El sol dividido

**Escena.** Escarabajo ceremonial de placas de bronce batido y alas de piedra esmaltada. Dos espejos biselados sobre pedales anchos. Cada espejo muestra la trayectoria futura mediante una línea discontinua con pequeñas flechas. El polvo suspendido hace visible el haz activo.

**Fase 1.** Escaral eleva el cuerno y carga el rayo. Aterriza en el pedal con el símbolo de medio sol para girar el primer espejo hacia el cerrojo. El pedal queda fuera del haz. Salta la ráfaga baja desde la repisa y lanza a la junta abierta del caparazón.

**Final.** La segunda ala descubre un espejo adicional. Ajusta ambos pedales hasta unir las dos mitades del sol en la pared. Sal del recorrido marcado y deja que Escaral dispare. El rayo rebota dos veces y abre el sello que sostiene su armadura. Las placas se despliegan como pétalos.

**Recuperación y prueba.** Conservar orientaciones entre disparos. Al pisar de nuevo se puede corregir la última orientación, con un giro por aterrizaje. Verificar que la trayectoria dibujada coincide con las colisiones y que activar los dos pedales sin alinear el haz nunca gana. Pista «Une las dos mitades del sol».

### 04 · Ventisquín — La curva de hielo

**Escena.** Silueta compacta inclinada hacia delante, pelaje a contraviento y placas de hielo translúcido. Una pista central comunica dos bancos de nieve. Surcos y abanicos de nieve indican la distancia de frenado. El rival presume de velocidad y tarda más que Diego en detenerse.

**Fase 1.** Al agachar la cabeza, Ventisquín anuncia una carga recta. Deslízate por el centro, frena en nieve y salta desde el borde firme. Si la carga fijada termina en el banco, el rival queda clavado. Lanza a la hebilla que suelta sus patines de hielo.

**Final.** Una ráfaga barre la pista y descubre una curva con salida elevada. Refúgiate tras el montículo hasta que ceda. Toma impulso, alcanza la zona de frenado y cambia de sentido sobre nieve. Cuando la carga quede fijada, salta a la repisa interior. Ventisquín sigue recto y cae en un gran ventisquero.

**Recuperación y prueba.** Si falta velocidad, la pendiente devuelve a Diego al inicio sin daño. Si se pasa, el banco exterior amortigua la caída. Verificar que esperar en la repisa antes de atraer la carga no la dirige al ventisquero. Pista «Frena en la nieve y salta».

### 05 · Amatista — La respuesta de la cueva

**Escena.** Facetas de cristal con luz interior y tres resonadores de formas distintas, arco, rombo y estrella. Cada nota hace vibrar una faceta concreta. La bóveda conserva una copia visual del orden, legible sin sonido.

**Fase 1.** Al extender las alas, Amatista envía un pulso por las columnas. Corre al hueco sin marca. Cuando se apaguen las puntas, reproduce los dos símbolos aterrizando en sus losas. La resonancia separa las facetas del pecho. Lanza al engaste.

**Final.** El picado fija una sombra. Sal de ella y observa cómo el aterrizaje produce tres notas. Repite el orden desde las losas seguras. El eco correcto armoniza la bóveda y pliega las alas del guardián. El ritmo musical guía la animación, sin exigir sincronización exacta.

**Recuperación y prueba.** Una losa equivocada se hunde sin castigo y vuelve a mostrar el símbolo pendiente. Mantener el prefijo correcto. Exigir un aterrizaje nuevo por nota. Completar en silencio, con pausas largas y sin colores. Pista «Repite las figuras de la bóveda».

### 06 · Manglón — La trampa del pantano

**Escena.** Mandíbula ancha, cola pesada y raíces húmedas que gotean. Un tronco apoyado sobre una piedra funciona como balancín. En cada extremo hay una cesta. Una pequeña piña que cae en la introducción demuestra el contrapeso.

**Fase 1.** Cuando la cola dibuje un arco, abandona la marca. Salta la cresta baja y pisa el lado del tronco opuesto a la cesta hundida. Mantén el peso unos 0,7 s para elevarla y enganchar la coraza. Lanza al broche descubierto.

**Final.** Atrae la cola sobre la cesta levantada. Cuando la sombra se fije, cruza el pivote y deja caer la cola dentro. Su peso eleva a Diego. Aprovecha la subida para saltar a la plataforma del pestillo y aterriza sobre él. La cesta se cierra y Manglón queda colgando boca abajo.

**Recuperación y prueba.** Si falla el salto, la cola se libera tras una sacudida anunciada. El tronco vuelve al centro sin aplastar a Diego. El pestillo solo funciona con la cola dentro. Probar ambos lados y la estabilidad junto al pivote. Pista «Usa la cola como contrapeso».

### 07 · Alisol — La vela del cielo

**Escena.** Alas largas con plumas primarias separadas, cuello orgulloso y cola a modo de timón. Dos columnas de viento conectan islas a distinta altura. Banderines y semillas enseñan el flujo, incluso con partículas reducidas.

**Fase 1.** La sombra estrecha anuncia el picado. Apártate hasta la roca y entra con un salto en la primera corriente cuando Alisol abra las alas. Cruza por encima de la ráfaga y atraviesa el aro suspendido. Se desenrolla una cuerda que frena el aterrizaje del guardián. Lanza desde la isla al cierre del arnés.

**Final.** La cuerda despliega media vela. Entra por abajo en la primera térmica, sal lateralmente por la abertura señalada y usa la segunda para llegar a la anilla superior. Agárrala y desciende con ella. La vela se infla, recoge el vendaval y obliga a Alisol a aterrizar suavemente.

**Recuperación y prueba.** Una nube baja devuelve a Diego a la primera isla. Conservar la vela desplegada. Ajustar el empuje vertical para ganar altura real durante el final. Verificar que la cámara muestra el destino antes del salto y que el doble salto desde el suelo no alcanza la anilla. Pista «Cambia de corriente en el aire».

### 08 · Calderón — El último puente de Tuti

**Escena.** Guardián compacto de basalto con juntas de cerámica, manómetro mecánico y un horno visible entre las costillas. Dos orillas firmes, un puente basculante con topes y refugios bajo los extremos elevados. Tuti permanece visible en un balcón protegido. La lava ilumina desde abajo sin borrar los bordes transitables.

**Fase 1 · Inclinar.** Calderón carga una brasa baja. Salta la brasa y carga con tu peso el extremo indicado del puente. El opuesto levanta una pantalla que devuelve la siguiente descarga contra el blindaje. Lanza al primer cierre desde la orilla estable.

**Fase 2 · Pasar por debajo.** El manómetro sube y anuncia vapor alto. Agáchate en la orilla durante la descarga. Cuando la pasarela empiece a inclinarse, salta desde el borde al corredor inferior por la abertura lateral. Aterriza en la válvula de retorno para trabar el puente y abrir el segundo cierre. Lanza desde la plataforma de salida. El hueco inferior mantiene siempre la altura de Diego agachado y tiene salida por ambos lados.

**Fase 3 · Enfriar.** Tres respiraderos se anuncian sucesivamente. Desde los huecos seguros, espera a que se apague cada chorro y cruza su tapa para cerrarla. Las tapas cerradas permanecen frías. Con las tres cerradas, el puente se nivela. Cruza hasta la palanca de agua y tira de ella con la acción habitual. El agua solidifica la forja, Calderón se convierte en una estatua de piedra fría y se abre el paso a Tuti. Conectar con el cierre existente una sola vez.

**Recuperación y prueba.** Una inclinación fallida vuelve al centro tras el aviso de cadenas tensas. Un salto corto aterriza en una repisa de retorno. Conservar las tapas ya cerradas. Probar inversiones de dirección, límites de cámara, ausencia de aplastamientos y que ningún tiro abre el paso final. Pista «Cierra las tapas cuando dejen de echar vapor».

## 4. Producción gráfica y sonido

1. **Conservar identidad.** Comparar cada diseño con su atlas actual y con Diego en pantalla de móvil. Crear una hoja de referencia por jefe con perfil, tres cuartos, escala, materiales, expresiones y poses clave. Aprobar primero la silueta a tamaño real de juego. Mantener las formas reconocibles de los ocho personajes.
2. **Pintar para el movimiento.** Raster 2D HD original. Separar mandíbula, extremidades, apéndices y piezas que se abren. Dibujar poses propias de anticipación, máxima extensión, frenado y recuperación por ataque. Añadir entrada, reposo, reacción al mecanismo, vulnerabilidad, impacto, transición y desenlace exclusivo. Evitar deformar una sola ilustración para simular toda la acción.
3. **Dar peso.** Los pies apoyados mantienen su punto de contacto. La masa principal frena antes que las antenas, hojas, plumas o cadenas. Sincronizar la colisión con la pose activa. Mostrar la fuerza que viaja desde el mecanismo hasta la defensa mediante cuerda, luz, agua o presión.
4. **Escenografía.** Fondo profundo, plano intermedio reactivo, suelo jugable y primer plano recortado fuera de la acción. Mantener contraste entre Diego, la amenaza y el destino. Evitar que partículas, interfaz o dedos oculten una plataforma. La cámara mantiene juntos origen y salida. Sin cambios de plano durante un salto.
5. **Interfaz accesible.** Sustituir la barra de desgaste por dos o tres emblemas de fase con texto accesible, por ejemplo «Fase 2 de 3. Cierra los respiraderos. Queda uno». Una indicación breve por vez. Usar forma y movimiento además del color. Con movimiento reducido, sustituir sacudidas y destellos por poses sostenidas y contornos. Mantener foco y navegación de pausa y reintento.
6. **Sonido.** Crear una firma por jefe en el orden de campaña — crujido de madera, campana amortiguada, prisma, patín, acorde, golpe hueco, aleteo y válvula. Distinguir aviso, acierto parcial, error recuperable y victoria. Mezclar la música por fases sin tapar avisos. Toda pista sonora tendrá equivalente visible.

### 4.1. Rediseño de los ocho villanos y sus escenarios

El rediseño abarca al personaje completo, su manera de actuar y el lugar que domina. Cada villano debe poder reconocerse en silueta y expresar una intención antes de atacar. Conservar su especie y rasgos distintivos al adaptar estas propuestas al arte original. Buscar rivales teatrales, intimidantes y divertidos, con derrotas cómicas apropiadas para la edad del jugador.

#### Nudor · El roble que pierde la paciencia

- **Modelo.** Hombros escalonados como ramas podadas, un puño nudoso de dedos cortos y otro de dedos largos. Corteza castaña con planos de luz miel, líquenes verde azulado y una bellota pulida bajo costillas de madera.
- **Actuación.** Cuenta con los dedos antes de golpear. Para barrer, abre la mano a ras de suelo. Para lanzar la raíz, cierra el puño y lo hunde. Al quedar atrapado, mira primero la mano y después a Diego.
- **Transformación.** Tras el acierto se descose el manto de musgo y aparece la segunda horquilla entre las ramas. La tensión se transmite a las cejas y al tronco. Al sentarse, una lluvia de bellotas remata la escena.
- **Arena.** Copas a contraluz, troncos azulados en profundidad y helechos bajos. La cuerda trenzada destaca sobre una franja despejada. Dibujarla floja, en tensión y anudada, con sus extremos fijados a las horquillas.

#### Corazán · El almirante del arrecife

- **Modelo.** Pinza de escudo con borde de nácar y pinza fina de mando. Ojos móviles a alturas distintas, placas bermellón y pequeñas colonias de coral que recuerdan las almenas del faro.
- **Actuación.** Inspecciona la arena como un capitán. La pinza grande se recoge de perfil antes del golpe. Para la onda, la pequeña golpea la campana y las antenas se abren en abanico.
- **Transformación.** Al liberar la bomba, las placas se separan como branquias. Las burbujas cambian de dirección y los ojos pierden su aire autoritario. Al invertirse el agua, intenta nadar en vano y se encierra dejando una antena fuera.
- **Arena.** Faro en profundidad, bancos de peces lejanos y rompientes talladas por el oleaje. Animar hélices, persianas y algas de cada toma según su estado real. Dejar los remansos sin estelas de corriente.

#### Escaral · El soberano del mediodía

- **Modelo.** Cuerno de eclipse, cuello de turquesa y élitros de bronce con grabados radiales. En reposo las placas forman un disco perfecto. El desgaste se concentra en bisagras y bordes.
- **Actuación.** Pule su coraza con arrogancia. Al apuntar, el cuerno y la pupila se alinean con el espejo. Antes de la ráfaga baja separa las alas horizontalmente.
- **Transformación.** Un ala se despliega y deja ver el segundo espejo. Cuando el rayo vuelve, Escaral intenta recomponer el disco con las patas. Las piezas terminan abiertas como una flor solar.
- **Arena.** Sustituir los espejos planos por piezas pintadas con marco labrado, cristal ahumado, eje y contrapeso visibles. El reflejo se desplaza al girar. Dibujar el punto de incidencia sobre la superficie exacta y diferenciar con trazo discontinuo la previsión del haz continuo activo.

#### Ventisquín · El campeón presumido

- **Modelo.** Pecho adelantado, cejas en punta y patines curvos de hielo azul profundo. Mechones marfil agrupados en grandes formas. Una franja de escarcha en el lomo permite leer la inclinación del cuerpo.
- **Actuación.** Marca la salida con dos golpes de talón. La nariz baja anuncia la carga y el cuerpo erguido anticipa la ráfaga. Al frenar, los pies avanzan mientras el torso intenta corregir el equilibrio.
- **Transformación.** Saltan los patines y quedan dos huellas anchas de derrape. La seguridad se convierte en pánico al pasar de largo. Del ventisquero asoman las patas unos instantes.
- **Arena.** Glaciar estratificado y banderolas de pista. Hielo especular con grietas por debajo de la superficie y nieve mate de borde blando. La distancia de frenado debe reconocerse aun desactivando reflejos.

#### Amatista · La directora de la caverna

- **Modelo.** Corona de geodas asimétrica, alas facetadas y manos finas de directora de orquesta. Bordes malva opacos separan el rostro de las transparencias interiores.
- **Actuación.** Pide silencio y levanta una mano por cada nota. Para el picado pliega las alas en punta. Una respuesta correcta le hace perder el compás y mirar sus propias manos.
- **Transformación.** Al soltar el engaste, tres fragmentos se separan y pasan a marcar el orden de respuesta. En el acorde final vuelven a encajar y Amatista hace una reverencia a Diego.
- **Arena.** Bóveda de geodas con reflejo tenue en el lago inferior. Cada losa tiene talla, relieve y movimiento propios. El arco se eleva, el rombo gira y la estrella se despliega. Mantener el símbolo quieto en la bóveda mientras haya que recordarlo.

#### Manglón · El tramposo de la ciénaga

- **Modelo.** Hocico ancho, sonrisa torcida, raíces a modo de bigotes y cola segmentada con una punta pesada en forma de maza. Escamas verde petróleo con barro ocre en las zonas de apoyo.
- **Actuación.** Finge dormir con un ojo abierto durante la entrada. El golpe empieza en la cadera y recorre la cola hasta la punta. Para lanzar la ola, infla las mejillas y empuja el agua.
- **Transformación.** El broche libera las raíces de la espalda y la cola queda totalmente visible. Cuando la cesta la atrapa, se le borra la sonrisa. Suspendido del tronco, sigue intentando parecer feroz.
- **Arena.** Manglares en profundidad, reflejos fragmentados y marcas de humedad en el pivote. Las cestas se deforman con la carga. Dibujar la cuerda del pestillo tensa solo cuando la cola esté dentro.

#### Alisol · El dueño del vendaval

- **Modelo.** Perfil de media luna con alas extendidas, primarias largas de puntas oscuras y arnés de latón. Contrastar el plumaje crema con un cielo azul intenso y conservar huecos entre las plumas.
- **Actuación.** Se acicala mientras observa a Diego. Recoge las alas hacia atrás antes de caer en picado y las eleva por encima de la cabeza para lanzar el viento. Las plumas se retrasan respecto al giro del torso.
- **Transformación.** Al romper el cierre, una cinta del arnés dibuja la ruta hacia la segunda térmica. Al desplegarse la vela, Alisol aterriza con las plumas revueltas e intenta recolocarlas.
- **Arena.** Islas con bases rocosas visibles, nubes a varias distancias y restos de un embarcadero aéreo. La vela pasa de plegada a media apertura y finalmente a tejido inflado. Mantener visible su anilla en los tres estados.

#### Calderón · El señor de la forja

- **Modelo.** Construir una silueta de horno compacto con hombros de basalto, cejas de hierro y un manómetro integrado en el esternón. La boca del horno y el rostro deben distinguirse incluso cuando el núcleo esté al máximo de brillo.
- **Fase 1.** Postura inmóvil y dominante. Los puños descansan en los pilares. Para la brasa baja, abre la compuerta del vientre y sopla a ras del puente. Al romperse el primer cierre cae una hombrera y queda expuesto el circuito de vapor.
- **Fase 2.** Se inclina hacia Diego y aprieta las válvulas del cuello. Antes del vapor alto, las chimeneas se orientan horizontalmente. Al romperse el segundo cierre, la carcasa se abre en tres placas conectadas a los respiraderos.
- **Fase 3.** Cada tapa cerrada enfría una placa desde el borde hacia el centro. La postura se hunde de forma progresiva. Al tirar de la palanca, una ola de vapor se disipa y revela la estatua fría. Tuti sale del balcón cuando el camino queda libre.
- **Arena.** Forja excavada en el cráter, coladas lejanas y cadenas que soportan el puente. Animar la holgura de los eslabones según la pendiente. Reservar un contorno frío para Diego y el paso inferior. El resplandor de la lava nunca invade el hueco de paso.

### 4.2. Recursos gráficos que debe entregar producción

| Entrega por guardián | Contenido que se revisará |
| --- | --- |
| Hoja de modelo | Silueta, frente, perfil, tres cuartos, espalda cuando se vea, escala junto a Diego, paleta y materiales bajo la luz de la arena. |
| Hoja de expresión | Reposo, desafío, concentración, sorpresa, esfuerzo y derrota. Indicar la posición de ojos y manos en cada aviso. |
| Atlas y animaciones | Poses exclusivas por ataque, transiciones entre fases, reacción al fallo de Diego sin alargar el reintento y desenlace propio. Documentar fotogramas de inicio y fin del peligro. |
| Escenario modular | Capas de fondo separadas, apoyos y mecanismos en todos sus estados, sombras de contacto, efectos de interacción y variante de movimiento reducido. |
| Retrato e interfaz | Retrato específico del rival para la presentación, emblemas de objetivo y versión pequeña legible en el selector donde corresponda. |
| Comparativa | Mismo encuadre antes y después, secuencia de cada ataque y captura del final con la interfaz y los controles táctiles visibles. |

### 4.3. Criterios de calidad visual

- [ ] Reconocer a los ocho villanos por su contorno negro junto a Diego. Distinguir las fases por cambios físicos de postura, piezas o entorno incluso en escala de grises.
- [ ] Detener cada ataque en el último instante del aviso. Una persona que desconozca el patrón debe poder señalar el origen, la zona amenazada y una salida. Registrar las confusiones y corregirlas antes del acabado.
- [ ] Revisar el ciclo completo a cámara lenta. Corregir pies deslizantes, manos separadas de mecanismos, piezas que atraviesan el cuerpo, cambios bruscos de escala, halos de transparencia y sombras flotantes.
- [ ] Comparar el arte a resolución de juego y en pantalla pequeña. Rechazar ampliaciones borrosas, cambios de color como única transformación, figuras provisionales y la misma animación de derrota reutilizada entre rivales.
- [ ] Comprobar que el efecto de impacto coincide con el contacto físico y que ningún efecto decorativo parece un ataque. Con los efectos reducidos deben seguir visibles la trayectoria, la dirección del agua y el estado de cada mecanismo.
- [ ] Medir tiempo por fotograma y memoria con el jefe, la interfaz y los efectos activos en el mismo dispositivo de referencia. Si hay caídas, simplificar primero reflejos, partículas lejanas y capas decorativas. Conservar la precisión de las colisiones y los avisos.

### 4.4. Tamaño de los jefes respecto a Diego

Los ocho rivales deben compartir la escala de Diego. Su carácter se transmite mediante gestos, ritmo y postura. Mantener el tamaño actual de Diego y el encuadre jugable. Las medidas siguientes son límites de diseño propuestos para la remasterización.

**Referencia.** Una unidad D equivale a la altura visible de Diego de pie, desde la suela hasta la coronilla, con su aspecto base. Usar esa misma referencia cuando nade, salte o se agache. Medir a ambos en el mismo plano y con idéntico zoom. Excluir márgenes transparentes, sombras, partículas y elementos independientes del escenario.

| Guardián | Altura máxima en reposo | Ajuste de silueta |
| --- | ---: | --- |
| Nudor | 1,30 D | Acortar el tronco y recoger los brazos junto al cuerpo. |
| Corazán | 1,10 D | Replegar las pinzas sobre el caparazón al nadar. |
| Escaral | 1,20 D | Incluir el cuerno en la altura y curvarlo hacia atrás. |
| Ventisquín | 1,05 D | Mantenerlo casi a la altura de Diego, con los patines incluidos. |
| Amatista | 1,20 D | Integrar la corona en el contorno de la cabeza. |
| Manglón | 1,15 D | Curvar la cola detrás del cuerpo entre ataques. |
| Alisol | 1,15 D | Plegar las alas en reposo y medir sin sumar la altura de vuelo. |
| Calderón | 1,40 D | Integrar el horno en el torso y trasladar las chimeneas altas al fondo de la forja. |

**Límites en movimiento.** La silueta completa en reposo, con accesorios y extremidades, tendrá como máximo 1,50 D de ancho. Durante los ataques, limitar la extensión total a 2 D de ancho y 1,50 D de alto, incluidas alas, pinzas y cola. Mantener la escala del cuerpo en todas las fases. Para alcanzar objetivos lejanos, desplazar al personaje o usar los efectos físicos previstos, como la onda y las raíces del suelo. No agrandar el modelo durante la transición.

**Ajuste jugable.** Recolocar zonas de contacto, origen de proyectiles, agarres y puntos débiles sobre el dibujo reducido. Mantener la tolerancia de puntería mediante asistencia dentro del área visible del cierre. Verificar que Diego puede acertar desde los apoyos previstos y que ningún golpe alcanza zonas vacías.

**Comprobación.** Entregar una lámina con Diego y los ocho rivales alineados a la misma escala, con marcas a 1 D y 1,40 D. Adjuntar capturas de reposo y máxima extensión de cada fase en Android y Windows. Comprobar que se distinguen la expresión, el aviso y el punto débil en pantalla pequeña. Si pierden legibilidad, simplificar el detalle y reforzar el contraste antes de cambiar el tamaño.

## 5. Integración en Godot y migración

| Superficie actual | Cambio requerido |
| --- | --- |
| `game/features/bosses/boss_rhythm.gd` | Mantener la planificación de avisos. Separar fase de salud, retirar los umbrales de HEALTH como condición de avance y sustituir el doble impacto por un cierre por fase intermedia. |
| `nudor.gd`, `corazan.gd`, `campaign_boss.gd` en la misma carpeta | Sustituir la apertura automática por consulta del objetivo. Usar la misma validación de fase y lanzamiento en los tres controladores. |
| Arenas, incluida `campaign_boss_stage.gd` | Cada arena controla sus cuerpos físicos, sensores, rutas de retorno y señal de resolución. El controlador valida el estado antes de aceptar la señal. Mantener visuales y colisiones independientes. |
| Escenas de `game/boot/` | Adaptar HUD, ayuda, cámara, pausa y accesibilidad. Conservar la señal de victoria, identificadores world_01_boss a world_08_boss, guardado y flujo de salida. |
| `art/characters/<boss_id>/` y `game/assets/textures/characters/<boss_id>/` | Guardar originales fuera de exportación y atlas finales con pivotes estables. Cargar solo el guardián de la arena actual. |
| `AGENTS.md`, `docs/ARQUITECTURA.md`, `docs/DINAMICAS.md` y `docs/jefes/` | Al aprobar el diseño, documentar la distinción entre daño por tiro y victoria ambiental. Sustituir las reglas obsoletas de aperturas y actualizar ayudas y pruebas. |

**Contrato propuesto.** Entrada → aviso → ataque → comprobación del objetivo. Si falta, repetir una oportunidad clara. Si se cumple en fase intermedia, abrir → aceptar un tiro válido → cambiar de fase. En la última, validar la maniobra → desactivar daño y entradas del combate → reproducir desenlace → comunicar victoria. Saltar la animación debe producir el mismo resultado. Asociar eventos a intento y fase, descartar señales tardías y limpiar conexiones al reconstruir la arena. Mantener el progreso parcial solo en memoria durante el intento.

## 6. Orden de trabajo y aceptación

1. Prototipar Nudor y Corazán para comprobar tierra y agua. Validar que se entiende la causa de la apertura antes de producir todos los atlas.
2. Migrar el controlador compartido con Escaral y Ventisquín. Incorporar después Amatista, Manglón y Alisol. Reservar Calderón para comprobar la tercera fase y el cierre narrativo.
3. Adaptar en `tools/tests/` las suites `test_nudor.gd`, `test_corazan.gd`, `test_early_guardian_roles.gd`, `test_late_guardian_arenas.gd`, `test_campaign_guardians.gd` y `test_boss_arsenal.gd`. Reemplazar expectativas de doble tiro y victoria por agotamiento de salud. Mantener las verificaciones de pausa, progresión y munición.
4. Completar la revisión artística y las partidas reales en Android y Windows. Registrar por jefe vídeo de victoria y fallo recuperado, capturas de aviso y salida, tiempo, intentos, ayudas usadas, dispositivo y rendimiento frente a la misma arena de referencia.

### Condiciones de entrega

- [ ] En cada arena, tres ciclos esquivando y lanzando sin resolver la mecánica dejan intacta la fase. Una ráfaga de objetos especiales tampoco la salta.
- [ ] Ocho victorias con movimiento y colisiones reales, sin invulnerabilidad de prueba, teletransporte, modificación de salud ni activación directa de sensores. Completar todos los finales con las manos vacías.
- [ ] Comprobar cada fallo descrito, agotamiento de objetos, pausa durante el aviso, muerte en cada fase y reintento sin peligros heredados. Probar dos impactos simultáneos y una señal de victoria duplicada.
- [ ] Cargar perfiles antiguos, repetir guardianes vencidos y verificar que se conserva el siguiente destino. El modo de prueba no concede por sí solo el desenlace.
- [ ] Completar con teclado y pantalla táctil, sin sonido y con movimiento reducido. Revisar a 30 y 60 imágenes por segundo que distancias, temporizadores y empujes coinciden.
- [ ] En pruebas con público de la edad objetivo, registrar si se entiende el siguiente paso tras dos oportunidades sin explicación externa. Si hay confusión, corregir primero el aviso, la postura o el encuadre. Medir de nuevo antes de aumentar la dificultad.

**Fuentes de contraste.** Además del código y las pruebas citadas, consultar `docs/jefes/RESCATE_TUTI_GUARDIANES_INICIALES.md`, `docs/jefes/EXAMENES_DEL_RESCATE_05_08.md`, `docs/PERSONAJES.md` y `docs/RECOMPENSAS.md`. Esta entrega es una propuesta documental. Quedan pendientes implementación, ilustración, animación y validación jugable.

