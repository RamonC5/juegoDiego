# Portada B · ejecución de la primera integración
24/12/2026. Base main `787caa6782919df90cedac62a6ada0644a862401`.

Ramón seleccionó B («El farol de los ocho mundos») y pidió no esperar las propuestas (10:31 CET). Se avanza directamente, sin generar concepto A ni exigir elección visual. El generador de arte sigue sin cuota hasta el 27/12 a las 18:08 CET. Esta rama es una integración funcional con arte auténtico previo del juego, **no la ilustración panorámica definitiva** de la spec. No fusionar a main como acabado artístico definitivo hasta completar el paisaje, la dirección de cámara y los recursos dedicados.

## Resultado
- Tuti original como recuerdo luminoso; Diego porta el farol con poses existentes de transporte; Ramón utiliza rig articulado del juego. Terreno con pendiente y sombras de contacto. Están los ocho biomas del archipiélago ilustrado como fondo lejano; su disposición todavía conserva la geometría del arte del mapa, falta composición de valle/horizonte creada específicamente para B.
- Cielo, archipiélago, brillo de Tuti, terreno y personajes son capas separadas. Movimiento continuo de cámara de 16 s, poses, brillo, y parada accesible. No se cargan escenas jugables bajo el título. Quedan pendientes el movimiento local dedicado de agua, nubes y lava y el paisaje independiente de alta calidad.
- Logo multicolor con volumen, JUGAR centrado abajo, iconos pequeños de historia/ajustes con área táctil de 48px mínimo. Panel de ajustes pausa movimiento, preferencia persiste. Arranque, historia y ocho mundos desbloqueados intactos.
- [1280 × 720](portada-1280.webp), [640 × 360](portada-640.webp), [movimiento reducido](reducido.webp). Capturas adicionales generadas localmente: 1440 × 648, 1024 × 768, ajustes y cuatro fases del ciclo (4,8,12,15.95 s).
- 108/108 comprobaciones a 30 y 108/108 a 60 con cuatro tamaños y 961 muestras de fase por tamaño. Regresión de entrada 3935/3935, película Compatibility 21/21. Suite completa manual no ejecutada; modos CI 15 construcción y 64 manual.
- Render Compatibility llvmpipe: 141 llamadas de dibujo observadas en los cuatro tamaños; V1 64. No equivale a medición de FPS en dispositivo. Falta perfil de rendimiento real y validación humana/Android. No afirmar cumplimiento artístico íntegro.
