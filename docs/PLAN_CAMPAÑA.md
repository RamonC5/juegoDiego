# Super Diego: plan de campaña completa

Base: `814b007a`. Meta de producción: **24 aventuras y 8 jefes**, más cierre y créditos. La campaña conserva Android y Windows, el mapa, el progreso y el vestuario. No se debe mostrar como jugable un mundo que solo tenga fondos o diseño.

| Mundo del mapa | Estado y dirección de diseño |
| --- | --- |
| 1 · Bosque Esmeralda | 1-1, 1-2, 1-3 y Nudor integrados. Falta validar y construir la gruta de raíces de 1-3. |
| 2 · Costa de Coral | 2-1, 2-2 y 2-3 integrados. Cierra con Corazán, guardián del faro. |
| 3 · Ruinas del Sol | Propuesta: enseñar placas de peso; combinar pasos bajos y dianas; terminar con un templo de rutas de ida y vuelta. |
| 4 · Cumbres de Hielo | Propuesta: enseñar el frenado en hielo sobre suelo seguro; combinar plataformas que suben y bajan; ápice en una ascensión con descansos. |
| 5 · Cuevas de Cristal | Propuesta: enseñar dianas de cristal con apoyos claros; combinar puntería y plataformas; rematar con una geoda de varios niveles. |
| 6 · Pantano de Raíces | Propuesta: enseñar agarre, trepa y balanceo en suelo seguro; combinar raíces móviles y lianas; travesía final entre manglares. |
| 7 · Islas del Cielo | Propuesta: enseñar ascensos en plataformas anchas; enlazar islas con aterrizajes visibles; combinar altura y control aéreo antes del jefe. |
| 8 · Volcán de Obsidiana | Propuesta: enseñar ascensos cerca de lava con ciclo visible; combinar plataformas y obstáculos sin saltos ciegos; última aventura en el cráter, jefe final y cierre rejugable. |

Los seis mundos pendientes toman sus nombres provisionales del mapa existente. El diseño de cada aventura necesita sus propios retos físicos, no variaciones cosméticas de la misma escena. Antes de construir cada secreto, mostrar y validar dónde estará y qué hará Diego. Puede revisarse en lotes, sin detener el trabajo que no dependa de la elección.

## Mundos 3 a 8 integrados

Las 18 rutas principales, 18 secretos opcionales y seis guardianes aprobados ya tienen escena y recursos definitivos de esta entrega. Las preferencias de aprobación se registraron el 12-12-2026. La derrota de Calderón guarda la última victoria y permite abrir el cierre y volver al mapa. Los IDs y el esquema de progreso se conservan; el último APK vuelve al acceso de campaña, no al acceso abierto de la previa.

Rutas y pruebas: [Ruinas](worlds/world_03.md), [Hielo](worlds/world_04.md), [Cristal](worlds/world_05.md), [Pantano](worlds/world_06.md), [Cielo](worlds/world_07.md) y [Volcán](worlds/world_08.md). El secreto anterior de Bosque 1-3 no estaba incluido en la aprobación de los seis mundos y se mantiene pendiente. Faltan pruebas y duración de primera partida en dispositivos físicos.

## Coral 2-3: El faro de las mareas

Dieciséis tramos. Enseña a cambiar de balsa sobre arena; después introduce relevos por islotes seguros, combina elevadores con llaves en lo alto y termina en la puerta del faro. Tres llaves, tres faroles sin curación y cristales máximos opcionales. Se desbloquea tras 2-2; la ruta superior no exige entrar en la cueva.

**Cueva de marea, aprobada el 12-12-2026:** «Sí, la cueva de marea». Tras el segundo farol, el tótem de concha señala la entrada lateral. Diego baja en elevador, usa dos plataformas de marea, recoge un cristal máximo y vuelve por la rampa. Suelo de recuperación entre saltos. El cristal se conserva mediante la colección por ID. No se atribuye duración de primera partida sin observarla en un dispositivo.

## Corazán, guardián del faro · validado el 12-12-2026

Cangrejo acorazado de coral con una pinza grande y campana del faro en el caparazón. En una arena separada, después de las tres aventuras de Costa. Los extremos de la playa dan tiempo para observar y tienen objetos que se reponen.

- **Golpe de pinza:** levanta la pinza, marca el lugar al proyectar una sombra y golpea. Diego sale de la sombra. Al recogerla, abre el caparazón e invita a lanzar.
- **Ola baja:** golpea dos veces la campana y deja una pausa clara. Diego salta la ola o sube a una roca segura. Tras pasar la ola se abre el caparazón.
- Enseñar ambos ciclos por separado antes de alternarlos. Solo cuenta un lanzamiento por apertura. No hay daño por contacto durante el aviso. Si Diego pierde, vuelve al acceso de la arena, sin repetir 2-3. Vencer registra el jefe y, cuando exista, abre Ruinas del Sol. Repetir no duplica el premio ni exige equipamiento.

## Orden de integración

1. Comprobar Coral en dispositivos físicos y cerrar la gruta opcional pendiente de Bosque 1-3.
2. Generalizar el catálogo por mundo y añadir puertas de progreso sin renombrar IDs, resetear partidas ni bloquear retrospectivamente el acceso existente a Costa. No desbloquear escenas aún vacías.
3. Diseñar e integrar Ruinas a Volcán, por mundo. Cada aventura exige tres llaves, tres faroles sin curación, secreto opcional aprobado y tiempo de primera partida orientativo. Cada jefe necesita avisos comprensibles, objetos renovables y reintento sin repetir la aventura previa.
4. Añadir victoria final, cierre, créditos y retorno al mapa sin perder progreso. Verificar inicio limpio, cadena completa, partidas antiguas, rejugabilidad, idioma, controles y rendimiento.
5. Exportar Android y Windows; verificar instalabilidad, controles en ambos, accesibilidad y primera partida. Separar pruebas automáticas de pruebas físicas.

No se considera terminado hasta que el último jefe, el cierre y las dos exportaciones/cadenas de progreso estén comprobados.
