# Ruinas · tolerancia del gesto y rectificación

Ensayo focal adicional sobre `d18f9c2` con Godot 4.7.2, lienzo
1200×540 y mandos clásicos separados. `test_ruins_imperfect_touch.gd`
usa eventos de pantalla reales, movimiento automático y **salto variable
predeterminado**. No escribe estado de arena, orientación, contrapeso,
puerta o llaves. Prepara la posición inicial de cada caso sobre suelo.
Durante 3-2 la fauna completa y las máscaras originales permanecen activas;
3-3 aísla fauna únicamente para medir la geometría del salto fallido.
Ningún caso utiliza invulnerabilidad de prueba.

| Situación | Gesto deliberadamente impreciso | Resultado |
| --- | --- | --- |
| 3-2 · huir del escarabajo | Arrastre 24 px horizontal con 3 px de deriva, 0,90 s | Avanza 145,7 px, entra en refugio sin perder vida. |
| 3-2 · nicho | Pulsación Salto desplazada −22/+18 px del centro, 0,035 s | Pico 134,3 px; aterriza y502; pie 20,5 px a izquierda del centro del pedestal. |
| 3-2 · tocar mando | Arrastre abajo 25 px, deriva 9 px, hold 0,13 s | No gira; se puede soltar y volver a probar. |
| 3-2 · rectificar | Mismo arrastre, hold 0,38 s. Observa finalizar el derrame, elige el espejo tapado y vuelve a tocar para elegir el otro | Con cobertura [1,0] selección 0 no ilumina ni abre; selección 1 abre físicamente tras 1,90 s. Salud 3/3. |
| 3-3 · pedales | Mismo arrastre corto, errores físicos −20,0 / +26,8 / −24,2 px respecto al centro de los mandos | Los pedales responden sin necesitar centrar el pie. Un hold corto no gira; se corrige el espejo superior con un contacto adicional. |
| 3-3 · soltar peso | Mantener 0,78 s y soltar sin terminar | Lente sube al 49% y vuelve a 0%. Reintento completo en la misma posición enclava los haces y deja la puerta abierta después de soltar. |
| 3-3 · salto equivocado | Pulsar Salto sin desplazarse, demasiado a la izquierda de la primera losa | Pico 130,3px, vuelve de verdad al suelo y599,9. Arrastre corto para rectificar y nuevo salto a la losa; después doble salto accede a lente y salida. Recoge la última llave sin perder vida. |

**Resultado: 29/29 a 30 y a 60 FPS**, mismas métricas en ambos.
3-2: 15,17 s simulados del encuentro al mecanismo abierto, incluyendo
esperar deliberadamente un derrame; 3-3: 17,18 s desde los pedales hasta
la llave, incluyendo errores. No son tiempos de primera partida humana.

En una ejecución de exploración anterior, elegir y cambiar cerca del
límite de un ciclo de arena retrasó la recepción hasta 7,05 s; nunca
perdió vida ni quedó atrapado. La prueba final espera que el derrame
termine, tal como puede leer el jugador en el nicho; evita depender de
una ventana subsegundo y confirma la selección errónea contra arena
real, no contra un reloj fijado. El indicio de siguiente derrame es
importante para explicar esa espera. No se observó necesidad de
contacto al píxel o de mantener pulsado Salto de forma precisa en estos
casos, pero queda el ensayo humano con un niño en móvil físico.

Comando reproducible:

```sh
godot --headless --path . --fixed-fps 30 --script tools/tests/test_ruins_imperfect_touch.gd
godot --headless --path . --fixed-fps 60 --script tools/tests/test_ruins_imperfect_touch.gd
```

Repetido además con la cámara final 66b77b5: **29/29 a 30 y 60 imágenes/s**, mismos resultados de tolerancia. El agrupado posterior del render no modifica mandos ni cuerpos.
