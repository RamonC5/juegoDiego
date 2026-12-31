# Refuerzos de los guardianes · Arte de juego V001

Realización de las [ocho identidades V3](../README.md) para el combate. Los maestros de concepto anteriores siguen siendo referencias sobre papel; **no** se han recortado y movido como si fueran animaciones. Se dibujaron otras seis poses por personaje, una última forma de protección propia de cada uno y ocho lugares materiales por los que emergen. El remate tras un pisotón no es el que se usa si el ayudante se retira ileso.

| Mundo | Silencio que también se entiende por el cuerpo | Protección terminal sin daño |
|---|---|---|
| 1 · Brotecaz | Flexiona las dos rodillas de raíz y deja la hoja atrás. | Plega brazos y piernas alrededor de la bellota; ojo y hoja siguen visibles. |
| 2 · Cáscaro | Baja el abanico y recoge ambas pinzas. Patas sobre arena seca. | Entra en su concha; sólo asoma un ojo. |
| 3 · Escarabote | Baja la pala sobre apoyos alternos, sin ocultar el caparazón. | Se entierra dejando en la arena la impresión de los élitros. |
| 4 · Bolín | Adelanta un pie y usa las aletas para equilibrarse sin volar. | Termina sentado con las patas palmeadas hacia delante. |
| 5 · Prismín | Planta ambos pies y gira la cavidad al apoyar el peso. | Se cierra la geoda alrededor de una pequeña junta turquesa. |
| 6 · Raizón | Planta las raíces por turnos bajo el disco de madera. | Enrosca las tres raíces en espiral bajo el disco, no las escala. |
| 7 · Nubillo | Entorna la cara y afirma las pezuñas antes de correr. | Se acurruca en su vellón dejando la oreja y la cara a la vista. |
| 8 · Escorín | Fija las patas delanteras y baja la cabeza bajo su placa fría. | Recoge sus cuatro patas y la cara. Queda piedra mate sin fisuras encendidas. |

## Qué entra en el juego

Ruta: [`game/assets/textures/characters/guardian_reinforcements_v3`](../../../../game/assets/textures/characters/guardian_reinforcements_v3). Por mundo:

- `world_01.webp` … `world_08.webp`: atlas RGBA **576×384**, celdas **192×192**, orden por filas: zancada A, zancada B, aviso, pasada, reacción al pisotón, salida ilesa. Perfil hacia la derecha, con eje local de pies `(96,176)`; el espejo se hace desde ese punto. El descenso de cabeza, el cruce de brazos/patas o el repliegue son dibujos propios, no escalados de un torso.
- `minion_geometry.json`: 48 registros `[x izquierdo, y superior, x derecho]` dentro de su celda. La banda se apoya en una pieza reconocible: copa, concha, élitros, coronilla, panza superior de geoda, disco, vellón o placa de pizarra. Ni hojas, tallos, cola, picos, ni pinzas cuentan como lomo. La respuesta terminal no tiene colisión.
- `boca_01.webp` … `boca_08.webp`: **192×144** por material. Apoyo `(96,120)`. La sombra dentro del hueco pertenece al objeto; no hay sombra de suelo pegada al actor.
- `salida_01.webp` … `salida_08.webp`: **192×192**, ancla `(96,176)`. Respuesta final tras la reacción inmediata, no una séptima pose del ciclo de marcha. Cada resto se dimensionó contra su propia corona, cuerpo, concha o lomo para no aumentar de tamaño al recogerse.

Son **662 118 bytes** de WebP entre todos los mundos; por ejemplo Bosque requiere 110 866 bytes de fuentes WebP y Volcán 63 314. Fuente comprimida no significa coste residente: el atlas 576×384 ocupa 864 KiB a RGBA8 sin mipmaps, más boca y cierre. La ruta de carga y las pruebas del juego deciden la residencia efectiva. Los maestros y paneles de revisión están en `art/` excluido de exportación.

## Origen, exportación y comprobación

Dirección/selección y revisión con GPT‑6.2 Astra a esfuerzo máximo; la síntesis raster la realizó **ImageGen** (no un generador identificado como GPT‑6.2). Diez encargos originales: ocho variantes de seis poses usando el cuadrante correspondiente de `../maestro-01-04.png` o `../maestro-05-08.png`; un tablero de ocho bocas materiales, y otro de ocho cierres usando las ocho poses A ya pintadas como referencia. Sin imágenes, personajes ni recursos de terceros. Los diez PNG con alfa se conservan **tal cual se generaron**, 19 846 070 bytes, en [`masters/`](masters/). No se incluyen copias duplicadas sin pérdidas. Encargos exactos: [poses](prompts.json), [bocas](prompt-bocas.txt), [cierres](prompt-salidas.txt).

El empaquetado identifica componentes conexos del alfa, recorta cada pose con margen y aplica un único factor isotrópico por especie a todo el ciclo (la rodilla que se dobla sí cambia de altura). No corta la zancada al límite de una celda nominal del maestro. Registra el tronco horizontalmente y la planta física a la misma línea; conserva el alfa suave al remuestrear. Los ocho pequeños cierres y bocas se exportan por separado, no se cargan ocho mundos para mostrar uno. Reproducido con ImageMagick 7.1.1-43, Pillow 13.0.0, NumPy 2.3.5 y SciPy 1.17.0:

```sh
# Desde esta carpeta; escribe una copia temporal, sin tocar las fuentes de producción.
python pack.py masters --out /tmp/guardianes-v3-reconstruidos
for f in /tmp/guardianes-v3-reconstruidos/*.webp; do
  cmp "$f" "../../../../game/assets/textures/characters/guardian_reinforcements_v3/$(basename "$f")" || exit 1
done
# Después del import normal de Godot 4.7.2:
python verify.py --imported
```

Resultado: **24/24 salidas idénticas byte por byte**, **24/24 texturas importadas** con `.ctex`. [Métricas, métodos y láminas de los lomos](CONTROL.md) · [SHA-256 de los maestros y derivados del juego](SHA256SUMS). El control raster no sustituye las capturas en las arenas ni el ensayo con teléfono o con un niño.
