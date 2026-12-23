# Ruinas del Sol · adversarios de la pesa y del contrapeso auxiliar

El recorrido opcional de 3-2 no debe castigar al jugador que permanece abajo, ni rearmarse a la vista. Se auditaron el contacto físico, la cámara, la tolerancia de la ruta inversa y la reaparición. El apoyo principal, la repisa, el cristal elevado y sus identificadores se conservan; no se añade otro botón.

## Masa dentro del dibujo

La pieza original de `parts.webp` se conserva sin estirarla: celda de 160×160 ilustrada a diámetro 70 px, rotación compartida con la cuerda y la consulta de colisión. El círculo de daño se hace conservador (radio 17,5 px, desplazamiento local 14 px). El muestreo de centros de píxel del alfa importado por Godot da **5024/5024 con alfa ≥0,5** dentro de ese círculo. El círculo anterior (18 px, desplazamiento 15 px) alcanzaba 58 píxeles transparentes de su última franja inferior. No se agranda la zona de daño ni se modifica la silueta. Se verifica que el último corazón aún se pierde por contacto con la cápsula que usa el protagonista, durante la oscilación real y con ambos visibles; no durante el aviso ni al esperar en el extremo.

## Rearme no visible

El radio mínimo 630 px no bastaba para evitar un salto de pose al volver a colocar la pesa. En la sonda anterior al cambio, por dirección táctil suave a 1200×540, Diego alcanzó x40740,9 a 93,34 px/s; el centro de la masa antigua seguía dentro del lienzo (30,62; 357,64), pero en ese instante pasó de REST a IDLE y cambió de extremo. No fue una suposición geométrica: se reprodujo al caminar en la escena real.

Se exige distancia mayor de 630 px **y** que todo el recinto de piezas que cambian (arco de aviso, cuerda, raster rotado y marca de repisa) abandone el rectángulo de la cámara. Si todavía es visible, el giro iniciado finaliza o la pesa conserva REST. El rearme explícito al volver al farol no depende de la cámara. No se modifica la duración del aviso ni del golpe.

| Lienzo y maniobra real | 30 FPS, distancia de rearme | 60 FPS, distancia de rearme | Piezas visibles durante el rearme |
|---|---:|---:|---:|
| 1200×540, marcha suave normal | 751,28 px | 749,35 px | No |
| 640×360, marcha agachada suave en espejo | 696,46 px | 695,17 px | No |

Ambas maniobras dejan a Diego fuera del radio mínimo mientras la pesa todavía se ve y se conserva la pose REST hasta salir por completo. En ventana reducida real de 480×360, retroceder durante WARNING reinicia el tiempo del aviso y no acumula tiempo oculto; el margen inferior al HUD del anillo durante cuenta fue al menos 80 px. Salir de cámara durante SWING permite que termine sin daño a distancia; al regresar dentro del radio permanece en REST. Movimiento reducido elimina la vibración decorativa pero mantiene cuenta y oscilación.

## Contactos, vuelta y contrapeso de 3-3

Se alcanza la repisa de 3-2 con dos saltos desde suelo por la derecha y se esperan aviso y golpe en el borde, se recogen premio y cristal por contacto, se desciende hacia la izquierda y se regresa. La derrota por el último corazón abre el menú real; el toque de Volver al farol rearma el ciclo y los dos identificadores del premio/cristal permanecen en el archivo de colección.

En 3-3 se provoca una carga fallida con los espejos erróneos: el contrapeso llega a y478 y la lente a y378 pero no se enclava. Al liberar en suelo se mide una holgura mínima de **6,000–6,039 px** entre la cápsula vertical real y la cara inferior del contrapeso, sin intersecciones de forma; ambos cuerpos regresan a y415/y535. Se alcanza la cresta con salto anticipado pero la puerta sigue cerrada. Es posible volver al suelo, rectificar ambos espejos, fijar los apoyos, saltar desde suelo a la bandeja y478 por contacto real de suelo, subir a y378 y retornar desde la cresta a la lente y al suelo sin perder vida ni fijación.

## Evidencia local y límites

Godot 4.7.2 oficial, catálogo real, fauna aislada para medir sólo colisión/mecanismos. `test_ruins_pendulum_trap.gd` mantiene 19/19 comprobaciones; `test_ruins_pendulum_adversarial.gd` obtiene **41/41**. Cada suite se repite a 30 y 60, mando táctil normal y compacto/espejo, cuatro combinaciones por suite, sin errores ni fallos. El ensayo no mide FPS físico de un teléfono ni sustituye una partida humana.

```bash
godot --headless --audio-driver Dummy --path . --script res://tools/tests/test_ruins_pendulum_adversarial.gd --fixed-fps 30
RUINAS_TRAP_COMPACT=1 godot --headless --audio-driver Dummy --path . --script res://tools/tests/test_ruins_pendulum_adversarial.gd --fixed-fps 60
```
