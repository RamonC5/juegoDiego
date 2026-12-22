# Pantano · momentos jugables de las tres aventuras

Capturas de las escenas de juego reales, versión del código `a4ce70a7ad6ec305909b03b8c25b0775a5016413` (Godot 4.7.2, Compatibility, 1280×720, llvmpipe). Se preparó el inicio de cada demostración sobre tierra firme, delante de su canal; desde ese instante no se colocó a Diego ni se modificaron velocidades, colisiones, enemigos, relojes de agua o compuertas. Los desplazamientos y saltos usan la entrada de juego normal. HUD y fauna permanecen activos, las ocho capturas conservan tres vidas e invulnerabilidad cero. No son maquetas ni una prueba humana en un teléfono.

Reproducir con pantalla Compatibility disponible:

```bash
godot --path . --rendering-method gl_compatibility --resolution 1280x720 --fixed-fps 60 --script tools/tests/capture_swamp_route_moments.gd -- /ruta/a/capturas
```

El ensayo valida el momento físico antes de cada captura; `PANTANO_CAPTURE_PHASE=1|2|3` permite repetir solo una aventura. Los PNG originales se convierten a WebP de calidad 90 sin cambiar su tamaño. Los ensayos continuos se ejecutan por separado desde el nacimiento de Diego con `test_swamp_journey_routes.gd` y `test_swamp_full_fauna.gd`.

## 6-1 · Aprender el peso y conquistar la llave

Proa cargada: Diego hace acelerar el tronco hasta el amarre. Estela, cuerda y cubierta se mueven con el apoyo físico.

![Balsa en proa llegando al amarre](recorridos/6-1-tronco-acelerado-al-amarre.webp)

Atraca saltando a la raíz auténtica; desde allí llega a la escalera ya existente de la segunda llave. Conserva su plaza original, no aparece otra llave.

![Pie sobre la raíz de desembarco](recorridos/6-1-pie-en-raiz-antes-de-llave.webp)

El ascenso termina con la segunda llave recogida. En este inicio focal no se obtuvo la primera, por eso el HUD indica 1/3; no se ha abierto la salida ni simulado la victoria.

![Segunda llave recogida tras subir desde el tronco](recorridos/6-1-segunda-llave-conquistada.webp)

## 6-2 · Decidir ante la marea

Diego embarca en pleamar y espera sobre la misma cubierta hasta el descenso natural. En bajamar aparecen raíces transitables y una alternativa superior permanece a la vista.

![Descenso del agua bajo la balsa](recorridos/6-2-la-marea-baja-balsa-real.webp)

Diego sale de la balsa con apoyo real del pie sobre la raíz del vado. El Lodolapo emerge tras burbujas de aviso; todavía hay tiempo para esquivarlo.

![Depredador emergiendo en la bajamar](recorridos/6-2-vado-burbujea-depredador-emerge.webp)

## 6-3 · Elegir, agacharse y dominar el raudal

Manteniendo el peso y la orden de agacharse sobre el centro de la cubierta se carga el contrapeso y se abre la compuerta del cauce rápido.

![Diego cargando el contrapeso desde la cubierta](recorridos/6-3-contrapeso-abre-compuerta.webp)

Al acercarse de pie a la rama sólida, el tronco reduce su velocidad. El desafío se anuncia y da tiempo para ajustar la postura.

![Frenada antes del techo de raíces](recorridos/6-3-freno-frente-a-rama-baja.webp)

Diego sigue viajando con contacto físico y agachado; el techo le impide ponerse de pie hasta despejarlo. La alternativa de remanso sobre raíces firmes se verifica en el ensayo de recorridos continuos.

![Paso agachado bajo la colisión auténtica](recorridos/6-3-por-debajo-real-agachado.webp)
