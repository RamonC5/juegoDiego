# Pantano, Cielo y Volcán · encuentros infantiles V2

Base: `260b028a5e0498e49d005e308623c0bd73dab310`. La [auditoría previa](auditoria-678.md) registra el comportamiento de partida. Los tres guardianes utilizan sus escenarios de campaña, no maquetas. No se modifican los IDs, recompensas ni el guardado.

## Regla de cada guardián

| Guardián | Lo que puede observar el jugador | Qué hace Diego | Variación |
|---|---|---|---|
| Manglón | Sigue a Diego por el vado, fija la marca, levanta la cola y pierde el equilibrio después del golpe. Las estrellas quedan sobre la cabeza expuesta. | Apartarse y saltar sobre él o tirar al broche abierto. Si Diego atrae el coletazo al extremo del tronco, el peso lo inclina, la punta de la cola entra físicamente en la cesta y el monstruo tarda un segundo más en recuperarse. | A partir de la segunda aventura alterna la cola con una cresta baja de barro antes de otra cola **avisada por separado**. |
| Alisol | Pliega las alas sobre una isla física, anuncia dónde caerá, pica hacia la marca fija y se queda con el pico atascado al aterrizar. | Dejar libre la sombra y saltar sobre el ave posada o lanzar. Las columnas, el aro y las corrientes laterales sirven para cambiar de ruta: nunca se exige seguir una secuencia aérea. | En aventuras II y III alterna picados directos y una ráfaga elevada. Se puede pasar a pie bajo la ráfaga, esquivarla en vuelo o coger altura con la manga. Si se cae a un hueco auténtico, la nube de rescate devuelve a Diego por velocidad física. |
| Calderón | Salta, golpea una orilla de roca y de su aterrizaje salen dos ondas bajas en sentidos opuestos. Se vuelca sobre una pata, enfría el peto y desprende vapor. | Saltar las brasas o evitarlas por el puente; saltar sobre la corona volcada o lanzar al peto. Ya no hay que acertar con una secuencia de válvulas. | En II/III puede repetir el salto con un aviso completo entre rondas. En III, una escoria cae sobre la marca que enseñó antes de otro aviso independiente. La lava, repisas, puente basculante con cadenas y jaula de Tuti siguen activos. |

Aventuras I/II/III: aparecen 3/4/5 fichas. Un impacto consume una ficha; esperar nunca mata. Al fallar una oportunidad, se conserva la vida restante y se refuerza el siguiente aviso. El cuerpo sigue unido a su propia superficie: la cola usa puntos del atlas articulado, el picado nunca aterriza en un hueco y la corona de Calderón vuelca con su colisión (erguida no estaba al alcance de un salto corriente). Los efectos usan los motivos originales del juego; la ayuda no depende del volumen ni de entender texto.

## Cómo se comprobó

`tools/tests/test_jefes_infantiles_678.gd` abre cada escena con el parámetro real del selector, conduce los controles públicos, falla intencionadamente la primera oportunidad en aventura I, y gana sin teletransportar a Diego, simular daño, cambiar vida, invocar la victoria ni equipar recompensas. Verifica la secuencia real, la reacción a cada impacto, la correspondencia física con las fichas del HUD y el descenso de Tuti al suelo. Los controles se reflejan y se respeta movimiento reducido en compacto. Para comprobar que el paso temporal no falsea el resultado se fijan **también los ticks de física**, no solo la velocidad de presentación.

```sh
godot --headless --audio-driver Dummy --fixed-fps 60 --path . \
  --script tools/tests/test_jefes_infantiles_678.gd -- --ticks=60
godot --headless --audio-driver Dummy --fixed-fps 30 --path . \
  --script tools/tests/test_jefes_infantiles_678.gd -- --ticks=30 --compact
```

