# Revisión de cámara y sombra de Ramón (22-12-2026)
Base: PR #13, `8e832a1782dd2e084fdadcb08576d477c516eeb0` (APK CI 362). La sombra de Ramón no debe estar adherida a él al saltar; el giro adelante/atrás no debe provocar que la cámara parezca quedarse trabada.

## Contrato
- Conservar mandos clásicos, modo espejo, Acción separada, salto, velocidades, contactos y rutas. La cámara no cambia física, movimiento ni orientación funcional.
- Sombra de contacto en terreno o plataforma realmente transitables; en el aire se separa, se atenúa con la distancia y desaparece sin superficie válida. No dibujar oclusión en un hueco, ni sobre fondos no transitables. Mantener el arte original de la montura y el jinete.
- La cámara se adapta al movimiento efectivo, no lucha contra Diego al invertir la entrada durante el frenado. El fondo corresponde al centro visible. Conservar lectura de obstáculos, encuadres temáticos, límites de fase y pausa.
- Medir antes/después, reproducir con controles táctiles; probar manos invertidas, teléfono/tableta y 30/60 FPS. Distinguir las pruebas del motor, render, emulador y móvil físico.

Referencias: `docs/remaster/escenarios.md`, `docs/REMASTER.md`, `docs/PROMPT_REMASTER_DEFINITIVA.md`, `docs/ESTUDIO_CONTROLES_MOVILES_Y_NADO.md`, `docs/specs/gameplay/01-bosque.md`, `docs/ARQUITECTURA.md`.
