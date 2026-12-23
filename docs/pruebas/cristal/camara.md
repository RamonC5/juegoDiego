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

## 23-12-2026 · Corrección de continuidad tras incorporar las tres aventuras a main

Base exacta `976f038`. El salto de cámara se reprodujo también sin
cambiar la dirección horizontal ni detener los mandos. En el viaje
renderizado anterior (23.132 fotogramas, 640×360, pulgar mantenido, fauna
viva), había 202 correcciones de más de 25 px verticales por fotograma
sin discontinuidad del actor: 36 en 5-1, 49 en 5-2 y 117 en 5-3. Por
ejemplo, al dejar una cornisa de 5-3 en x≈8374, Diego descendía 4,11 px
pero el centro vertical pasaba de 127,99 a 324,00: +196,01 px en una
muestra, y después permanecía fijo mientras Diego seguía cayendo.
No se observó inversión horizontal ni detención horizontal interior
mientras el cuerpo avanzaba en aquel registro.

`crystal_camera_preview.gd` suavizaba un desplazamiento relativo,
pero luego lo recortaba **también** contra los intervalos instantáneos
del rayo de suelo y la figura de resonancia. Una recepción que entraba
en el rayo al descender unos pocos píxeles imponía el nuevo destino sin
transición. La cámara podía quedar retenida allí mientras el actor
descendía. El actor, sus mandos y su física seguían funcionando.
Entre los 14.445 fotogramas en marcha de la antigua traza GL (sin pausa,
velocidad horizontal >100; movimiento vertical de actor <35 px por
muestra), 172 de esos saltos tuvieron mediana/p95 de tiempo real entre
fotogramas 13,65/31,07 ms, frente a 14,31/35,93 ms en el resto. Ese
muestreo de escritorio con cadencia fija no muestra que dichos saltos
coincidan con una sobrecarga; no descarta problemas de rendimiento en
un teléfono físico.

**Corrección exclusivamente en las tres Cuevas**: los apoyos y glifos
siguen proponiendo el destino del encuadre, pero no son ya límites
instantáneos del centro. El desplazamiento relativo converge con
amortiguación exponencial, límite de 530 px/s (360 en movimiento
reducido) y contramovimiento máximo del 65% del descenso físico;
los límites duros se reservan al cuerpo de Diego y al HUD. El rayo
adelantado consulta una recepción física hasta 330 px abajo para
anticipar las cornisas de 255 px, sin ampliar el rayo que confirma
el suelo bajo los pies (250 px). No se crea superficie ficticia, no
se desplaza a Diego y no se cambia el zoom por resolver un mecanismo.

El cálculo horizontal conserva la anticipación histórica y la
amortiguación de giro; los límites de Cristal usan el semiancho **real**
del campo tras el zoom (571,43 px en 640×360). Se elimina el vistazo que
acabaría contra un borde y la actualización provisional del centro
antes del encuadre definitivo. Lienzo y fondo leen el único centro
efectivo final. No cambia ninguna otra aventura, jefe, física,
UI, recurso de nivel, sprite, premio, habilidad o entrada.

### Reproducción A/B en las tres escenas reales

`test_crystal_camera_continuity.gd` prepara una cornisa física a
y=345 en x=19760 (5-1), 21645 (5-2) y 8215 (5-3); la fauna se aísla
**solo en la sonda de cámara** para que el combate no altere las
medidas. A continuación usa los eventos táctiles clásicos reales:
avance, descenso de más de 100 px hasta la recepción inferior, cambio
de sentido y salto sostenido. Cada cadencia: 3 fases × 2 tamaños
(1280×720, 640×360) × 2 modos (normal, espejo con movimiento reducido).
Un total de 3.024 muestras de entradas idénticas registradas en los
pares A/B (1.008 a30; 2.016 a60): posición X/Y y velocidad X/Y del actor
idénticas, máxima diferencia **0,000** en las cuatro columnas.

| Medición (máximo de las 12 maniobras) | Main @30 | Candidata @30 | Main @60 | Candidata @60 |
|---|---:|---:|---:|---:|
| Corrección vertical relativa al actor (px/muestra) | 188,69 | 21,24 | 192,00 | 10,86 |
| Movimiento vertical del centro en pantalla (px/muestra) | 167,32 | 21,29 | 167,32 | 10,89 |
| Retención vertical consecutiva (fotogramas con actor moviéndose >2px, centro <0,15px) | 8 | 1 | 16 | 1 |
| Corrección horizontal relativa al actor (px/muestra) | 17,82 | 17,82 | 8,99 | 8,99 |

