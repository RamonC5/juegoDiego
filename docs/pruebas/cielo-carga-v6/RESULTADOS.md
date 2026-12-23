# Cielo · reducción del gesto ofensivo, contraste parcial

Base: `138ee908ee65ed58661276640d34cc982eee27a9`, fauna v5. Motor Godot 4.7.2, física real, cabeza sin render y sin audio, mando virtual. Las ejecuciones se interrumpieron por saturación del entorno; **no equivalen a una batería completa ni a una prueba en móvil**.

| Perfil | Base 60 Hz | Candidato 30 Hz | Candidato 60 Hz |
|---|---:|---:|---:|
| Nubalto, marcha/carrera | 0,650 s | 0,433 s | 0,433 s |
| Cometín, marcha/carrera | aún TELL a 0,783 s | 0,667 s | 0,667 s |
| Paracaidita, marcha | aún TELL a 0,783 s | 0,600 s | 0,617 s |

Medición del tiempo observado todavía en TELL (el siguiente fotograma entra en STRIKE, precisión de un tick) (la prueba anterior limita el muestreo a 0,78 s; ese valor es una cota inferior, no la preparación total). En estos cinco encuentros completos por tasa, la persecución acelera mientras prepara, actualiza el objetivo, no muestra curva predictiva y Diego conserva sus tres corazones durante TELL. El escenario, posición inicial y control son los del ensayo previo. La última preparación de la campaña base no se usa como prueba del candidato.

Pendiente: terminar Paracaidita en carrera, Giravela/Trompaviento, cruce físico de las tres velas, gracia de aterrizaje, recorrido vivo y variantes compactas; existe prueba focal actualizada para comprobarlos. Una reejecución posterior se detuvo al no avanzar desde el arranque del motor por falta de capacidad, no produjo fallos de lógica. No se modifican las rutas, el daño, el rearme o la cobertura del aterrizaje/vela.
