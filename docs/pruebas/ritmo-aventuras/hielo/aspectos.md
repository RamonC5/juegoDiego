# Lectura de Hielo 4-2 en 20:9 y 4:3

Candidato `3a5ddba` y base `3ba3722`, Godot 4.7.2. Entrada por el selector real, preparado a x12155 en el borde de la segunda garganta; movimiento y Salto mediante eventos táctiles, no emulados como cambios de estado. Combate aislado para ver el encuadre. [Capturas nativas](aspectos-nativos-hielo-4-2.webp), con encuadre vivo, manos normales y espejo con movimiento reducido.

La opción `canvas_items + expand` conserva referencia 1280 × 720 y muestra más superficie de escenario; no amplía a Diego artificialmente:

| Ventana (píxeles) | Lienzo lógico | Borde: nicho / salida (lógico) | Borde: nicho / salida (píxeles, aprox.) | A media bajada (lógico) |
|---|---|---|---|---|
| 1200 × 540, 20:9 | 1600 × 720 | (940, 671) / (1180, 671) | (705, 503) / (885, 503) | (659, 648) / (899, 648) |
| 960 × 720, 4:3 | 1280 × 960 | (780, 791) / (1020, 791) | (585, 593) / (765, 593) | (499, 768) / (739, 768) |

Ambos apoyos se ven antes de decidir y se mantienen fuera de Acción/Salto al bajar; Salto responde sin activar Acción. Los casos con lienzo directo 1600 × 720, directo compacto 1200 × 540 y directo 960 × 720 también muestran todo el primer apoyo y a Diego, sin cambiar zoom (1,0). El directo 960 × 720 se forzó como prueba de estrés; no representa la composición 4:3 del juego. En esa prueba el extremo de la salida derecha queda cerca del botón Acción normal hasta bajar, no así el primer apoyo que hace falta para decidir.

Al cambiar de avance a retroceso en **el mismo dedo**, el eje pasa a −1 y el objetivo de cámara a −170 px en las dos ventanas nativas. La compensación ya aplicada cruza cero en 3 fotogramas simulados; luego no vuelve a empujar hacia delante con ese mismo gesto. En los lienzos compactos de estrés cruza cero en 4–11 fotogramas según tamaño y tasa. Esto no anula la inercia de Diego: a 60 FPS avanza aún 33,4 px como máximo antes de invertir, y a 30 FPS, 29,0 px en la misma sonda. Base y candidato dan exactamente las mismas posiciones, velocidades y contacto con el hielo por tasa. En ambos casos la velocidad final ya apunta hacia atrás. No es regresión de cámara ni depende del formato.

**41/41 comprobaciones tanto a 30 como a 60 FPS simulados.** Capturas en render Godot Compatibility de escritorio, no prueba en teléfono físico ni verificación de muescas o barras del sistema móvil.

Para repetir con la misma versión de Godot (desde la raíz, después de importar):

```bash
for fps in 30 60; do
  perfil=$(mktemp -d)
  XDG_DATA_HOME="$perfil" godot --headless --path . --fixed-fps "$fps" \
    --script tools/qa/ritmo/comparacion/sonda_aspecto_hielo.gd
done
```

Para comparar inercia, ejecutar `contrastar_inercia_hielo.gd` con las dos tasas
y perfiles temporales en cada copia del proyecto. El mismo script puede pasarse
por ruta absoluta; se carga el nivel que corresponde al `--path` indicado.
