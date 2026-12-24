# Pantano · revisión V2: expedición alta y navegación independiente

**24-12-2026.** [Especificación actualizada](../../specs/gameplay/06-pantano-bifurcaciones.md), base `cc2ffd2`. V2 responde a la observación de Ramón de que V1 seguía pareciendo un mismo trayecto. Se conserva V1 como atajos cortos reales; V2 añade una alternativa considerable distinta, con encuentros propios y separación física en el centro del tramo.

## Construcción y alcance

| Aventura | Entrada → reencuentro | Longitud | Dosel | Cauce |
|---|---|---:|---|---|
| 6-1 | x20140 → 24310 | 4170px | 5 escalones de entrada, 6 terrenos grandes de mangle y 5 raíces de salida; una liana; 3 plazas propias | Cauce 1360px, tronco con peso/estela; Lodolapo, Turbiona y fauna de ribera propia |
| 6-2 | x23950 → 27310 | 3360px | 16 contactos de apoyo, descensos de hasta 119px, dos lianas y 3 plazas propias | Cauce 1360px con balsa; Raizanco, Lodolapo/Turbiona y navegación propia |
| 6-3 | x16910 → 20340 | 3430px | Dosel aún más alto que el recorrido antiguo para dejar libre el atajo V1, descensos y ascensos, dos lianas; 3 plazas propias | Tronco 874px, Turbiona que salta, Cascarisco, Lodolapo/Nenúflig; el contrapeso obligatorio se mantiene fuera |

La cubierta central tiene terreno sólido, con rellanos planos legibles y subsuelo irregular de raíces. No se puede atravesar su techo desde el agua para saltar a otra ruta a mitad del corredor. Los doseles dibujan materiales originales de Pantano 0.45 (corteza, musgo y raíz del raster del manglar), entrecruzados; los bordes físicos coinciden con la geometría. La alternativa baja conserva el agua, el tronco de peso y el desembarco. El campo alto tiene pequeños valles y lianas de agarre cuyo descenso retorna a la propia cubierta, no a otra aventura. Entre 5,2 y 6,5 anchos de 640px (2,6–3,25 de 1280px); no es una repisa de premio.

`campaign_fork_routes_v2` describe las entradas/reencuentros, regiones reales de fauna y plazas propias. Los 3 enemigos de dosel por fase se añaden al final del roster histórico, sin modificar índices anteriores (según el compositor común). Los cazadores de las otras regiones no persiguen a Diego durante el corredor de la rama elegida. Los propios perciben y preparan/ejecutan ataques reales; hay contrajuego con el salto normal y el apoyo de la balsa. Sin inmunidad introducida. Las especies siguen siendo las del Pantano ya presentadas: 3/4/5. El nuevo camino alto no atraviesa ninguna compuerta del raudal o amarre obligatorio. La marea histórica de 6-2 no se ha cambiado. Todos los reencuentros quedan antes de las próximas llaves o faroles.

Se reasignan tres piezas ordinarias existentes a cada recorrido alto, sin inventar nuevas. Comparación de las escenas de base y V2: 240 identificadores persistentes iguales, SHA-256 del listado ordenado `2ce8eed2fd1c03fd6cb55ba6e2885038a11b89cb5f57dc5543b80d51e4cefb9a`. Presupuesto 74/80/86. Las 3 llaves, 2 faroles, claros, secretos y portón conservan su misión. Cámara local: anticipa los descensos del dosel (en 640 y 1280), mientras las cotas del agua rigen la rama de navegación. En el dosel superior de 6-3 se amplía solo el límite vertical local para no recortar el salto alto; se conserva el zoom y el amortiguador horizontal.

## Comprobaciones observadas · Godot 4.7.2 Linux

| Ensayo | Resultado |
|---|---:|
| `test_swamp_long_fork_v2.gd`, 1280×720, 30 Hz | 58/58 |
| Id., 1280×720, 60 Hz | 58/58 |
| Id., 640×360, 30 Hz | 58/58 |
| Id., 640×360, 60 Hz | 58/58 |
| Paso explícito por liana de 6-1, percepción/agarre, impulso, contacto al soltar | 9/9 |
| `test_swamp_long_journey.gd`, las tres aventuras desde catálogo hasta portón por V2 alto, con todas las misiones físicas | 125/125 |
| `test_swamp_journey_routes.gd`, las tres aventuras desde catálogo hasta portón por cauces/balsas, con todas las misiones físicas | 92/92 |
| Regresión de rutas cortas previas `test_swamp_campaign_forks.gd`, 60Hz normal | 225/225 |
| Id., 30Hz compacto espejado | 225/225 |
| `test_swamp_camera_preview.gd`, regresión original de agua/muelle | 29/29 |

