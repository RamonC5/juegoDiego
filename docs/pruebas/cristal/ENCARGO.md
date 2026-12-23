# Cuevas de Cristal · encargo, criterio y plan de aceptación

Inicio 23/12/2026 09:32:22 CET. Base contrastada mediante `git fetch origin`:
`3a6d527d8252974ddca93929a2e1a76c778f3629`, rama `codex/gameplay-cristal`.
La PR será hacia main sin fusionar y no se abrirá antes de una hora de revisión.

## Prompt de diseño

Diseñar tres experiencias de exploración y resonancia distintas, no repetir
una cerradura con más notas. La luz debe viajar de una placa a su receptor,
el apoyo correspondiente debe cambiar físicamente y la recepción debe
repetir la forma del emisor. Enseñar desde suelo firme en silencio y gris;
el jugador ha de poder fallar, observar, elegir y volver sin daño ciego.
Usar la familia mineral original 0.45, superficies pintadas y ancladas,
receptores grabados, animación física de las losas sincronizada con colisión;
evitar prototipos geométricos, falsos apoyos, saturación y brillo intermitente.
La cámara solo ayuda a leer los pies, la siguiente placa y el apoyo real.

## Auditoría inicial

- `CrystalCaves` encierra la segunda llave con la misma geoda y placas
  horizontales: muestra el orden y destellos, pero no transporta físicamente
  una onda con símbolo hasta un apoyo. Debe conservar la llave y su ID.
- `CrystalBridge` ya tiene cinco losas físicas y variantes WAVE/TERRACES/FORK.
  Su reloj cambia alturas, se inicia al acercarse a una orilla y el puente
  se retira al vencer un tiempo, independientemente de los pies. Hay un
  oscurecimiento terminal; se reforzará con forma y movimiento y recuperación.
- `CrystalEchoFork` repite las dos geodas que se juntan mediante un compás
  periódico en las tres fases: no hay elección por recepción de un pulso.
- El encuadre general sigue y−240; 640×360 puede ocultar los pies y el apoyo.
  La ayuda en pausa y los avisos no han de cubrir las figuras ni robar gestos.

## Plan por aventura

1. **5-1**: pareja de pulsos con figuras y recepción sobre dos apoyos; placa
   de orilla repetible; recorrido desde piedra firme y retorno visible.
2. **5-2**: placa baja eleva apoyo, placa alta lo fija. Una criatura alada
   anuncia su cruce tras el pulso y deja libre la recepción siguiente.
   Diferenciar la subida y el retorno; permitir corregir la última nota.
3. **5-3**: bifurcación por dirección y altura, ruta corta o galería alta
   opcional con premio histórico, cierre breve que combina ambas decisiones.

Se sustituirán tramos repetidos (dos por aventura) sin modificar las otras
21 aventuras ni las ocho arenas. Guardados e IDs, tres llaves, dos faroles
jugables sin curación y tres claros de autoría, no más de 100 opcionales,
progresión 3/4/5 especies, secretos y tótems existentes, jefe con lanzamiento.
Conservar mandos clásicos, espejo y teclado; no añadir botones.

## Agentes y verificación

Mecánicas y física; recorridos y contrato de datos; arte/remaster; fauna;
QA independiente y accesibilidad. La integración central verifica árbol,
fichas v2 `--actual`, rutas y pausas, guardados, meta y acceso a Amatista.
Pruebas 30 y 60, comparación visual con cámara y resolución comunes,
formas sin color, sin sonido, compacta, registro de rendimiento y liberación.
No equivale a prueba en móvil físico ni a FPS reales de hardware.
