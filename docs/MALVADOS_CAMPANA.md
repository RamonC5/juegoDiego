# Malvados de campaña: variedad, movimiento y persecución

La revisión añade encuentros a las **24 aventuras**. Las tres primeras incorporaciones jugables aprovechan arte del visor que no aparecía como enemigo en el nivel: Vainete, Plumín y Remiendo. Pinzote, Chispero y Briznón son diseños nuevos. Junto con Terrón, Moflete, Goterón y Nóctilo, forman diez tipos jugables. Los jefes y el arsenal por hojas se conservan.

| Tipo | Qué se ve y qué hace |
| --- | --- |
| Terrón | El peso pasa entre sus raíces al arrancar; persecución pesada. |
| Moflete | Alterna patas, brazos y cola; reacción inquieta y carrera rápida. |
| Goterón | La base del gel empuja antes que el frente en vez de botar como un bloque; se incorpora a la persecución. |
| Nóctilo | Alas y puntas con retraso entre sí; corrige el vuelo al ver a Diego. |
| Vainete | Vaina alargada, raíces alternas y tirón de las fibras. Mantiene una persecución constante. |
| Plumín | Da zancadas y gesticula con el ala plegada, sin que eso le permita volar. |
| Remiendo | Apoyos desiguales; brazos de tela que tardan un poco en seguir al cuerpo. Persigue despacio. |
| Pinzote | Cangrejo bajo, se desplaza de lado; pinzas y patas cuentan el cambio de apoyo. |
| Chispero | Salamandra de brasa: patitas alternas y cola flexible al acelerar. |
| Briznón | Escarabajo ligero: aleteo con desfase, persecución aérea dentro de un margen seguro. |

## Regla de persecución

**Patrulla → aviso visible → persecución → regreso.** Cada familia tiene su propio alcance y velocidad, pero ninguna persigue atravesando terreno sólido. Si la vista se corta, la criatura busca un momento cerca de la última posición vista y abandona la persecución. Se respetan los bordes sin punto de bajada y se dejan zonas de inicio y faroles protegidas. Los aéreos pueden recortar distancias, pero no se convierten en proyectiles ni bajan de golpe hasta Diego. El movimiento de la malla no cambia el área de contacto, el pisotón ni el daño. Los enemigos normales pueden vencerse de un pisotón o con los objetos habituales; no se exige derrotarlos para avanzar.

## Reparto

Se añaden 2 encuentros de tipos distintos en cada primera aventura y 3 en las segundas y terceras: **64 encuentros nuevos**, espaciados sobre bancos estables. Las coordenadas se proyectan sobre el recorrido corto ya existente: no se vuelven a alargar niveles ni se mueven llaves, faroles, secretos o metas. Las especies de cada mundo alternan lectura visual y comportamiento; no se añade una emboscada durante una espera obligatoria sobre una balsa. La recuperación espacial conserva los índices de los enemigos anteriores.

## Qué comprueban las pruebas

- `test_enemy_encounters.gd`: las 24 escenas públicas, seis incorporaciones jugables, 64 posiciones nuevas, arte, suelo seguro, distancias y geometría anterior.
- `test_enemy_pursuit.gd`: detección, aviso, persecución, pérdida de visión, protecciones y regreso terrestre/aéreo.
- `test_enemy_motion.gd` y `capture_enemy_motion.gd`: continuidad, fases locales, espejo, frenada y movimiento real de píxeles en Compatibility.
- Las pruebas de contenido distinguen recursos del APK, secuencias automatizadas, emulador y partida observada. La dificultad en un teléfono real sigue sin medir.
