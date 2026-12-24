# 6 · Pantano de Raíces — Decidir entre raíces y navegación

**Ampliación de recorrido, 24/12/2026.** Encargo de Ramón: aplicar a todas las fases la libertad de elección de [Cielo V9](07-cielo-maniobras-rutas-v9.md), no copiar sus islas. Base `a888b5c`. Vinculante junto a [Pantano](06-pantano.md), [fauna](06-pantano-fauna-v5.md), [dirección artística](../../PROMPT_REMASTER_DEFINITIVA.md) y AGENTS.md. Solo las tres aventuras de Pantano, nunca entrenamiento ni Manglón.

## Experiencia y recorrido

En la implementación actual ya existen los cauces navegables de `RootSwamp`, raíces de rescate, el amarre de la segunda llave de 6-1, la bajamar de 6-2 y el contrapeso de 6-3. La ampliación debe combinar esas mecánicas con decisiones reales de altura **antes** de comprometerse a embarcar. Se autoran dos cruces separados adicionales por fase seleccionando cauces navegables ordinarios, sin superponer apoyos sobre compuertas, llaves, secretos, rescates o embarques obligatorios. Se reúnen en la ribera existente; las misiones posteriores son comunes, no hay selectores ni teletransporte.

| Fase | Rama alta: suelo, salto y copas bajas | Rama baja: cauce, tiempo y peso | Alternancia |
|---|---|---|---|
| 6-1 | Trepar por una raíz que nace de la orilla, cruzar apoyos anchos y escalonados, aterrizar en el claro de la otra ribera. Segundo cruce ascendente/descendente. | Embarcar en el tronco físico y dirigirlo desplazando el peso. No retirar ni sustituir su cota, amarre o estela. | El amarre de la segunda llave sigue siendo una misión obligatoria, no se puede saltar por el nuevo sendero. |
| 6-2 | Cruce de raíces entre copa de manglar, con alturas alternas y separaciones que piden decidir el siguiente salto. En el segundo, invertir la pendiente del primer cruce. | Navegar en ambos cauces ordinarios; la zona central mantiene además las tres posibilidades de la marea existente (raíces altas, balsa y vado temporal). | La marea no debe encallar ni ocultar la balsa al dejar una ruta; las raíces altas nunca dejan de existir. |
| 6-3 | Encadenar las raíces de mayor altura, con paso inferior siempre visible y desembarco común. Segundo cruce de distinta altura. | Tronco sobre agua y elección temporal, sin alterar el contrapeso, raudal bajo rama/remanso ni las raíces de rescate del tramo destacado. | Las nuevas bifurcaciones NO atraviesan la compuerta del raudal; dicho examen permanece íntegro. |

## Contrato físico y artístico

- Cada ruta alta tiene un arranque accesible desde ambas direcciones, raíces con colisión unilateral y borde coincidente con la superficie, huecos alcanzables con los controles de salto/doble salto existentes. Un arco se ve porque se ancla desde la copa al manglar o agua existente; su madera, musgo, capas y luz vienen del atlas original 0.45, no cajas, repisas de Cielo ni superficies engañosas. Se evalúa occlusión: el dibujo del tronco no tapa a Diego, las señales de la ribera ni la fauna. Los apoyos se instalan al cargar la aventura; sin trabajo gráfico por cada fotograma.
- Navegación no debe verse interceptada por un apoyo alto al saltar normalmente al tronco, y sus rampas/raíces inferiores de recuperación siguen intactas. Si Diego se arrepiente, puede volver por la ribera elegida o descender hacia el tronco/rescate existente; no se añade daño súbito ni inmunidad. No variar física general ni HUD/mandos.
- Las dos rutas ofrecen recompensas opcionales del inventario histórico, sin introducir IDs. Mantener 74/80/86 piezas opcionales, tres llaves distintas, dos faroles jugables, tres claros físicos, minijuegos, secretos, tótems, fauna y portón tal como existen. No duplicar señales ni alterar la finalización: apertura por las tres llaves e inserción real, atravesar el portón. No añadir tutoriales o cartuchos de texto.
- La cámara existente debe enseñar el próximo apoyo y el embarque al elegir, tanto normal/compacta como cambio de rumbo. Si se requiere ajustar anticipación será local a Pantano y basada en posición/velocidad física, no en eje deseado. Sin transiciones de escena ni fondos nuevos.

## Aceptación y evidencia