Cada prueba focal arranca en la ribera común de ensayo y recorre el resto mediante las entradas habituales de Diego (eje y pulsaciones de salto/climb; sin recolocar personaje, fauna o mecanismos). No se desactivan colisiones de enemigos, proyectiles, ataques o daño. Registra 16 contactos sucesivos en la cubierta, encuentro propio, ausencia de visión/preparación/ejecución de fauna ajena mientras Diego está en el territorio de la ruta, visibilidad de los cinco rellanos siguientes, viaje real y retorno común, vida y misiones intactas. En 6-3 se lee la señal natural de la Turbiona saltadora para frenar y cruzar el cauce. Los recorridos continuos aíslan fauna solo para geometría/progresión y usan catálogo real, insertan llaves y atraviesan la puerta, accionan faroles sin curación y comprueban guardado recargado/Manglón accesible. Las cifras de fauna no se atribuyen al conductor continuo.

En las 24 travesías focales de los seis caminos (4 variantes), los enemigos de otra rama no se observaron persiguiendo/preparando golpe dentro del territorio seleccionado. Salud final entre 1 y 3 corazones, incluida pérdida real en 6-2 dosel y 6-3 cauce 30Hz normal (3→1). Es posible esquivar con entradas normales; no se afirma que cualquier maniobra consiga salir sin daño. Se ajustó la prueba de 6-3 vista amplia para preparar el embarque con margen de ribera tras una primera maniobra apresurada que acabó en caída. Se revisó el perfil de la cubierta de fase 3 después de detectar que la primera altura bloqueaba el paso inverso de V1; se elevó la masa de raíces para mantener espacio al atajo histórico y se repitió la regresión. Las cámaras se revisaron al comprobar que algunos descensos rozaban el borde inferior en 1280 y la cima de fase 3 ocultaba el siguiente apoyo en compacto; las muestras finales no tienen esos fallos.

Los tiempos simulados por conductor de recorrido continuo alto fueron aproximadamente 136.83s, 151.73s y 157.87s (6-1/2/3). Por las balsas se midieron 127.72s, 142.82s y 148.83s, respectivamente. No son una medición en partida humana.

```bash
# Pruebas a petición, independientes de la compilación del APK.
for hz in 30 60; do
  for compact in 0 1; do
    PANTANO_V2_HZ=$hz PANTANO_V2_COMPACT=$compact godot --headless --path . --fixed-fps "$hz" --script tools/tests/test_swamp_long_fork_v2.gd
  done
done
PANTANO_V2_HZ=60 PANTANO_V2_PHASE=1 PANTANO_V2_ROUTE=0 PANTANO_V2_VINES=1 godot --headless --path . --fixed-fps 60 --script tools/tests/test_swamp_long_fork_v2.gd
godot --headless --path . --fixed-fps 60 --script tools/tests/test_swamp_long_journey.gd
godot --headless --path . --fixed-fps 60 --script tools/tests/test_swamp_journey_routes.gd
godot --headless --path . --fixed-fps 60 --script tools/tests/test_swamp_campaign_forks.gd
godot --headless --path . --fixed-fps 60 --script tools/tests/test_swamp_camera_preview.gd
```

## Evidencia visual en partida, no mockup

Render real Compatibility OpenGL (Mesa llvmpipe), 1280×720, mundo 6-1 en la misma región longitudinal del cauce, fauna viva. Las imágenes se obtienen durante el movimiento mediante el conductor físico. En la primera se ve una criatura aérea de la ruta alta y su proyectil junto a Diego entre rellanos; no está navegando por el agua. En la segunda se ve Diego sobre el tronco real, el agua y las burbujas de fauna propia, y el techo de mangle que separa físicamente la otra ruta. No es una misma imagen con un nombre distinto.

- [Dosel real con fauna propia](arte/6-1-dosel.webp)
- [Cauce real con navegación/monstruos](arte/6-1-cauce.webp)

Comando de captura: `PANTANO_V2_HZ=60 PANTANO_V2_PHASE=1 PANTANO_V2_CAPTURE_DIR=/tmp/imagenes godot --audio-driver Dummy --path . --rendering-method gl_compatibility --fixed-fps 60 --script tools/tests/test_swamp_long_fork_v2.gd` (con pantalla). Se inspeccionaron las capturas: se descartó una primera textura excesivamente uniforme y se enriqueció con raíces raster originales entrecruzadas, sin crear bordes falsos ni usar muestras ajenas. La captura final refleja este cambio.

## Límites

No se ha comprobado en teléfono físico Android, Windows o con un niño real. Se fija tiempo de simulación para pruebas, no se mide FPS físico. El conductor focal usa las entradas virtuales del propio controlador y mantiene daño real; la versión anterior V1 conserva tests de eventos táctiles reales. No se atribuye al V2 un ensayo de dedos físicos ni todos los posibles recorridos reversos con fauna. La evidencia gráfica representativa es de 6-1; no se afirma inspección gráfica exhaustiva de todas las combinaciones. No se modifica la compilación APK ni se genera música.
