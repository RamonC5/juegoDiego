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
