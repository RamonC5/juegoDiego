# Super Diego · matriz independiente de ritmo (pre)

**Baseline inmutable:** `3ba37222d58ad880b1bc4e6bffd726f70719c8a5`, PR #12 corregida; el encargo de ritmo está en el commit siguiente `0c7d157`. Releídas las ocho fichas de jugabilidad, la remasterización 0.45, `DINAMICAS.md`, `ritmo-entre-fases.md`, `recorridos-campana-8020.md` y código de composición. El árbol ganador de arte previo no se sustituye. Se corrigen nueve aventuras; se auditan las veinticuatro.

## Método

1. `inventario_escenas.gd` carga las 24 escenas desde `ForestAdventureCatalog` con un perfil limpio y Godot 4.7.2; inspecciona el terreno **ya compactado**, mecanismos, puertas, emplazamientos de amenaza, posiciones reales de faroles/llaves y la ruta operable. Los resultados sin ordenar ni clasificar están en `pre-escenas-v3.jsonl`. No se modifica la rama. El mero hecho de existir un nodo no demuestra que frene o desafíe al jugador.
2. En la matriz, una **decisión de recorrido** exige una lectura diferente (qué mirar), una respuesta diferente (cuándo y dónde actuar) y una consecuencia observable sobre la ruta real (con qué apoyo/cota/ventana se sale). Un dibujo, más distancia, otro enemigo de la misma conducta, más vida/daño o una opción posterior al camino habitual **no** cortan automáticamente una racha. Dos pasos de un mismo peaje cuentan como un encuentro, no como dos tipos.
3. Se informa la recurrencia de la **familia principal**, y, donde se puede reconstruir sin suponer elecciones, la **racha consecutiva** observada por orden de encuentros. Guardar o recoger una llave no corta por sí solo: sí lo hace una subida a dicha llave que obliga a cambiar de acción. Los peligros activables que permiten pasar de largo figuran como capas, no se confunden con puertas obligatorias. Las longitudes de niveles se dan en píxeles de escena; la medida de distancia no es una medida del 80/20.
4. Comparar por separado prueba de escena, recorrido sintético por control virtual, combate/aceptación aislados, captura de aviso y experiencia en teléfono. No inferir variedad disfrutada ni tiempo humano de los scripts.

### Clave de lectura

- **Bosque**: `D` buscar/recoger → lanzar diana/portón, `L` ligar agarre y suelta; `R` recibir impulso con peso/tiempo; `M` elegir alcance/montura frente a alternativa a pie; `S` decidir cota ante sombra y caída. Saltar por una rampa para llegar a la misma diana no deja de ser `D`.
- **Coral**: `N` navegar controlando cota, `A` esperar/fintar embestida, `P` maniobrar pecio y peligro por turnos; `Q` inducir que la persecución choque o recuperarse en refugio. Un área de agua o un pez de fondo no es un encuentro contado.
- **Ruinas**: `H` alinear haz/receptor, `X` elegir paso sin derrame, `C` controlar peso/altura del contrapeso.
- **Hielo**: `I` conservar impulso eligiendo salto; `E` embarcar en ascensor → llave → descenso; `F` frenar y leer caída, `K` romper/alternar apoyos u optar por recuperación. Una repisa ordinaria sin necesidad de cambiar de trayectoria no cuenta como `K`.
- **Cristal**: `A` activar/ordenar notas en placa, `O` atravesar onda de apoyos antes de su caducidad; `B` orientar el eco por bifurcación. Un cristal brillante sin colisión o un puente siempre disponible no activa categoría.
- **Pantano**: `T` desplazar peso en balsa, `J` elegir marea/raíces y recuperar embarcadero, `V` desviar cauce y elegir postura/altura.
- **Cielo**: `U` sustentar vuelo con viento, `R` relevo con vela como apoyo de lanzamiento, `S` separarse del viento y recuperar sustentación a sotavento, `G` vuelo sostenido cambiado por unión de dos pasos.
- **Volcán**: `V` activar válvula y encadenar soportes; `B` equilibrar/saltar o rescatarse bajo tablero real; `P` temporizar pistón/embarque; `A` desviar lava + carga enemiga + anclaje que cede. Variar modo de válvula puede cambiar cota y riesgo, pero sigue `V` si el primer acto es idéntico y ocupa la mayoría de los cruces.

