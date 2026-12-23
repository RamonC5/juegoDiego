# Fauna reactiva de Cumbres de Hielo · verificación

Revisión de la solicitud para los mundos 4–8, con alcance exclusivo W4.
Referencia negativa: main `1abda89301224c3bc851918679612e1be8b55823`,
árbol `7ca08793c1c12a90ad5ec5ea85832b75174b1350` (APK #434).
La prueba nueva se ejecutó también sobre ese árbol sin cambiar sus fuentes.
No es una evaluación de la instalación concreta de Ramón.

## Diagnóstico y resultados físicos

En la referencia, `BiomeEnemy` utiliza la patrulla y un alcance de
detección igual al alcance de ataque. Durante TELL ejecuta `_hold`,
congelando el objetivo y frenando la locomoción. Los perfiles de Patifilo,
Copalud, Balumba, Estalino y Ventón preservaban ataques diferentes, pero
la persecución no existía mientras los preparaban.

La regla nueva usa un perfil local de locomoción y la base de percepción
caracterizada en la [spec v5](../../specs/gameplay/04-hielo-fauna-v5.md).
El gesto articula el sprite original sin predicción dibujada ni
deformación, conserva recuperación, daño y salud. La locomoción de suelo
usa sondeo real y gravedad; Copalud aplica impulsos cortos con apoyo
delante; Patifilo considera superficie de hielo/nieve con aceleración
distinta; el abanico es comprometido al soltar, y Estalino reajusta
altura lateral antes del descenso, nunca después. Ventón golpea en el
plano del apoyo, no una línea flotante futura.

Medición en las escenas reales (normal, paso de física 60 Hz, toda la
fauna activa en la comparación de marcha/carrera). En las pistas
medidas Diego alcanzó 226,8 px/s al caminar y 356,4 al correr por
la ganancia propia del hielo; no se modificó esa física. Pico es
desplazamiento horizontal real dividido por el intervalo de física.
El avance es la suma hacia la retirada durante TELL con percepción
observada; no confundirlo con la trayectoria comprometida del ataque.

| Plaza | Pico paseo real, sin objetivo | Antes: avance TELL marcha/carrera | Después: avance TELL marcha/carrera | Después: pico caza carrera |
| --- | ---: | ---: | ---: | ---: |
| 4-1 Patifilo x16800 | 111,6 | 9,7 / 9,7 | 157,0 / 191,0 | 344,1 |
| 4-1 Copalud x8604 | 72,0 | 2,4 / 2,4 | 165,7 / 197,4 | 314,0 |
| 4-1 Estalino x10974 | 21,6 | 0 / 0 | 191,0 / 353,5 | 370,0 |
| 4-2 Balumba x16504 | 58,0 | 2,8 / 2,8 | 203,9 / 225,8 | 290,0 |
| 4-2 Balumba gigante x9399 | 58,0 | 0 / 0 | 223,4 / 202,3 | 264,0 |
| 4-3 Ventón x8795 (paseo x19844) | 48,0 | 0 / 0 | 215,7 / 317,1 | 266,0 |

Todas las distancias están en px y todas las velocidades en px/s.
El paseo se mide en escenas con apoyo real y jugador fuera de
percepción (aislamiento de otras criaturas, no de terreno). Para la
talla grande se espera su salida real de la nieve con Diego detrás de
la pared; no se modifica la bandera de entrada. Ventón de paseo utiliza
la plaza de la misma especie que no requiere aparición encubierta.

### Giro, cámara, protección y compromiso

- Estalino en 4-2, x22464: Diego cruza por debajo con su control habitual
  de carrera y mantiene tres vidas. Con el jugador al otro lado, la
  criatura cambia su orientación y continúa avanzando hacia él durante
  TELL, 23,3/44,3 px a 30/60, antes de comprometer un descenso único.
  La inversión sobre hielo no se simula frenando a Diego artificialmente.
- Ventón 4-3 x8795: seguimiento de 719,1/721,5 px respecto al origen,
  durante 85/170 pasos visibles físicamente a 30/60. En 640×360 espejo,
  64/131 pasos con enemigo recortado y visión física válida, 567,4/580,8
  px de avance durante el recorte, sin nuevo TELL fuera de cuadro ni
  daño (tres vidas). No se abandona el seguimiento por A/B ni por el
  antiguo margen de 570 px.
- La pared de salida x565 (4-1) y el apoyo sólido x9530 (4-2) se
  interponen en la línea de visión real. Se comprueba cancelación,
  última observación inmutable mientras esté oculta, ningún ataque
  ciego. No se declaran falsamente persecución abierta: son barreras
  legítimas. Se prueba el claro inicial, sin invadirlo ni actualizar
  percepción dentro de refugio. Las cuatro reservas de nieve y la
  reserva dinámica de portón siguen protegidas.
- Se ejecutan las seis variantes (incluida talla gigante), esperando
  su preparación real y actuando por salto/avance al comprometerse.
  Se comprueba un solo compromiso, punto de suelta y velocidad
  horizontal de proyectil inmutables hasta acabar la acción, sin
  consultar la trayectoria para anticipar la esquiva.

## Ejecuciones

Motor Godot 4.7.2. Tasa de pasos de física fijada explícitamente en la
suite nueva; el parámetro fixed-fps fija cadencia de la ejecución, no
es una medición de rendimiento. La entrada táctil es
`InputEventScreenTouch`/`InputEventScreenDrag` de la interfaz clásica
real, en zona libre de HUD, resolución lógica 640×360 y mano izquierda.
No se escribe estado de IA, velocidades, inmunidad ni ataque inyectado
en las pruebas nuevas. La preparación únicamente coloca a Diego
sobre suelo real (cápsula y raycast comprobados); las acciones
posteriores usan entrada y física de la escena. La comparación
normal/táctil y 30/60 produce movimientos reproducibles.

```sh
Godot --headless --path . --fixed-fps 60 --script tools/tests/test_ice_reactive_pursuit.gd -- --fps=60
Godot --headless --path . --fixed-fps 30 --script tools/tests/test_ice_reactive_pursuit.gd -- --fps=30 --touch --mirror
```

| Suite | 30 | 60 |
|---|---:|---:|
| reactiva normal | 193/193 | 193/193 |
| reactiva táctil compacta espejo | 194/194 | 194/194 |
| campaña Hielo (combate aislado) | 106/106 | 106/106 |
| mecánicas Hielo (combate aislado) | 37/37 | 37/37 |
| variedad Hielo | 28/28 | 28/28 |
| reemplazos de ritmo Hielo | 38/38 | 38/38 |

La suite final nueva sobre la referencia exacta da **148/193**
(45 fallos), incluyendo la congelación durante TELL, falta de
actualización del blanco y ausencia de caza acelerada. La revisada
da **774 comprobaciones positivas** en sus cuatro modalidades, más
**418 regresiones positivas** de ruta/entorno, total 1.192. Las pruebas
de entorno anteriores usan su propia cadencia histórica; no afirmar
que todas fuerzan `physics_ticks_per_second` distinto.

No se ejecutó la suite CI completa ni se cambió su política.
No se realizó juego humano con móvil físico ni medición FPS real;
se conserva el raster aprobado, las articulaciones, colisiones y
el arte de entorno. Esta evidencia headless no valida por sí sola el
acabado visual en hardware Android ni constituye una captura del
renderizador.

## Auditoría adicional: campaña completa con fauna viva

A petición de la revisión de integración se recorrieron las tres aventuras,
ahora con **todas las criaturas activas desde el inicio**, sin cambiar
colisiones, salud, invulnerabilidad, máscaras ni estados de IA. El conductor
anterior solo comprobaba geometría: no esquivaba a la primera criatura,
intentaba embarcar una única vez y esprintaba bajo carámbanos. Esa estrategia
no debe confundirse con un bloqueo de recorrido. Se conservó su prueba
geométrica y se creó el conductor adicional `test_ice_live_route_v5.gd`.
Usa el salto usual ante siluetas y proyectiles cercanos, modera el eje
cuando ya se ve el gesto ambiental del carámbano, y mantiene el centro del
ascensor mediante control direccional. Si pierde apoyo, vuelve a embarcar.
El salto físico permite corregir el rumbo que el hielo conserva. No
consulta la puntería del enemigo ni su futura trayectoria.

```sh
for phase in 1 2 3; do
  HIELO_SUITE=$phase Godot --headless --path . --fixed-fps 60 \
    --script tools/tests/test_ice_live_route_v5.gd
done
```

| Fase | Censo al inicio | Maniobras de evasión | Llaves, faroles y portón | Vidas al concluir | Tiempo simulado | Comprobaciones |
|---|---:|---:|---|---:|---:|---:|
| 4-1 | 12 | 10 | 3, 2, cruzado y persistido | 3 | 100,93 s | 27/27 |
| 4-2 | 15 | 14 | 3, 2, cruzado y persistido | 3 | 108,73 s | 27/27 |
| 4-3 | 16 | 12 | 3, 2, cruzado y persistido | 3 | 94,32 s | 28/28 |

**82/82 comprobaciones adicionales** a 60 Hz reales. Las tres rutas con la
fauna activa finalizaron con las tres vidas, sin inmunidad inyectada.
Las primeras pruebas de 4-2 perdían vidas junto a carámbanos por el
avance sin atender a su animación; se corrigió el conductor de prueba,
no la mecánica ni el enemigo. En 4-1 los intentos fallidos eran embarques
dependientes de la fase del transporte y se reintentaron con controles.
No se modificó producción durante esta auditoría adicional. Es un
recorrido automatizado reproducible con estrategia, no prueba de una
primera partida humana ni garantía de que un jugador no pueda perder vida.
