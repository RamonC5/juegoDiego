# Cristal · Cinco adversarios y el murciélago del eco

Revisión de la segunda parte de `docs/specs/gameplay/05-cristal.md` en las tres aventuras reales. Base de campaña `3a6d527d8252974ddca93929a2e1a76c778f3629`; evidencia final sobre árbol `game/ = 2c602a19ef9a27b8e4b52137771d6c5ed3eec015` (integración `2f54e83e48a8b265e2cbdb10c930fd0e8ff4b449`). No se toca ninguna otra campaña ni la arena de Amatista.

## Decisión y reparto

La base ya tenía cinco diseños raster distintos, articulados, pero el vuelo de Prismaleta no respondía a la resonancia, los avisos genéricos de carga/picado no coincidían necesariamente con el carril físico y Resonajo lanzaba sus dos esquirlas a la vez. Se reutilizan las mismas cinco criaturas; sólo una instancia cambia de puesto. El compositor independiente y los índices de recuperación se mantienen.

| Aventura | Geodín | Pulsarra | Prismaleta | Resonajo | Esquirlín | Total |
|---|---:|---:|---:|---:|---:|---:|
| 5-1 | 5 | 3 | 3 | — | — | 11 |
| 5-2 | 3 | 3 | 3 | 5 | — | 14 |
| 5-3 | 3 | 3 | 3 | 2 | 4 | 15 |

