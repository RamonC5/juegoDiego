# Islas del Cielo · cota de combate y pisotón

Base `72378f0` (árbol de main `dc6fe60`). Candidato de esta revisión,
Godot 4.7.2, física real, headless/audio Dummy, dos configuraciones de
pantalla; no se trata de una medición de FPS en teléfono.

`tools/tests/test_sky_air_ceiling.gd`, escena auténtica 7-1, Cometín
de la plaza 12 y Paracaidita de la 18. El inicio sólo coloca a Diego
en una travesía real; los voladores conservan colisiones, posición,
percepción y relojes propios. Durante el salto se sigue mandando a
Diego lateralmente con la entrada del juego. En una segunda maniobra
se inicia la recepción aérea superior y se verifica la caída, derrota
por sensor de pisotón, rebote real y corazones, sin invocar daño manual.

| Configuración | Perfil | Salto Diego (px) | Ascenso del volador durante caza (px) | Recorrido lateral (px) | Pisotón / corazones |
| --- | --- | ---: | ---: | ---: | --- |
| 1280×720 / 60 Hz | Cometín | 130,333 | 0,000 | 100,787 | derrotado, rebote, 3 |
| 1280×720 / 60 Hz | Paracaidita | 130,333 | 0,000 | 165,691 | derrotado, rebote, 3 |
| 640×360 / 30 Hz | Cometín | 124,667 | 0,000 | 114,879 | derrotado, rebote, 3 |
| 640×360 / 30 Hz | Paracaidita | 124,667 | 0,000 | 173,172 | derrotado, rebote, 3 |

**10/10** en cada configuración. Visión activa durante los 36/18 pasos
medidos. Cometín inicia el salto de Diego durante TELL; Paracaidita
lo hace después de adquirir visión y antes de alinearse para caer.
Una primera toma de esta última bajo la silueta dio 9/10 porque Diego
chocaba con el techo físico al saltar; se comprobó `is_on_ceiling()`
verdadero en el primer paso. Se corrigió el inicio del ensayo (evasión
lateral antes de la alineación), no la colisión, la altura mínima del
salto ni el código de combate.

Comandos (secuenciales), desde la raíz del proyecto:

```sh
godot --headless --audio-driver Dummy --path . --fixed-fps 60 --script tools/tests/test_sky_air_ceiling.gd -- --ticks=60
SUPER_DIEGO_SKY_FAUNA_COMPACT=1 godot --headless --audio-driver Dummy --path . --fixed-fps 30 --script tools/tests/test_sky_air_ceiling.gd -- --ticks=30
```

El guardia de vela permanece fuera de la persecución reactiva; sus
desplazamientos guionados son descendentes y retornan al origen. No
se relanzó la batería de velas o el recorrido completo en esta revisión.
