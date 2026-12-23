# Pantano de Raíces · evidencia de fauna V5 local

Base comparada: árbol de main 7ca08793c1c12a90ad5ec5ea85832b75174b1350
(commit publicado 1abda893). Godot 4.7.2, entrada táctil clásica,
1280×720 a 60 y 640×360 en espejo a 30; el banco de persecución fija
también la frecuencia física. No afirma pruebas en dispositivo físico.

La primera sonda sobre esa referencia registró 18 fallos de 61
comprobaciones: cero desplazamiento durante TELL en las cuatro
familias normales y el salto de agua. En el candidato se observó:

| Familia | Patrulla pico medida (30/60, px/s) | TELL marcha/carrera 30 (px) | TELL marcha/carrera 60 (px) | Pico real caza 30/60 (px/s) |
|---|---:|---:|---:|---:|
| Lodolapo | 64/64 | 146/177 | 139/174 | 300/300 |
| Nenúflig | 49/49 | 120/172 | 111/158 | 337/346 |
| Raizanco | 72/72 | 142/164 | 135/161 | 280/280 |
| Cascarisco | 62/62 | 138/162 | 130/156 | 280/280 |
| Turbiona | 110/110 | 315 (peso en tronco) | 302 (peso en tronco) | 335/335 |

Valores de la sonda final. Durante
la revisión del recorrido completo se amplió la cota de vuelo de
Nenúflig a **133 px por encima de los pies de Diego**. Se detectó
mediante daño y velocidad registrados que a menor separación el cuerpo
ocupaba físicamente el único paso de suelo antes de la escalera de
llave 2. La corrección conserva vuelo lateral, puntería, colisión,
velocidad de caza y ataque; deja un paso bajo sus alas. Las dos rutas
6-3 vuelven a llegar a la segunda llave sin daño cuando se interpreta
la estela del salto y se frena con el peso real al centro del tronco.

En Raizanco se midió inversión dentro de TELL de +18 px a −54 px en
30 Hz y +17 a −65 en 60 Hz. Ni el reposo ni el fin del ataque
detienen indefinidamente al perseguidor: después de una ejecución
real, en enfriamiento recorre 174/172 px (30/60), con velocidad
máxima 280 px/s. El salto físico a una plataforma superior de 6-1
oculta a Diego tras su madera durante 2,7 s; la memoria deja de
actualizar la posición y expira mientras la salud queda intacta.

Pruebas focales:
- `tools/tests/test_swamp_reactive_pursuit.gd`: 93/93 a 30 Hz
  físico compacto espejo y 93/93 a 60 Hz físico normal, cinco especies,
  mandos reales, todos los actores activos en los casos de carrera de
  las cuatro especies no acuáticas, no modifica vida durante el
  encuentro, giro, memoria, rearme y trayectoria comprometida.
- `tools/tests/test_swamp_fauna.gd`: 71/71 a 60,
  torpedos, emboscada y subida del vado, pausa, salida, balsa y salto
  a ambos lados; prueba específica de que ignorar sus gestos quita una
  vida y de que se evita el ataque mediante controles.
- `tools/tests/test_swamp_dynamic_physics.gd`: 59/59 con fixed-fps 30
  y 59/59 con 60, comprobaciones aisladas de marea, raíz, contrapeso y
  recuperación. Esta prueba fija tasa de render, no reconfigura física.
- `tools/tests/test_swamp_route_with_fauna.gd`: 45/45 a 30 Hz físico y
  45/45 a 60 Hz físico; cinco rutas (6-1, 6-2 ambas, 6-3 ambas),
  vidas 3→3 siempre, todas llegan a llave 2 y no abren el portón con
  una sola llave. Maniobras vivas hacia
  la segunda llave, sin teletransporte durante el recorrido, sin
  consultar destino futuro del ataque ni intervenir la IA; separada
  de un recorrido desde inicio a meta de las tres aventuras.


## Reproducción manual de pruebas

Desde la raíz del proyecto con Godot 4.7.2 y datos de usuario de prueba:

```bash
godot --headless --audio-driver Dummy --path . --fixed-fps 30 --script tools/tests/test_swamp_reactive_pursuit.gd -- --fps=30 --compacto --espejo
godot --headless --audio-driver Dummy --path . --fixed-fps 60 --script tools/tests/test_swamp_reactive_pursuit.gd -- --fps=60 --tactil
godot --headless --audio-driver Dummy --path . --fixed-fps 30 --script tools/tests/test_swamp_route_with_fauna.gd -- --fps=30
godot --headless --audio-driver Dummy --path . --fixed-fps 60 --script tools/tests/test_swamp_route_with_fauna.gd -- --fps=60
godot --headless --audio-driver Dummy --path . --fixed-fps 60 --script tools/tests/test_swamp_fauna.gd
godot --headless --audio-driver Dummy --path . --fixed-fps 60 --script tools/tests/test_swamp_dynamic_physics.gd
```

No se probaron APK, aparato Android físico, Windows, experiencia por un
niño ni rendimiento gráfico en esta revisión focal. No se regeneraron
raster, no se cambió la geometría del mundo ni se ejecutó la suite
completa; el controlador sólo está presente en las tres escenas W6.
