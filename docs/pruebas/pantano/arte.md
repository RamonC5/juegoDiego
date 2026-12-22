# Pantano de Raíces · dirección visual y presupuesto de dibujo

## Revisión inicial y reglas

Base auditada: `d51c74f7b87c44179d32bb4a8e9e74c7994a12ff`. Se contrastó con `AGENTS.md`, `docs/PROMPT_REMASTER_DEFINITIVA.md`, `docs/REMASTER.md`, `docs/remaster/escenarios.md`, `docs/remaster/mecanismos.md` y la especificación 06. El problema no era solo la paleta: proas, puentes y falsas repisas decorativas tenían el mismo contraste que la pasarela física; el agua era un relleno plano; las balsas tenían apariencia de tabla y la marea cambiaba la colisión sin una lectura clara de su cota.

Se conserva el rastro raster original 0.45 y no se modifica la ilustración del jefe Manglón. No se generaron nuevas imágenes por la limitación del servicio de generación disponible en la sesión (cuota agotada); no se introducen imágenes de terceros ni se rebaja la resolución de los atlas del juego.

### Composición

| Aventura | Identidad y luz | Lectura jugable |
| --- | --- | --- |
| 6-1 | Amanecer jade y ámbar; palafitos diminutos en la bruma y mangles abiertos. | Troncos cilíndricos, cinchas, nudo y poste visibles; el brillo superior coincide con la cubierta real. |
| 6-2 | Bruma de marea azul verdosa; pecio distante entre las raíces, no en la ruta. | Raíces altas pintadas del propio mangle con apoyos conectados al agua; sedimento veteado que se descubre según la cota, amarre local y agua en dos estados. |
| 6-3 | Manglar del raudal más cerrado y cálido; atalaya remota y mayor densidad de raíces. | Rama baja con espesor y contrapeso/polea enlazados a su anclaje, no barra suspendida; agua, refugios y estela siguen la cota del cauce elegido. |

Tres bandas de parallax ya existentes, con bruma por profundidad y variantes de espaciamiento, escala y motivos. Los hitos arquitectónicos quedan en la banda remota con menos contraste y escala, nunca reciben colisiones. El plano de los pies usa el perfil real del apoyo. Se conserva la relación de aspecto de las láminas de panorama, y los materiales se recortan y modelan localmente, sin deformar ilustraciones de personajes. No hay un carril dorado que atraviese la escena: la cuerda del amarre sólo se dibuja si ambos extremos están dentro de una distancia física plausible, y el trazado de agua no simula un soporte.

Las ondas y reflejos se dibujan como mallas agrupadas con textura original, las raíces se funden con el agua y el barro con gradación de alfa (sin recuadros del atlas). Las ondas decorativas no marcan el estado jugable: la cota, la estela asociada a la velocidad y los avisos conservan su información con movimiento reducido y pausa. Se revisó lectura en escala de grises y encuadres compactos; no se atribuye a ello una auditoría de todas las deficiencias visuales.

## Reproducción de la prueba de presentación

Desde el checkout con Godot 4.7.2:

```bash
GODOT=/ruta/a/Godot_v4.7.2-stable_linux.x86_64
"$GODOT" --headless --path . --editor --import --quit
for fps in 30 60; do
  "$GODOT" --headless --audio-driver Dummy --path . --fixed-fps "$fps" \
    --script tools/tests/test_swamp_presentation.gd
done
# En un servidor X11 virtual o sesión gráfica: GL Compatibility, no headless
"$GODOT" --audio-driver Dummy --path . --rendering-method gl_compatibility \
  --fixed-fps 60 --script tools/tests/capture_swamp_art.gd -- /tmp/pantano-arte
"$GODOT" --audio-driver Dummy --path . --rendering-method gl_compatibility \
  --fixed-fps 60 --script tools/tests/profile_swamp_art_assets.gd
```

La captura carga las escenas reales de campaña, prepara a Diego junto al mecanismo y permite actuar a la física, cámara y fauna; no es una partida completa ni una simulación de dedo humano. Las capturas del recorrido con controles y fauna se documentan aparte. El test de presentación comprueba el perfil interpolado de agua, identidad de fase, las tres capas ilustradas, la cobertura de extremos de cámara, reposo de adornos y correspondencia gráfica/colisión, además de la exclusión del jefe y de fondos ajenos. El script de captura mide columnas coloreadas de cuerda en la zona superior: un cabo espurio detectado en la primera revisión se extendía hasta 1280 columnas; un amarre real no atraviesa el cielo.

## Recursos y salida de escena

GL Compatibility (Mesa llvmpipe), recorrido de instanciación y liberación W1 → W5 → W7 → W6 → W6 → W1 → W5 → W7. Medición base d51c74f y candidato con carga perezosa `8215fe8`, antes de cambios de cámara compacta. Cada salida volvió a 2 nodos en el test y 0 huérfanos. El atlas `world6.webp` fue recurso activo durante W6 y dejó de estar en caché al liberar cada una de sus escenas. El atlas de mecanismos compartido ya estaba en memoria en la base. No se añade ni retiene un preload raster específico del manglar en los otros mundos.