## 24 aventuras de la referencia

El conteo es de familias y geometría instanciada, no de todo lo que el código enumera. `†` significa que el recorrido disponible prueba la ruta principal sin fauna ordinaria; si falta muestra de primera partida se declara abajo.

| Fase | Decisión que pide la ficha | Lo que obligan o dejan elegir escena y pruebas | Monotonía comprobada / límite |
| --- | --- | --- | --- |
| **1-1** | `R`: rebote sobre firme, esperar recuperación, copa alta o sendero bajo. | Rama de ensayo y copa existen y se pueden jugar. Ruta a llaves sigue abriendo **9 portones / 17 dianas de portón**, además de puentes por lanzamiento; un barranco de lianas. | La ruta continua de referencia usa dos puentes por diana antes de la serie de puertas. Las primeras cinco puertas son `D` sin barranco de liana obligatorio entre ellas. No atribuir el dominio al bonito ensayo de rebote. |
| **1-2** | `M`: fruta que libera rama, salto inmediato alto o espera en tronco por patrulla. | Fruta, Ramón y descanso físicos, e itinerario a pie. El itinerario acreditado abre **15 portones / 30 dianas de portón**, alternados con tres barrancos de lianas. | Igual patrón exacto de X de portón, llaves, faroles y fin que 1-3. Hasta **6 portones `D` entre barrancos**; la montura no sustituye esos peajes en la ruta habitual observada. |
| **1-3** | `S`: sombra → cambiar cota/tiempo → liana → copa; red permite recuperar. | Cruce de Plumín a x11.580, sombra y red reales; además lianas de viento opcionales sobre portones x18.990/33.480/47.880. Recorrido base sigue abriendo **15 portones / 30 dianas**, tres barrancos obligatorios separados. | Desde el último barranco hasta la meta hay **6 portones `D`** en el recorrido documentado. La prueba focal de la sombra no demuestra que se eligiera esa ruta en la pasada de campaña. |
| **2-1** | `A`: pez espada se fija y se atraviesa por arriba/abajo, repetir al volver con llave. | 8 pasajes de mar, 13 emplazamientos de espada y pecio x20.010. Trayectoria fija tiene prueba individual de amenaza y de refugío; mar continuo distinto del bosque. | Racha de **13 exposiciones de una misma especie** antes de clasificar sus distancias, descansos o refugio; no son 13 duelos inevitables ni 13 veces el mismo salto. La ruta acuática continua a las llaves puede probarse sin fauna ordinaria. |
| **2-2** | `P`: morena asoma y medusa anuncia descarga; alternar ventanas entre mandos. | 6 pasajes, 3 pecios x9.840/17.510/42.300 y 17 amenazas (espada, morena, medusa). El pecio tiene mandos/carga, no una textura de barco en lugar de plataformas. | Persiste navegar `N` en los seis pasajes; medir por tramo qué riesgos realmente obligan a elegir ventana. Los tres objetos de pecio no se cuentan como tres puertas idénticas si el mando altera cota. |
| **2-3** | `Q`: tiburón por dos sectores, refugio, choque contra arrecife y reintento. | 8 pasajes, 2 pecios, 11 amenazas de cuatro comportamientos. Algunas son de trayectoria fija y el tiburón de persecución; cambia la respuesta entre esquivar y posicionar. | Nado largo sigue común y dos persecuciones piden repetir con distinto pulso y refugio; no contar tramos parciales con recolocación como toda la fase completada con tiburón activo. |
| **3-1** | `H`: leer luz/polvo/símbolos y girar para primer receptor. | 4 galerías que la ruta debe superar (x3.150/9.470/27.770/40.750), 3 portones solares, 13 lentes individuales agrupadas. | **4 galerías de lectura solar** de la misma familia a lo largo del camino; entre ellas se combina con plataforma/llave, no son 13 elecciones únicas por sus lentes. |
| **3-2** | `X`: mirar a qué reflector cubre la arena y rectificar desde nicho. | 3 salas de arena x8.860/28.005/40.425, 3 puertas solares, 7 lentes. Configuración de sala obliga a leer cobertura, no solo el símbolo del receptor. | **3 secuencias de sala de arena**; sectores de haz heredados siguen. Comprobar simplificación: cambiar el volumen del derrame sin hacer distinta la lectura no añade categoría. |
| **3-3** | `C`: elevar lente/contrapeso y fijar alineación a dos cotas. | 3 salas de contrapesos/arena x9.000/27.830/40.570, 8 lentes y 3 puertas solares; en tramo alto se combinan accionamientos. | **3 salas de la familia peso/altura**. La auditoría no afirma que todas implementen la doble alineación completa literal de la ficha solo porque nombren «contrapeso». |
| **4-1** | `I`: alternar hielo/nieve y elegir impulso a repisa alta o frenada con curva baja. | Banco a x1.450 y cuatro zonas de nieve. Garganta real x8.890–9.730; **7 ascensores activos**, 1 ensayo + 3 parejas que en la ruta de base hacen `E` para tres llaves. | Racha **3 `E`** al mirar solo las llaves; son 2 consecutivas tras la garganta. El peralte de inicio es separado: no probaba sustitución del ascensor repetido. |
| **4-2** | `F`: carámbano anunciado; frenada protegida o pasar con impulso. | 6 carámbanos x1.600/3.695/5.860/17.070/21.870/25.410 y nieve protegida x5.570–5.720 para el tercero. Gargantas de mismo tipo x6.960–7.970, x11.900–12.740 y x17.870–18.710; 6 ascensores de llave. | Racha **3 gargantas `I`** por familia de travesía y **3 `E`** por llave. Los carámbanos alternan algunas aproximaciones, pero la segunda garganta no ofrece una reacción diferente ni usar la caída como ruta física. |
| **4-3** | `K`: fractura secuencial, salto a transporte y volver por carril inferior. | 4 gargantas: x2.700/9.980/17.720/21.250. Cornisas x3.205 y x18.140 sobre dos; solo la primera tiene cesta de contacto. Ambas ofrecen carril bajo; 6 ascensores de llave. | En el itinerario bajo acreditado hay hasta **2 gargantas seguidas** sin otra operación de llave y las cuatro pertenecen a la familia de impulso. Dos aristas se rompen de forma muy similar si se toma la vía alta. |
| **5-1** | `A+O`: figuras de placa y apoyo; pareja de pulsos con ensayo. | Geoda segunda llave `[0,1]`, 4 puertas de cristal, un puente de onda (x35.895). Aún hay caminos de enlace y activaciones más simples. | 4 portones de activación frente a 1 cruce de onda; repetir parejas coloreadas no crea otro tipo. |
| **5-2** | `A` en dos alturas: elevar apoyo abajo, fijar arriba y esperar al murciélago. | Geoda `[1,0,2]`, 5 puertas, dos puentes x7.120/26.735 y plataformas de ritmo. Dos alturas/tiempos ayudan a distinguir si se juega la ruta elevada. | Aumenta a 5 el patrón placa/puerta y repite en dos lugares la ola. No basta que cambie el número de pasos de la secuencia. |
| **5-3** | `B`: escoger eco puente corto o galería alta; combinar altura/dirección. | Geoda `[0,2,1,0]`, 7 puertas de placas, 4 puentes de onda (x3.920/20.900/31.810/42.200) y bifurcación física. | 7 puertas de activación y 4 olas temporales: la bifurcación aislada cambia elección, no deshace por sí sola el resto de pasos repetidos. |
| **6-1** | `T`: peso a proa/freno y bajar junto a raíz. | 3 canales físicos de balsa entre x10.565–11.363,21.705–23.065,24.615–25.355; primer remanso permite desembarcar. El tronco responde al peso. | **3 cruces de balsa** de la misma familia con diferencias de anchura; no contarlos como tres decisiones únicas. |
| **6-2** | `J`: bajamar por raíces, salida del depredador, recuperar embarcadero. | 3 balsas, una liana y un tramo de bajamar x14.240 que sustituye islas de salto. Durante subida o fallo queda ruta de embarcadero, no solo decoración de agua. | Hay dos balsas seguidas al final (x25.585 y 28.710) de la familia ordinaria y una antes de la marea. El tramo de marea distingue el nivel, sin eliminar navegación reiterada. |
| **6-3** | `V`: compuerta/contrapeso; paso agachado rápido o descansos, se juntan antes de llave. | 5 canales; 3 tienen compuerta (x11.990/25.440/37.410), otras 2 balsas no, además de puentes de pantano. Ruta baja exige una acción de postura, no color. | Secuencia de familias **T–V–T–V–V** por x: recaída al último doble desvío, pero sí repetición con criterios de riesgo y descanso. |
| **7-1** | `U`: subir/salir por manga lateral, practicar en seguro. | 15 travesías reales, una une dos vuelos sin bajar (`G`, índice 3). Los huecos son más largos que el doble salto y no hay plataforma continua de suelo. | Tras ese vuelo unido hay **11 `U` seguidos** como familia de vuelo básico, con islas intermedias como descanso. No confundir 11 encuentros con 11 mecanismos únicos. |
| **7-2** | `R`: velas de aterrizaje e impulsos según borde; ave avisa. | 15 travesías, velas de relevo en índices 2/5/10 y vínculo continuo índice 4. Aterrizar en vela sí cambia la siguiente posición de lanzamiento. | Hasta **4 travesías `U` seguidas** entre relevos/continuación. La prueba de movimiento verifica apoyo real; lo que la fauna modifica se contrasta aparte. |
| **7-3** | `S`: picar a sotavento, esquivar frente, recuperar sustentación/vela. | 16 travesías, con 5 frentes en índices 2/4/7/11/13 y vuelo unido índice 3. Picar y reabrir el parapente cambia altura y preserva mando lateral. | Hasta **3 travesías `U` seguidas** fuera de frentes y unión; la repetición disminuye por un criterio real, no por nombrar tormenta. |
| **8-1** | `B`: equilibrio en práctica y lava, salto temprano o descenso rescatable. | Ensayo x1.710 sobre firme; 4 cruces principales x13.980/14.934/22.080/24.980. Las tres primeras usan válvula, el último cambia físicamente a puente de peso. | **3 `V` seguidos** y solo al final el `B` obligatorio; ya se podía experimentar el puente antes sobre firme. |
| **8-2** | `B+P`: tensión, espera localizada, pistón y repisa inferior. | 6 cruces x2.970/5.620/6.608/19.772/25.122/30.472; puente+pistón en x25.122. Otros cruces tienen vía de válvula o segunda cota de pistones, arrancan igual. | **4 `V` seguidos** antes del puente/pistón y otro después; variar solo altura y número de losas no cambia la lectura del inicio. |
| **8-3** | `A`: válvula, enemigo que desplaza peso, segundo anclaje roto y recuperación. | 7 cruces x3.020/4.042/11.470/22.873/23.895/26.323/32.073. x26.323 combina válvula, dos puentes y fallo térmico iniciado por carga. | **5 `V` seguidos** antes del final combinado y otro después. El final ya tiene varias reglas reales, así que corregir solo sus gráficos no cambia esa racha previa. |

