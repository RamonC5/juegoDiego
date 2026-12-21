# Cumbres de Hielo · elegir dónde frenar

Esta revisión parte de `origin/main` en `c6fa91357e8cb39fba18ce07db6a7dccc16c5acd` y desarrolla la [especificación de jugabilidad](../specs/gameplay/04-hielo.md). Las tres aventuras cambian la decisión que toma Diego, no el número de vidas ni la forma de manejarlo.

| Aventura | Decisión | Recuperación |
|---|---|---|
| 4-1 · La senda del deshielo | En la bajada, alternar hielo y nieve profunda. Cruzar con impulso y saltar a la repisa alta, o frenar para tomar la curva baja. | La vía inferior recibe un salto corto; el premio de la repisa sigue siendo opcional. |
| 4-2 · La gruta de carámbanos | El goteo y el temblor anuncian la caída. Provocarla desde nieve al margen de la patrulla, o cruzar de una vez con impulso. | La espera no obliga a combatir ni se produce daño por un aviso o una caída fuera de plano. |
| 4-3 · Las aristas quebradizas | Enlazar rampas, adelantarse a la fractura y saltar a un transporte que se ve desde la cornisa. | El transporte vuelve a la zona de embarque. Un salto corto tiene una ruta baja que devuelve a Diego al recorrido. |

La estela se dibuja a partir de la velocidad y del contacto con el hielo; el polvo opaco distingue la entrada en nieve. No alteran la colisión, se detienen en pausa, se limpian al reaparecer y se omiten con movimiento reducido. Las decisiones no dependen de que el jugador distinga colores ni tenga el sonido activo.

## La bajada y la espera protegida

- **4-1:** la curva empieza en x≈1450. El banco corto queda entre x=1558 y 1607, a y=571. Mantener el impulso hacia el borde alto abre el salto a la repisa de x=1975–2190, y=448; la curva de retorno baja entre x≈1824–2144 y desemboca al nivel del suelo. Las colisiones siguen los perfiles dibujados. Un copo existente señala el retorno en (2120, 478); conserva el identificador de su plaza y no añade colección al presupuesto.
- **4-2:** el refugio de nieve de x=5570–5720, y=600, precede al carámbano de x≈5860. Soltar o frenar sobre el banco provoca el aviso desde fuera de la zona de impacto; mantener el avance pospone el aviso hasta la aproximación más corta y da la ventana para cruzar de una vez. Gotas, oscilación y sombra anuncian el peligro en pasos distintos. La caída no golpea si la zona de impacto queda fuera de la vista.

## La cornisa y el transbordador

En 4-3 las cornisas altas están en las gargantas x≈3205 y x≈18140 de la escena. El contacto arranca la fractura hacia delante; al entrar del otro lado, invierte el orden. La primera losa cede después de 0,59 s y las cinco siguientes, con 0,125 s de separación. Cada losa mueve su propia colisión. Los tres apoyos inferiores de cada garganta quedan a y≈689, 751 y 694, desde donde se recupera altura con las rampas existentes.

En la primera garganta, el transbordador tiene dos puntos visibles: (3455, 408) y (3641, 352). Parte por contacto al embarcar; tarda 1,65 s en cada sentido, con 1,15 s para apearse arriba. La vuelta no depende de que Diego siga encima.

## Contrato de campaña

- Las tres escenas reales y Ventisquín se conservan. Se mantienen los controles actuales en pantalla, espejo, teclado y mando. No se toca el acceso libre de `main`, el prólogo ni los otros mundos.
- Cuatro zonas de nieve por fase, dos faroles jugables sin curación y los tres claros físicos de autoría. En las dos primeras fases, el banco del claro sin sensor se reutiliza para plantear la decisión; el claro físico no desaparece.
- Tres llaves distintas abren la puerta. Un atajo no las sustituye. Se conservan el secreto aprobado, el tótem, los identificadores de premios y de guardado y la progresión de fauna 3/4/5. Los presupuestos conservan 74, 80 y 86 piezas opcionales, incluidos cristales y fragmentos, bajo el tope de 100. La colección no condiciona al jefe ni a la puerta.

