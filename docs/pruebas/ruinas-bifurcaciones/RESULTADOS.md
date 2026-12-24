# Ruinas · revisión y pruebas de bifurcaciones

Base de integración `a888b5cda98320cb51771cfc34748ab7e3c86765`; [spec](../../specs/gameplay/03-ruinas-bifurcaciones.md). Godot 4.7.2 Compatibility en Linux.

## Resultado

Seis decisiones nuevas: dos por fase. Azoteas arqueadas y escalonadas con apoyos rectangulares unilaterales reales, corredores anteriores a ras del terreno y los cuatro transportes históricos en los dos sectores de tajos. Cada rama vuelve al suelo común antes de la misión. La cota máxima y la separación no requieren aumentar salto o velocidad. Los cuerpos se añaden después de repartir la colección histórica, y la vista de caída consulta esos mismos cuerpos. No se modifica la fauna.

La auditoría inicial de recorrido continuo reveló que el extremo de la primera cubierta se cruzaba con el heliostato histórico de x7690 en 3-1; se acortó antes de x6940 y se añadió guardia de estaciones y pedales. Los ensayos posteriores cruzaron el heliostato real. Se corrigió asimismo la superposición con el torno histórico de 3-2 desplazando el sector a x14620. No se sustituyeron ni eliminaron estos mecanismos.

### Comparación de escenas

Lectura de las escenas W3 de la base y candidata: mismo conjunto exacto de IDs de colección, posiciones de las 3 llaves, localización de los dos faroles, portón, secreto y datos, fauna y familia. Las únicas seis coordenadas de pieza común modificadas (dos en cada fase) son:

| Fase | ID histórico (sufijo) | Antes | Después |
|---|---|---:|---:|
| 3-1 | leaf/8510/551 | 6610,453 | 6541,273 |
| 3-1 | leaf/40770/551 | 37005,453 | 37813,248 |
| 3-2 | leaf/16250/551 | 15810,453 | 15716,233 |
| 3-2 | leaf/37860/490 | 34290,467 | 33425,341 |
| 3-3 | leaf/7180/551 | 7180,412 | 7530.5,252 |
| 3-3 | leaf/16250/551 | 14810,467 | 15705,186 |

Colección 74/80/86 respectivamente y 25/19/20 enemigos, 3/4/5 familias. El snapshot de referencia se obtuvo del checkout previo a la integración de bifurcaciones, `4bd6ffe`, cuyos scripts específicos de W3 y datos de mundo son iguales a `a888b5c`.

## Pruebas focales: 240/240 + 60/60 de reencuadre compacto

```bash
SUPER_DIEGO_TEST_HZ=60 godot --headless --audio-driver Dummy --path . --fixed-fps 60 --script tools/tests/test_ruins_roof_forks.gd
SUPER_DIEGO_TEST_HZ=30 RUINAS_ROOF_COMPACT=1 RUINAS_TOUCH_MIRROR=1 godot --headless --audio-driver Dummy --path . --fixed-fps 30 --script tools/tests/test_ruins_roof_forks.gd
```

| Física | Pantalla | Verificaciones |
|---:|---|---:|
|30 Hz|1280×720|60/60|
|60 Hz|1280×720|60/60|
|30 Hz|640×360 espejo|60/60|
|60 Hz|640×360 espejo|60/60|
|30 Hz|640×360 espejo, reencuadre final|60/60|

El conductor usa eventos táctiles reales del HUD y entra por catálogo, coloca al héroe una vez en firme por sector y cruza cada cubierta en ambos sentidos, vuelve al mismo punto y atraviesa por abajo (incluidas las cuatro plataformas móviles). Comprueba pausa desde la azotea, reanudación, contacto de apoyos, silueta y ausencia de pérdida de vida o modificación de las llaves. Para aislar la geometría se desactivó la fauna en esta matriz. No constituye partida completa desde el comienzo.

### Regresión continua (fauna aislada)

`godot --headless --audio-driver Dummy --path . --fixed-fps 60 --script tools/tests/test_ruins_journey_routes.gd`; `RUINAS_SUITE=1` repetido tras corregir el heliostato.

- 3-1: 40/40 en repetición; 196.53 s simulados, cuatro salas, 3 llaves, 2 faroles, portón atravesado y victoria leída del guardado.
- 3-2: 238.78 s simulados, tres salas, 3 llaves, 2 faroles, portón y victoria guardada.
- 3-3: 255.22 s simulados, tres salas, 3 llaves, 2 faroles, portón y victoria guardada.
- Los dos últimos se completaron en la pasada de regresión original; el fallo original de 3-1 se corrigió y la fase se volvió a ejecutar. No se declara que la pasada original completa tuviera cero fallos.

### Fauna viva: resultado no completo

En `RUINAS_SUITE=1 test_ruins_touch_journeys.gd` se conservó daño y máscara de golpe reales. La prueba se interrumpió en el **primer reflejo histórico**, x2883.9 (la primera bifurcación comienza en x5980), después de dos golpes de Arcilón (1/3 corazones, inmunidad máxima 1.2 s). No se reprodujo ese fallo en el árbol base, por lo que no se atribuye a una regresión ni se afirma completo. No se ha modificado ese combate histórico.

Sonda exploratoria `RUINAS_ROOF_LIVE=1` en la primera bifurcación de cada fase: 19/26 verificaciones. Todas las rutas altas alcanzaron parte de su zona física; el conductor geométrico se detuvo por contacto de criatura al desembarcar (3-1, salud 3/3), bloqueo corporal (3-2, salud 3/3), y caída hacia plataforma baja tras impacto (3-3, salud 2/3). No hubo muerte. No se declara válido el recorrido completo con fauna viva. Las pruebas manuales de contrajuego real y variación de rutas quedan pendientes.

## Evidencia visual

Capturas GL Compatibility, raster original (sin generar arte externo): recortes isotrópicos de las arcadas y fustes esculpidos del mural, perfiles originales de losas y cielo del fondo existente. No se ha fingido superficie en el fresco. La cámara vertical muestra la recepción física cuando cabe, con lectura del cuerpo por encima de opciones de suelo; no altera los mandos ni zoom por enemigo.

- Corona 3-1 [1280](3-1-azotea-1280.webp) · [640](3-1-azotea-640.webp).
- Corona 3-2 [1280](3-2-azotea-1280.webp) · [640](3-2-azotea-640.webp).
- Corona 3-3 [1280](3-3-azotea-1280.webp) · [640](3-3-azotea-640.webp).
- Comparación misma posición de suelo x15750, 3-2: [base](3-2-galeria-before-1280.webp) → [candidata](3-2-galeria-after-1280.webp).

Las capturas son de colocación diagnóstica, revisadas visualmente, no una partida ni demostración de FPS de un teléfono; el render fue software Mesa llvmpipe. No se verificó un dispositivo físico Android/Windows ni una prueba humana con un niño. Las pruebas son locales y focales; no lanzan la suite completa automáticamente.
