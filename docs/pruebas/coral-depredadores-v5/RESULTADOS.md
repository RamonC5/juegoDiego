# Costa de Coral · encuentros submarinos V5

Base local de la aprobación: main de3f192 (spec 02-coral-combate-submarino aprobada). Motor Godot 4.7.2. Alcance exclusivo del pez espada, morena, medusa y tiburón de ruta, mismas plazas. Agua, ruedas, llaves, refugios y datos de autoría sin modificar.

## Antes y después

En el original, espada y morena fijaban la trayectoria desde el hogar al comenzar el aviso, el cuerpo no avanzaba durante él y se dibujaba la línea anticipada. Medusa dibujaba el anillo predictor. Tiburón cambiaba de rumbo incluso durante la carga. El actor volvía de golpe al hogar si perdía alcance. La derrota por contacto exigía una caída vertical sobre el lomo.

En V5, espada y tiburón siguen el último dato observado (máximos caza 285 y 275 px/s frente a paseo 85/105). Barrido de cuerpo contra terreno y límites de agua/zanja, alcance físico y memoria corta. No adquisición/daño invisible; un recorte temporal de cámara no borra una visión físicamente válida. Rumbo se compromete al emitir, sin desviarlo en el borde ni teletransportar el cuerpo al hogar. Morena vinculada a su hueco con salida máxima de 38 px del centro, ataque desde el morro y repliegue. Medusa contrae la campana y emite descarga real, no aro predictor. Las mordidas y estocadas no dañan por cola/lomo. Ambas familias arbitran turnos próximos y se preserva el reloj alterno de las bocas del pecio. Tiburón puede retroceder durante recuperación, pero ni se elimina ni abre la roca hasta su propia carga física.

La interfaz `swim_attack_contact` calcula primer punto sobre la cápsula anatómica orientada sin mutar el objetivo. `receive_swim_attack` resuelve defensa, derrota o repelido de acuerdo con estado y lado. La consulta del escenario comprueba mismo volumen, línea física y refugios. Mallas raster originales: la morena ya no comprime toda la textura en reposo, medusa contrae localmente el borde.

## Resultados

`tools/tests/test_coral_predator_combat.gd -- --ticks=30/60` a física real 30/60, ventanas 1280×720 y `SUPER_DIEGO_CORAL_PREDATOR_COMPACT=1` 640×360. **44/44 en cada ejecución, 176/176**.

- Entrada desde el selector y banco real. Se inicializa a Diego en acceso legítimo, sin escribir daño, posiciones de enemigos, máscaras, relojes ni estados de ataque. Para aislar impactos se desactiva únicamente el proceso de locomoción de fauna ordinaria; los encuentros de ruta permanecen activos.
- Los cuatro golpes con Salto/Brazada direccional usan el nuevo controlador y resolver de escena tras esquivar con mando a otra cota, tres corazones. Espada, morena y medusa vencidas exactamente una vez; tiburón repelido y roca intacta. Probes de los cuatro cuerpos puros y rechazan trayectoria separada.
- Espada sigue a Diego durante preparación. Tiburón registra 32,05/35,57 px de desplazamiento **vertical** en preparación y 153,62/159,95 px/s de máxima velocidad vertical durante un ascenso de Diego de 137,09/140,00 px en 0,60 s (60/30). Tras emitir mantiene dirección y objetivo comprometidos, incluso si Diego se mueve.
- Morena a ≤38,5 px del hueco; una esquiva diagonal tardía contra corriente permite una brazada a la cabeza/lateral durante repliegue sin daño. Medusa no abandona la boca; golpe sobre campana contraída se bloquea, sin derrota ni daño anticipado.
- Ascenso al límite superior de zanja corta percepción; último dato no cambia y no comienza otro golpe. Esta sonda termina aún en agua y no afirma salida a tierra.
- Atraer al tiburón al arrecife con mando normal conserva su carga que rompe roca, tres corazones y sin golpe de Diego.
- Ajuste tras completar las rutas: solo si la carga del tiburón causa un daño aceptado, su recuperación dura 3,55 s (antes 2,1). El cuerpo sigue persiguiendo durante el rearme y puede ser repelido. En los bancos 30/60, permanecer expuesto tras el primer golpe causa otro daño a 4,60/4,55 s, con nueva salida a 4,27/4,23 s. Durante el rearme recorre 109,4/95,1 px. Si Diego nada normalmente hacia arriba, alcanza el límite de visión a 2,27/2,28 s (sonda inicial); tras 6,7 s de observación conserva dos corazones y cero nueva carga. El perseguidor sigue moviéndose durante el escape (318,3/323,8 px). Sin inmunidad suplementaria ni cambio del daño global.

Regresión histórica `test_coral_predators.gd`: **83/83** a física 60 con último ajuste. Se adapta expectativa obsoleta de rumbo congelado desde aviso: ahora exige reorientación al cambiar de cota **durante preparación** y rumbo/objetivo fijos tras emitir. Se mantienen daño real, esquiva, refugio y regreso de llave, pausa, no daño fuera de cuadro, ventanas alternas y roca.

Pruebas automatizadas locales, no dispositivo físico, GPU móvil o prueba humana. No afirmar marcha completa con fauna activa a partir de estos bancos focales; la revisión de ruta está a cargo del integrador.
