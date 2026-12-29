# Ocho guardianes · 29 de diciembre

Base verificada en GitHub y Git, 3a664365b8d544268f609254222f110437b9caf8 (0.45.0). La rama anterior quedó en d51c74f. Se repiten las pruebas sobre la versión actual. Coral V9 sustituye la arena sellada. Ver [especificación](specs/gameplay/jefes-finales.md).

| Rival | Objetivo | Estado |
|---|---|---|
| Nudor | Horquillas y balanceo | Victoria en Godot Linux |
| Corazán | Bombas y cambio de medio | Victoria en Godot Linux |
| Escaral | Espejos | Victoria en Godot Linux |
| Ventisquín | Frenada | Victoria en Godot Linux |
| Amatista | Eco | Victoria en Godot Linux |
| Manglón | Contrapeso | Victoria en Godot Linux |
| Alisol | Térmicas | Victoria en Godot Linux |
| Calderón | Forja | Victoria en Godot Linux |

## Recursos y comprobaciones

- a6b333c, b3122dc, 8f37ba3, 783e005 y 6246a4d integran los retos y el control de impactos. Se conserva Coral V9. Los siete primeros jefes cuentan con un cierre y la forja con dos.
- 3c65247 y ad1e0ea integran los mecanismos, 32 poses repartidas entre ocho atlas acting_v002 y ocho señales WAV. Los golpes reutilizan el rig articulado. Las indicaciones de fase se pueden leer sin sonido.
- 708 comprobaciones en 11 suites con Godot 4.7.2, Linux sin pantalla. Se incluyen las ocho victorias físicas, el arsenal, las poses, la táctica, el encuadre y los reintentos. Las rutas automatizadas conocidas no miden el tiempo de descubrimiento.
- 74d44be produjo 81 imágenes en Actions 52420116662. La revisión de aperturas y finales detectó que el panel cubría siete escenarios. Esta revisión desacopla la indicación del cálculo de altura del panel. Repetir las capturas antes de aceptar.
- APK local ARM64 firmado y exportación Windows completados. La ejecución 52420116535 marcó recursos retenidos al salir de la exportación. Se ha eliminado la dependencia circular entre el controlador y el tipo de la arena. Verificar de nuevo en CI.

Pendiente de aceptación completa de 4.1–4.4, hojas de modelo y expresiones, comparación en dispositivos, vídeo continuo de victorias y fallos, rendimiento, accesibilidad y pruebas observadas con público infantil. Al reanudar, ejecutar git fetch origin --prune e integrar los avances de main. Mantener la PR abierta.
## Resultado de la repetición · 791990e

El panel corregido deja visibles las ocho arenas en las capturas de apertura y desenlace. La cruceta se superpone parcialmente a Ventisquín en la derrota. Falta validar en distintas áreas seguras de móvil.

- [81 capturas de las rutas reales](https://github.com/RamonC5/juegoDiego/actions/runs/52462741767). Se revisaron avisos, ataques, aperturas y finales en Linux con Compatibility. No equivalen a vídeo continuo ni a ejecución nativa de Windows o Android.
- [APK de pruebas 0.45.0-ci.486](https://github.com/RamonC5/juegoDiego/actions/runs/52462741742). Compilación correcta, ARM64, código 1486. Verificados SHA-256 y firmas v2 y v3. Exportación de Windows x64 verificada como archivo, sin partida física.
- 817 comprobaciones, 15 suites, cero fallos. Poses 80, encuadre 6, Nudor 36, Corazán 49, Coral táctil 10 y arsenal mixto 16, rutas 3–5 y 6–8 con 25 y 15, tácticas 31, guardianes 123, roles 12, arenas finales 45, arsenal 286, cometa 27 y parapente 56.
- El acabado artístico y las comprobaciones físicas de los apartados 4.1–4.4 siguen abiertos. Revisar la lectura de la fase, especialmente durante los ataques que comparten rig, y contrastar los tiempos de rutas conocidas con primeras partidas observadas.
