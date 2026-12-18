# Corazán, guardián del faro

**Concepto validado el 12-12-2026:** «Sí, Corazán». Cangrejo acorazado de coral con una gran pinza y una campana de bronce. Conserva su atlas y la identidad de guardián tras las tres aventuras de Costa de Coral. El encuentro no necesita llaves, colección ni equipo.

## Cámara sumergida

Diego entra nadando en la cámara cerrada bajo el faro. La superficie está en
y=205 y el fondo en y=638; no hay cronómetro de aire, corriente obligatoria
ni vía seca desde la que combatir. Se usa el nado de Coral en todas las
direcciones. En táctil, arrastrar en la mitad de movimiento orienta a Diego;
un toque corto en esa mitad recoge o lanza en la dirección apuntada. La otra
mitad conserva la brazada hacia arriba. Con teclado y mando se usan las
direcciones y la acción habitual de recoger/lanzar.

## Combate

| Estado | Señal | Resolución |
| --- | --- | --- |
| Embestida de pinza | Eleva la pinza y se coloca en una franja punteada con flechas, fijada a la altura de Diego al comenzar el aviso. | Nadar por encima o por debajo. El cuerpo cruza de derecha a izquierda durante 1,12 s (0,92 s en fase 2). Regresa a su puesto sin daño. |
| Onda de presión | La campana se mueve y suena dos veces. Una banda de flechas marca la profundidad y la dirección; no sigue a Diego. | Nadar fuera de la banda antes del frente de presión. En la segunda fase, el frente puede venir desde cualquiera de los lados. |
| Caparazón abierto | El cuerpo vuelve a su puesto y una pose raster revela la perla. | Lanzar un objeto a la perla. Tiene 4,8 s y admite hasta dos lanzamientos diferentes; un cambio de fase cierra la apertura. |

Los ataques se encadenan, pero nunca se solapan. El aviso de embestida da
1,43–1,65 s para cubrir como máximo 75 píxeles en vertical desde el centro
de su franja; la onda deja además 0,42 s para alejarse. La segunda fase
endurece el ritmo sin reducir el espacio seguro. Los avisos y el regreso
no causan daño. El contacto fuera de una embestida, el pisotón y cualquier
objeto sostenido o lanzado contra el caparazón cerrado tampoco lo dañan.

Hacen falta seis impactos. Hay tres piñas básicas renovables y hasta tres
objetos adicionales desbloqueados por hojas, todos en puestos sumergidos.
Si se pierde un objeto, regresa a su puesto. Si Diego pierde, reintenta
desde el inicio de la cámara: se restablecen el jefe, sus avisos y la
munición, sin repetir 2-3 ni perder colección. La victoria sigue usando
`world_02_boss`, abre Ruinas según las reglas existentes y permite rejugar.

## Evidencia y límites

- `tools/tests/test_corazan.gd`: selector real, cámara cerrada, evasiones en las dos alturas, daño, pausa, reintento, seis impactos con objetos y guardado de victoria.
- `tools/tests/test_boss_arsenal.gd`: recogida y lanzamientos de objetos desbloqueados, reposición y compatibilidad en las ocho arenas.
- `tools/tests/capture_corazan.gd`: avisos y perla abierta con Compatibility.
- [Ficha de arte](../../art/characters/corazan/character.json) y [prompt](../../art/characters/corazan/prompts.md). La campana se oye según el volumen de música, pero la señal no depende del sonido.
- Sin medición de primera partida en Android o Windows físicos.
