# Corazán, guardián del faro · Rompientes y bombas hidráulicas V9

**Concepto validado el 12-12-2026:** «Sí, Corazán». Cangrejo acorazado de coral con una gran pinza y una campana de bronce. Conserva la identidad de guardián tras las tres aventuras de Costa de Coral. El encuentro no necesita llaves, colección ni equipo.

**Cambio de dirección aprobado el 23-12-2026:** Ramón eligió «Alternando agua y plataformas emergidas» para el guardián, 60 % superficie / 40 % buceo para cada aventura, y aprobó la spec V9 a las 23:07 CET. El guardián deja de estar encerrado permanentemente bajo el agua. Las dos fases ahora tienen un solo cierre intermedio y una maniobra final; el dominio de los dos medios es ahora requisito de victoria, no una bonificación cosmética al combate previo.

## Arena mixta

Diego comienza de pie en la cornisa izquierda (x187, y392). El agua tiene un plano fijo y horizontal y410; la arena conserva el fondo sólido y638. Cuatro islas de piedra con colisión de una cara, a cotas y392/365/392/340, ofrecen rutas de salto visibles y entradas/salidas del agua. Las columnas pintadas son estratos de segundo plano, anclados visualmente al fondo, dejando pasar a Diego por delante. Las dos rompientes de primer plano sí son sólidas y protegen de las ondas profundas en su sotavento.

Dos bombas de bronce montadas sobre las esclusas originales, a x379/y554 y x665/y554, transforman el agua al accionar sus ruedas. No requieren un botón adicional: nadar junto a la rueda con las manos libres y usar Acción. La rueda gira, la aguja de presión cambia, una rejilla pintada se eleva y en la primera bomba un campo local ascendente de hasta 58 px/s ayuda a llegar al aire. Las burbujas salen de la boca, no de toda la pantalla. La cámara fija contiene los apoyos, las bombas y Corazán. No hay cronómetro de aire.

## Combate

| Estado | Señal | Resolución |
| --- | --- | --- |
| Pinza | Alza la pinza; la franja se fija en superficie o profundidad al empezar el aviso. | Si Diego estaba en seco, saltar la pinza baja. Si estaba sumergido, cambiar de profundidad, nadar horizontal por la estela o salir del agua voluntariamente. El cuerpo cruza en 1,12 s (0,92 s en fase 2) y vuelve sin daño. |
| Onda de presión | La campana se mueve dos veces y anuncia dirección y altura. | Saltar la cresta de la ola sobre las cornisas o cambiar de profundidad; las rompientes frenan las ondas profundas. El frente puede venir de ambos lados en fase 2. |
| Bomba de fase | Termina la cadena y queda activa la rueda de la fase, iluminada y sin ataque simultáneo. | Bucear con las manos libres hasta la rueda real; Acción dentro de alcance y con línea de paso libre. No resta salud. |
| Retorno | La rueda gira, se eleva la rejilla y ascienden burbujas; el caparazón todavía está cerrado. | Salir con brazada a la cornisa de x716–914, piso y392. El tiempo de tiro no se consume durante el regreso. |
| Perla abierta | Al pisar la cornisa de las dos piñas, el jefe va a la pose de apertura raster. | Recoger y lanzar **desde seco**, con ventana de 7,5 s (+1 s por flanco submarino) y un solo acierto. Los tiros sumergidos, pisotones, contacto y objetos sostenidos no dañan. |

La dirección y altura de la amenaza se mantienen fijas mientras se ejecuta; los avisos no causan daño. La colisión de daño seca toma la cápsula del héroe y, durante la braza horizontal, usa la orientación de la pose para no castigar piernas que ya no están verticales. La estela de flanco conserva un carril físicamente navegable en el menor calado de la nueva arena. Se mantienen los avisos de jefe por postura y campana, distinguibles sin sonido; no hay nuevos mensajes emergentes de instrucciones durante el juego. La ayuda detallada está en pausa.

La primera bomba permanece activa si falla un lanzamiento o se agota la ventana. Tras una ola se recupera la apertura al pisar el puesto de tiro. El acierto rompe el cierre y deja pendiente la segunda bomba. La fase 2 acelera la pinza y cambia la dirección del frente de presión. La segunda rueda, sumergida, inicia la succión.

Diego nada hacia la izquierda por la toma baja (440, 562), cruza hacia la derecha por el remanso (586, 530) y asciende en diagonal por el aro de la derecha (823, 455). Cada tramo valida la posición y dirección de nado y conserva los aros abiertos. Las bandas de succión no superan 46 px/s, dejan libre el remanso y se desvanecen antes de las paredes. Al atravesar la última toma se invierte el flujo y la victoria llega al cabo de dos segundos o al omitir el desenlace.

Hay tres piñas básicas renovables y hasta tres premios por hojas (con los mismos ID y umbrales), todos en posiciones con apoyo real fuera del agua. Los objetos libres no chocan con el cuerpo móvil de Corazán: conserva la colisión contra el jefe **sólo durante un lanzamiento**. Si caen al fondo o salen del área vuelven a sus puestos. Al perder una vida, la arena reinicia salud del jefe, estado de las dos ruedas, corrientes, reloj de ataque y objetos sostenidos o perdidos, sin repetir 2-3 ni perder colección. La victoria sigue usando `world_02_boss`, abre Ruinas según las reglas existentes y permite rejugar.

## Evidencia y límites

- `tools/tests/test_corazan.gd`: selector real, pinza real que hiere al quedarse inmóvil, ambos tipos de ataque esquivados mediante salto, dos bombas activadas bajo el agua, propulsión física, llegada seca al puesto de tiro y un impacto físico seguido del cruce de las tomas. Carrera completa desde el reinicio sin recolocar a Diego ni usar invulnerabilidad de prueba; las sondas de caparazón cerrado, tiro mojado y fallo de turno son explícitamente separadas.
- `tools/tests/test_corazan_mixed_arsenal.gd` y la rama Coral de `test_boss_arsenal.gd`: los tres premios originales se recogen, se transportan mediante saltos reales entre cornisas y alcanzan la perla. Reposición y conservación de colección después de perder.
- `tools/tests/test_early_guardian_roles.gd` y `test_guardian_tactics.gd`: remanso sumergido que protege y flanco nadado sin daño ni inmunidad artificial; el resto de jefes se verifica en esas suites.
- `tools/tests/capture_corazan.gd` y `capture_boss_chains.gd`: la perla no se fotografía saltándose la rueda; la sonda visual usa Acción en la bomba real y aterrizaje.
- [Ficha de arte original](../../art/characters/corazan/character.json) y [prompt](../../art/characters/corazan/prompts.md). Se reutiliza arte original del faro, roca, conchas, mecanismo y guardián sin introducir un atlas provisional.
- Las pruebas locales se ejecutan en Godot 4.7.2; no equivalen a una primera partida en un teléfono físico ni a una prueba humana infantil. Capturas y resultados específicos en [evidencia V9](../pruebas/coral-v9-jefe/RESULTADOS.md).
