# Alisol, el búho de nube

**Islas del Cielo (mundo 7).** Ramón aprobó el encuentro el 12-12-2026: «Apruebo los seis jefes». Se abre al superar las tres aventuras. La arena es una isla ancha y firme con punto de inicio en x=187 y, según el diseño aprobado, una roca de refugio separada del posadero. Reintentar devuelve a la entrada de la isla sin repetir las aventuras.

| Aviso | Ataque | Respuesta |
|---|---|---|
| Alisol baja el cuerpo y recoge las plumas. | Picada hacia la zona anunciada. | Apartarse del recorrido antes del vuelo. |
| Alisol abre las alas. | Ráfaga junto al suelo. | Buscar el resguardo de la roca o esquivar el paso de la ráfaga. |
| Regresa al posadero y aparta las plumas del pecho. | Se abre la oportunidad de contraataque. | Lanzar un objeto al broche completamente visible. |

El daño no depende del píxel dibujado: solo cuentan objetos efectivamente lanzados durante la apertura, nunca el contacto, el pisotón ni un objeto sostenido. Recoger otro objeto si falla el tiro no debe costar progreso de las aventuras. No se asigna un atuendo nuevo. La victoria usa el ID estable `world_07_boss`.

## Recursos y comprobación

- `game/data/worlds/world_07/boss.tres`: base de isla a y=600, ancho 1280, música del mundo.
- `game/data/worlds/world_07/boss.json`: picada y ráfaga, avisos localizados, atlas raster.
- [Ficha visual de Alisol](../../art/characters/alisol/ficha.md). PNG RGBA y tres celdas validadas; la colisión, el refugio, la reposición de munición, la transición visual y la victoria deben comprobarse en el encuentro compartido. No se han medido tiempos ni probado en dispositivos físicos.
