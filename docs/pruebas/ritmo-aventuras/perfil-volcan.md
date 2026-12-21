# Volcán focal: marcha y dos respiraderos en reloj real

Los tres pases conservan el runtime. Intervalos reales entre cuadros de render Godot Compatibility, no móviles ni 30/60 de física. Se compara el tramo en marcha de suelo compartido, y la orilla quieta visible antes del cruce. Las variantes de terreno, modo y horarios de 8-3 NO son cámara interna equivalente. El refugio nuevo solo puede evaluarse en la candidata; no se le asigna delta frente a referencia inexistente.

## 8-1: misma marcha a 1280×720

| Pase | x inicio→fin (mediana) | Cuadros totales | p95 mediana ms (rango) | FPS medias mediana | Drawcalls medias mediana | s simulados mediana |
|--|--:|--:|--:|--:|--:|--:|
| A1 | 14730→14870 | 238 | 30.85 (27.98–31.63) | 40.31 | 265.3 | 1.97 |
| B | 14730→14870 | 226 | 32.48 (30.81–48.78) | 39.35 | 229.6 | 1.97 |
| A2 | 14730→14870 | 243 | 30.50 (27.07–32.56) | 41.44 | 265.4 | 1.97 |

## 8-3: dos ciclos quietos desde misma orilla a 960×540

| Pase | Modo | Boquillas x (@salida s) | Vueltas | Cuadros | p50/p95 total ms |
|--|--:|--:|--:|--:|--:|
| A1 | 0 | 4525 (@3.58) | 2 | 581 | 16.54/22.79 |
| B | 2 | 4285 (@2.55), 4538 (@4.95) | 2 | 738 | 16.40/22.15 |
| A2 | 0 | 4525 (@3.58) | 2 | 544 | 17.20/24.11 |

## 8-3: B desde el refugio pisado, muestra por estado local, sin base comparable

Desde (4398.1, 619.9), 3 vueltas locales de 6.40s, salud [3, 3].

| Estado | Cuadros | p50 ms | p95 ms |
|--|--:|--:|--:|
| aviso@4285 | 158 | 18.19 | 26.31 |
| aviso@4538 | 159 | 18.13 | 25.94 |
| reposo | 324 | 17.41 | 23.26 |
| todos | 1012 | 17.93 | 24.96 |
| vuelo@4285 | 180 | 18.61 | 26.65 |
| vuelo@4538 | 191 | 17.77 | 25.59 |

### Lectura y límites

- Serie del 21:43:08–21:45:23 UTC, base `3ba3722`, candidata `b5f322a`; huellas del runtime iguales principio/fin, 3.582 intervalos reales en total. Mesa llvmpipe/Compatibility a dos hilos, sin reloj fijo y mismo equipo. No valida rendimiento móvil.
- La marcha 8-1 llegó al mismo punto y mantuvo la salud en los nueve intentos. Dos intentos B caen dentro de la banda conjunta de referencias y uno empeora hasta 48,78 ms de p95. La mediana B conserva la señal de 5–6,5 % en esa orilla observada en el ensayo anterior, pese a menos drawcalls. No basta para atribuir origen ni decir que el mundo entero empeoró; sí para mantener 8-1 como primera prueba de tirones en móvil físico.
- 8-3, orilla: posiciones reales de Diego y cámara iguales, con los modos/boquillas indicados. El p95 total B no supera a A1 o A2 en ese encuadre. Las geometrías y duraciones de las vueltas no son equivalentes, por lo que no se le atribuye ese resultado al coste propio de una segunda boca.
- 8-3, refugio: Diego llega desde x3990 con saltos físicos y se mantiene con tres corazones. 26,65 ms es el peor p95 por grupo (vuelo de la primera boca), frente a 23,26 ms en reposo. 294/1.012 intervalos fueron ≤16,67 ms; no se sostiene ese objetivo en esta CPU de software. A no tiene este refugio, así que no hay delta de rendimiento del refugio.

### Optimización descartada tras invertir el orden

Se ensayó en una copia (no se integra) reutilizar la cota calculada por
paso y dejar sin callback las repisas estáticas. En recorridos, gestos y
colisiones, la copia produjo las mismas posiciones y sucesos que el
candidato. En la marcha 8-1, la primera serie desfavoreció a la copia;
la segunda, con el orden inverso, cambió ese resultado. Al reunir nueve
marchas por variante, el p95 mediano fue 32,51 ms sin el cambio y
33,35 ms con él (bandas solapadas). No compensa cambiar la lógica de lava
sin una mejora reproducible. Se conserva el comportamiento validado y
la comprobación en dispositivo físico sigue pendiente.