Resonajo empieza su influencia a partir del 34,0 % de 5-2, Esquirlín del 32,6 % de 5-3. Geodín mediano en 5-1 (#5, 66 px) y Esquirlín mediano en 5-3 (#6, 68 px) ocupan suelo ancho sin invadir llaves ni faroles; aumentan cuerpo, raster y pisotón juntos. Se conserva el Geodín de 104 px de 5-2. No se convierte al murciélago en otra especie ni se agrandan todos los enemigos.

- **Geodín:** pie apoyado, preparación visible, embestida unidireccional recortada a los apoyos y a la colisión del cuerpo completo. El golpe se comprueba con el rectángulo real y la cápsula actual de Diego; las alas, corona y zonas transparentes del sprite no aumentan el daño. Carril focal 180 px, 44 muestras físicas con error de posición horizontal 0,00 px; quedarse en la línea cuesta un corazón, retroceder en el mismo suelo es seguro.
- **Prismaleta:** picado ordinario sin retarget, trayectoria anunciada con tramos, contorno y extremo visibles en monocromo. En el puente de terrazas de 5-2 la plaza histórica #4 se traslada de (26125,485) a (7260,4;400), lejos de los depósitos de llave y los faroles. El contacto real con la placa baja emite nota 0 y advierte el vuelo al otro lado; el sendero de baja altura y la placa elevada permanecen libres. Descansa en la nueva percha en vez de regresar por encima de Diego. El siguiente pulso de la orilla contraria anuncia el vuelo de vuelta. La recepción alta emite nota 1 y no crea otra embestida. El mecanismo funciona aunque Prismaleta esté derrotado.
- **Pulsarra:** abre un contorno de radio real, recortado por rayos contra terreno; al salir de la circunferencia no recibe daño. La forma/contraste del aviso no es una nota del rompecabezas. Al retirar la cámara el reloj de la onda física sigue y se limpia el dibujo; no se trazan rayos ornamentales invisibles.
- **Resonajo:** dos trayectorias distintas, una baja y otra alta, anunciadas desde la misma posición y sin apuntar de nuevo al jugador. Lanzamientos separados 0,317 s en la medición; ápices 566,9 y 523,5. Retroceder o superar los arcos permite pasar; una esquirla que toca realmente a Diego causa un corazón y ambos proyectiles caducan. No simular un rebote que no existe con una raya de aviso.
- **Esquirlín:** pinza frontal, alcance fijo y lado visible, retirada suficiente; ignorar el contacto anunciado cuesta un corazón. No se crea un peligro bilateral.

Todos los avisos de estas clases requieren la fuente y el jugador dentro de la cámara; no se activa una figura sólida durante el solape de una llegada. Tras empezar un ataque, la física no atraviesa piedra ni recalcula destino por la nueva posición de Diego. Se conservan pausa, entrada, derrota por pisotón/lanzamiento y recuperación del índice original. Un aviso que sale de cámara antes de leerse puede cancelarse; una maniobra iniciada nunca inflige daño invisible.

## Prueba focal con fauna viva

`tools/tests/test_crystal_fauna_safety.gd` carga las tres escenas reales. Los bancos focales preparan un punto de partida mediante `respawn`, no fuerzan la vida ni posición durante la maniobra. Sólo para la prueba independiente se prepara el puente como ya desbloqueado (`restore_open`) y luego las dos señales proceden del peso real sobre las piezas. No se emiten señales a mano. Todos los enemigos conservan máscaras incluso durante la travesía. Se prueba el puente completo de ida y vuelta por cinco apoyos reales con 3/3 corazones, recepción fijada desde las dos orillas, pausa del vuelo; se repite el paso con la plaza ya derrotada como precondición focal. Esto no sustituye al recorrido completo desde el inicio de la aventura.

| Configuración Godot 4.7.2 | Comprobaciones | Entrada y resultado |
|---|---:|---|
| 1280×720, 60 FPS fijos, headless Dummy | 141/141 | Pantalla normal; 2.085 contactos automatizados del arnés de la travesía, sin ejes ni acciones virtuales, 3/3 en ida/vuelta. |
| 640×360, 30 FPS fijos, espejo y movimiento reducido, headless Dummy | 141/141 | Pantalla espejo; 2.016 contactos automatizados, misma recepción y regreso, 3/3. |

```bash
CRYSTAL_FAUNA_TOUCH=1 godot --headless --audio-driver Dummy --path . --fixed-fps 60 --script tools/tests/test_crystal_fauna_safety.gd
CRYSTAL_FAUNA_TOUCH=1 CRYSTAL_FAUNA_MIRROR=1 CRYSTAL_FAUNA_COMPACT=1 CRYSTAL_FAUNA_REDUCED=1 godot --headless --audio-driver Dummy --path . --fixed-fps 30 --script tools/tests/test_crystal_fauna_safety.gd
```

La corrección del arnés táctil calcula el arrastre desde el viaje, zona muerta y umbral del mando **actual** (17,64 px de inicio a 720p); no cambia los mandos ni amplía la tolerancia de llegada. Los contactos son correcciones sintéticas de una prueba, no número de gestos de una persona.

### Retención de Pulsarra

Misma escena final y misma sonda con/ sin el pequeño cambio de retención (sólo se intercambia `crystal_enemy.gd` anterior a 56cf30f en checkout privado). Se cuenta la señal real `draw` después de que la cámara se mueva 1650 px y se concedan cinco ticks para limpiar la presentación. En los diez ticks siguientes las dos reproducciones a 30/60 informan:

| Medida | Antes | Después |
|---|---:|---:|
| Redibujos de Pulsarra fuera de vista | 10 | 0 |
| Puntos del contorno retenidos | 21 | 0 |
| Transcurso de la onda desde mover cámara | 0,25 s | 0,25 s |
| Vida de Diego | 3 | 3 |

El candidato sin el arreglo falla exactamente la aserción de retención (140/141); el candidato final pasa 141/141. No se interrumpe el reloj ni se debilita el ataque visible. Esto mide una invalidación propia, no una tasa de imágenes de móvil ni mejora universal del nivel.

### Regresión de inventario y aparición

En el árbol integrado `2e138be` más ajuste de aviso (antes del cambio exclusivo de redibujo y los últimos ensayos de fauna): `test_biome_fauna` 6457/6457 y `test_enemy_encounters` 333/333 a ambas cadencias, mantienen 24 aventuras, cuarenta especies, índices y plazas. `test_fauna_entrances` 389/389 a 60; a 30 quedan cinco fallos históricos de solape de Bosque 1-1/2/3 y Volcán 8-1/3; el árbol base exacto `4c02b98b6e9336b177a382d6794d7c631ddfc4fa` además fallaba Cuevas 5-2 (se corrige en el controlador nuevo, fuera de cámara no reaparece sobre el jugador). No se atribuye el verde de W5 a una modificación fuera del alcance.

## Evidencia visual

[1280×720](fauna-capturas/1280/) y [640×360 en espejo/reducido](fauna-capturas/640/): sendas ejecuciones con Compatibility software, 50/50 cada una. Se capturaron cuatro momentos físicamente distintos:

| Momento | 1280×720 | 640×360 |
|---|---|---|
| Diego en placa baja (x7046, y600), carril previo fijo | [Aviso](fauna-capturas/1280/01-aviso-carril-fijo.webp) | [Aviso espejo](fauna-capturas/640/01-aviso-carril-fijo.webp) · [gris](fauna-capturas/640/01-aviso-carril-fijo-gris.webp) |
| Vuelo durante la primera onda | [Vuelo](fauna-capturas/1280/02-vuelo-sobre-el-pulso.webp) | [Vuelo compacto](fauna-capturas/640/02-vuelo-sobre-el-pulso.webp) |
| Recepción real de la figura elevada (pie de Diego x7266, y533,93), nueva percha x7525,6 | [Recepción](fauna-capturas/1280/03-recepcion-ocupada.webp) | [Recepción compacta](fauna-capturas/640/03-recepcion-ocupada.webp) · [gris](fauna-capturas/640/03-recepcion-ocupada-gris.webp) |
| Vuelo de retorno desde orilla contraria, 3/3 corazones | [Vuelta](fauna-capturas/1280/04-vuelo-de-retorno.webp) | [Vuelta compacta](fauna-capturas/640/04-vuelo-de-retorno.webp) |

Se revisaron las capturas: contorno y extremo del vuelo, forma rombo/triángulo en placas, apoyo real a distinta altura y hueco de foso sin falso pavimento. Las versiones grises son conversiones de la captura para comprobar lectura por forma y contraste, no composiciones ni filtros implementados en el juego. La sonda GL usa contactos de pantalla y el recorrido completo en ambos sentidos, 2.088 / 2.022 eventos sintéticos (variación por cadencia de presentación), sin añadir invulnerabilidad. Vuelve a probar mecanismos con audio Dummy.

```bash
CRYSTAL_FAUNA_CAPTURE_DIR=/ruta/normal CRYSTAL_FAUNA_TOUCH=1 godot --rendering-method gl_compatibility --audio-driver Dummy --path . --resolution 1280x720 --fixed-fps 60 --script tools/tests/capture_crystal_fauna_safety.gd
CRYSTAL_FAUNA_CAPTURE_DIR=/ruta/compacta CRYSTAL_FAUNA_TOUCH=1 CRYSTAL_FAUNA_MIRROR=1 CRYSTAL_FAUNA_COMPACT=1 CRYSTAL_FAUNA_REDUCED=1 godot --rendering-method gl_compatibility --audio-driver Dummy --path . --resolution 640x360 --fixed-fps 30 --script tools/tests/capture_crystal_fauna_safety.gd
```

No se han hecho partidas humanas de diez años ni pruebas en teléfono físico. Linux Compatibility software y pruebas de física son evidencias diferenciadas; Android emulado y Windows nativo se registran en la Action del commit de entrega.
