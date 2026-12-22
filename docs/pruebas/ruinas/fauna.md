# Ruinas · Guardia de la galería exterior

## Identidad y emplazamiento

La versión base `37de1a9b` tenía 25/19/20 enemigos en 3-1/2/3 y especies
Arcilón, Dunizco (zorro de arenisca), Tablizo, Pilastrón y Solrueda.
Ninguna era un escarabajo. La spec [03-ruinas](../../specs/gameplay/03-ruinas.md)
pide un escarabajo patrullando por fuera del refugio durante la decisión
de reflectores en 3-2. Reutilizamos la **plaza histórica #5 de Dunizco**:
x19540/y600 pasa a x27615/y555, sin añadir una sexta especie, otro índice,
premio ni guardado. La cámara central está en x28005, a continuación de una
galería de suelo continuo sin otras plazas. La patrulla x27515..27715 y
ataques clamped al tramo x27420..27840 dejan margen físico antes del nicho
x28031..28156 y del selector x28300. No persigue a Diego por el puzle ni
alimenta su mecanismo. La procedencia se comprueba por índice contra el
compositor anterior.

El raster empleado es el [escarabajo original Briznón](../../../art/characters/briznon/ficha.md),
recurso previo `game/assets/textures/characters/briznon/idle_v002.webp`.
Es un escarabajo del prototipo, reemplazado por fauna local cuando se
compusieron las especies de campaña. Su arte original reutilizado evita
introducir una figura plana o redibujar el personaje: tiene dos alas con
desfase de puntas, dos élitros, patas recogidas y antenas (ocho zonas de
articulación de la ficha original). El sprite de aviso procede de la
galería de gestos del mismo personaje. No se generó una nueva imagen:
la cuota de generación estaba agotada. El identificador de apariencia
está separado de `kind`; todos los demás enemigos conservan exactamente
su raster e ID anteriores. El cuerpo mide 62×48 px, altura táctica 56,
pisotón centrado sobre el tórax y no sobre los extremos de las alas.

## Actuación y peligro justo

El escarabajo vuela por una trayectoria baja con oscilación suave. Al ver
a Diego, se detiene, orienta el cuerpo y presenta una curva de vuelo
discontinua contrastada y un anillo de destino fijos. El aviso dura
al menos 1,25 s; el vuelo dura 0,84 s, con retorno y descanso de 2,65 s.
El enemigo recorre la trayectoria anunciada usando su cuerpo real
`CharacterBody2D` y una barrida entre posiciones consecutivas; el extremo
del aviso no vuelve a calcularse al moverse Diego. La barrida considera
también el radio real de la cápsula de Diego, pues la recuperación de
penetración separa los dos cuerpos al tocarse. Si se queda en el carril,
se le quita un corazón; si salta hacia delante o sale por el refugio, lo
esquiva. El escarabajo puede pisarse en el salto, y mantiene su vulnerabilidad
original a objetos. No ataca ni bloquea durante una aparición sin terminar;
los avisos no arrancan fuera de cámara, ni los impactos allí causan daño.
La espera, el giro y la recuperación se pausan en el reloj físico.
Los otros enemigos de Ruinas conservan especies y ataques; se añade
visibilidad estricta y 0,48 s de gracia al terminar una entrada de arena,
sin cambiar la frecuencia o censo. Escaral no usa este controlador.

Se conserva el Pilastrón grande de 116 px de 3-2. En 3-1 se amplia un
Dunizco del banco firme (índice 13, x29325) de 38 a 58 px; en 3-3 se
amplia Solrueda (índice 11, x37130) de 55 a 72 px. No son versiones
gigantes repetidas ni ocupan el nicho o una llave. Sus colisiones y
pisotones se calculan con las nuevas medidas; el arte se escala de
forma uniforme y el aviso/descanso dan margen al contrajuego.

## Pruebas

`tools/tests/test_ruins_fauna.gd` se ejecuta en Godot 4.7.2 con
`--headless --path . --fixed-fps 30/60 --script ...`.
`SUPER_DIEGO_RUINS_FAUNA_COMPACT=1` usa 1200×540; normal 1280×720.
El banco focal carga las escenas del selector, inicia situaciones
localmente y deja que el motor procese gravedad, apoyo, vuelo, daño y
mandos. No aísla los cuerpos ajenos ni desactiva la colisión del héroe;
no sustituye la prueba del recorrido completo desde aparición.
`test_biome_fauna.gd` verifica la única variante por índice, tipo y
recurso raster exactos, no permite usar cualquier textura de respaldo.
El resto del inventario y los resultados de aceptación se registran en
la PR. No certifica rendimiento ni dificultad humana en teléfono físico.

### Resultados integrados

- 35/35 comprobaciones focales en las cuatro combinaciones de 30/60 FPS y
  1280×720 / 1200×540. También una ventana física 640×360 con contenido
  1280×720 escalado según `project.godot`: 35/35 a ambos ritmos. El golpe
  que no se esquiva quita un corazón; el salto hacia delante y el acceso al
  nicho conservan los tres. 51 muestras, desviación del cuerpo respecto de
  la trayectoria anunciada 0,00 px.
- `test_ruins_scarab_touch.gd` añade 12/12 en las cuatro combinaciones:
  usa `InputEventScreenTouch` y `InputEventScreenDrag` de la interfaz real
  en 3-2, con mandos clásicos separados normal e invertido (este último
  con movimiento reducido). Retirarse al nicho o pulsar Salto a la vez
  que se arrastra hacia delante funciona sin confundir Acción y sin
  perder un corazón. Comprueba liberar los dos contactos al acabar.
- Fauna de 24 aventuras 6441/6441, reparto 333/333 a 30 y 60 FPS. A 60:
  entradas 389/389, encuentros 155/155, táctica 62/62, persecución 64/64,
  gestos 621/621 y ataques 207/207. A 30 el punto de partida exacto
  `37de1a9b` tenía siete fallos en entradas, incluido 3-3; con esta revisión
  quedan los seis históricos en otros mundos y ninguno de Ruinas. No se
  modifica esa prueba histórica.

### Capturas reales con fauna activa

Árbol integrado `a3e9017` (cámara y HUD finales), Godot Compatibility 4.7.2, 1280×720,
Xvfb/llvmpipe. No es un render manual: `capture_ruins_scarab.gd` abre
3-2, coloca al héroe en suelo próximo, espera que la patrulla lo vea,
salta por encima con controles reales y deja terminar la maniobra.
No desactiva fauna ajena ni simula el ataque. 7/7 comprobaciones
durante la captura; el renderer informa V-Sync y caché del shader no
disponibles en Xvfb, así que no es una medición de rendimiento. La línea y
anillo del aviso se han inspeccionado también en gris; la lectura no
depende del color. La estela decorativa oscura que parecía botón del
elevador fue retirada tras comparar la captura previa.

Para reproducir: crear una carpeta de capturas y ejecutar
`SUPER_DIEGO_RUINS_FAUNA_CAPTURE=/ruta/capturas godot --rendering-method gl_compatibility --resolution 1280x720 --fixed-fps 60 --script tools/tests/capture_ruins_scarab.gd`.

| Aviso: la curva de vuelo y el destino no cambian | Salto: Diego esquiva al escarabajo con tres vidas |
| --- | --- |
| [![Aviso de escarabajo](fauna/escarabajo-aviso.webp)](fauna/escarabajo-aviso.webp) | [![Diego salta por encima](fauna/escarabajo-salto.webp)](fauna/escarabajo-salto.webp) |
