# Super Diego · ritmo diferente entre fases

La revisión 0.39 separó los mundos por mecánica. Esta vuelta separa también
las fases de un mismo mundo: no basta con repetir el banco, el puente, el
espejo o el mismo enemigo más veces. El criterio es la decisión que cambia
para Diego, no la cantidad de rutas ni la cantidad de gráficos.

| Mundo | Fase 1 | Fase 2 | Fase 3 |
| --- | --- | --- | --- |
| Bosque | Rebote al enderezarse | Fruta, montura y espera | Cruce de copa con aviso de ave |
| Coral | Cobertura y refugios | Mandos del pecio | Pulsos en la zanja |
| Ruinas | Lectura del haz | Lluvia de arena | Peso y ascenso |
| Cumbres | Impulso y trazada | Caída de carámbanos | Carril de cornisa |
| Cristal | Activación de placas | Desfase entre alturas | Enrutado del eco |
| Pantano | Navegación con tronco | Vadeo de bajamar | Desvío de cauce |
| Cielo | Sustentación | Aterrizajes sobre velas | Descenso a sotavento |
| Volcán | Enfriar terreno | Ascender con vapor | Desviar un flujo |

## Condiciones de juego

- Mantener entradas clásicas, espejo de mandos, pausa, tres llaves,
  dos guardados, IDs históricos, secretos, versión de partidas y jefes.
- Enseñar en seguro, modificar la decisión en el recorrido principal y
  terminar con una combinación corta en vez de copiar más de la misma sala.
- Nada aparece encima de Diego. El entorno delata la entrada; una criatura
  avisada no empieza a dañar hasta que termina de salir. La especie nueva
  se muestra después del arranque; conservar la progresión 3/4/5.
- Avisos legibles sin sonido, peligros deterministas, vuelta o recuperación,
  física y avisos en pausa; no gestionar partículas fuera de la zona activa.
- La validación reproduce el arranque desde la escena real y recuperaciones
  con mandos clásicos. La prueba en primera partida con móvil real es
  distinta de un recorrido sintético: comprobar qué decisión nueva recuerda
  el jugador, si entiende los avisos y si la fase se hace larga. No afirmar
  porcentajes de diversión o variedad inferidos a partir de las pruebas.

## Detalle y comprobaciones

- [Segunda revisión de ritmo y acabado 0.45](../pruebas/ritmo-aventuras/README.md):
  auditoría de las 24 aventuras y sustituciones jugables en Bosque, Cumbres y Volcán.
  Distingue los casos observados, las comparativas y la primera partida aún no probada.

- [Rebote, montura y copa del Bosque](bosque-rebote-montura-copa.md),
  [antecedentes de Bosque y Coral](bosque-coral-variedad-por-fase.md),
  [pirámide de Ruinas](ruinas-piramide.md) y
  [carámbanos y cornisas](hielo-fases-carambanos-cornisas.md).
- [Cristal y Pantano](fases-cristal-pantano.md),
  [vuelo de Cielo](islas-vuelo-principal.md) y [Volcán](world_08.md).
- [Entradas de la fauna](entradas-fauna-campana.md): especies y plazas existentes;
  los cuerpos no atacan durante su aviso.
- `test_campaign_phase_switches.gd` abre las 24 aventuras de ida y vuelta
  con un perfil completado, y comprueba pausa y liberación al salir.
  `test_campaign_dynamics_contract.gd` comprueba que los identificadores de
  colección son los mismos que en la campaña anterior. No son pruebas en un teléfono.
