# Bosque Esmeralda · Nudor y Brotecaz

**Escena jugada:** `game/boot/forest_boss.tscn`. Las tres aventuras de exploración, su terreno y sus controles no se han modificado. El combate comparte sus objetos renovables del Bosque, los objetos de colección y los sensores de salto/lanzamiento originales.

### Qué cambia al jugar

- El claro ya no tiene paredes invisibles. En **ambos extremos**, el suelo acaba en un corte de roca y raíces. Una horqueta de madera, a 84 px por debajo, permite regresar con **un solo salto normal**. Como ruta alternativa, salto + arriba agarra la liana que nace en el codo del roble de ese lado; Diego puede trepar y soltarse hacia dentro. Una entrada con solo salto no activa el agarre. Si Diego se pasa también de ella, cae físicamente. Con salud disponible pierde un corazón y vuelve al centro protegido; con el último, reintenta ese mismo grado.
- En la primera aventura Nudor alza las dos raíces y carga contra un árbol. La copa expuesta sigue aceptando un pisotón o un arrojadizo del Bosque. En la segunda, Brotecaz disputa el atajo y hay una segunda rama elástica, con soporte y flexión reales, para elegir altura. En la tercera Nudor alterna el árbol de choque. Tras la caída y la rodada de la última bellota, se extiende una raíz por el suelo y el nudo **regresa al tronco**; la parte plana no daña. Quedarse de pie en su camino cuesta un corazón, pero un salto común lo salva. Al acumular suficiente asistencia se suprime esa combinación, no se regala un golpe al guardián.
- El refuerzo sólo puede ser vencido por el pie desde arriba. Su llamada ocupa la recuperación entre ataques: no congela las físicas ni transforma a Nudor en una diana. La ruta de esquiva también gana sin perder salud. La liana y las dos ramas siguen siendo opcionales.

### Resultado observado

Godot 4.7.2, GL Compatibility de escritorio (Mesa llvmpipe), **con los atlas finales cargados**. Se hicieron ejecuciones separadas con física y avance a 30 y 60 Hz. El piloto de victoria usa exclusivamente movimientos, saltos y señales del juego durante la partida: no escribe posición, vida ni estado del guardián. El caso aislado de arrojadizo recoge el objeto de su puesto y lo lanza con Acción. En los ensayos de borde se prepara el acercamiento en suelo firme; después sólo se usan mandos. El ensayo adverso de raíz sitúa a Diego en su recorrido durante el aviso para aislar el contacto.

| Escala | Victoria y refuerzo | Bordes y raíz | Combates ganados sin perder corazones |
|---|---:|---:|---|
| 1280×720 · 60 Hz | 125/125 | 122/122 | ★ 33,8 s; ★★ 50,4 s; ★★★ 79,6 s |
| 640×360 · 30 Hz | 125/125 | 122/122 | ★ 33,7 s; ★★ 50,2 s; ★★★ 79,8 s |

Los tiempos son **tiempo simulado de una ruta conocida**, no una estimación de duración infantil ni de FPS de un teléfono. En ambas cadencias: 3/4/5 impactos reales sobre Nudor, 1/2/3 llamadas. En ★ y ★★ se esquivaron todas las pasadas; en ★★★ se pisó físicamente uno y se evitaron dos. En ambos extremos y los tres grados se comprobó la diferencia entre salvar el salto, pisar la horqueta y volver, y sobrepasarla con varios o con un solo corazón. Se verificaron también la pérdida de un solo corazón, la conservación de la vida rival después de **ganar** un segmento con un lanzamiento y caer, el reabastecimiento y el retiro del refuerzo, el aviso íntegro antes del siguiente ataque, el regreso opcional por liana desde ambos lados, el suelo de retorno, la protección, la carga/impulso de la horquilla y el último corazón con reintento local.

**Lectura visual:** en la primera captura de revisión, la cámara más abierta dejaba al pie del claro un rectángulo de tierra lisa. Se sustituyó por un talud con estratos del material pintado del Bosque, raíces de sujeción y contorno de colisión congruente; se repitieron capturas y pruebas. [Primer labio](1280/nudor-labio-izquierda.webp) · [Liana de rescate](1280/nudor-liana-izquierda.webp) · [Diego en la horqueta derecha](1280/nudor-horqueta-derecha.webp) · [Raíz que regresa](1280/nudor-v3-raiz-de-retorno.webp) · [Pisotón real sobre Brotecaz](1280/nudor-v3-pisoton.webp).

Las 30 tomas de [1280×720](1280) y [640×360](640) son fotogramas reales de la escena, recodificados a WebP, sin reconstrucciones: labios, horquetas y uso de las lianas de ambos lados y la secuencia llamada → brote → emerge → avisa → sigue → pasa → se retira, más el desenlace por pisotón en otra vuelta. La versión compacta de la prueba de victoria usa mandos espejados; la prueba compacta de bordes alterna también el movimiento reducido. No se declaran como pruebas con niños ni como una medición de rendimiento de Android o Windows físicos.

### Reproducir

Desde el proyecto importado, con `godot` 4.7.2 en PATH. Ejemplo sin superficie gráfica (mismas físicas; no cuenta las comprobaciones de escritura de capturas):

```sh
for hz in 30 60; do
  for test in test_nudor_infantil test_nudor_reto_v3; do
    NUDOR_RATE=$hz godot --headless --path . --fixed-fps "$hz" \
      --script "tools/tests/$test.gd" || exit 1
  done
done
```

Para las pruebas gráficas usar `--rendering-method gl_compatibility --audio-driver Dummy` en lugar de `--headless`, y definir `NUDOR_CAPTURE_DIR` con un directorio escribible. `NUDOR_STILLS_ONLY=1` activa el render sólo al obtener una toma, manteniendo la simulación del juego. En `test_nudor_infantil`, definir además `NUDOR_COMPACT=1` para el caso de 640×360 y mandos zurdos.
