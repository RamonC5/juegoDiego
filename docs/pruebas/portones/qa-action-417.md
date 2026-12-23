# Incidencias de la Action 417 y reproducción en 4.7.2

Rama publicada `180370d0` y main `9c72da2`. En Action 417, Android
interrumpió la compilación anterior a exportar APK, en Ruinas 3-2 (control
clásico espejo, alternativa, fauna y daño activos, `--fixed-fps 30`). La
suite obtuvo 130 comprobaciones y 3 fallos encadenados a la muerte ante
Tablizo del balcón. Windows obtuvo 719/719 y salió con 0xC0000005.

## Reproducción A/B

Con Godot 4.7.2 nativo Linux, datos de usuario nuevos e idéntico comando:

| Árbol | Tres aventuras | Solo 3-2 | Daño en 3-2 |
|---|---:|---:|---:|
| main 9c72da2 | 139/139 | 45/45 | 2 |
| portones 180370d0 | 127/130 | 36/39 | 3 |

Ambas ejecuciones alcanzaron las mismas regiones de Ruinas hasta el
último balcón. La tercera colisión ocurrió en x=41590.25, antes de la
zona del portón. Los scripts de fauna son idénticos al main y los
territorios están cubiertos por el contrato de alcance de PR21; no se
atribuye a un cambio deliberado del ataque y no se modifica la fauna.

El conductor histórico saltaba por proximidad ignorando el aviso del
rayo elevado. Ahora reutiliza para Tablizo del balcón la retirada y espera
que ya existía para las pruebas cautelosas, con una aserción adicional
sobre la conservación de salud. La decisión nace del aviso, no de una
coordenada o un tiempo de impacto pregrabados. El enemigo, su daño, el
progreso, las máscaras, las vidas, los tiempos físicos, los puzles y las
condiciones de victoria quedan intactos. Se conservan las comprobaciones
previas de llaves, faroles, muerte, recorrido y guardado; los dos impactos
anteriores siguen ocurriendo. El resto de los enemigos no cambia de
tratamiento en el conductor normal.

Para Windows se reutiliza `CLEANUP.retire_scene` de PR17 exclusivamente al
liberar las escenas de la suite de alcance de fauna; los reproductores
se desvinculan antes de destruir el árbol. No se suprime ningún error o
código de salida del motor. El nuevo resultado de Windows queda pendiente
hasta ejecutar CI nativa.

## Resultado candidato (4.7.2)

- Ruta táctil alternativa espejo a 30: **140/140**, 3-2 con 1/3 de
  salud, 2 impactos, 2 faroles, 3 llaves y victoria guardada.
- Ruta táctil principal a 60: **136/136**, 3-2 con 1/3 de salud y los
  mismos requisitos, entrada real a Escaral en ambos recorridos.
- Tablizo: salud 1→1 durante la retirada/espera a ambas cadencias.
- Alcance (fauna, geometría, guardados y territorios): **719/719** en
  cada cadencia tras la retirada de audio. Sin errores de script ni
  mensajes `ERROR` en los cuatro registros finales.
- APK y cierre del motor Windows aún no verificados por esta ejecución
  local; se exige la Action del nuevo SHA.
