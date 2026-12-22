# Pantano de Raíces · navegar y sobrevivir

[Encargo de revisión](ENCARGO.md) · [Especificación 06](../../specs/gameplay/06-pantano.md) · [Física](fisica.md) · [Fauna](fauna.md) · [Arte y rendimiento](arte.md) · [Ocho capturas de maniobras](recorridos.md). Base `d51c74f7b87c44179d32bb4a8e9e74c7994a12ff`, `origin/main`, Godot 4.7.2 oficial con el SHA-512 del repositorio. Sin cambio de versión, desbloqueos, prólogo o guardianes. La PR es una revisión independiente, **sin fusión a main**.

## Tres experiencias en el mismo bioma

| Aventura | Qué decide Diego | Recuperación |
| --- | --- | --- |
| **6-1 · El primer manglar** | Aprender el peso de proa, centro (freno) y popa; atracar en un nuevo canal somero después del claro central para subir por la raíz hacia la segunda llave. | Dos raíces bajas laterales de 136 px antes de la caída profunda; el tronco acude a ambas orillas y permite volver. |
| **6-2 · El muelle sumergido** | El nivel del agua cambia automáticamente. Embarcar, desembarcar a las raíces que revela la bajamar, leer las burbujas de Lodolapo, o escoger las raíces altas sin esperar el ciclo. | Pleamar devuelve la balsa al amarre alcanzable; no elimina el vado ocupado. Cambiar la marea desde ambas orillas y continuar por altura. |
| **6-3 · El corazón del pantano** | Cargar el contrapeso central de la cubierta para elegir el cauce inferior rápido; frenar y agacharse bajo una rama sólida, o navegar por el remanso alto, con descansos. Más adelante, un pez emerge del agua hacia la proa en movimiento. | Una orden hecha bajo el techo espera hasta despejarlo; se puede invertir, saltar al descanso y recuperar la balsa. La emboscada fija su trayectoria con aviso; frenar la evita, ignorarla cuesta un corazón sin expulsar necesariamente al agua. |

**Contrato de campaña:** 3 llaves distintas por aventura (se conservan los IDs, posiciones y salida), 2 faroles jugables sin curación y 3 claros físicos; colección 74/80/86 opcionales, secretos y tótems aprobados, 23/27/25 plazas de fauna con 3/4/5 especies. Mismos controles y guardado v1, sin nuevos botones. Manglón conserva su arena y daño por objetos lanzados. Los otros 21 niveles y los ocho guardianes se contrastan con un fixture independiente de la base, no con las versiones posteriores.

## Lectura en pantalla pequeña

El agua ya no queda por debajo de un encuadre que sigue solo los pies. La cámara anticipa la cota del siguiente canal, el tronco y la raíz física de rescate, ajusta solo el desplazamiento vertical (sin cambiar zoom ni giro global) y mantiene hueco superior para el salto. En lienzo lógico de 1200×540 se ha medido que la cubierta y el agua quedan dentro del encuadre, en lugar de la superficie fuera de pantalla de la base. HUD compacto conserva identidad, objetivo en pausa y separación de Acción y Salto. Las mareas, avisos y pausa no dependen de sonido ni de color.

El tratamiento gráfico utiliza raster de la remasterización existente, no textura generada de menor calidad ni recursos de terceros. Se intentó generación original adicional; el servicio devolvió límite temporal 429. Se reutilizan las ilustraciones de manglar, raíces pintadas, corteza, agua reflectante y zócalos originales, con apoyo visual alineado a su collider, amarres, poleas y cuerdas conectados a la geometría. Se atenúan las decoraciones lejanas que parecían apoyos. La carga de los raster específicos se realiza solo al dibujar instancias de Pantano activo. No se proclama que el rendimiento en teléfono físico haya sido medido.

## Validación reproducible

Importar recursos primero con `godot --headless --audio-driver Dummy --path . --import`. Ejecutar cada suite con `godot --headless --audio-driver Dummy --path . --fixed-fps 30 --script tools/tests/<suite>.gd` y repetir a 60 FPS con un perfil limpio. Para las rutas alternativas, `PANTANO_ROUTE_ALTERNATE=1` ejecuta la misma suite y escoge raíces altas en 6-2, remanso de descanso en 6-3. Para la prueba de fauna compacta, `SUPER_DIEGO_SWAMP_FAUNA_COMPACT=1`.

