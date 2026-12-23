# Portones de final de fase · integración y verificación

Especificación: [v2](../../specs/gameplay/portones-final-de-fase.md). [Aceptación del arte](arte/APROBACION.md). El contrato conserva las 24 aventuras y todas las llaves existentes; las recogidas pueden verse en el HUD, las insertadas en la arquitectura. La apertura se inicia después del tercer encaje confirmado, no por inventario. La victoria exige cruzar el vano vivo, no un sensor próximo. La selección libre de mundos y fases queda independiente. No fusionar a main hasta aprobación expresa.

## Base reproducible

Main 74d5c7bd60ec57345044012be9d9acd6fbb8deb7, árbol 6feb30fc57f65f7feef4abc2cbb48fec38f24344. Las 48 muestras base y las 128 maquetas aprobadas están en autoría (no se exportan). La base antigua recogía la tercera llave y hacía desaparecer la hoja completa, además de finalizar por el área de proximidad. La prueba negativa de la nueva regla debe fallar en esa base.

Godot 4.7.2 estable, Linux x86_64, Dummy audio, headless, fixed-fps 60 para pruebas de lógica:
- test_moving_platforms: 27/27.
- test_route_pacing: 546/546.
- test_tuti_objectives: 177/177.
- test_world_04: 76/76.

Estos 826 checks pasaban **con el contrato anterior**. No prueban el nuevo sistema de inserción; sus expectativas de final deben actualizarse para exigir acción, encaje y cruce sin relajar las pruebas restantes.

## Rendimiento base

[Registro base](perfil-base.log) ejecutado en GL Compatibility con Mesa 25.0.7/llvmpipe LLVM 19.1.7, ventana 1280×720, VSync no disponible, límite de 60 FPS y **sin fixed-fps**. En cada primer nivel de los ocho mundos se inicia un fixture de Diego en la meta real, 30 cuadros de estabilización y 60 observaciones; se retira la escena con el helper de audio original. Tras ocho retiros, nodos = 2, huérfanos = 0. No representa partida completa ni tasa de refresco en el teléfono del usuario; comparar números en misma máquina, cámara y condiciones. La memoria de recursos globales permanece caliente tras la primera escena, evaluar incrementos de escena y retorno, no el arranque en frío.

## Resultado local

- [QA independiente](qa.md): las 24 metas, inventario/encajes/órdenes, pausa/reinicio, control real táctil normal/espejo, teclado/mando, carga, montura y agua; pruebas negativas de proximidad, sobrevuelo y teletransporte. 697/697 cruce y 24/24 salidas por cadencia.
- [Evidencia visual](evidencia/README.md): 24 cierres reales abiertos/cerrados/encaje/cruce y clips de apertura; proceso de 14 fases interrumpido por memoria de host, retomado por mundo sin descartar resultados negativos. 120/120 capturas compactas espejo, grises y sin sonido.
- [Gesto con montura y objeto](evidencia/gestos/portones-v4-gestos-rider-object.jpg): único jinete visible, llave/encaje alineados; al mantener avance la montura espera la liberación de su envolvente real y cruza después. 30/60, tres corazones. [Montura 30](montura-30.log), [Montura 60](montura-60.log).
- [Cámara y HUD](camara.md): 963/963 a 30 y 60, 134/134 inversión en ambas cadencias. Pausa y vestuario visibles en ancho lógico compacto, ranuras/contador legibles.
- [Perfil de rendimiento A/B](rendimiento.md): draw calls mediana agregados 1386→1310 (−5,5 %) a igual centro y escala; consumo global caliente tras ocho retiros 241,006→241,172 MiB, 2 nodos y 0 huérfanos en ambos. [Retorno real al mapa](retorno-mapa.md), estabilidad en segunda ronda y liberación de recursos exclusivos.
- [Exportación de datos Android](export-data.md): comprobación de perfiles/raster empaquetados y carga desde ZIP compilado; **no es el APK instalado**.

Se conserva el selector libre, los 24 IDs de fase, los dos faroles internos por fase, las tres llaves y las estadísticas; los ocho guardianes pasan 220/220 a ambas cadencias; el entrenamiento tiene contrato histórico independiente. Para evitar solapes de salida, se desplaza únicamente la posición de las dos raíces finales de 1-2/1-3 conservando las mismas dianas/IDs, se ajustan motivos de decoración cerca del portón y se acota el territorio de la fauna cuyo alcance invadía la aproximación.

Pendientes: GitHub Actions (Linux/Windows y APK firmado/instalado en emulador del SHA de rama), prueba humana en teléfono físico y Windows físico. No afirmar que las 24 aventuras se jugaron completas desde el principio con fauna activa; los bancos locales de puerta preparan el inventario antes de probar los contactos reales y las pruebas de recorrido tienen su alcance específico. No fusionar a main hasta autorización expresa de Ramón.
