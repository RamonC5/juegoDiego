# Guardianes V3: Manglón, Alisol y Calderón

Se prueban las tres dificultades de cada **arena de guardián**, no se sustituyen las nueve aventuras ni se alteran los coleccionables. Las tres soluciones mantienen el salto y los lanzamientos de objetos temáticos. El recorrido difícil cambia **dónde y cuándo situarse**, no acorta el aviso ni suma marcas al contador.

| Mundo | Decisión jugable que se añadió | Ruta segura y límite |
|---|---|---|
| Pantano | En ★★★, tras el primer golpe, una raíz tira físicamente de un extremo del tronco al acabar el coletazo. El cable y la cesta siguen al mismo eje que soporta los pies. | La raíz seca contigua (x630–734, y525) no rota; se puede lanzar desde ella o rodear por el vado. Sin tirón adicional si la cola realmente quedó atrapada en la cesta. El barro interior tiene fondo. |
| Cielo | Las mangas de tela, atadas a los dos mástiles, anuncian hacia dónde soplará el frente. En ★★★ atravesarlo en vuelo desplaza de lado; contravolar reduce el arrastre. Es desplazamiento con colisión, **no** daño y empujón acumulados; el ave avisa su picado después. | Los pies en el suelo no reciben el arrastre. Los labios y el regreso están fuera del frente. Solo un **salto voluntario hacia tierra desde una repisa** habilita la breve corriente de retorno, que cesa al invertir/soltar el mando. El rescate antiguo solo funciona sobre los dos huecos interiores. |
| Volcán | Tras la primera onda de una pareja en ★★★, el guardián salta a la otra orilla. Se ve el viaje completo antes de la siguiente onda. Su frente alcanza físicamente el pivote del puente y se puede cruzar por los estribos en lugar de subirse al tablero. | La nueva onda no existe en vuelo. Reintentar una apertura fallida no repite el traslado. En un cauce, Diego vuelve a la última isla que pisó; el magma y el borde exterior usan un único árbitro de pérdida. La jaula de Tuti usa su descenso, apertura y celebración originales. |

## Evidencia reproducible

Godot **4.7.2**, tasa física y simulación emparejadas a **30 y 60 Hz**. En visual se usó GL Compatibility / Mesa llvmpipe con presentación a petición; no representa FPS en dispositivo. Táctil normal en la pasada de 1280×720 y teclas, movimiento reducido y ajuste de mando espejo en la de 640×360. La pasada compacta no es una prueba de interacción humana con un móvil físico.

- `tools/tests/test_jefes_infantiles_678.gd`: cada grado se juega desde la entrada hasta la victoria con el controlador. Sin escribir posición, salud ni vulnerabilidad del jefe o del jugador para ganar. Se comprueba aviso/apertura/reacción, salud enlazada al HUD, un solo segmento por golpe, primera apertura fallida en ★, ayuda, regreso de Tuti, comparación de los dos caminos de aproximación y aparición de al menos un ayudante después de un acierto. En ★★★ se comprueba que Diego **llega a pisar la otra orilla** en Volcán, no solo que Calderón cambia de coordenada.
- `tools/tests/test_reto_tardios_lanzamiento_v3.gd`: recorrido alternativo: recoger el suministro, atacar el cierre con **Acción** y el proyectil real; después, completar la batalla por pisotón. La comprobación exige la señal de contacto del objeto y la pérdida de exactamente un segmento, no basta simular que se pulsó el botón. El lado derecho de la forja permite otro ángulo tras la inclinación del caldero.
- `tools/tests/test_reto_tardios_v3.gd`: casos físicos **aislados** (no vídeos de una victoria): cara del tronco/cota de la raíz, desplazamiento de ráfaga en ambos sentidos, desvío terrestre y salida manual del aire, caída exterior que no recibe el rescate interior, apoyos y onda de Calderón. Incluye impacto lateral real previo al ingreso en un canal: un solo corazón, un solo rescate y mismos segmentos del guardián.
- `tools/tests/test_calderon_forge_v2.gd`: se mantienen las pruebas previas de cauces, balcón interior, regreso a la isla de origen, movimiento del puente y liberación de Tuti. **17/17** por cadencia.
- [Capturas reales de los escenarios](capturas/). Se conservaron las dos resoluciones, sin componer personajes encima ni sustituir la escena por una lámina de diseño.

### Resultados (31/12/2026)

| Ensayo | 30 Hz | 60 Hz |
|---|---:|---:|
| Nueve victorias por controles, 3/4/5 segmentos y presencia del refuerzo con textura | 144/144 | 144/144 |
| Nueve victorias partiendo del lanzamiento básico (tres grados por tres mundos) | 27/27 | 27/27 |
| Física aislada, rama de retorno, bajo puente y golpe→magma | 25/25 | 25/25 |
| Regresión Pantano/Cielo anterior con rescate interior | 36/36 | 36/36 |
| Regresión anterior de la forja/jaula | 17/17 | 17/17 |

Son **36 victorias** entre las dos rutas y las dos cadencias, sin contar como nuevas las repeticiones gráficas. En la matriz final, el piloto sin objetos completó ★★★ en 39,0/39,0 s (Pantano), 38,7/38,4 s (Cielo) y 56,3/56,0 s (Volcán) a 30/60, respectivamente. Ese piloto de la última forja terminó con un corazón a ambas frecuencias: existe riesgo real. No son datos de dificultad infantil ni de rendimiento de un móvil.

La pasada GL completa registró 168/168 por cadencia. La revisión de imagen detectó que un candidato de entrada de Raizón quedaba bajo la terraza del mangle: se movieron las bocas a terreno despejado y se reservó altura sobre el dorso. Se repitieron los tres grados de Manglón (53/53 por cadencia en GL) y las batallas ★★★ de Cielo/Volcán. Se conservan 14 imágenes finales sin retoque: tronco cargado, señal de viento, frente lateral, cambio de orilla y refuerzos en suelo según escena y tamaño. La cámara de Godot muestra las decisiones en el lugar y la pose donde se producen.

### Cómo repetir

Desde el checkout importado (`GODOT` apunta al binario 4.7.2):

```sh
for hz in 30 60; do
  "$GODOT" --headless --path . --fixed-fps "$hz" \
    --script res://tools/tests/test_jefes_infantiles_678.gd -- --ticks="$hz"
  "$GODOT" --headless --path . --fixed-fps "$hz" \
    --script res://tools/tests/test_reto_tardios_v3.gd -- --ticks="$hz"
  for tier in 1 2 3; do
    "$GODOT" --headless --path . --fixed-fps "$hz" \
      --script res://tools/tests/test_reto_tardios_lanzamiento_v3.gd -- --ticks="$hz" --tier="$tier"
  done
done
```

Para las capturas, sustituir `--headless` por una pantalla GL real/virtual y añadir al ensayo de victorias `--manual-render --capture-dir=<ruta>` después de `--` junto a la cadencia deseada (y `--disable-render-loop` antes de `--script` si se quiere renderizar únicamente evidencias). Con `--compact --keys` se reproduce el tamaño menor y control por teclado. No se ha sustituido la prueba pendiente con Ramón o niños por una simulación.