La suite de aventuras recorre las escenas continuas desde inicio hasta meta mediante entradas normales y apoyos físicos. Se aísla combate para hacer repetible la ruta; la fauna se comprueba por separado con daño, aparición, evasión y apoyos reales; las demostraciones focalizadas se inicializan en la orilla antes de la maniobra, no en la posición final. No se atribuyen los tiempos sintéticos a una primera partida humana. Se mantienen los presupuestos antiguos de las fichas como estimaciones, sin agregar esperas artificiales.

Las pruebas de salida al mapa se hacen con los botones reales de selector y pausa (señales de interfaz), en nueve transiciones repetidas con balsa o marea activa; comprueban liberación de caja física, personaje, mecanismo y escena, no solo el contador de nodos desde el inicio. La prueba en Android abre las tres aventuras mediante toques, ejecuta Salto y vuelve por Pausa; no constituye una partida humana completa ni teléfono físico.

El estado final de verificaciones y enlace de descarga se registra en la PR. No se certifica una partida de un niño de 10 años ni un dispositivo físico; Windows nativo y APK instalado en emulador son pruebas separadas de la simulación local.

### Resultados locales de revisión

Todas las cantidades indican aserciones automatizadas, no personas ni partidas humanas. Los recorridos usan entradas de juego y colisiones reales.

| Suite | 30 imágenes/s | 60 imágenes/s |
| --- | ---: | ---: |
| Tres rutas principales (sin presión de fauna) | 92/92 | 92/92 |
| Dos rutas alternativas (sin presión de fauna) | 70/70 | 70/70 |
| Tres rutas principales con fauna activa, sin inmunidad | 60/60 | 60/60 |
| Dos rutas alternativas con fauna activa, sin inmunidad | 48/48 | 48/48 |
| Navegación / marea / compuerta / rescate | 65 + 59 + 14 | 65 + 59 + 14 |
| Superficie de agua y flotación de casco | 71/71 | 71/71 |
| Fauna y avisos, normal y compacto | 71 + 71 | 71 + 71 |
| Cruces focales con fauna viva / maniobras | 43 + 21 | 43 + 21 |
| Inversión, toque clásico y espejo, pausa, tamaño compacto | 18 + 66 + 108 + 36 | 18 + 66 + 108 + 36 |
| Cámara 1200×540 / 640×360 | 29 + 30 | 29 + 30 |
| Estrés independiente y transición con mecanismos activos | 30 + 133 | 30 + 133 |
| Presentación y alcance de referencia | 58 + 385 | 58 + 385 |
| Regresión histórica Cristal/Pantano y rutas antiguas | 180 + 47 | 180 + 47 |

En la ejecución de rutas con fauna activa, los cinco itinerarios llegaron con 3 de 3 corazones, cero impactos, inmunidad artificial máxima 0.000 s y meta/guardado reales; tiempos de simulación 123,85 / 137,20 / 145,93 s por principal y 135,30 / 148,98 s por alternativas, iguales a ambas cadencias. Un golpe sí es posible si se ignora el aviso de Turbiona. La suite de estrés reproduce una caída real y reintento desde farol conservando dos llaves y cinco premios; verifica vadeo tardío, retorno del tronco, y reversión en rama sólida. La medición de agua usa 19.500 muestras físicamente sobre casco y excluye el frame de teletransporte de reintento donde el contacto anterior ya no coincide con los pies.

Las siete fichas pasan `validar_dinamicas.py --actual`; las 21 pruebas Python de preparación Android también pasan. La extracción local de recursos Android (no un APK instalado) reconoce escenas/scripts de Pantano. El APK firmado y la prueba en emulador Android y ejecución nativa Windows se verificarán en Actions contra el SHA publicado.

Sonda táctil adicional: `test_swamp_full_touch.gd` recorre 6-1 íntegra por eventos ScreenTouch/ScreenDrag reales (no eje virtual); normal a 60 y espejo a 30, 19/19 en cada uno, 124,25 s de simulación, 3 llaves, dos faroles, 3 corazones, cero impactos e inmunidad cero. `PANTANO_TOUCH_MIRROR=1` selecciona la segunda configuración. No es una persona jugando.
