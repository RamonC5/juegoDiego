# Lectura de apoyos y figuras en móvil y tablet · Cristal

## Diagnóstico medido y solución

La base `3a6d527` usaba el encuadre y−240 sin compensación para lienzo
640×360. La prueba focal prepara un banco firme de la escena, y después
usa arrastre/pulsación real o teclado para el salto y la inversión. La base
obtuvo 54/108 comprobaciones a 30 y 54/108 a 60 en 640×360: los nueve
saltos de cada cadencia perdieron el suelo y el cuerpo de referencia. Se
conservaron las medidas de ápice y desplazamiento, no se cambió la física.

La nueva composición solo está en `game/boot/campaign/world_05/level_0*.tscn`.
La escala es fija para cada altura de lienzo (1, 0,88 y 0,56 en 720/540/360),
sin zoom al resolver placas. El centro vertical aplica límites de pies,
cabeza, HUD, apoyo y figura próxima; el amortiguador horizontal compartido
sigue el desplazamiento físico. Se consultan rayos contra cuerpo de terreno
real; el algoritmo no crea piso en una zona vacía. La cámara no cambia
colisiones, velocidad, input o salud. En 640×360 los contadores se compactan
sin reducir el blanco de toque de pausa; el aviso de colección es pasivo y
se dispone lejos de las señales. Colección conserva sus entradas en HUD y pausa.
La pista textual aparece en pausa, no sobre el escenario, y no exige sonido.

En la primera implementación, 324/324 a cada cadencia en 27 combinaciones
(3 fases × 3 lienzos × normal/espejo/teclado). En `2e138be` se amplía la
prueba a hueco real, doble salto, figura/cue próxima, aviso no interactivo
compacto y pausa. 414/414 a30, con comprobación explícita de acción/salto
fuera de la figura y de 4 muestras de hueco real sin falsa superficie.
La prueba de ruta viva complementaria conserva fauna y máscaras, no esta
medición focal de presentación. Sobre el árbol final `game/ = 2c602a1`,
se comprueba también la partitura de figuras completa (sus cuatro
esquinas, no sólo el centro seleccionado) y el recorte de atlas. Matriz
final **468/468 a30 y 468/468 a60**, 936/936 sin errores.

## Paneles preliminares

La misma escena y los mismos puntos de prueba, 640×360, renderer
Compatibility llvmpipe. No fijar la cámara de ambos árboles: precisamente
se contrasta el encuadre. Ambos focos tienen posición/entrada equivalentes;
los paneles son anteriores al cambio de mecanismos y no acreditan el arte
final. Base 18/36; primera cámara 36/36 en render.

- [5-1](camara/5-1-camara-preliminar.webp)
- [5-2](camara/5-2-camara-preliminar.webp)
- [5-3](camara/5-3-camara-preliminar.webp)

Al ver el nuevo encuadre se detectó una calzada de la ilustración del menú
pintada al fondo del foso: parecía apoyo sin colisión. Se recorta únicamente
el AtlasTexture de las tres Cuevas por debajo de la bóveda y el lago (66,5%
de la altura del raster), sin tocar el atlas original ni el mapa, Amatista o
los otros siete mundos. El terreno físico sí representa las orillas. [Antes/después](camara/foso-sin-pavimento-falso.webp) en el mismo foso, pie (35813.43, 599.9338), cámara (35967.04, 381.3624), salud 3/3, 640×360. La escena real posterior obtuvo 49/49 comprobaciones y 8 capturas.

## Reproducción

```
for fps in 30 60; do
  godot --headless --audio-driver Dummy --fixed-fps "$fps" --path . \
    --script tools/tests/test_crystal_camera_v2.gd
done
```

Para focalizar usar `CRYSTAL_CAMERA_HEIGHT=360`, `CRYSTAL_CAMERA_MODE=espejo` o
`CRYSTAL_CAMERA_PHASE=2`. `CRYSTAL_CAMERA_CAPTURES` absoluto guarda captura con
el renderer gráfico. El test no mide FPS físico ni juega una fase completa.
