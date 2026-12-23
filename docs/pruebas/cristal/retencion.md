# Retención, transiciones y rendimiento · Cristal

## Salida real mientras las ondas están activas

`test_crystal_active_switches.gd` crea un perfil temporal vacío (rechaza
cualquier perfil anterior), escribe una victoria histórica aislada y usa
los botones reales de mapa, selector, pausa y mapa de nuevo, alternando
las tres aventuras. Se focaliza inicialmente una placa o la geoda
opcional, pero la activación requiere contacto de suelo, no una llamada
privada. Se retira el contacto de fauna para medir la escena; las rutas
vivas prueban fauna sin cambiar las máscaras. En compacto se desplaza la
columna del selector antes de pulsar la tarjeta. No se destruye la escena
desde el arnés ni se drena audio antes del cambio normal de mapa.

En cada vuelta se comprueban llaves no regaladas, pausa de pulso y cuerpos,
`WeakRef` de escena/Diego/colisiones liberados, número de nodos estable,
bytes de guardado intactos y liberación del atlas exclusivo del mundo.

A/B con 1200×540 GL Compatibility (llvmpipe), `--fixed-fps 30`:

| Árbol | 8 cambios activos | Nodos mapa | Huérfanos | Texturas mapa final (MiB) | Vídeo mapa final (MiB) |
|---|---:|---:|---:|---:|---:|
| Base `3a6d527` | 126/126 | 52 | 0 | 260,222 | 268,934 |
| Intermedio `2e138be` | 126/126 | 52 | 0 | 266,972 | 275,684 |
| Candidato `2f54e83`, árbol game `2c602a1` | 134/134 | 52 | 0 | 260,222 | 268,934 |

El intermedio retenía **6,75 MiB** exactamente (atlas `world5.webp` RGBA
con mipmaps), aunque no acumulaba nodos. Localizado el `preload` estático en
`crystal_route_art.gd`; se pasó a carga vinculada exclusivamente al grupo de
dibujo de Cristal, sin cambiar la pintura. El test final comprueba que
`ResourceLoader.has_cached(...)` es falso en cada vuelta. La primera entrada
fría puede calentar recursos comunes: se compara después de cada salida,
no la cifra inicial como si fuera memoria de la fase. En el candidato
final, texturas tras vuelta1–8: 260,305 / 260,222 / 260,222 / 260,222 /
260,222 / 260,222 / 260,222 / 260,222 MiB; mismo cierre de textura y VRAM que
la base. Memoria estática final 82,356 frente a 79,819 MiB (nuevos scripts y
datos); no se declara una reducción universal de memoria.

En 640×360 headless, 134/134 a30 y 134/134 a60, idéntica liberación e IDs.
La misma pasada final con GL 640×360 obtuvo 134/134, mapa52 nodos, cero
huérfanos y atlas liberado en todas las vueltas; después de la primera
entrada se estabilizan texturas de mapa en 256,869 MiB y vídeo 265,581
MiB al final (no comparar estas cifras con el tamaño1200).
Los contadores de textura/video headless son 0; sólo el ensayo GL aporta
miB de render. Las pruebas no miden FPS en dispositivo físico.

```
for fps in 30 60; do
  export XDG_DATA_HOME="$(mktemp -d)"
  CRYSTAL_SWITCH_PROFILE_ROOT="$XDG_DATA_HOME" CRYSTAL_SWITCH_HEIGHT=360 \
    godot --headless --audio-driver Dummy --path . --fixed-fps "$fps" \
      --script tools/tests/test_crystal_active_switches.gd
done
```

Para reproducir GL, usar perfil nuevo, `CRYSTAL_SWITCH_HEIGHT=540`,
`LIBGL_ALWAYS_SOFTWARE=1`, `xvfb-run -a godot --rendering-method gl_compatibility
--audio-driver Dummy --fixed-fps 30 --path . --script ...`.

## Regresiones y límites

En el intermedio `2e138be` se detectaron expectativas heredadas en dos
conductores, que exigían las dos gemas comunes precisamente encima del premio
especial alto de 5-3. La separación deliberada de tres IDs conserva su
persistencia; se actualizaron los conductores para exigir el cristal histórico
alto por contacto real y los dos comunes en sus posiciones actuales, también
por contacto. No se suprimió comprobación ni se relajó alcanzabilidad.

`test_route_choices.gd` a30 reproduce 218 comprobaciones/2 fallos de
2-3 Coral exactamente en base `3a6d527` y candidato `2e138be` (salto/traslado
sobre balsa); no se cambia otro mundo. El ensayo 60 de CI es el contractual;
no se presenta la pasada 30 como verde. El diagnóstico de baseline previo
recogió también el destello de 5-1 medido después de caducar: el nuevo test
lo mide en el contacto real, no al frenar tarde en el conductor.

Segunda comparación de regresiones históricas `--fixed-fps 30` en el árbol
final: `test_fauna_combat` 151 comprobaciones, 28 fallos **idénticos línea por
línea** en base y candidata (ensayo histórico ajustado a 60). A60, 207/207.
`test_fauna_entrances` a30: base 383/389, candidata 384/389; desaparece el
fallo de 5-2 y quedan los cinco preexistentes de Bosque/Volcán, idénticos.
A60, 389/389; `test_biome_fauna` 6457/6457 y `test_enemy_encounters`
333/333 a ambas cadencias. `test_route_choices` a60 218/218. No se modifican
los fallos anteriores ajenos a Cristal ni se ocultan como si pasaran.
