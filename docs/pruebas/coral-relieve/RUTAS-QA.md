# Coral · verificación independiente de relieve y recorridos

## Referencia y alcance

Referencia materializada antes de implementar: `fd09cbb`, Godot
4.7.2. Se instanciaron las tres aventuras y se inventariaron los
volúmenes de agua, playas físicas, rayos de terreno y ocupación de
columna cada 160×24 px, llaves, faroles, objetos, apoyos móviles,
zanjas, pecios, fauna, refugios y colecciones. El fichero de alcance
reproducible `tools/tests/fixtures/coral_relief_scope.json` procede de
ese inventario, no de la candidata. El dato de participación acuática
por distancia horizontal sellada de la base era 71,89% / 73,01% /
64,87%; se conserva exactamente. **No equivale a porcentaje de tiempo
del recorrido completo.**

La prueba `tools/tests/test_coral_relief_routes.gd` carga el selector
real y reabre la escena con un guardado aislado de IDs históricos.
Cada maniobra local coloca al jugador sólo en una entrada inicialmente
libre: después del arranque no modifica sus coordenadas, invulnerabilidad,
las máscaras de colisión, posiciones ni relojes de enemigos. Mide
movimiento, paso y colisión de la cápsula física con la tolerancia de
contacto indicada. Los encuentros y los relojes de los predadores
especiales de `CoralStage` permanecen activos.

## Resultado final

| Configuración | Comprobaciones | Parcelas recorrido ida y vuelta | Rayos de suelo | Triángulos sólidos comprobados | Ticks de nado local |
|---|---:|---:|---:|---:|---:|
| 1280×720 / 60 Hz | **264/264** | 26/26 | 3.786/3.786 | 144/144 | 20.522 |
| 640×360 espejo / 30 Hz | **155/155** | 7/7 seleccionadas | 3.786/3.786 | 144/144 | 3.465 |

Las dos configuraciones verificaron las 26 parcelas (9/8/9) con
cambios de cota de al menos 60 px. Error de `floor_y_at(x)` respecto al
perfil de autoría: máximo 0,003 px a la precisión de salida; todos los
rayos de colisión en ambos modos fueron válidos dentro de la tolerancia
de 3 px. El centro de cada triángulo de sólido comprobado colisiona
con el relieve real. Es una verificación geométrica y física, no una
medición de rendimiento ni una prueba humana en un teléfono.

- 60 Hz: 26 recorridos de ida y vuelta local, tres corazones al final
  de todos, cero nado sobre agua y cero solape de terrenos sólidos.
  Paso máximo observado 17,663 px; 14 órdenes de impulso ofensivo y
  22 de esquiva. Cada movimiento observado proviene de mando y física.
- 30 Hz: siete recorridos representativos (rompiente, jardín del arco,
  muelles, costillas, arco del puerto, acantilado y ascenso final), tres
  corazones en todos, cero nado seco y cero penetración de terrenos
  sólidos. Paso máximo 14,671 px. Se verificaron también los tres
  escenarios con **dos dedos táctiles reales**, entrada diagonal y
  Salto/Brazada, pausa y soltado/reanudación sin repetir el ataque (9/9).
- Se identificaron 172 ticks (60 Hz) y 42 ticks (30 Hz) de paso legítimo
  por plataformas antiguas unidireccionales. `intersect_shape` no
  representa el sentido de una plataforma; se revisó el propietario
  de la forma y `one_way_collision=true`. Ejemplos: la balsa antigua
  x4380 y la repisa x4490 en Acantilado, y la repisa x50685 en Ascenso.
  **No hay excepción para ningún sólido nuevo de relieve**. Esta
  distinción evita confundir la brazada ascendente por una balsa con
  atravesar una roca.

### Decisiones físicas a 60 Hz

| Aventura | Bifurcación recorrida por ambos estratos y regreso | Desnivel del héroe | Corazones |
|---|---|---:|---:|
| 2-1 | Jardín del arco | 262,96 px | 3 |
| 2-2 | Arco del puerto | 506,74 px | 3 |
| 2-3 | Valle de abanicos | 415,20 px | 3 |

El jugador sale por el estrato superior, cambia de altura detrás del
sólido, vuelve por el otro y reconecta con su inicio. Cero penetraciones
en las tres maniobras. En Costillas del pecio el primer conductor que
insistía por abajo quedó detenido por el contrajuego de los enemigos;
no se desactivaron ataques ni se dio inmunidad. La ruta alta alternativa
de autoría se eligió desde el comienzo de la maniobra posterior: ida y
vuelta efectivas en 1.472 ticks a 60 Hz y 731 a 30 Hz, con tres corazones
y sin penetraciones. No se convierte el intento previo de la ruta baja
en un éxito. Demuestra que existe una elección real y más segura.

Salto emergido de 2-1: de (7301,8;605,83) a (7482,6;554,51), altura
128,4 px y tres corazones. 2-2: de (11403,2;603,94) a
(11580;545,91), altura 128,4 px y tres corazones; la primera pareja más
separada (6655→6916,9) no se llegó a aterrizar con ese salto simple.
No se declara validado cada salto de cada muelle. Las dos parejas
exitosas se hicieron mediante entrada real, contacto de apoyo y caída,
sin fijar posición ni cambiar artificialmente el medio.

## Guardado, censo y alcance

- 74/74, 80/80, 86/86 IDs históricos de recogidas retenidos y los
  premios del guardado antiguo no reaparecen.
- Tres llaves, dos faroles y un secreto por aventura; el portón está
  cerrado en estado inicial. Los seis faroles se alcanzaron físicamente
  sin curación y el menú de reintento devolvió a Diego al guardado sin
  perder las llaves existentes. Prueba focal de retorno, no de victoria
  completa de las fases.
- 49/42/39 animales ordinarios (130 total), 13/17/11 predadores
  especiales (41), 1/3/2 pecios, una carga en la segunda aventura y
  5/4/4 refugios: inventario y censo original. Brazada ofensiva V5 activa.
- Corazán y Cielo (control de alcance) cargan sin el nuevo relieve, sin
  transiciones terrestres nuevas ni opt-in acuático de aventura.

Comandos de reproducción, en procesos separados:

```sh
godot --headless --audio-driver Dummy --path . --fixed-fps 60 --script tools/tests/test_coral_relief_routes.gd -- --ticks=60
CORAL_RELIEF_COMPACT=1 CORAL_RELIEF_CHAPTER=rompiente_coral,jardin_del_arco,muelles_escalonados,costillas_del_pecio,arco_del_puerto,acantilado_de_espuma,ascenso_final_del_faro godot --headless --audio-driver Dummy --path . --fixed-fps 30 --script tools/tests/test_coral_relief_routes.gd -- --ticks=30
```

Los dos ensayos son focales (la colocación inicial se hace una vez por
maniobra local); no sustituyen la prueba aparte de campaña completa
desde el inicio hasta atravesar el portón, ni el playtest físico con el
móvil. No se contabiliza un ensayo sin fotogramas como éxito de colisión.