## Capturas

Escenas reales de Godot 4.7.2 con render Compatibility en Linux:
[estela en 4-1](../pruebas/hielo/4-1-estela.jpg) ·
[salto hacia la repisa](../pruebas/hielo/4-1-salto.jpg) ·
[goteo en 4-2](../pruebas/hielo/4-2-goteo.jpg) ·
[caída del carámbano](../pruebas/hielo/4-2-caida.jpg) ·
[fractura en 4-3](../pruebas/hielo/4-3-fractura.jpg) ·
[embarque en el transbordador](../pruebas/hielo/4-3-transbordador.jpg).
El guion `tools/tests/capture_ice_gameplay.gd` encuadra cada tramo para mostrar el efecto; no simula completar la fase.

```bash
godot --rendering-method gl_compatibility --fixed-fps 60 --path . --script tools/tests/capture_ice_gameplay.gd -- /tmp/cumbres
```

## Verificación

Las [fichas v2](../DINAMICAS.md#cumbres-de-hielo--una-decisión-por-fase) conservan los campos de orden y tres claros del esquema documental. Eso no es un prerrequisito real ni tres reapariciones. Sus tiempos son presupuesto de autoría, no medidas de una partida real.

Ejecutar desde el repositorio:

```bash
python3 .agents/skills/crear-dinamicas-salto-heroes/scripts/validar_dinamicas.py --actual \
  docs/niveles/world_04_level_0{1,2,3}.json \
  docs/dinamicas/{curvas_peraltadas_hielo,carambanos_cumbres,impulso_hielo,cornisa_fractura_progresiva_hielo}.json
for fps in 30 60; do
  godot --headless --fixed-fps "$fps" --path . --script tools/tests/test_ice_campaign_acceptance.gd
  godot --headless --fixed-fps "$fps" --path . --script tools/tests/test_ice_mechanics_acceptance.gd
done
```

El recorrido completo maneja a Diego con controles virtuales, sin llevarlo directamente a la meta, y aísla el combate. En ambos faroles, la activación es por contacto; se inyecta la derrota para verificar la recuperación por el menú real. La prueba comprueba las tres llaves, la pausa durante el movimiento, la llegada a meta, la escritura de tiempo y llaves y la reapertura del perfil. También confirma que el destino de Ventisquín es cargable y no aparece ganado. Las pruebas focales aíslan los mecanismos.

Con Godot 4.7.2, el recorrido de aceptación pasó **105/105** a cada tasa. Son segundos del cronómetro simulado, con el combate aislado, no minutos de una primera partida. La pausa y los reintentos se ejercitan por separado en el mismo recorrido.

| Fase | A 30 FPS | A 60 FPS | Pico en contacto con pista |
|---|---:|---:|---:|
| 4-1 | 84,50 s | 83,82 s | 636,5 px/s |
| 4-2 | 87,47 s | 86,80 s | 636,5 px/s |
| 4-3 | 91,43 s | 90,80 s | 620,0 px/s |

Las mecánicas específicas pasaron **26/26** a cada tasa. Entre otros resultados, en 4-1 la entrada suave llega a la nieve a 236,2 px/s y se detiene antes del borde; otra pasada consigue el aterrizaje alto y el copo mediante el salto normal. En 4-2 se valida la espera fuera de las patrullas, el cruce rápido antes de que el daño alcance a Diego y un solapamiento forzado fuera de cámara que no le resta vida. En 4-3, las losas se desprenden en secuencia, el carril inferior recoge al personaje y el transbordador lo lleva 186 px por contacto y vuelve al muelle de entrada.

Además, `test_ice_phase_variation.gd` pasó 28/28, `test_ice_banked_routes.gd` 37/37, `test_ice_descents.gd` 19/19 y `test_biome_solhielo.gd` 113/113 en Linux. Los contratos de ritmo y recogida aprobaron 546/546 y 209/209, respectivamente. El validador comprobó las siete fichas con `--actual` y sus 24 pruebas unitarias.

La validación automatizada no equivale a una primera partida en un móvil físico ni a una prueba de dificultad con jugadores de diez años.
