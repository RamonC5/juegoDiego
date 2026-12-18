# Dos formas de jugar: Cuevas de Cristal y Pantano de Raíces

Estas intervenciones sustituyen acciones repetidas en la ruta principal de las seis aventuras. Las escenas, el trazado compacto, los ID de las etapas, las ranuras y posiciones de las tres llaves, los tres faroles, los seis secretos existentes, los jefes y los premios permanecen sin cambios.

## Cuevas de Cristal · Geoda de resonancia

En cada aventura, el portón de diana que rodeaba el acceso a la segunda llave se sustituye por una geoda cerrada. Lee de izquierda a derecha su grabado y detente en cada placa con la misma silueta. No hay arma, ritmo obligatorio, señales solo de color ni contador de intentos; caminar por encima de otra placa no la activa. La figura se ilumina al acertar y suena una nota; al equivocarte, vuelve a empezar sin perder salud. La llave normal no cambia: el cuarzo bloquea el contacto físicamente y, al abrirse, se recoge como las otras dos.

| Aventura | Patrón (izquierda a derecha) | Enfoque |
| --- | --- | --- |
| 5-1 | Triángulo, rombo | Dos figuras; aprende a soltar el movimiento sin botones nuevos. |
| 5-2 | Rombo, triángulo, hexágono | Invierte la primera pareja y añade la tercera placa. |
| 5-3 | Triángulo, hexágono, rombo, triángulo | Combina las tres figuras y vuelve a la inicial. |

Conservar la geoda abierta si la llave ya se recogió o la reaparición está detrás de la geoda. Un intento parcial o posterior al farol vuelve a cero al reaparecer; no se guarda un estado irrecuperable. Los otros portones y las dianas de los secretos siguen en su lugar.

Ficha: [Geoda de resonancia](../dinamicas/geoda_resonancia.json).

## Pantano de Raíces · Balsa de manglar

La balsa espera amarrada en las travesías de 6-1, 6-2 (dos) y 6-3. Sube de un salto y suelta el desplazamiento sobre el círculo central. La carga la hunde y la libera. En el centro flota más alto y avanza con menos arrastre; a los lados se hunde más y pierde hasta un 30 % de velocidad. Saltar a tierra seca devuelve la balsa a su altura de reposo y allí espera al siguiente pasajero. Puedes abordarla desde cualquiera de las dos orillas. Si reapareces o vuelves a la orilla contraria, acércate al amarre en tierra firme y la balsa vuelve vacía a buscarte; no es necesario tirarse al pantano.

La profundidad se amortigua y nunca traga al jugador. La balsa conserva el cuerpo físico que transporta a Diego; solo cambia el impulso y el viaje de los troncos de pantano. Pausa congela carga, hundimiento y trayecto. Reaparecer conserva las anteriores a la orilla de reaparición y rearma las siguientes.

Ficha: [Balsa bajo carga](../dinamicas/balsa_manglar_cargada.json).

## Evidencia

`tools/tests/test_biomes_crystal_swamp.gd` (Godot 4.7.2, headless, 80 comprobaciones) abre las seis escenas de campaña. Sitúa al héroe al inicio de cada prueba para aislarla; el contacto con placas, recogida, abordajes, hundimiento con el peso desplazado, travesías y desembarcos se ejecutan con movimiento y salto reales. No es una medición de duración de primera partida, capturas gráficas ni prueba de un Android físico.

También se completaron `test_world_05_routes.gd` (91/91: las tres aventuras completas de Cuevas, incluida la secuencia real de cada geoda) y `test_world_06_routes.gd` (47/47: pruebas de pasos representativos, tres llaves, faroles y llegada a la salida en las tres aventuras de Pantano). Ambos leen coordenadas de la ruta corta instalada y aíslan combate. El arnés de Pantano se posiciona al inicio de cada prueba; no significa un recorrido continuo de todo el mundo ni una partida humana.
