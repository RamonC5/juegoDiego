# Costa de Coral · materiales del relieve 0.45

Base de revisión `fd09cbb`, a partir de la especificación de relieve aprobada.
El arte del soporte usa el polígono entregado por la geometría, sin crear
colisiones ni alterar coordenadas. El cuerpo sólido es una malla y los
biseles/oclusiones se triangulan **dentro** de ese mismo perfil. Ningún
sprite de superficie sobresale de la colisión, ni se añaden líneas de
depuración al juego. La textura repite sus texeles 1:1, no se escala
al tamaño del polígono. Para tablones inclinados la veta sigue el eje
longitudinal. Las muestras se desfasan por celdas y las juntas se mezclan
sin animación, para evitar el patrón especular continuo.

## Inventario reutilizado

| Familia | Recurso propio 0.45 | Recorte usado (px) |
|---|---|---|
| Piedra | `costa_de_coral/penasco_v002.webp`, 1024×310 | (150,75,725,150), alfa mínimo 248/255 |
| Coral | `costa_de_coral/repisa_v002.webp`, 432×169 | (55,40,330,92), alfa mínimo 243/255 |
| Arena | `costa_de_coral/estratos_v002.webp`, 1118×537 | (8,8,1102,521), totalmente opaco |
| Madera | `campaign/mechanism_material_v001.webp`, 1024×512 | (8,264,240,240), celda de veta original |
| Balsa decorativa trasera | `costa_de_coral/barca_v002.webp`, 728×109, alfa | silueta íntegra; pivote centro, escala uniforme |
| Amarre decorativo trasero | `costa_de_coral/ancla_v002.webp`, 261×432, alfa | silueta íntegra, cuerda al intradós; escala uniforme |

Se revisó el atlas de materiales y las imágenes individuales: no faltaba
una familia de material para estos perfiles. Se reutilizan recursos
originales de Super Diego, no texturas de terceros, no imágenes estiradas
ni reemplazos de calidad provisional.

## Láminas de referencia de los materiales

Capturas reales de Godot 4.7.2, OpenGL Compatibility, Mesa llvmpipe 4.5,
1280×720. Cada pareja muestra la misma malla irregular antes/después de
superponer el trazado de su geometría de prueba (no el trazado en el juego).
Las figuras son bancos focales para revisar densidad, contraste, arco,
talud, madera y perfil. **No son capturas de las aventuras completas ni
una comparación con la APK anterior.** Comprimidas a 640×360 cada mitad.

- 2-1, orilla/terrazas: [lámina y contorno](2-1-lamina-materiales.webp).
- 2-2, madera horizontal e inclinada: [lámina y contorno](2-2-lamina-materiales.webp).
- 2-3, cañón e intradós: [lámina y contorno](2-3-lamina-materiales.webp).

Inspección de la primera renderización mostró simetrías repetidas en
arena y coral. Se reemplazó el simple espejo por regiones de fase variable
y mezcla suave, y se volvieron a capturar las tres láminas. Conservar
densidad original y bordes, no subir resolución artificialmente.

## Contrato técnico comprobado

| Ejecución focal de malla/material | Resultado |
|---|---:|
| Headless a 60 Hz | 58/58 |
| GL render de referencia inicial | 64/64 |
| GL render final de material tras romper repetición | 64/64 |

En las once formas, vértices equivalentes al perfil, área triangulada
exacta, UV de métrica 1:1 (incluido pecio inclinado), ninguna punta de
bisel fuera del polígono y dos mallas retenidas sin `_process` ni
`_physics_process`. Las repeticiones de material comparten `ShaderMaterial`.
La GPU software no admite cambio de V-Sync y el driver de audio cayó al
dummy; no se registró error de shader. No se convierte `--fixed-fps`
en una afirmación de 60 FPS reales.

Después de estas láminas se añadió el soporte de fondo: arco calcáreo
de dos pies conectado al lecho con centro abierto, y pontón original
con amarra debajo del muelle. Estos elementos son un segundo plano
oscurecido, sin colisión ni borde jugable. Su contrato específico se
incorporó a `test_coral_relief_art.gd`. Reejecutado headless con los
soportes: **64/64** (seis nuevas comprobaciones de conexión de ambos
pies al lecho, pontón/amarra sin deformación y plano posterior sin
colisión). El terreno del plano principal mantiene su malla exacta.

## A/B real de las aventuras integradas

Referencia local `138ee90`: el diff frente a `fd09cbb` de código de
terreno Coral, `coral_level.gd`, `diego.gd` y activos pertinentes es
cero; los ajustes V6/V7 excluyen Coral. El candidato usa el relieve
integrado de las tres escenas. Se cargaron los mismos niveles reales,
con partida limpia, semilla por fase, cámara editorial fija, la misma
cota/zoom por tamaño, movimiento reducido, espejo en 640×360. Diego
permaneció en (180,600) durante las capturas: **no se teletransportó al
punto de interés ni se simuló recorrido de un jugador**. OpenGL
Compatibility, llvmpipe; 6/6 imágenes por árbol, sin fallos de captura.

| Escena | Centro de cámara | Draw calls 1280×720, A→B | Draw calls 640×360, A→B |
|---|---|---:|---:|
| 2-1 Rompiente | (6800,850) | 130→110 | 84→94 |
| 2-2 Pecio | (9840,1100) | 455→443 | 422→419 |
| 2-3 Valle | (15988,1250) | 121→136 | 97→100 |

Son llamadas de dibujo de **un fotograma comparado** por punto y
resolución, no promedio/p95 de una ruta ni medición en teléfono. Las
diferencias incluyen escena y fauna, no sólo el sombreador.

- [2-1: A/B de rompiente real](2-1-ab-escena.webp): el fondo que antes no
  entraba en el encuadre ahora asciende en un talud; repisa de altura
  conectada al lecho mediante soporte posterior oscuro, no barrera.
- [2-2: A/B de pecio real](2-2-ab-escena.webp): tablas y costillas
  inclinadas, ancla vertical y mecanismo conservado. La primera imagen
  candidata reveló que el apoyo rocoso bajo el casco parecía suspendido;
  se añadió el cimiento de fondo `WreckRearFoundation` conectado al lecho,
  sin colisión en el corredor. Recaptura 2/2 del candidato en idéntica
  cota y zoom: ahora en 1280×720 se ven los dos pies llegar hasta el
  fondo y sostener la roca y casco; la vista compacta recorta el lecho
  por su encuadre. La tabla de llamadas usa los valores finales (441→443
  y 417→419 en el candidato: una malla de superficie + una de canto).
- [2-3: A/B de valle real](2-3-ab-escena.webp): el antiguo fondo recto se
  sustituye por descenso/ascenso real, estratos y arco posterior abierto.

Los cuatro recuadros por lámina preservan el aviso inicial de colección
en ambos árboles: especialmente en 640×360 cubre parte del paisaje.
El material posterior es deliberadamente más oscuro y translúcido,
separado de la colisión del primer plano; los perfiles del arco siguen
siendo bastante geométricos en estas capturas y no se presentan como
una reconstrucción artística total. No se verificó aquí el modo de
grises de pantalla ni un recorrido de móvil físico. Pruebas de ruta,
combate, física y rendimiento sostenido se documentan aparte.
