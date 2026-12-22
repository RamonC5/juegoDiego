# Cámara · corrección de giro, frenada y recuperación

## Causa reproducida

En la composición común de las 24 aventuras, el sentido del gesto ganaba al
desplazamiento físico en el cálculo de la cámara. Al arrastrar hacia atrás,
Diego aún llevaba velocidad a favor del avance mientras la cámara pasaba de
mirar +170 px a mirar −170 px a velocidad fija de 760 px/s. El cambio de
rumbo visual y la frenada del personaje eran dos relojes sin sincronizar:
el mundo se desplazaba en sentido contrario al movimiento real. El problema
era todavía más evidente en salto, nado y pista de hielo, donde la inversión
de la velocidad es más lenta o el suelo impone su sentido hasta la nieve.

Además, la reaparición heredaba el vistazo lateral anterior. En Costa de
Coral se actualizaba el fondo antes del encuadre final del agua, produciendo
una discrepancia entre la cámara efectiva y el centro utilizado por el
paisaje, especialmente al entrar a un corredor profundo.

## Corrección

- Mientras la intención y una velocidad significativa se contradicen,
  la anticipación mantiene el sentido del desplazamiento físico. No se toca
  el sentido de lanzamiento, la orientación lógica, los controles, el salto,
  la física, el viento, el nado ni los raíles de hielo.
- Solo el vistazo lateral (no la posición de Diego ni la cámara vertical)
  usa un resorte críticamente amortiguado, con integración en segundos,
  frecuencia 5,5 y velocidad máxima de corrección de 540 px/s. Si quedan
  inercias del vistazo anterior, una corrección opuesta al movimiento no
  puede consumir más del 75 % de su desplazamiento real. No anula el avance
  de la cámara durante un giro sucesivo.
- Se descarta el vistazo hacia fuera del mapa, el impulso de otro tramo
  al recuperar el farol y la anticipación que ya no cabe al pasar de un
  lienzo ancho a uno compacto. Se conservan el encuadre temático de agua,
  puentes, lava, hielo y pirámide, el zoom fijo de las aventuras y el de
  las arenas de jefe.
- Antes de transmitir el centro al fondo se culmina el encuadre del bioma
  (incluida la playa de Coral); se usa el centro efectivo de Camera2D,
  no su destino sin límites. No se cambia el arte, el shader ni el
  movimiento reducido del fondo.

## Regresión con la entrada real del juego

Godot 4.7.2, Linux, reloj simulado de 30/60 FPS. Base exacta PR #13
`8e832a1782dd2e084fdadcb08576d477c516eeb0`; mismo test ejecutado contra la
corrección. Se usan las escenas reales de los ocho mundos y eventos
`InputEventScreenTouch` / `InputEventScreenDrag`, aislando el contacto
enemigo para repetir la trayectoria. Se observa después de actualizar
la escena la posición de Diego, velocidad, centro efectivo de Camera2D,
centro del lienzo y centro del fondo. La pista de hielo no simula un giro
que no permita su superficie física.

| Medida en píxeles lógicos (o px/s indicados) | Antes · 30 / 60 | Después · 30 / 60 |
|---|---:|---:|
| Centro de cámara que retrocede mientras Diego aún avanza, tierra | 100,69 / 100,69 | 0 / 0 |
| Idem, salto | 156,22 / 168,58 | 0 / 0 |
| Idem, Costa de Coral sumergida | 147,77 / 147,77 | 0 / 0 |
| Idem, deslizamiento Hielo | 185,86 / 190,96 | 0 / 0 |
| Idem, frente de Islas del Cielo volando con ala abierta | 39,62 / 51,38 | 0 / 0 |
| Contramovimiento acumulado, tres giros tras cambiar de mano en pausa | 144,86 / 170,61 | 0 / 0 |
| Desplazamiento relativo máximo en el roce breve contrario | 50,7 / 38,0 | 5,1 / 4,0 |
| Vistazo residual al reaparecer en el farol (modo normal) | −94,1 / −106,7 | 0 / 0 |
| Pico de corrección lateral en carrera, px/s | 760 / 760 | 540 / 540 |
| Centro efectivo de cámara frente a lienzo/fondo, buceo | 81,974 / 81,974 | 0 / 0 |
| Regresión de cámara (comprobaciones superadas) | 85/134 / 85/134 | 134/134 / 134/134 |

En los CSV completos tomados antes y después, se verificaron los mismos
contextos y las mismas 1.133 muestras a 30 FPS y 2.242 a 60 FPS
(3.375 muestras en total): tanto la posición X como la velocidad X de
Diego fueron **idénticas a la precisión registrada en todas las muestras**.
El cambio no modifica su desplazamiento: únicamente la presentación.
`giro-bosque-60.csv` conserva la muestra pareada de un giro en Bosque
1-1 con idéntica trayectoria de Diego, y los centros de cámara antes y después.

Se distingue el movimiento de cámara de la cámara bloqueada en el borde
del mapa. Con lienzos de 1280 × 720 y 1200 × 540, se comprueba que los
límites, la pausa, el cambio de manos, el movimiento reducido y los
faroles reales mantienen el encuadre coherente. En un regreso sostenido,
el vistazo final llega a aproximadamente −158 px, por lo que también
anticipa el tramo hacia atrás.

La prueba del trazado y refugio de Hielo, incluida la vista lógica
640 × 360, pasa 38/38 a los dos relojes con la versión final. La
verificación complementaria de encuadre de puentes, cámara de jefe,
trayectoria de Tuti, caída vertical, fondo retenido, plataformas móviles,
transición táctil en playa y frente aéreo se comprueba con sus suites
históricas, sin cambiar esos mecanismos.

## Repetición

```bash
godot --headless --audio-driver Dummy --path . --fixed-fps 30 \
  --script tools/tests/test_camera_reversal.gd -- --csv=/tmp/camara-30.csv
godot --headless --audio-driver Dummy --path . --fixed-fps 60 \
  --script tools/tests/test_camera_reversal.gd -- --csv=/tmp/camara-60.csv
```

Antes, importar el proyecto con el motor de `.godot-version`.
Las pruebas no sustituyen una partida humana ni certifican FPS reales,
la latencia táctil de un teléfono físico o la estabilidad del ejecutable
nativo Windows; deben verificarse aparte.
