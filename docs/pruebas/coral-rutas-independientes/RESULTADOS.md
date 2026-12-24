# Costa de Coral V2 · Dos escenarios independientes dentro de la fase

Base `cc2ffd2`, Godot 4.7.2 oficial Linux Compatibility. [Spec V2](../../specs/gameplay/02-coral-bifurcaciones.md#v2--dos-aventuras-independientes-dentro-de-cada-ensenada). Las seis bifurcaciones de V1 pasan de un conjunto de repisas por el que se podía subir/bajar en cada hueco a dos recorridos con **entrada y salida comunes y zona central física y poblacional separada**. Las ensenadas miden 2.055–4.110 px; arriba se recorre una cresta costera con relieve, escalones, saltos y guardias; abajo se recorren las galerías con corriente, pecios, fauna y mecánicas submarinas propias. Se preservan las llaves, faroles, portón, secretos, premios y ocho mundos.

## Física y fauna real

La cresta tiene contorno exterior continuo en el mismo polígono del relieve raster, no una plataforma decorativa, ni una caja virtual que limita al jugador. Dos bocas de playa permiten elegir medio. En el tramo central, cada brazo pertenece a un territorio disjunto. Se reutilizan las fuerzas, lechos, refugios, pecios, fauna y encuentros submarinos; los 12 guardias nuevos se añaden a los índices finales con el helper común, dos por rama alta (Pinzamarea/Erifaro según la progresión 3/4/5). Se mantienen las apariciones originales, cuerpos, homes y los encuentros especiales acuáticos; el nuevo reparto no sustituye fauna ajena. La Rayaleta, el tiburón, la espada o medusa no atacan la superficie; el registro de territorio impide que guardias secos persigan a Diego al agua. No se toca el controlador de Diego, la IA base ni Corazán desde el trabajo de Coral.

`test_coral_bifurcations.gd` carga las escenas públicas, coloca **solo al inicio** el cuerpo en la orilla común, recorre ambos brazos por las entradas habituales con los animales vivos, y exige la misma salida seca. Mide contactos de piso sobre el separador en al menos dos sectores espaciales, saltos de acceso, internos y salida, profundidad y oposición de fauna real. No se considera atravesar un collider por posición artificial una ruta válida. El ensayo táctil espejado se realiza en otra instancia, aislando fauna como prueba de control físico, no como prueba de combate.

| Fase · bifurcación | Distancia de ensenada | Superficie 60 Hz | Buceo 60 Hz (tiempo húmedo) | Superficie 30 Hz | Buceo 30 Hz (tiempo húmedo) |
|---|---:|---:|---:|---:|---:|
| 2-1 Bajío | 3.400 px | 11,87 s | 18,42 s | 11,97 s | 18,20 s |
| 2-1 Escollera | 2.055 px | 7,90 s | 10,07 s | 7,87 s | 10,33 s |
| 2-2 Astillero | 3.600 px | 12,75 s | 19,50 s | 12,93 s | 18,73 s |
| 2-2 Pecio | 4.110 px | 15,17 s | 27,60 s | 14,53 s | 29,00 s |
| 2-3 Escarpa | 3.690 px | 13,75 s | 42,15 s | 13,97 s | 36,07 s |
| 2-3 Remanso | 3.410 px | 13,17 s | 16,68 s | 13,23 s | 16,30 s |

- **97/97** a 60 Hz normal, **121/121** a 30 Hz compacto/espejo incluyendo táctil: 24/24 rutas focales físicas con fauna activa. Todas las rutas de superficie terminan con tres corazones. En el agua pierden un corazón algunos cruces reales, ninguno muere.
- 19.453 muestras de cápsula, cero penetraciones en sólidos nuevos; cero nado sobre el plano de agua. En los seis separadores, 15/15 rayos desde el mar interceptan el collider real, aunque antes se encuentre otro collider antiguo. Escenas originales comprueban cero coleccionables, fragmentos u objetos de estación encerrados dentro del nuevo polígono.
- **43.923 consultas** de exclusión del objetivo frente a la fauna del brazo opuesto, cero permitidas; cada uno de los 12 cruces por variante tuvo al menos un encuentro activo observado de la fauna de su propio brazo. Ejemplo Astillero: arriba Pinzamarea propio; abajo raya/Pinzamarea de los slots húmedos originales. Escarpa: arriba Pinzamarea/Erifaro; abajo raya/tiburón y otras familias del corredor. No se usa un simple cambio cosmético de trayectoria.
- Las cifras son tramos focales, no duración de una fase completa. Los jugadores pueden escoger superficie o buceo en las dos decisiones y cambiar su resultado de tiempo; siguen necesitando la misión original.

## Referencia V9 completa con fauna viva (60 Hz)

Selector → aparición → tres llaves → dos faroles → inserción y cruce del portón → guardado. Se conserva el medidor anterior, no se ajusta artificialmente el 60/40.

| Fase | Aserciones | Tiempo activo | Superficie / nado | Inmersiones con vuelta / muertes | Penetraciones |
|---|---:|---:|---:|---:|---:|
| 2-1 | 23/23 | 250,62 s | 61,58% / 38,42% | 6 / 1 | 0 |
| 2-2 | 21/21 | 245,13 s | 55,68% / 44,32% | 6 / 0 | 0 |
| 2-3 | 25/25 | 218,37 s | 61,94% / 38,06% | 4 / 1 | 0 |

## Revisión visual

24 capturas reales GL normal/compacto (1280×720 y 640×360); se agrupan en 12 láminas que muestran arriba y debajo de cada cresta. La primera iteración tenía intradós emergido como una losa flotante y cantos rígidos: corregido el contorno para que el macizo llegue al agua y redondeadas las aristas sin perder los saltos. El acabado utiliza materiales raster existentes, sin texturas nuevas falsas o recursos Nintendo. Ejemplos: [2-1 Bajío](capturas/2-1-bajio_abanicos-comparativa-1280.webp), [2-2 astillero](capturas/2-2-rada_astillero-comparativa-1280.webp), [2-3 escarpa compacto](capturas/2-3-escarpa_espuma-comparativa-640.webp). La imagen editorial coloca la cámara en ambas zonas antes de capturar, no equivale a medida de fluidez real o jugabilidad humana.

## Reproducir

- `godot --headless --path . --fixed-fps 60 --script tools/tests/test_coral_bifurcations.gd -- --ticks=60 --live`
- `godot --headless --path . --fixed-fps 30 --script tools/tests/test_coral_bifurcations.gd -- --ticks=30 --compact --live --touch`
- `SUPER_DIEGO_TEST_CORAL_OCEAN=1 godot --headless --path . --fixed-fps 60 --script tools/tests/test_coral_v9_route.gd -- --ticks=60` (repetir 2 y 3).
- `godot --path . --rendering-method gl_compatibility --audio-driver Dummy --script tools/tests/capture_coral_independent_routes.gd -- <carpeta>` (ventana real).

No se acredita prueba en teléfono físico, métricas FPS reales ni partida humana infantil. Exportación APK y publicación corresponden a integración común.
