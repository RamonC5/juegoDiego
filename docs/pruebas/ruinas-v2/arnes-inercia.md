# Corrección del conductor histórico de travesía, sin tocar producción

[Workflow #390, Linux](https://github.com/RamonC5/juegoDiego/actions/runs/51168520094/job/158032045001):
las suites generales llegaron a la travesía ampliada de 3-1. Falló la
aserción de retorno del pórtico y, por consecuencia, su tramo
(8/10); el pie real estaba en (18206,99; 599,933), sobre el suelo
correcto. El objetivo del arnés era x18170 con tolerancia36: la
inercia de la marcha superó ese margen por 0,99 px. No hubo
fallo de exportación Android porque aún no se llegó a ella.

La orden exacta de CI se reprodujo en local sobre `8edcfbd` con
Godot 4.7.2 y perfil temporal:
```bash
RUINAS_SUITE=1 godot --headless --fixed-fps 60 --path . --script tools/tests/test_world_03_traverse.gd
```
3-2 reproducía el mismo problema (fin de cantera x18059,74 frente
a objetivo18020, suelo599,93); 3-3 volvía del cristal elevado a
x40015,13, y439,99 frente a x40055. Los apoyos se alcanzaban, no era
una colisión falsa. El test heredaba un conductor marino que
consideraba llegada una distancia <8 px a máxima velocidad y
soltaba el eje durante ocho ticks antes de comprobar el apoyo.
El conductor de salto histórico sólo comprobaba la altura.

El arnés terrestre comprueba la posición y velocidad tras frenar
con el propio mando; no acepta antes de que la distancia vuelva
a estar dentro del margen anterior. Salta con guía amortiguada,
mismo contacto de suelo, hasta tres reintentos reales, y exige
posición horizontal próxima además de la altura original. No
alarga tolerancia ni modifica producción. La prueba focal de
los relés entra por el flanco libre del mismo pedal, antes de
agacharse, porque la losa vertical auténtica puede elevarlo
si permanece en su borde.

Verificado por el equipo de niveles, rama exacta final más sólo
estos tres archivos de pruebas:

| Travesía sin combate, mismas escenas reales | 30 imágenes/s | 60 imágenes/s |
| --- | ---: | ---: |
| 3-1 principal | 23/23 | 23/23 |
| 3-2 principal | 28/28 | 28/28 |
| 3-3 principal | 30/30 | 30/30 |
| 3-1 alternativa | 25/25 | 25/25 |
| 3-2 alternativa | 29/29 | 29/29 |
| 3-3 alternativa | 31/31 | 31/31 |
| Cámaras pirámide principal/alternativa | 91/91 + 93/93 | 91/91 + 93/93 |
| Separación rayos de relés y premios | 16/16 | 16/16 |

**732/732** comprobaciones en las 12 travesías y suites focales (332 + 368 + 32), sin errores de ejecución.

El árbol Git de `game/` permanece exactamente
`4c02b98b6e9336b177a382d6794d7c631ddfc4fa`. Se repite el
workflow completo; no se declara un build de Android validado
hasta que lo verifique. Las travesías completas con fauna, gestos
y pruebas de recuperación mantienen sus aserciones y no dependen
del conductor marino antiguo.