[Fotogramas de las escenas](capturas-w678/): `mundo-aventura-ancho-estado.webp` (2 = aviso, 3 = ataque, 4 = vulnerable, 6 = rescate). «Escoria» es la caída de la tercera aventura volcánica. Se capturan desde el viewport Godot con renderer GL Compatibility/Mesa, no de un montaje artístico. Para reproducirlos usar el mismo script con el driver X11 de escritorio y `--capture-dir=/ruta`; el render manual opcional (`--disable-render-loop` y `--manual-render`) toma fotogramas bajo demanda y **no** sirve de benchmark FPS.

### Nueve variantes, dos cadencias verificadas

Godot 4.7.2 estable, Mesa 25.0.7 llvmpipe/GL Compatibility: **18/18 victorias reales, 149/149 comprobaciones a 30 Hz y 149/149 a 60 Hz.** Los tres corazones del jugador seguían intactos en las 18 llegadas. En cada victoria la salud gráfica del guardián coincidió con todos los impactos reales. Son 132 comprobaciones de juego y 17 de obtención de capturas por cadencia. No se ha medido FPS de un teléfono con este piloto.

| Mundo | Aventura | Segundos, 30 Hz (640×360) | Segundos, 60 Hz (1280×720) | Golpes reales por victoria |
|---|---:|---:|---:|---:|
| Manglón | 1 | 24.23 | 24.2 | 3 |
| Manglón | 2 | 24.53 | 24.87 | 4 |
| Manglón | 3 | 26.77 | 27.0 | 5 |
| Alisol | 1 | 23.7 | 23.83 | 3 |
| Alisol | 2 | 27.93 | 27.98 | 4 |
| Alisol | 3 | 30.0 | 29.9 | 5 |
| Calderón | 1 | 29.97 | 29.9 | 3 |
| Calderón | 2 | 34.2 | 34.17 | 4 |
| Calderón | 3 | 42.9 | 42.73 | 5 |

En la revisión salieron dos problemas reproducibles: la corona erguida superaba la altura del salto y una ráfaga demasiado baja rozaba al jugador de pie. La corona ahora vuelca con su colisión (altura aproximada: 96 px en lugar de 145); la franja de aire deja más de 100 px de paso libre. Las aserciones ejercitan ambos contactos. Las 34 capturas son de 17 situaciones por resolución.

### Regresiones físicas y controles

| Suite del repositorio | Comprobaciones | Qué no debe romperse |
|---|---:|---|
| `test_late_guardian_arenas` | 45/45 (60 Hz) | Pausa auténtica; golpes sin objetivo no dañan; dos piñas renovables, reintento local, nueva oportunidad, ningún objetivo gratis. |
| `test_guardians_swamp_sky_v2` | 36/36 (60 Hz) | Cola articulada daña por contacto; orillas, vado, roca convexa, rescate sin teletransporte, corrientes secundarias; se puede ganar con manos vacías. |
| `test_calderon_forge_v2` | 17/17 (60 Hz) | Repisa de rescate, caída real a la lava cuesta un corazón, respawn en la última isla, dos frentes de brasa, cabeza alcanzable, descenso de jaula, personaje y plataforma físicamente unidos. |
| `test_play_678` | 15/15 (60 Hz) | Tres victorias y progresión guardada usando entradas públicas. |

`test_guardian_tactics` incluye una sonda positiva de la cesta: se coloca a Diego sobre el tronco **solo en esta sonda**, sin asignar posición a Manglón ni editar vida. El contacto real de la cola con la cesta, la inclinación física y el segundo adicional se verifican por separado. La simulación de victoria no usa esta colocación.

### Alcance de la evidencia

Los tiempos de la tabla de la especificación son objetivos orientativos de primera experiencia con niños, no tiempos mínimos que obliguen al jugador a esperar. El piloto conoce la esquiva y ocupa la primera apertura alcanzable; no equivale a una partida de una niña o un niño que aprende. Pendiente: lectura sin instrucciones por menores de 5–10 años, duración mediana de primera victoria, respuesta de dedos pequeños y rendimiento en un móvil y un equipo Windows físicos.
