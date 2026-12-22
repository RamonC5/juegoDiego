# Fauna aérea y aterrizajes · Cielo

Base: `deaf71d78e0ef5726d43fc5181e071b7a03fdb7b`. Encargo: `docs/specs/gameplay/07-cielo.md`.

## Decisiones

- 7-1: primera travesía de formación y toma de tierra libre de fauna. Cometín y Paracaidita se presentan al comienzo de las travesías útiles, no todos al final. Se conservan 19 plazas (13 Nubalto, 3 de cada volador).
- 7-2: las tres velas tienen senderos de cruce anunciados por tres Cometín del censo existente (no criaturas nuevas). El segundo tiene un tamaño mediano que cambia raster, sensor y rectángulo conjuntamente; Giravela grande permanece en tierra. Cada ave escucha `gust_warned` sobre su vela real: no espera a que Diego salga disparado. La diagonal se fija mientras se tensa la cubierta; en el centro bien apoyado se puede esperar. Hay 17 plazas, 4 especies y un único desafío narrativo principal; las otras dos aves son encuentros físicos asociados a sus velas.
- 7-3: Paracaidita guarda una caída legible sobre un carril libre, no encima de una aguja ni sobre el refugio de tormenta. Se conserva el turno terrestre de Trompaviento y sus proyectiles anuncian el mismo carril horizontal que recorren. 21 plazas, 5 especies.

El reparto mantiene los índices y la curva 3/4/5. Las patrullas terrestres quedan separadas por al menos 210 px, centradas en apoyos reales, con preferencia por islas anchas. Cada encuentro terrestre espera 0,38 s de Diego nuevamente en suelo, nunca inicia la carga en el aire al entrar en una isla. Las llegadas de nube terminadas siguen sin colisión si Diego permanece dentro de su silueta. No cambia la vida, daño, pisotón o arrojadizo; no se retocan los otros mundos ni Alisol.

`sky_enemy.gd` es una especialización de `BiomeEnemy` usada exclusivamente para las tres aventuras. Los avisos de vuelo son trece muestras de la curva barrida con el rectángulo físico y `test_move` sobre las rocas, antes de atacar. El avance utiliza esas mismas muestras, colisiones y reloj. Si el aviso deja de ser visible debido al encuadre, se cancela; tampoco se daña desde una fuente invisible. La pausa congela todo y el farol restaura los encuentros y sus metadatos de índice. El raster original conserva articulaciones y no se escala el CharacterBody.

## Evidencia reproducible

Godot 4.7.2 oficial, Compatibility; ejecución en Linux local. Usar ambos valores `30` y `60` en:

```sh
godot --headless --audio-driver Dummy --path . --script tools/tests/test_sky_fauna_crossings.gd --fixed-fps 60
SUPER_DIEGO_SKY_FAUNA_COMPACT=1 godot --headless --audio-driver Dummy --path . --script tools/tests/test_sky_fauna_crossings.gd --fixed-fps 30
godot --headless --audio-driver Dummy --path . --script tools/tests/test_biome_fauna.gd --fixed-fps 60
godot --headless --audio-driver Dummy --path . --script tools/tests/test_fauna_entrances.gd --fixed-fps 60
godot --headless --audio-driver Dummy --path . --script tools/tests/test_tactical_fauna.gd --fixed-fps 60
godot --headless --audio-driver Dummy --path . --script tools/tests/test_journey_encounters.gd --fixed-fps 60
```

La prueba focal abre las tres escenas reales. En la lectura del aviso estabiliza la posición inicial de Diego y aísla los contactos ajenos al encuentro, después usa **InputEventScreenTouch** y arrastre clásicos (normal, espejo), salto y física normales para esquivar. La entrada de las tres velas se verifica dejándose caer sobre el propio `AnimatableBody2D`, sin invocar el aviso manualmente. El caso de muelle terrestre deja caer a Diego sobre un apoyo real y comprueba la gracia. No sustituye una partida completa ni simula a un niño.

En el banco inicial integrado: 6335 comprobaciones de censo y geometría (sin fallos) en 24 aventuras tanto a 30 como a 60; 62/62 encuentros grandes a ambos ritmos; 389/389 entradas a 60; 155/155 encuentros del rescate a 60. La suite histórica de **entradas** a 30 (no la focal) ya presenta 10 fallos en el main base, ligados a su espera de fotogramas de render, no de segundos. Con la especialización de nube pasan las tres escenas de Cielo y quedan 8 de esos fallos fuera del alcance del encargo. No se ocultó ni alteró la suite histórica.

La prueba focal integrada final obtuvo **215/215 a 30 y 60 FPS en 1280×720**, **213/213 a 30 y 60 en 1200×540** y **220/220 en Godot Compatibility** con pantalla real virtual. En los cruces completos, la diferencia máxima entre el centro físico y su curva anunciada fue 0,00 px a la precisión de registro. En compacto el aviso se cancela al salir de cuadro sin daño. Se comprobó el apoyo neutro real de las tres velas durante tres ráfagas (cada una: 0 lanzamientos, 3 corazones, desviación horizontal de 0,0 px). Las 34 comprobaciones de ráfagas (incluyendo ambos bordes, pausa y rescate inferior) pasaron a 30 y 60. La cubierta se traslada vacía y se fija únicamente al soportar físicamente a Diego, para evitar elegir un borde por deriva involuntaria.

Capturas del juego real: [Cometín avisa su diagonal](fauna/cometin-aviso.webp), [Cometín mediano en la segunda vela](fauna/vela-cometin-avisado-05.webp) y [Paracaidita sobre el carril de descenso](fauna/paracaidita-aviso.webp). Las capturas de la suite se guardan usando `SUPER_DIEGO_SKY_FAUNA_CAPTURE=<directorio>` y Godot Compatibility con pantalla normal, sin `--headless`. El aviso y la carga son el instante real; los encuentros ajenos se aíslan para medir el evento.

No se ha certificado aún teléfono físico ni rendimiento de primer jugador real.

### Regresión del compositor histórico

Sobre el commit `3bf22bebc`, `test_enemy_encounters.gd` dio 3 errores porque su excepción de geometría de Cielo solo contemplaba patrullas terrestres. Seguía exigiendo a las aéreas la coordenada anterior, aunque ya no fuera el carril publicado. No se modificaron los 64 orígenes históricos ni sus verificaciones de suelo, orden, llaves o faroles. El inventario intermedio de `BiomeFauna.populate` se compara con el inventario final por índice y especie, y la nueva posición se comprueba sobre el cuerpo físico de cada plaza adicional, con apoyo comprobado por rayos o 17 muestras de vuelo y 12 segmentos de cada posible ataque. Para la vela se exige el enlace por el mismo índice al `AnimatableBody2D` real. El resto de los mundos sigue usando igualdad exacta de posición y sus pruebas anteriores.

| Plaza histórica | Índice | Posición real actual | Contrato |
| --- | ---: | --- | --- |
| 7-1, x25470 | 18 | (8116,5; 348) | caída anunciada en la cuarta travesía |
| 7-2, x20150 | 15 | (17923,4; 403) | cruce avisado por la sexta travesía (vela física) |
| 7-3, x19330 | 19 | (19625,3; 420) | planeo en la sexta travesía |

La prueba ampliada tiene 333 comprobaciones (300 anteriores más 33), todas superadas a 30 y 60 FPS con Godot 4.7.2. No se cambió la posición de las nuevas patrullas ni su código de combate para hacer pasar esta suite; se verificaron sus trayectorias reales en el mapa actual.