| MiB de textura (primer acceso) | Base | Candidato |
| --- | ---: | ---: |
| W1 | 254,95 | 248,95 |
| W5 | 249,21 | 249,21 |
| W7 | 255,37 | 255,37 |
| W6 | 249,26 | 249,26 |

Tras volver de Pantano, W1/W5/W7 repiten 255,03/249,34/255,37 MiB respectivamente en ambos árboles. Tras liberar cualquiera de ellos se estabiliza en 236,81 MiB. El perfil no es prueba de memoria de proceso en Android; muestra los monitores y caché del motor en esta ejecución real. Las cifras no deben extrapolarse a otros dispositivos.

## Resultado en pantalla y rendimiento observado

Capturas y presentación verificadas en `a4ce70a7ad6ec305909b03b8c25b0775a5016413` (árbol integrado durante el cierre, antes de la última sincronización de consulta de cota). Presentación: **58/58** a 30 y 60. En ventana GL Compatibility: **24 capturas, 0 errores de captura ni cabos largos anómalos**. Todos los encuadres con 3 vidas; la prueba no modifica salud o fauna. Se inspeccionaron las diferencias, el escalonado de raíces, los puntos de contacto, el agua y las formas aun sin color. 1200×540 conserva lectura del personaje y la acción. En 640×360 se observa que el aviso genérico de colección durante los primeros segundos puede tapar el torso de Diego; la colocación focalizada de la captura antes de caducar ese aviso permite reproducirlo. La barra principal y los controles permanecen presentes. No se confunde este resultado con una prueba de todos los avisos UI.

Comparación de medianas de draw calls de Godot (32 cuadros renderizados por momento, a 1280×720 y 1200×540, software llvmpipe). Se repite la entrada al encuentro y cámara disponible; la geometría y encuadre pueden variar por el cambio jugable. La reducción viene de eliminar guías y ornamentos que confundían, limitar cabos espurios a sus extremos y agrupar en una malla los anillos, cuerdas, reflejos y texturas de cada mecanismo. Los cruces nuevos de marea tienen más apoyos reales, por lo que su coste no es idéntico al de una superficie plana.

| Momento | Base 1280×720 | Nuevo 1280×720 | Base 1200×540 | Nuevo 1200×540 | Nuevo 640×360 |
| --- | ---: | ---: | ---: | ---: | ---: |
| 6-1 orilla | 279 | 179 | 276 | 178 | 115 |
| 6-1 balsa | 303 | 198 | 299 | 195 | 169 |
| 6-2 orilla | 263 | 169 | 260 | 168 | 111 |
| 6-2 balsa | 295 | 196 | 292 | 194 | 162 |
| 6-2 pleamar | 111 | 133 | 111 | 132 | 119 |
| 6-2 bajamar | 146 | 149 | 146 | 148 | 135 |
| 6-3 orilla | 386 | 182 | 386 | 181 | 172 |
| 6-3 balsa | 386 | 176 | 386 | 175 | 175 |

Memoria de textura comparable a ambas resoluciones: 249,17/249,13 MiB en 1280×720 y 247,29 MiB en 1200×540. A 640×360 se registran 244,44 MiB. P95 real medido por cuadro (sin usar el reloj fijo como tiempo) osciló entre 22,58 y 67,09 ms en las capturas anchas finales y entre 23,43 y 91,30 ms en las compactas, mientras se ejecutaban otros ensayos en un ordenador compartido. **No acredita 60 FPS en hardware Android**, ni se usa para inferir mejoras de tiempo de GPU; el recuento de draw calls y la liberación de recursos son medidas directas del render/local. Android emulado y Windows se validan en los workflows, un teléfono físico queda pendiente.

La presentación de Cielo (42/42), identidad de biomas (145/145) y dibujo retenido (11/11) se verificaron durante integración del acabado antes del cierre final. No se cambian personajes, enemigos finales, selector, inventario ni física de otros mundos desde esta parte del trabajo.

### Evidencia

Izquierda: base d51c74f. Derecha: candidato a4ce70a. De arriba abajo: balsa del aprendizaje, ventana de bajamar y canal de doble cota/contrapeso. Son encuadres equivalentes del ensayo, no composiciones de marketing.

![Comparación antes y después](arte/antes-despues.webp)

Encuadres 1200×540 de la pleamar, bajamar y canal de 6-3, color y escala de grises. El canto de cada soporte distingue madera, raíces y agua sin depender solo del color.

![Lectura móvil y escala de grises](arte/movil-y-gris.webp)

640×360 con aviso inicial de colección todavía activo (hallazgo de la inspección, no ocultado):

![Aviso compacto a revisar](arte/640-lectura-y-aviso.webp)

**Corrección de cierre:** la incidencia de 640×360 observada arriba se corrigió en `e27f77e`: el mismo texto conserva su lectura en banda lateral al lado opuesto de Diego, solo en lienzo de altura inferior a 440. Las imágenes de abajo proceden de una nueva ejecución GL en el árbol equivalente del auditor `a48b3bb`. Pruebas de cámara 33/33 con capturas y redimensionado/pausa 40/40 en GL; en headless 30/30 cámara pequeña y 36/36 redimensionado a ambas cadencias.

![Aviso lateral corregido](arte/640-aviso-lateral.webp)

![Pausa legible en ventana pequeña](arte/640-pausa.webp)
