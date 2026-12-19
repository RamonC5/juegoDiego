# Ocho mundos con maneras distintas de jugar

La [revisión 0.35](worlds/dinamicas-ocho-mundos-035.md) amplía estos recorridos. Esta página describe su base anterior. La regla vigente es de dos faroles jugables por aventura.

Ramón probó Bosque Esmeralda y Costa de Coral, y observó que cambiar de escenario no cambiaba suficientemente lo que hacía Diego. La revisión conserva la campaña y hace que el nombre de cada mundo describa también una acción que el jugador aprende y vuelve a usar en su ruta principal.

| Mundo | Idea de juego | Escalado |
| --- | --- | --- |
| **Bosque Esmeralda** | Trepar, balancearse y enlazar saltos entre lianas, ramas y setas. | Conserva las lianas y pasos de copa, referencia de campaña y de controles en seco. |
| **Costa de Coral** | Entrar al mar, nadar bajo la superficie y recuperar una llave sumergida. | De playa de práctica a tramos con corriente y cambio de sentido. Los secretos de Coral siguen siendo aparte. |
| **Ruinas del Sol** | Seguir cómo se desvía la luz sobre placas para abrir un paso de piedra. | Secuencias más largas y otra disposición sobre suelo firme. |
| **Cumbres de Hielo** | Enlazar saltos y transportes con inercia continua; cuatro zonas de nieve permiten frenar: tres faroles y la meta. | La nieve tiene un borde irregular, frente a la pista lisa con una estela de patinaje. |
| **Cuevas de Cristal** | Leer señales de resonancia y pisar notas; no requiere lanzar a otra diana idéntica a las del Bosque. | La secuencia crece y permite volver a intentar sin castigo destructivo. |
| **Pantano de Raíces** | Cargar y soltar balsas de raíces con el peso de Diego. | Esperar menos y aprender a embarcar, salir y pedir que vuelvan desde ambas orillas. |
| **Islas del Cielo** | Guiar a Diego en corrientes ascendentes en lugar de limitarse a esperar un ascensor. | Columnas señaladas que exigen buscar el borde de salida y calcular el aterrizaje. |
| **Volcán de Obsidiana** | Leer cuándo se calientan las losas y usar apoyos fríos para atravesarlas por tramos. | Combinar pulsos visibles y descansos. Calor y lava no se resuelven como el agua de Coral. |

Los 24 IDs de aventura, las tres llaves por nivel, los tres faroles, los secretos aprobados, los jefes y el arsenal por hojas se conservan. Cambiar la ubicación de una llave normal en el mismo nivel no crea una cuarta llave ni altera el guardado de colección. No se toca la ubicación, actividad o premio de un secreto aprobado. El Bosque no recibe buceo ni cambios de control. Cada dinámica que necesita un gesto nuevo en su contexto aprovecha una acción que ya existe en móvil, teclado o mando.

## Implementación y verificación

- Corona de terreno visual con texturas distintivas para los mundos 3–8. Se aplica a la misma colisión: el borde superior del dibujo coincide con el suelo.
- El modo contextual pertenece al componente de su mundo, no al guardado. Pausar detiene su reloj; reaparecer devuelve a Diego a un estado común y reconstituye lo posterior al farol sin borrar hojas o llaves. Los componentes no editan las zonas secretas.
- Las pruebas automáticas cargan escenas del selector, observan acciones con la física real y repasan los contratos de la campaña. Una prueba guiada no demuestra que todos los niños descubran la respuesta sin ayuda.
- Medir en un teléfono cuánto tarda un jugador en descubrir la primera inmersión, el primer refugio y el primer cambio de control, sin contar pausas ni reintentos como nivel más largo.

Fichas de juego: [buceo](dinamicas/buceo_de_coral.json),
[espejos solares](dinamicas/espejos_solares.json),
[impulso en hielo](dinamicas/impulso_hielo.json),
[geoda musical](dinamicas/geoda_resonancia.json),
[balsas que ceden al peso](dinamicas/balsa_manglar_cargada.json),
[corrientes de aire](dinamicas/corrientes_islas_cielo.json) y
[basalto térmico](dinamicas/basalto_termico_obsidiana.json).