Abrir las tres escenas mediante catálogo. Inventariar dos bifurcaciones independientes por fase y sus cuerpos físicos, con coordenadas efectivas después del ajuste de ritmo. En las mismas zonas practicar cruce de raíces y cruce por balsa, usando eje y pulsaciones de salto normales y comprobando suelo real/transportes cargados; evitar teletransportes durante el cruce. Ensayar marcha inversa y retorno a la ribera, no solo unir rectángulos. Comprobar conservación de IDs y los dispositivos de misión del nivel, presupuesto, y que las raíces no invaden el cauce obligatorio de contrapeso ni los puntos de contacto de la marea. Probar a 30/60, normal y compacto/tacto si están disponibles; documentar alcance, no atribuir simulación a un teléfono real. Mantener pruebas de navegación anterior y realizar revisión visual de un cruce si es viable.

### Inventario previo de cauces, entrada auténtica a888b5c

| Fase | Cauce elegido (longitud y sección proyectada) | Motivo de exclusión de otros cauces |
|---|---|---|
| 6-1 | `pantano_1_drift_3`, 10565–11363 (798px); `pantano_1_channel_12`, 24615–25355 (740px) | No tocar `pantano_1_key_dock` 17190–17820; dejar íntegro el cauce largo 21705–23065. Mantener el remanso del primer tronco y sus rescates. |
| 6-2 | `pantano_2_drift_0`, 1290–2126 (836px); `pantano_2_drift_9`, 28710–29546 (836px) | `MuelleBajamar` 14240–14980 conserva vado, pleamar y balsa; no añadir techo ni tocar 25585–26945. |
| 6-3 | `pantano_3_channel_2`, 4815–5555 (740px); `pantano_3_drift_5`, 18115–18989 (874px) | Los tres cauces largos con compuerta conservan su propio examen: 11990–13350, 25440–26800, 37410–38770. |

Entrada y salida de la copa sobre las riberas existentes, aprox. 130px dentro de tierra y 100px de desnivel. Cuatro raíces interiores a alturas de 155–255px por encima del agua, variable por fase y cauce; paso de embarque normal reservado por debajo. Anotar las coordenadas finales con `campaign_forks_v1`, según [contrato común](bifurcaciones-campana.md).

### Ajuste de presentación tras ensayo compacto

El siguiente borde en ambas direcciones se debe ver también durante los descensos de copa. En pantalla lógica inferior a 540px, cuando Diego está arriba/en un apoyo de copa, reservar una franja inferior basada en la posición de las raíces físicas próximas (no en el gesto del mando). Interpolar la corrección por el amortiguador vertical local de Pantano y limitarla con el margen de cabeza/HUD existente; al volver al cauce priorizar las cotas reales de agua y rescate ya implementadas. No modificar zoom ni cámara horizontal. Las pruebas deben registrar los próximos apoyos en pantalla, además de contacto, vida, retorno y colección real en ambas rutas.

# Revisión V2 · Dos aventuras por un mismo tramo (24/12/2026, 16:23 CET)

**Aprobación de implementación:** Ramón corrige V1: «sigue el mismo camino que de normal», pide rutas que parezcan dos fases diferentes dentro de una fase, con malvados independientes. Base `cc2ffd2`. Complementa y prevalece sobre V1 en el significado de bifurcación, no elimina sus seis atajos pequeños. Una corona de repisas por encima de una balsa ya existente no acredita V2. La alternancia principal debe durar varios encuadres con enemigos, topografía y decisiones propias; ninguna rama se limita a mirar desde otra altura el mismo encuentro.

## Inventario y autoría (escenas reales después del ritmo)

| Fase | Entrada y reencuentro (X, pies y=600) | Ruta inferior original | Ruta de expedición por el dosel |
|---|---|---|---|
| 6-1 | 20140–24310, 4170px; después de llave 2 y su amarre, antes del posterior canal de raíces y farol 2 | Orilla, cauce largo 21705–23065, balsa de peso y desembarco. Lodolapo en ribera y Turbiona dentro del cauce; el Nenúflig existente permanece cerca de la unión. | Escalada desde raíces de entrada, interior de mangle a y≈100–210, grandes terrazas de corteza, hondonadas y lianas de agarre; encuentros separados Lodolapo y Nenúflig. Retorno físico a la orilla. |
| 6-2 | 23950–27310, 3360px; después de llave 2, antes del farol X27510 | Cauce 25585–26945 navegable por peso, raíces de rescate y cambio de sentido, con fauna local; Raizanco de ribera y Turbiona. La marea histórica a x14240 sigue como examen común anterior. | Expedición alta con descensos más profundos, ascenso doble, plataformas talladas en mangles unidos, una liana / raíz suspendida alternativa y nuevos encuentros altos de Raizanco y Nenúflig. |
| 6-3 | 16910–20340, 3430px; después del primer examen de compuerta del raudal, antes del claro X20565 y llave 2 | Barranco 18115–18989 con tronco y estrategias del Lodolapo/Cascarisco/Turbiona existentes; mantiene el pequeño atajo V1 como acceso bajo, no permite acceder al dosel V2 en mitad del corredor. | Cresta de raíces más escarpada y dos descensos profundos, plaza de Cascarisco y Nenúflig con un refugio y retorno. No atravesar por arriba las compuertas obligatorias: los tres cauces largos con compuerta quedan fuera de esta bifurcación. |