La retención de hasta 0,267 s disminuye a una sola muestra (0,033 s
o 0,017 s). No se oculta la silueta y no se altera el gesto en ningún
caso. El desembarco inferior aparece antes de que el actor descienda
80 px, y la recepción incluso puede estar visible antes de dejar
la cornisa. Se conserva el encuadre de puentes, geoda y huecos reales.

La primera prueba focal daba **60/84 a30 y 63/84 a60** en main,
y **84/84** a cada cadencia tras corregirlo. Se amplió después,
sin suavizar los límites de aceptación, a 15 comprobaciones por
combinación: además de la continuidad se exige recepción visible,
pausa durante un salto real, reanudar, farol activado mediante el
cuerpo, reaparición de etapa con la señal de bioma, borde físico
y cambio de tamaño en la misma escena. En el fichero final, main alcanza **144/180 a30 y 147/180 a60**
(las 12 correcciones verticales, 12/9 retenciones, seis bordes y
seis cambios de tamaño fallan). Resultado de candidata: **180/180
a30 y 180/180 a60**, sin errores de script/motor. La suite
se incorpora al paso genérico de regresión de cámara en CI Linux y
Windows.

### Regresiones y evidencia gráfica

| Suite del repositorio | @30 | @60 |
|---|---:|---:|
| test_crystal_camera_v2 (3 fases, 3 tamaños, normal/espejo/teclado, salto, geoda y pausa) | 468/468 | 468/468 |
| test_camera_reversal (otros mundos y cámara compartida) | 134/134 | 134/134 |
| test_crystal_echo_waves (7 fosos, ondas/pulsos y vuelta) | 204/204 | 204/204 |
| test_crystal_bridge_recovery (rescate y retorno) | 70/70 | 70/70 |
| test_crystal_visual_contract (arte y geometría visible) | 154/154 | 154/154 |
| Ruta completa táctil con fauna viva (pulgar mantenido 8 ticks, espejo y 640 a30; normal a60) | 145/145 | 142/142 |

Las rutas completas llegan a las tres metas, verifican guardado y
acceden a Amatista desde el catálogo sin simular victoria. No se
modifican las máscaras, no se añaden inmunidades ni se restauran
corazones para superar la prueba; se conserva un golpe natural en
la última aventura de la ruta espejo a30. Las pruebas se ejecutaron
con perfiles de datos temporales separados, Godot 4.7.2.

[Comparativa renderizada de 5-3 antes, al inicio y durante la caída](camara/continuidad-descenso-comparativa.webp)
en el lienzo real 640×360, Compatibility llvmpipe, mismas posiciones
de Diego y entradas. En esa maniobra, las dos aserciones de continuidad
fallan en main (6/8), y pasan en candidata (8/8); se aprecia que el
suelo inferior entra progresivamente en lugar de desplazar la imagen
de golpe. El aviso del driver sobre VSync no cambia la comparación.
Son capturas de la escena, no recreaciones de arte.

```bash
for fps in 30 60; do
  export XDG_DATA_HOME="$(mktemp -d)"
  CRYSTAL_CONTINUITY_RATE="$fps" godot --headless --audio-driver Dummy \
    --fixed-fps "$fps" --path . --script tools/tests/test_crystal_camera_continuity.gd
done
```

Para registrar la traza, establecer `CRYSTAL_CONTINUITY_CSV` a una ruta
absoluta. Foco de la comparativa GL: `CRYSTAL_CAMERA_PHASE=3`,
`CRYSTAL_CAMERA_HEIGHT=360`, `CRYSTAL_CAMERA_MODE=normal` y
`CRYSTAL_CONTINUITY_CAPTURES` a un directorio absoluto, con renderer
Compatibility. Ese modo captura la maniobra y omite la parte posterior
de pausa/resize. La prueba mide continuidad y encuadre, no FPS de
hardware. Pendiente APK/CI del commit publicado y prueba en móvil
físico para confirmar que coincide con el síntoma percibido allí.
