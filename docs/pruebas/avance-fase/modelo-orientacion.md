# Modelo de orientación y perfiles de ruta

Base de implementación: main `c9ac32e` y especificación de avance v1.1.

## Autoría y algoritmo de solo lectura

- 24 JSON pequeños (uno por aventura, `game/data/worlds/world_XX/journey_progress_NN.json`). El generador `python3 tools/ci/generate_journey_profiles.py --check` comprueba la correspondencia con los nombres y fronteras de las regiones originales, la compactación real, las coordenadas del inicio, los dos faroles efectivamente utilizados y el destino. 396 zonas con enlaces bidireccionales explícitos. El tercer claro puede existir físicamente sin representar un guardado. La escena carga sólo su perfil.
- `journey_corridor.gd` prepara al entrar referencias 2D locales de las superficies reales creadas por la fase, rectángulos y rampas físicas, aguas y pasos de arrecife; índice espacial por celdas que se libera tras construir las polilíneas. La longitud de cada tramo se mide entre puntos de autoría y anclajes efectivos, no por porcentaje global X/meta. Los tres intervalos de lectura se reúnen en los dos faroles reales. La proyección en corredores locales paralelos evita quedarse clavada en un extremo al nadar lejos de la línea central; las ramas de plataformas verticales se proyectan sobre su recorrido 2D físico, con origen y unión al tramo común.
- El modelo consume posición efectiva, contacto con apoyos, montura, liana agarrada, volumen de nado y parapente. Clasifica carril de altura/repuesto, transporte y condición desconocida independientemente del marcador. Se mantiene la última ubicación conocida en un secreto o caída; sólo se recupera una zona conectada por movimiento continuo y contacto válido, o por el farol/reaparición auténticos. Un teletransporte de editor no acredita recorrido. El contacto real con el farol puede reconstruir el anclaje inequívoco si el modelo quedó desorientado. Las posiciones de los faroles discrepantes invalidan el perfil; no hay fallback silencioso x/goal ni bloqueo de jugabilidad.
- `journey_progress_model.gd` sólo observa señales/cuerpo. Distingue guardado anterior/activo, llaves recogidas, inserciones presentes si existe contrato físico, puerta abierta y final. La posición nunca llega a 1 antes de `level_completed`. Con contrato de portones consulta además `crossed_by(player)`; no introduce portones en main. No escribe guardado, no toca movimiento ni sensores, no da soluciones. La exportación usa filtro JSON existente por mundo.

## Resultado local Godot 4.7.2

| Prueba | 30 FPS fijos | 60 FPS fijos |
| --- | ---: | ---: |
| `test_journey_progress_model.gd` | 816/816 | 816/816 |
| Perfiles reales | 24/24 | 24/24 |
| Trayectos verticales de plataformas reales con X idéntico, proyecciones distintas | 56 | 56 |
| Setup modelo, mediana / p95 en host (ms) | 1,847 / 4,042 | 1,851 / 3,919 |

La suite instancia los 24 escenarios reales con su geometría, usa controles normales para caminar y volver desde el inicio, comprueba los cortes de ruta y sus uniones, pausa, contactos físicos de farol (incluido saltar uno sin acreditarlo), reaparición de fase, tres llaves sin finalización y el sensor de salida legacy. Las sondas de punto para faroles/puerta preparan la ubicación, no pretenden ser un recorrido completo de cada aventura. Los 56 trayectos verticales verifican la geometría/proyección de las definiciones reales, no 56 secuencias de navegación completas.

La sonda adicional de nado de 2-1 utiliza los controles reales desde el primer farol, descenso por playa y retorno en el volumen de agua. Daño aislado únicamente en el fixture para probar lectura espacial, no dificultad de fauna. 55 muestras dentro de volumen real en ambas cadencias; ubicación 0,33379 → 0,34788 → 0,34662, con X 17743,38 → 17572,86 en retroceso. Antes de esa corrección, la proyección ortogonal aislada se saturaba en la orilla y el retrato no volvía pese al desplazamiento físico. Clips y capturas de la interfaz se comprueban por separado.

## Límites

El esquema es una orientación local, no navmesh ni GPS exacto; las ramas enlazan en hitos compartidos. El modelo no agrega distancia recorrida acumulada, no predice la solución de mecanismos y no mide tiempos de juego. Las plataformas estándar tienen sus trayectorias propias; los cuerpos dinámicos especializados se reconocen por contacto y corredor local, no por simulación anticipada de rebotes, mareas o pistones. Falta un recorrido humano completo de las 24 fases; la implementación no modifica la experiencia física del recorrido. En main se verificó la puerta legacy; el contrato de futura integración de PR #21 se detecta por sus APIs, sin afirmar que esa PR esté fusionada ni que se haya retestado aquí su encaje/cruce. Medición de setup en escritorio de QA, no FPS real en teléfono.
