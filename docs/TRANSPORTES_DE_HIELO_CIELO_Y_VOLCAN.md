# Transportes de Hielo, Cielo y Volcán

Los puntos de embarque y desembarque originales siguen en el mismo sitio. No
cambian las llaves, faroles, secretos ni las rutas de viento y roca térmica que
ya sustituyeron algunos elevadores. Cada aventura de los tres mundos tiene al
menos un transporte con su propio comportamiento.

| Mundo | Qué hace Diego | Qué comunica la plataforma |
| --- | --- | --- |
| Cumbres de Hielo | Aterriza en el trineo. Su peso carga la placa y libera el patín; no hay que pulsar otro botón. Si no sube nadie, el trineo parte más tarde para que siga habiendo transporte en ambas orillas. | La placa blanca baja, la marca se llena y se ve el contrapeso bajo el patín. |
| Islas del Cielo | Coloca a Diego hacia el borde que mira al viento para elevar la aerolita a mitad del trayecto y preparar un salto más alto. En el centro viaja en el carril bajo. La velocidad horizontal no cambia. | La vela se despliega a mayor altura; siempre vuelve a la cota del muelle. Las columnas de aire siguen siendo otra forma de llegar a las cornisas. |
| Volcán de Obsidiana | Viaja sobre la cubierta sin daño. La presión alterna tramos lentos con empujes; agacharse encima de la placa abre el regulador y da un empuje adicional. | El vapor empieza como fuga, crece con la presión y el regulador baja al activarse. Las rocas térmicas conservan sus propios avisos y refugios. |

Cuando el nivel no tiene ya un soporte móvil compatible, aparece un ejemplo
corto sobre suelo firme, sin premio ni llave obligatoria. Se reutilizan salto,
dirección y agacharse. La pausa congela la presión y el recorrido; rearmarlos
devuelve la cubierta al embarque y borra la carga transitoria.

La prueba `tools/tests/test_highland_transport.gd` accede a las nueve escenas
por sus selectores de aventuras, mide el comportamiento real de las cubiertas
y el apoyo físico del jugador, y comprueba la pausa y el retorno al embarque.
La colocación del jugador encima de la cubierta aísla la mecánica; no
representa una partida completa ni una prueba en móvil físico.