## Regla de independencia física y fauna

- La entrada compartida ofrece subida deliberada por escalones naturales o continuación por ribera. El suelo del bosque de mangle central es un perfil sólido continuo, desigual y materializado (corteza, musgo, entrantes y raíces). Sus apoyos y hondonadas impiden saltar desde el cauce inferior a la expedición alta a mitad del corredor; una caída en la rama alta recupera en su propio dosel. Sin cambiar cámara horizontal ni controles ni usar recortes invisibles. En ambas direcciones se asciende/desciende por las bocas de la bifurcación.
- La ruta alta tiene una sucesión de terrazas con terreno, fauna, escalones irregulares que requieren ajustar salto/doble salto y alternativa de liana oscilante bajo una copa anclada. No exige leer textos ni elegir un menú. El corredor central queda físicamente separado del agua por la masa de raíces; la ruta baja tiene su navegación, embarque, velocidad/peso y desembarque originales. Diferenciar el fondo de la zona alta mediante ramas ancladas e iluminación del material original, sin alterar dinámica ni estética histórica del agua.
- Declarar territorios reales disjuntos mediante `campaign_fork_routes_v2`: el dosel central cubre Y alta incluyendo saltos y sus propios refugios; el cauce central cubre orilla, balsa/agua y salto bajo. La fauna adicional utiliza únicamente las 3/4/5 especies locales ya presentadas, con plazas de terreno reales y lejanía de entrada/unión. La persecución reactiva se limita al territorio físico, también preparación y disparos; enemigos de la otra ruta no deben perseguir, caer ni atacar a través de la separación. Conservar IDs de fauna y colección existentes e integrar nuevos encuentros según contrato común.
- Premiar las dos rutas con piezas existentes de sus respectivos carriles, evitando robar premios de secreto/misión o superar 74/80/86. Las 3 llaves, 2 faroles, claros, totems, secretos y portón no se mueven ni se duplican. La elección no altera guardado, no cura ni evita un examen común.

## Prueba V2

Medir longitud, altura y copas de terreno, al menos un tramo de varios encuadres jugables auténticos antes de reunirse. Abrir la fase real. Empezar antes de bifurcar; recorrer por ambos lados sin traslado, saltar según el apoyo, manejar físicamente el tronco, recibir y esquivar/derrotar malvados propios con colisiones/daño activos; comprobar que no atacan los del territorio contrario, y llegar al mismo terreno común. Repetir a 30/60 normal/compacto si viable. En evidencia distinguir simulación, fiabilidad de pruebas, comparativas gráficas y pendientes de móvil físico. No afirmar calidad/medición superior a lo observado. Mantener las pruebas previas de marea/amarre, salida, fauna y colección.

**Ajuste final del dosel V2:** las terrazas centrales tienen 5 escalones de entrada, 6 terrenos grandes de forma escalonada (rellanos planos y subsuelo irregular, sin borde falso), 5 apoyos de salida y 1/2/2 lianas. En 6-3 la cresta se eleva todavía más (cotas −52 a +58 en el centro), dejando el atajo de raíz previo debajo y físicamente practicable, sin conexiones directas dentro de la masa maciza. La cámara local amplía el límite vertical alto y anticipa el próximo descenso también en lienzo normal. Materiales del manglar 0.45 entrecruzados sobre las caras reales, no mosaico de tablones repetido. [Evidencia V2](../../pruebas/pantano-bifurcaciones-v2/RESULTADOS.md).

**24/12 17:26:** aplicar [entradas y composición independiente V3](entradas-rutas-independientes-v3.md) a cada boca de las expediciones de este mundo.
