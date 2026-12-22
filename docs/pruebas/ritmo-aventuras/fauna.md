# Fauna que cambia la elección de ruta

La base ya incluía una variante grande por mundo, elegida por proximidad a una fracción
del recorrido. Aumentar todas las especies repetiría esa fórmula y empeoraría la lectura.
Se conservan las especies, los puestos de introducción, los índices de guardado y la
resolución por pisotón u objeto del juego. No se asigna más daño ni más vidas.

| Fase | Antes | Propuesta aplicada |
| --- | --- | --- |
| 1-3 | Trompiz grande en x29360, sobre un suelo normal. | La variante pasa a la plaza ya existente bajo la copa, x32695. Diego puede leer la embestida desde el suelo o enlazar el primer apoyo (y430) y cruzar por la copa (y345) sin derrotarlo. La primera aparición de la especie no se mueve. |
| 4-2 | Balumba ya presiona la calle inferior entre el banco de impulso y la repisa, fuera de la gruta. | Se conserva: poner otro gigante junto al carámbano mezclaría dos avisos incompatibles y penalizaría esperar. |
| 8-2 | Carbonujo rueda en suelo firme antes de las chimeneas. | Se conserva su ventana propia; no se mezcla con el nuevo ascenso de presión. |
| 8-3 | El Obsidionte de la primera pasarela pesa sobre el tablero y conserva el ataque radial ordinario de la especie. | Esa misma plaza usa una silueta de 86 px (47 px de base), con cuerpo y pisotón coherentes. Al desplegar las placas, quedan en una franja al nivel e inclinación del tablero, con un aviso previo y descanso. Mantiene el peso físico. Diego puede esperar, pasar por encima cuando cede o bajar de forma voluntaria a la roca fría. |

El Volcán tiene dos encuentros grandes en fases distintas, no dos criaturas grandes en
un pasillo: Carbonujo premia leer una trayectoria que se desplaza, Obsidionte leer el
tablero y cambiar de cota. Ninguna otra instancia de esas especies se agranda.
No se añaden recursos de personaje: ya hay poses ilustradas y articuladas de ambas especies.

`test_tactical_fauna.gd` comprueba en las escenas reales la geometría del cuerpo,
el aviso y la evasión. En 1-3 prueba el itinerario de dos apoyos sobre Trompiz con
salto/doble salto. En 8-3 abre la válvula con la entrada normal, comprueba la ausencia
de cuerpo dañino antes de drenar, el efecto del peso y la llegada al apoyo inferior.
Las entradas usan posiciones de inspección para aislar cada encuentro, no prueban una
partida humana ni sustituyen los recorridos completos.

Verificación focal sobre la base exacta más este cambio: **62/62 a 30 y 60 FPS simulados**.
En 8-3 se comprueba la alternativa inferior con la punta en alto y el golpe de placas
paralelo a la pasarela inclinada después de un aviso de 1,18 s. Permanecer en la franja
durante el golpe descuenta una vida; durante el aviso no descuenta ninguna. En una pasada intermedia,
marchar hacia el hueco con la punta baja llevaba al tablero y no a la repisa; la
elección del momento es parte de esta ruta, no una caída incondicional.

[Lectura de los encuentros a 960 × 540](fauna-grande.webp). Trompiz se ve en el Bosque integrado,
sin que queden las dos dianas del portón anterior junto a su aviso. Las dos tomas de
Obsidionte usan movimiento reducido. Son encuadres de la sonda, no una partida completa.
La ampliación y los avisos se comprueban además en la batería de ritmo con los demás cambios.
