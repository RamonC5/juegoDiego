# Superficie de Costa de Coral · corrección del nado sobre el agua

Base `546ace43c25d95c13f095580cc038e40a30bd00b`. Incidencia del 23/12/2026.
No se cambia el mar, la cámara, la forma de la cápsula, los premios, los ID,
los recorridos, los botones ni los otros mundos. Se revisó la línea pintada
(`CoralWater.visible_surface_y()`) y la física (`play_surface_y()`) en las tres
aventuras y Corazán, y se leyó la especificación 02 y las reglas de diseño 0.45.

## Diagnóstico medido

El origen de Diego está en los pies; el pecho de la malla articulada gira
60 px por encima y el centro de la cápsula está 49 px por encima. Limitar los
pies a 16 px bajo la línea del mar equivalía a permitir un nadador horizontal
con el pecho **43,52 px por encima** del agua. En el canal abierto, el freno
al mantener arriba dejaba los pies a unos 12,55 px; el torso podía estar
46,97 px fuera. La prueba sobre las seis aguas reales (un mar y un canal de
cada aventura) repite arriba, luego nada a ambos lados, y suelta movimiento.
Corazán no tenía el problema: el límite de la cámara ya eran 96 px.

| Muestra real a 60 | Pies tras subir | Torso pintado mínimo lateral | Centro de cápsula mínimo |
| --- | ---: | ---: | ---: |
| Mar base | +16,00 | −43,52 | −33,00 |
| Canal base | +12,55 | −46,97 | −36,45 |
| Mar candidato | +84,17 | +24,65 | +35,17 |
| Canal candidato | +84,08 | +24,56 | +35,08 |
| Corazán base/candidato | +96,00 | +36,48 | +47,00 |

Valores en px relativos a la superficie visible: positivo es bajo el agua.
Primer núcleo de la sonda: base 8/35; candidato 35/35. La onda del agua es
un brillo de ~3 px, no una cota que se mueva al dirigir a Diego.

## Solución

- Calado de flotación de 84 px desde los pies (pecho ~24 px dentro); se limita
  solo la velocidad ascendente, sin una pared invisible ni recolocaciones. Si
  aún falta profundidad, recupera calado por velocidad/aceleración. Cabeza y
  brazos pueden romper la línea de agua al respirar o dar una brazada real.
- La franja de retorno físico por playa anticipa la pendiente en 340 px; el
  canal de balsa, en 260 px. Es una interpolación suave hasta 12 px cerca de
  la arena. La pendiente y los apoyos reales mandan; el calado uniforme en
  toda la costa se probó y rechazó porque bloqueaba el retorno a x=189 px.
- Con las piernas apenas mojadas, pose terrestre; el torso se endereza y el
  giro de 360° entra de forma progresiva al sumergirse. Un ángulo de dibujo
  separado evita discontinuidad cruzando ±PI a poca profundidad. La velocidad
  de giro sigue siendo 14 rad/s. Al salir del agua, se restablece el modo/pose
  secos en el mismo fotograma, incluso si queda lejos del borde horizontal
  del volumen. En canal abierto, una brazada puede producir salto al aire;
  conserva impulso, gravedad y pose terrestre hasta volver al agua. Si cae
  sobre una balsa permanece apoyado seco; Abajo vuelve a sumergir y la excepción
  de colisión desaparece tras descender de la cubierta. La cámara cerrada de
  Corazán mantiene los 96 px y la curva de empuje original.
- No se cambia cómo se calcula el rumbo de lanzar ni los sensores, corrientes,
  orillas, animaciones de brazos/piernas en profundidad ni recursos del avatar.

## Pruebas

Ejecutable Godot oficial 4.7.2; perfiles temporales. Las cadencias fijas son
simulación, no FPS medidos en teléfono. `CORAL_SURFACE_RATE=30` o `60`, acorde
con `godot --headless --path . --fixed-fps 30|60 --script tools/tests/test_coral_surface_integrity.gd`.
La sonda local amplía la comparación inicial: 53/53 a ambas cadencias, en
escenas reales con colisiones, seis aguas y arena de Corazán. En las tres
playas, giro abajo cruzando ±PI (máximo .467/.233 rad a 30/60); arrastre táctil
real arriba→lado y liberación con mitades normales e invertidas; salida al aire
sin fotogramas de nadador por encima del agua y reentrada, incluidos aterrizaje
físico sobre balsa y nuevo buceo. Se aísla combate solo en estas maniobras.

Regresiones a ambas cadencias: orillas 76/76; tacto continuo 93/93; orientación
210/210; buceo 23/23; ruta de balsa y llave con táctil 48/48; objetos 7/7;
fauna sumergida 432/432; depredadores 83/83; pecios 61/61; aventura 2-2 31/31 y
2-3 32/32. A 60, 2-1 32/32, Corazán 55/55; a 30 las mismas dos aserciones
históricas fallaban en la base (pinza en x510,5249 seca y dos lanzamientos
seguidos en la misma abertura de Corazán x833,5297). No se relajan ni ocultan.
Se actualizan únicamente las dos expectativas de flotación antiguas (+32 y
<62, incompatibles con un pecho sumergido) exigiendo calado y centro del
cuerpo dentro del agua, y la posición para iniciar el segundo toque táctil de
salida: la rampa aflora ~65 px antes del borde x del volumen. Conserva el
límite temporal del toque y verifica que no se genera Acción fantasma.

La travesía completa con fauna viva, llaves, faroles, pausas, guardados y meta
se valida aparte (`test_coral_crossing.gd`, sin filtro). A 60 la versión del
calado y rampas obtuvo 119/119, 311,50/271,50/306,18 s simulados, salud 2 en las
tres metas; 2-3 recuperó una muerte real desde el segundo farol. No se trata
como partida humana. Se repetirán las travesías sobre el árbol integrado.

### Resultado final exacto y captura

- Travesía completa final, fauna viva: **119/119 a 30 y 119/119 a 60**.
  30: 311,50 / 271,02 / 306,18 s simulados; 60: 311,50 / 271,50 / 306,18 s.
  Las tres metas con salud 2 y tres llaves. La recuperación de 2-3 no altera
  salud ni invulnerabilidad de producción, usa el menú/farol real.
- Tramos oceánicos: 59/59 a cada cadencia.
- [Comparativa del mismo encuadre del mar de 2-1](mar-antes-despues.webp):
  capturas reales a 1280×720 con Godot gl_compatibility y llvmpipe, cadencia 30;
  recorte idéntico sin reescalar ni retocar. La escena se maneja hacia arriba
  y después hacia la derecha. Núcleo de 2-1 en GL: base 3/16, candidato 16/16.
  La superficie se conserva en su coordenada y el torso baja 68,17 px.
  Reproducible con `CORAL_SURFACE_CAPTURE=<dir>` y la prueba de superficie
  (requiere ventana GL; no es FPS de hardware). No se afirma prueba en móvil
  físico ni que la composición de los escondites haya cambiado en este commit.
