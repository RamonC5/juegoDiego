# Nudor, el Roble Furioso

Jefe del Bosque Esmeralda, ID `nudor`. Integrado en 0.15.0 como encuentro posterior a las tres aventuras. La petición del 20-10-2026 de crear Bosque 1-3 con su enemigo final autoriza cerrar el recorrido con este combate; se reutiliza el concepto archivado.

## Identidad y arena

Roble corpulento de corteza, raíces y musgo, rostro ceñudo, manos grandes y bellota dorada protegida por placas del pecho. [Ficha e imágenes](../../art/characters/nudor/ficha.md). Claro de 1280 px con suelo continuo y extremos cerrados, sin barrancos ni esbirros. Diego entra en (250,600); Nudor espera en (1010,600). Piñas renovables en (310,574) y (760,574). El zoom adapta el claro completo al ancho de pantalla.

## El nudo del bosque

La entrada dura 3 s y se puede omitir. Diego debe saltar el barrido anunciado durante 1,6 s. La raíz avanza a 440 px/s a ras de suelo con 55 px de altura. Al pasar por encima, la horquilla derecha (x756) permite atraer la raíz de Nudor. Al pisarla se fija la grieta. El jugador tiene 1,6 s para alejarse lateralmente al menos 105 px. La raíz alcanza 120 px en 0,19 s, deja de atacar al cabo de 0,6 s y se queda atrapada solo si Diego esquivó el golpe.

La bellota admite un único lanzamiento válido iniciado durante la apertura de 5,6 s. Una piña desde el puesto derecho basta. No hay daño por contacto, pisotón u objeto sostenido. Al fallar el tiro se conserva el anclaje y basta repetir el barrido. Dos fallos del mismo tramo amplían el plazo un 30 %. Las tres piñas básicas reaparecen en 1,6 s al perderlas y los premios por hojas siguen siendo opcionales.

Al soltar el cierre queda pendiente la horquilla de x372. Atraer la raíz y apartarse libera la liana de x586. Si lleva un objeto, Diego lo suelta al acercarse. El contacto de las manos activa el péndulo de campaña al saltar. El impulso hacia la derecha debe llevar a Diego a cruzar x686 con la liana agarrada. Un salto suelto o colgarse sin impulsar no activa el nudo. La lluvia de bellotas y el desenlace duran 1,9 s. Saltarlos o esperar emite una sola victoria.

## Recuperación y comprobación

La pausa congela el péndulo y los peligros. El reintento reinicia las dos raíces, el péndulo, la munición y la fase dentro de la arena. El progreso de campaña y el equipo se conservan.

La prueba `tools/tests/test_nudor.gd` verifica el selector, el perfil, la pausa, un reintento y el recorrido sin recolocaciones, inmunidad artificial ni activación directa de mecanismos. La ruta ganadora utiliza controles de movimiento, salto y recogida. No acredita mediciones de dificultad infantil ni rendimiento en dispositivo.
