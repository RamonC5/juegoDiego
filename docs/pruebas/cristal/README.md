# Cuevas de Cristal · implementación y aceptación 05-cristal

**Base**: `3a6d527d8252974ddca93929a2e1a76c778f3629` (`git fetch origin`).
**Árbol de juego final**: `game/ = 2c602a19ef9a27b8e4b52137771d6c5ed3eec015`; las
revisiones posteriores documentan y verifican este mismo árbol. Encargo
iniciado el 23/12/2026 a las 09:32:22 CET. PR hacia main, sin fusionar.
[Spec](../../specs/gameplay/05-cristal.md) · [Plan previo](ENCARGO.md) ·
[Diagnóstico independiente](qa/diagnostico-base.md).

## Matriz de aceptación

| Requisito | Implementación verificable |
|---|---|
| 5-1: enseñar un par de pulsos con figura y apoyo | La placa de orilla transmite el primer símbolo; el apoyo sólo emite el segundo después de pisada efectiva. Vale en ambos sentidos. La geoda dispone de atril repetible y orden visual, sin depender de un reloj musical. |
| 5-2: placa baja eleva, alta fija, murciélago y salida | Dos alturas reales de terraza, la recepción elevada debe avanzar físicamente y Diego debe aterrizar en su collider. Prismaleta cruza un carril anunciado con la onda baja y descansa en percha opuesta; el segundo pulso no provoca ataque ni bloquea la plataforma. El ascenso diagonal y los estratos tienen elecciones distintas. |
| 5-3: bifurcación, puente corto o galería alta con premio, altura/dirección | La placa en roca, baja o alta, decide el viaje real de las geodas; la primera recepción activa la unión, el segundo apoyo avisa antes del traslado al balcón. El premio especial histórico se recoge por contacto, la ruta baja no lo concede. Los arcos de puentes responden al sentido de orilla y postura clásica. Secuencia final de geoda requiere alturas y regreso. |
| Puente avisa antes de retirar; reintento sin acumulación y recuperación | Aviso por forma y movimiento de al menos 1,317 s medidos; mientras Diego ocupa la recepción no se borra el apoyo. Retirada progresiva vacía y salida por cualquiera de los lados. Un pulso activo por mecanismo, reinicio de farol, pausa, geometría sincronizada incluso a otra altura. |
| Sin sonido y gris, controles actuales, accesibilidad | Símbolos de contorno distintos repetidos en receptores, partitura y pista en pausa, sin añadir botones. Capturas color/monocromo, pruebas de toque normal/espejo, manteniendo el pulgar (8 ticks), teclado de cámara y salto variable. |
| Tiempos y variedad dentro del mundo | Seis tramos repetitivos sustituidos: mica hendida, arco de amatista, estratos gemelos, ascenso diagonal, tridente de cuarzo, balcón de coda. Los retornos y caminos inferiores/altos no evitan llaves. Los 3 tiempos de cada recorrido se miden y se declaran como simulados, no humanos. |
| Calidad 0.45, material propio y lectura | Arte mineral original de 0.45, apoyos y atriles anclados, signos y muescas, portones que se retraen al mismo tiempo que el collider. Eliminación del falso pavimento del fondo de menú en los fosos. No usar arte protegido ajeno ni ampliar/cambiar personajes por deformación. |
| Conservar historia y alcance | 24 aventuras + 8 guardianes contrastados; 21 aventuras restantes y 8 arenas conservan geometría, IDs y comportamiento. Tres llaves, dos faroles sin cura, tres claros físicos, colección ≤100, secretos/tótems, 3/4/5 especies, objetos lanzables en Amatista. Premios históricos trasladados sin cambiar ID ni añadir recompensa obligatoria. |

## Evidencia exacta del árbol jugable

- [Mecánicas](mecanismos-resonancia.md) **1.002/1.002**: 204/204 puentes,
  198/198 geoda/Pantano y 99/99 desvíos Ruinas/Cristal a cada cadencia.
  Las 7 ondas se cruzan físicamente, se rearman, vuelven y advierten.
- [Recorridos](recorridos.md): pruebas de seis rutas, ida y vuelta,
  llaves/faroles, pausa y persistencia. Partidas táctiles con fauna viva,
  normal60 142/142 y alternativa 640/espejo/pulgar mantenido30 164/164; sin
  alterar máscaras, daño, inmunidad ni salud. El conductor es automatizado,
  no prueba humana ni dispositivo físico.
- [Fauna](fauna.md) 141/141 en cada caso 30 y 60, normal y espejo/reducido,
  50/50 capturas en ambos renders; 5-2 ida/vuelta con Prismaleta viva,
  pasos reales en todos los apoyos, derrota del ave no bloquea la solución.
- [Cámara](camara.md) **936/936**, 3 fases × 3 tamaños × 3 modos × 2 cadencias;
  partitura completa y recepción, cuerpo, aterrizaje, hueco real, pausa y
  giro sin invertir desplazamiento. [Retención](retencion.md) 134/134 a
  30/60, más 134/134 GL en 1200 y 640: ocho entradas/salidas desde mapa,
  cero huérfanos, 52 nodos por mapa y guardado anterior intacto.
- [Arte](arte.md): 48/48 base + 48/48 candidata con cámara y escala iguales,
  21/21 compactas reales, 154/154 GL30 + 154/154 headless60 del contrato
  visual. Otros tres biomas renderizados (Coral/Ruinas/Pantano) píxel a píxel
  idénticos. Correcciones de redibujo en reposo y atlas liberado al cerrar;
  no se afirma reducción universal de carga ni FPS de móvil. Se conservó
  arte original 0.45 ante el límite de generación de imágenes.
- Alcance 413/413 a cada cadencia (826): las 32 escenas, incluidos 8 jefes,
  colección, posiciones y cuerpos ajenos, guardados y secretos. Regresiones
  generales recogida 209, contrato 173, cambios fase169, secretos147,
  guardianes220, señales159, transportes189, dibujo retenido11 en cada
  cadencia. Las pruebas incluyen fixtures focales y no suman horas jugadas.
- Rescate independiente 70/70 a30 y 60: caída real en ambas orillas de los
  7 fosos cerrados, apoyo y retorno seguro sin activar la partitura.

## Qué se comprobó y qué no

El [diagnóstico de retención](retencion.md) registra el defecto de dos
expectativas heredadas cuando se separaron premios, sus aserciones físicas
reemplazadas (sin relajar), y diferencias de cadencias fuera del mundo.
Los ensayos del motor a 30/60 son cadencias fijas, no medición de FPS en
hardware. Los archivos de autoría y captura están fuera del APK. La
validación final de GitHub Actions/Android y Windows se reporta en la PR;
no afirmar prueba en teléfono físico ni primera partida humana.
