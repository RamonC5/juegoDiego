# Islas del Cielo: travesías de cometa

En las tres aventuras cambia el camino obligatorio, no solo el decorado. Los
claros que contienen la entrada, las llaves, los dos faroles, los secretos y la
salida conservan sus coordenadas físicas. Entre ellos hay islas separadas,
sin un suelo terrestre que sustituya a la cometa. La segunda aventura tiene
velas intermedias a las que se llega volando. El pequeño transporte de prueba y
los desvíos aprobados permanecen.

- **7-1:** despegue ante un cartel físico, cintas de corriente anchas y tomas
  de tierra amplias para aprender. El personaje decide el rumbo con la dirección.
- **7-2:** en los enlaces de vela se suelta Salto para aterrizar en una
  cubierta que se desplaza por un cable. El contacto de Diego orienta su vela y
  activa las cintas centrales de los dos sentidos; la cubierta lo lleva a otra
  altura para despegar. El impulso no requiere pisar un punto exacto ni pulsar
  un botón nuevo. Los pasos de roca intermedios separan los enlaces.
- **7-3:** frentes de viento anunciados con franjas largas arriba y cintas de
  sotavento debajo. La tela abierta ofrece resistencia a la ráfaga; soltar
  Salto permite bajar al corredor resguardado. Al reabrir debajo del techo,
  las corrientes no lanzan a Diego contra la roca. Se puede volver por el
  mismo paso y no hace falta esperar a que termine el frente.
- **Alisol:** su aviso de ráfaga activa las dos corrientes que pueden
  enlazarse en vuelo. Soltar fuera de ellas permite bajar y lanzar durante
  la apertura. Los dos refugios de suelo y la munición renovable siguen
  siendo una alternativa.

No hay un control nuevo ni pilotaje automático. Salto despliega la vela en
el aire; se navega con izquierda/derecha y se suelta para aterrizar. La
cometa recorta la caída y aprovecha las corrientes; el personaje conserva
su cuerpo, sus choques, el doble salto y el lanzamiento. Todos los cruces
son reversibles. Cruzar andando o con dos saltos no alcanza la siguiente
isla. Las cintas muestran dónde sostener la vela; no se depende del audio.
El paisaje de fondo no dibuja pasarelas ni obstáculos que parezcan sólidos.

Hay **16/16/17 cruces**, que abarcan aproximadamente **79/76/79 %** de
la longitud física de las tres fases. Este cálculo geométrico no equivale
a tiempo jugado ni mide por sí solo el objetivo 80/20 de toda la campaña.
El ritmo de una primera partida y la comodidad con dedos reales deben
comprobarse en teléfono.

Los IDs de llaves, cristales, plumas y trofeos siguen siendo los originales.
Los cristales sin apoyo antiguo flotan en la parte navegable de una corriente.
Los demás coleccionables utilizan apoyos válidos y corrientes separadas de
rocas. Se conservan 74, 80 y 86 piezas opcionales, sugerencias de pausa,
lados intercambiables, reaparición y los tres desvíos originales.

**Arte:** `sea_of_clouds_v001.webp`: salida original de la herramienta integrada
de generación de imágenes, usada como fondo no físico. Referencia visual:
la captura de Islas del Cielo del propio proyecto. Petición: panorama 16:9
de fantasía pintada, cielo luminoso y mar de nubes, islas lejanas separadas,
cascadas finas, sin suelo, plataformas, puentes, texto ni personajes. El
archivo se comprimió a WebP de calidad 87. Las rocas y velas en primer plano
reutilizan los materiales propios de Islas.

**Pruebas reproducibles:** ejecutar `test_sky_kite.gd` y
`test_world_07_routes.gd` con Godot 4.7.2 y `--fixed-fps 60`. La primera
prueba usa gestos táctiles clásicos y espejados, una carrera desactivada,
la pausa, la reapertura, los aterrizajes y las dos toberas de Alisol.
La segunda recorre las tres aventuras desde la entrada hasta la victoria
guardada, con el movimiento y las colisiones reales, aislando la fauna. En 7-2
verifica contacto con la cubierta y apertura de las corrientes; en 7-3
comprueba el gesto de plegado al cruzar el frente. Con el mismo recorrido
automatizado en 7-2 y carrera desactivada, pasa de 217,2 s en 0.39 a 217,9 s
en esta revisión; no es una medición de juego en personas.
Complementar con los contratos generales de IDs, fauna, desvíos y guardados.

## Corrección de mando y parapente · 0.40.1

En los frentes de 7-3, el empuje lateral superaba la aceleración aérea de
Diego. Incluso manteniendo el gesto correcto sin tocar una roca, el viento
podía arrastrarlo hacia atrás. La oposición ahora se limita a menos de la
mitad de la aceleración disponible cuando el jugador pide ir contra el
viento; la ráfaga sigue sosteniendo y desviando el ala. Los chorros
verticales y las rocas reales conservan sus colisiones y rutas. Soltar
Salto sigue permitiendo bajar a sotavento.

El parapente usa un ala arqueada de tela con costillas y suspentes unidos a
las manos. Diego se inclina casi horizontal en el sentido de marcha y
conserva su arte, vestuario y cápsula de colisión. Al soltar, aterrizar o
reaparecer vuelve a sus animaciones habituales.

La regresión `test_sky_front_steering.gd` reprodujo retroceso en las cuatro
combinaciones de dos sentidos y dos disposiciones del control clásico.
La corrección avanza en las cuatro, con viento y sin tocar una pared.
`test_paraglider_visual.gd` comprueba la postura, los agarres, el giro y la
recuperación en las tres fases y en la arena de Alisol. La captura de
dinámicas de 7-2 incluye un fotograma dentro de una corriente.

## Revisión de jugabilidad (22-12-2026)

La revisión de `07-cielo.md` actualiza las tres rutas sin cambiar el contrato
de campaña ni la arena de Alisol. Hay un primer puerto ancho con manga lateral
y balcón de precisión; los puertos intermedios ya no están todos a la misma
altura. La segunda fase introduce tres velas que se tensan sobre apoyo real:
el borde físico de Diego decide la dirección del impulso de la próxima ráfaga;
una criatura avisa antes, y hay cubierta inferior si se pierde la oportunidad.
En la tercera se alternan descensos y ascensos abiertos, gargantas, refugios
y cinco velas de recuperación; los frentes tienen ciclo y aviso, no daño
fuera de cámara ni viento lateral bajo roca protectora. El acabado de tormenta
es original y los planos decorativos no distraen de las superficies transitables.
Véanse [encargo y evidencia](../pruebas/cielo/README.md). La medición de vuelo,
teclas y contactos en simulación no acredita una primera partida en teléfono.
