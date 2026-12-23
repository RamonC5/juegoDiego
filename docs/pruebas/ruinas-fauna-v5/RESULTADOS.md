# Ruinas · V5: persecución sostenida durante preparación
Base remota exacta main d2f26117, árbol b004f1d8ef29a4319d7942d00651e642ebbca707, APK #433. Ramón informó de que la versión que probó aún no le seguía y pidió que los enemigos aceleren al verlo y lo sigan aun cuando estén preparando ataque, hasta perder visión. El APK concreto instalado no está confirmado; la reproducción técnica se hace sobre el árbol exacto del #433.

## Defecto confirmado y prueba independiente
En v4 `Action.TELL` inmovilizaba con `_hold`; patrulla y persecución usaban la misma velocidad histórica. El seguimiento cortaba por distancia a casa y el margen A/B. Sobre ese main exacto, **49 comprobaciones, 17 fallos** en la nueva suite, incluidos 14 ensayos con **0 px** recorridos por el enemigo mientras Diego se movía al 100% durante TELL. En Dunizco/Solrueda no había inversión en preparación; Arcilón tampoco seguía a distancia superior al viejo leash.

La alternativa no incrementa vida/daño, velocidad de ataque, ni el número de enemigos. Separar partida activa de persecución y el momento físico de emisión. La velocidad de paseo queda igual y la persecución aumenta de forma específica; mientras ve, no regresar a A/B ni esperar quieto la preparación. Si falta rango para atacar al final del gesto, seguir acercándose y reevaluar. Solo al emitir se fijan origen/ángulo/alcance; no perseguir con un proyectil, picado, impulso u onda ya comprometidos. Preservar apoyo real, cámaras ópticas, escarabajo, nicho, desembarcos y cap de portón para cualquier enemigo que llegue desde lejos.

## Ensayo nuevo en escena real
`tools/tests/test_ruins_sustained_pursuit.gd` con Godot 4.7.2 y cadencia de física expresamente fijada en 30/60 Hz (`-- --ticks=30/60`), resolución normal 1280×720 y compacta 640×360. El jugador usa sus mandos reales al 100% (automatic_run false/true), sin alterar velocidad, máscara, posición de enemigo, temporizador o resultado.
**V5: 49/49 en las cuatro configuraciones (196 comprobaciones), sin errores de script.**

Medición normal 60 Hz. Recorrido en TELL mientras el jugador es visible y retrocede; en el Tablizo #9 la piedra corta antes, razón física comprobada (se ensaya también otra plaza). El límite duro del escarabajo/óptica permanece.

| Enemigo | Recorrido marcha / carrera | Velocidad máxima marcha / carrera | Velocidad de Diego |
|---|---:|---:|---:|
| Arcilón 3-1 #18 | 140,1 / 182,8 px | 248,9 / 299,8 px/s | 210 / 330 |
| Dunizco 3-1 #6 | 186,0 / 193,6 px | 309,5 / 355,0 px/s | 210 / 330 |
| Tablizo 3-1 #9 (oclusiones) | 69,1 / 38,5 px | 340,5 / 312,2 px/s | 210 / 330 |
| Tablizo 3-2 #6 | 131,8 / 112,2 px | 356,5 / 356,5 px/s | 210 / 330 |
| Pilastrón 3-2 #11 | 141,7 / 180,0 px | 254,1 / 285,0 px/s | 210 / 330 |
| Escarabajo 3-2 #5 | 183,8 / 200,9 px | 334,6 / 335,0 px/s | 210 / 330 |
| Solrueda 3-3 #11 | 187,9 / 195,9 px | 316,4 / 364,9 px/s | 210 / 330 |

Todos los ensayos de TELL conservan los tres corazones durante el gesto: sin daño previo a la ejecución. El zorro y Solrueda invierten en la misma preparación: 49,6 y 49,7 px de TELL hacia izquierda tras el doble salto (Diego 3/3). El zorro recorre 210,5 px hacia el lado contrario en el ensayo, incluidos 49,6 de preparación. La cámara anticipada puede recortar al enemigo previamente visto sin cegar su rayo legítimo cercano; el golpe sí requiere encuadre, se cancela la preparación no legible y la locomoción continúa. La prueba `test_ruins_reactive_pursuit` mide explícitamente ese recorte y la ausencia de golpe oculto. Arcilón recorre **833,7 px desde su origen durante 2,85 s seguidos de visión legítima** a 60 Hz (859,0 px y 2,87 s a 30), mientras Diego camina 589,2/593,3 px. El límite anterior de 570 deja de ser un corte. Cuando el héroe se oculta tras piedra, se congela la última posición vista y no nace un nuevo golpe oculto.

## Conservación de física
Se adaptan solo las expectativas de las suites v4 incompatibles con origen predibujado en la preparación. La trayectoria de zorro, proyectil, rayo, onda y rueda se mide desde su **compromiso físico real**, con el nuevo origen; pausa, daño único efectivo, golpe al quedarse en alcance, salto/retirada con mandos reales después de emisión, refugio, recepción segura y paso sin daño fuera de cuadro siguen siendo obligaciones.

Pruebas focales efectuadas localmente: nueva suite V5 49/49 ×4 (física 30 y 60); reactividad histórica adaptada 54/54 a 30/60 compacto; guardias/desembarcos 18/18 ×4 normal y compacto a 30/60 de render. Arbitraje de cruce: con los 20 enemigos vivos y Diego situado físicamente en la misma calle de 3-3 a x37340, ambos enemigos lo ven separados por hasta 359 px durante 15/16 pasos; **0** estados ofensivos simultáneos. Antes de ajustar ubicación de Diego, la nueva rapidez reducía este intervalo a 5 pasos. El criterio original de al menos ocho pasos se mantiene íntegro.

Las suites históricas focales en compacto 30/60 pasan: tácticas 39/39; zorro/rayo/columna 34/34; fauna 38/38; escarabajo táctil 12/12; lectura durante carrera 52/52; polvo táctil 8/8; pausa táctil 97/97. Las expectativas referentes a trayectorias se capturan en STRIKE, cuando la dirección está realmente comprometida, no en la primera muestra de TELL.

El paquete se revisa con pruebas focales locales, no la batería completa de Actions (manual por orden del usuario). Estas suites no acreditan instalación en dispositivo físico, rendimiento móvil o prueba humana. Véase [diagnóstico integrado con capturas GL](../fauna-persecucion-v5/RESULTADOS.md). El test de tarjetas HUD `test_ruins_notice_touch_v2` mantiene los 22 fallos ya documentados en el base exacto de v4; no se ha cambiado HUD ni corregido por esta tarea.
