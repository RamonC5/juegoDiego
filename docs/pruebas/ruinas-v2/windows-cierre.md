# Ruinas v2 · cierre de pruebas en Windows

El [checkpoint #388](https://github.com/RamonC5/juegoDiego/actions/runs/51160655632/job/158004752359)
superó las aserciones de Ruinas a 30 Hz y las nuevas de cámara/lectura,
fauna y mecanismos a 60 Hz. La suite de tolerancia táctil de 60 Hz
mostró 29/29, y después el proceso Godot nativo devolvió -1073741819
(0xC0000005), **cero errores GDScript registrados**. No terminó el
resto de suites ni se presenta como Windows validado.

La PR #17 de seguimiento de la primera revisión es independiente:
tiene una ejecución Windows completa y otra con la misma excepción.
No se fusiona esa PR aquí. Se aplica a este arnés de pruebas la misma
secuencia acotada de drenaje de audio con la escena aún viva, antes de
liberarla, que usa la prueba de estrés y la de tolerancia que hereda su
cierre. El helper histórico `flush()` conserva el comportamiento
original para las demás suites; ninguna lógica o sonido del juego se
cambia. La hipótesis de carrera de audio nativo no es una causa probada.

Prueba controlada adicional: la ayuda del binario oficial Godot 4.7.2
describe `--fixed-fps` como cadencia forzada sin sincronización real, y
`--frame-delay 1` como retraso real en ms por cuadro. En Windows se
aplica este último exclusivamente a `test_ruins_imperfect_touch`, no
en producción y sin reintentos ni aceptación de un exit distinto de 0.
Así se puede comprobar si ceder tiempo al motor nativo elimina la
intermitencia sin alterar la física simulada de la prueba.

Linux local, árbol `62d0bad` más el cierre acotado:

| Suite | 30 Hz | 60 Hz |
| --- | ---: | ---: |
| Tacto imperfecto sin/con retraso de 1 ms | 29/29 + 29/29 | 29/29 + 29/29 |
| Estrés óptico | 103/103 | 103/103 |
| Estrés histórico | 127/127 | 127/127 |
| Ornamentación histórica | 27/27 | 27/27 |
| Pesa solar adversaria | 41/41 | 41/41 |
| 8 cambios activos de mapa | 158/158 | 158/158 |

Los registros del tacto imperfecto con y sin retraso fueron **idénticos
byte a byte en cada cadencia**, incluyendo posiciones físicas, tiempos
de nivel y salud. Las 14 ejecuciones terminaron con código 0 y sin
errores. La comprobación nativa queda pendiente del siguiente workflow;
si repite la excepción, se conservará el fallo y no se afirmará que está
resuelto.