## Cambios anunciados que se deben volver a verificar en la escena candidata

- **4-1** x13.125–13.590 cambia entrada de ascensor repetida de la segunda llave por peralte con impulso hacia la misma meseta, o tres apoyos rocosos. Debe conservar la llave x14.045, vuelta y el ascensor de descenso que no es el que se reemplaza.
- **4-2** x11.900–12.740, segunda garganta, ruta por arriba con impulso o nícho protegido que convierte la caída anunciada en apoyo real en el fondo. Validar opción sin entrar en el golpe y reencuentro con el sendero principal.
- **4-3** x17.975–18.305, segunda cornisa con dos grupos efectivos a cotas separadas y muesca. Primera cesta x3.205 se conserva. Verificar los dos contactos y que el rescate siga visible y físico, no un salto ciego.
- **8-1** x14.934–15.619, segunda válvula retirada: repisa fría de descenso y recuperación baja frente a salto alto.
- **8-2** x19.772–20.532, pistón de contacto sin válvula previa y posible salto por abajo. No contar como «nuevo» un botón para accionar un segundo manómetro; las dos rutas salen al banco existente.
- **8-3** x23.895–24.650, aliviadero local frío con túnel bajo techo real que requiere agacharse o cornisa alta. Debe conservar el final x26.323, peso enemigo y fallo de anclaje.

