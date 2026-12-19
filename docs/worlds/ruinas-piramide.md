# Ruinas del Sol · La pirámide por dentro

La primera puerta del sol sigue siendo el umbral desde el desierto. Desde allí,
las tres aventuras tienen una galería interior de dos cotas. El recorrido
principal pasa por once cámaras transversales reales en cada aventura. No se
puede bordear sus puertas por el suelo, y subir sin orientar el espejo tampoco
truca el cierre. Los controles clásicos funcionan sin cambio.

- **3-1.** Mira el primer reflejo, agáchate en su pedestal y sube por los escalones
  que despliega. La pared abre arriba y el camino permite bajar al otro lado.
- **3-2.** Desde la galería superior, el reflejo circular conserva la escalera y
  abre el tramo alto. En las salas con rombo, elegirlo repliega la escalera y
  abre un pasaje bajo que se recorre agachado; ambos pasos son bidireccionales.
- **3-3.** Un reflector intermedio debe alinearse antes de elegir el paso final;
  el escalón y el haz indican el orden. No hay un ciclo de espera.
- **Llaves.** Se mantienen los tres slots de arenisca, ahora en las tres cámaras
  altas principales, separadas por los dos faroles. Los miradores que antes
  alojaban llaves conservan sus cristales y elevadores como desvíos opcionales;
  sus galerías dejan pasar bajo el piso. No se ha movido ningún secreto ni
  cambiado ningún identificador de colección o de progreso.
- **Recuperación.** Una sala completa anterior al farol permanece abierta para
  volver por algo pendiente. Las posteriores se rearman. El estado se congela
  en pausa. La cámara encuadra los dos pasajes a la vez en estas salas.

## Pruebas

`test_solar_pyramid_routes.gd` cruza las salas físicas de las tres escenas reales,
usa los gestos clásicos de ambas manos para activar los reflejos, comprueba los
dos pasos, el retorno, las llaves, el presupuesto de colección y la reaparición.
`test_world_03_traverse.gd` ejecuta la aventura continua sin recolocar a Diego;
llega a su puerta con las tres llaves y guarda la victoria. Ejecutar con
`RUINAS_SUITE=1`, `2` y `3`. La prueba continua aísla combate. Los tiempos
simulados no sustituyen una primera partida en teléfono.
