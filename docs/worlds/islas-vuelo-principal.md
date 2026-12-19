# Islas del Cielo: travesías de cometa

En las tres aventuras cambia el camino obligatorio, no solo el decorado. Los
claros que contienen la entrada, las llaves, los dos faroles, los secretos y la
salida conservan sus coordenadas físicas. Entre ellos hay islas separadas,
sin suelo, ferri ni plataforma que sustituya a la cometa en los cruces.
El pequeño transporte de prueba y los desvíos aprobados permanecen.

- **7-1:** despegue ante un cartel físico, cintas de corriente anchas y tomas
  de tierra amplias para aprender. El personaje decide el rumbo con la dirección.
- **7-2:** hay pasos bajos bajo rocas suspendidas y pasos altos sobre agujas.
  Se suelta Salto para bajar antes del techo y se mantiene otra vez para
  retomar el vuelo. Durante el paso bajo, la corriente no impulsa contra el techo.
- **7-3:** se encadenan pasos bajos y altos en un solo vuelo, con rachas
  pequeñas que no cierran ningún corredor ni exigen esperar.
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
guardada, con el movimiento y las colisiones reales, aislando la fauna.
Complementar con los contratos generales de IDs, fauna, desvíos y guardados.