### Fauna grande: veto de sustitución cosmética

El baseline ya preparaba **Trompiz en 1-3, Balumba en 4-2 y Carbonujo en 8-2** (una plaza por mundo en esas fases), de modo que no se cuentan como novedades por aparecer en capturas. 8-3 ya tiene Obsidionte que carga el puente; tampoco es un segundo añadido a buscar por catálogo. Aceptación: que un enemigo escalado o reposicionado provoque al menos dos respuestas claras (cota, espera, retirada o desvío), que cuerpo/ataque/pisotón coincidan con lo que muestra la pose, que el peligro no active daño antes de anunciarse o fuera de cámara, y que volver o reaparecer no mate por sorpresa. Medir color y forma por separado y comprobar el relieve con colisión; una IA más agresiva sola no cumple.

## Qué priorizar después de esta rama

La auditoría localiza candidatos, no da por arregladas las otras quince
aventuras. El siguiente paso con más retorno es **Cielo 7-1**: los once vuelos
básicos del último tramo conviene medirlos jugados. Sustituir solo uno o dos
por lectura de sotavento o una isla de ensayo que permita relanzar sin ganar
otro botón; conservar el control horizontal bajo el chorro. En **Cristal 5-3**,
comprobar si el paso reversible alto/bajo puede ocupar el lugar de una placa
repetida antes de añadir otro cristal. En **Coral 2-1**, antes de cambiar fauna,
separar exposición, persecución y descanso: trece ubicaciones de pez espada
no prueban trece esquivas obligatorias. Se probaría cada modificación con el
mismo protocolo de contacto, vuelta y captura desde antes de elegir.

## Reproducir el recuento

La sonda de inventario se ejecuta en cada copia del proyecto con un perfil de prueba aislado:

```bash
profile=$(mktemp -d)
XDG_DATA_HOME="$profile" godot --headless --path . \
  --script tools/qa/ritmo/inventario_escenas.gd -- "$profile/escenas.jsonl"
```

Para comparar con la base, usa el mismo script en una copia de `3ba3722`.
El inventario etiqueta los pasos naturales que conservan ID de portón y no montan dianas;
no cuenta las fichas antiguas de diana como mecanismos todavía activos.

También se puede contrastar la entrada real desde la película y el selector:
```bash
profile=$(mktemp -d)
XDG_DATA_HOME="$profile" godot --headless --path . --script tools/qa/ritmo/ruta_desde_portada.gd
```
Comprueba eventos de puntero en navegación de escritorio y gestos táctiles inyectados en partida,
incluidas pausa y vuelta al mapa. No sustituye a la [primera partida en móvil físico](primera-partida.md).
