# Ritmo de Cumbres de Hielo

Base jugada: PR #12 corregida, `3ba37222d58ad880b1bc4e6bffd726f70719c8a5`, Godot 4.7.2. Contrato: [encargo de Ramón](../ENCARGO.md), [especificación de Hielo](../../../specs/gameplay/04-hielo.md) y [acabado de la revisión anterior](../../../worlds/hielo-fases-carambanos-cornisas.md). Las abscisas son las de la escena **ya compactada**, no las del recurso de autoría.

## Qué se repetía y qué sustituimos

| Fase | Racha observada en la base | Intervención principal |
|---|---|---|
| 4-1 | Las tres llaves compartían el mismo verbo: embarcar, esperar la subida, saltar a la misma cota de apoyo. Entradas x4475, x13435 y x21045. La subida de ensayo era una cuarta aparición de ese verbo. | En la segunda llave, retirar el ascensor de ida x13435. En x13120–13590, decidir entre llegar con velocidad al labio de hielo y saltar a la meseta, o ascender por tres repisas mates de piedra con agarre (y542/474/405). La llave permanece en (14045,314) y el descenso de vuelta conserva su máquina. Si falla el salto rápido, cae en terreno de ensayo o puede probar las repisas. |
| 4-2 | Tres gargantas requerían el mismo salto desde una curva, en x6960–7970, x11900–12740 y x17870–18710. Las dos últimas repetían un vano de 260 px entre labios. | En x11900–12740, el salto alto sigue abierto. Bajar sin saltar lleva a un nicho seco al pie de la curva; el peso en la repisa izquierda suelta el puente, que solo admite el pie al asentarse tras 0,57 s de aviso y 0,33 s de caída. Desde ahí se cruza por abajo con terreno de recuperación si se sale demasiado deprisa. Conservamos la espera o cruce rápido del carámbano original x5860 y sus cuatro bancos de nieve; el nuevo nicho es una elección breve de trazada, no otro claro ni sensor. |
| 4-3 | Dos aristas compartían seis losas contiguas y un solo reloj de fractura, además de los cuatro barrancos de la fase. | Mantener la primera arista/cesta en x3205. En la segunda, x17981–18299, separar las costras con una muesca de 74 px y elevar 38 px solo el grupo derecho. Cada grupo pone en marcha su fractura por el contacto físico de sus propios apoyos. Los antiguos peldaños inferiores siguen recogiendo un salto corto; el primer peldaño firme de acceso y la salida se distinguen de las bandas frágiles. |

Las tres aventuras mantienen sus dos faroles jugables sin curación y tres claros físicos, las tres llaves, los cuatro tramos de nieve, el secreto/tótem, los identificadores, el contrarreloj y Ventisquín. Ni la artesa de piedra ni el nicho añaden nieve, recursos coleccionables, peaje de espera obligatorio o controles. El puente que cae forma suelo; el carámbano ya existente sigue siendo el peligro que quita vida si se entra durante su caída.

## Evidencia jugada

`test_ice_rhythm_replacements.gd` abre las tres aventuras desde el selector y prepara cada situación dentro de su escena real. Luego usa pisadas y saltos del controlador, no estados de colisión inyectados. Se contrastan las dos opciones del peralte y la pasarela, el relevo por contacto con cada grupo, las recuperaciones, la pausa y el retorno desde farol. Se aísla el combate para poder atribuir el resultado al mecanismo.

`test_ice_campaign_acceptance.gd` recorre las tres aventuras completas desde su punto de salida, recoge las tres llaves, reintenta ambos faroles sin curación, pausa en ruta y verifica la llegada y la persistencia tras recargar. En la revisión toma el impulso de la cresta en 4-1, la vía baja con espera en 4-2 y el relevo alto desde la ladera en 4-3. La línea base conserva su itinerario anterior; no se presenta la diferencia como una medida de facilidad de primera partida.

| Fase | Base 30 / 60 FPS | Revisión 30 / 60 FPS | Regla ejercitada en la revisión |
|---|---:|---:|---|
| 4-1 | 84,50 / 83,82 s | 80,77 / 80,15 s | Impulso hacia la segunda llave sin montacargas de ida. |
| 4-2 | 87,47 / 86,80 s | 90,50 / 89,85 s | Esperar voluntariamente y cruzar el apoyo bajo. |
| 4-3 | 91,43 / 90,80 s | 93,40 / 92,62 s | Alcanzar el relevo alto en vez del cruce normal de la garganta. |

Son segundos simulados, con fauna inactiva y reintentos controlados. La espera de 4-2 no se añade a la alternativa alta. Las fichas v2 conservan el presupuesto de autoría como **estimado**, no como partida cronometrada.

### Reproducción

```bash
for fps in 30 60; do
  godot --headless --fixed-fps "$fps" --path . --script tools/tests/test_ice_rhythm_replacements.gd
  godot --headless --fixed-fps "$fps" --path . --script tools/tests/test_ice_campaign_acceptance.gd
  godot --headless --fixed-fps "$fps" --path . --script tools/tests/test_ice_mechanics_acceptance.gd
done
python3 .agents/skills/crear-dinamicas-salto-heroes/scripts/validar_dinamicas.py --actual \
  docs/niveles/world_04_level_0{1,2,3}.json \
  docs/dinamicas/{cresta_doble_trazada_hielo,pasarela_del_nicho_hielo,relevo_de_losas_hielo}.json
```

### Compatibilidad de la colección de 4-1

En el primer candidato, el margen de seguridad del nuevo segundo peldaño excluía la posición anterior del copo x13410/y450; al sustituir ese candidato, el repartidor reasignaba también otras cuatro posiciones sin cambiar los IDs. Ajustar la cota del peldaño de y471 a y474 deja el copo a 24 px del apoyo y evita el rechazo. La comparación de las escenas de base y revisión obtiene **las mismas 74 parejas de ID y posición**, sin lista fija de premios ni cambios en el repartidor. La ruta recoge físicamente el copo original sin volver a instalar el montacargas anterior.

En una copia de prueba se recogieron tres copos con sus sensores en la compilación base: **17/17** verificaciones. Abierto ese perfil en la compilación revisada, los tres siguieron ocultos y sin recuento doble; otros dos se recogieron físicamente y el archivo retuvo 5 copos, sin conceder llaves ni victorias (**22/22**). El ensayo usa un perfil temporal generado para la prueba, nunca una partida de una persona.

Quedan pendientes la primera partida con el público objetivo, el ritmo del combate con la fauna activa en manos de un jugador y la respuesta táctil en un teléfono físico.
