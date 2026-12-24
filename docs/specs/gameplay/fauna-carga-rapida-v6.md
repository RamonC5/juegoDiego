# Fauna normal V6 · preparación más ágil del ataque

**Decisión de Ramón, 23/12/2026, 20:46 CET.** Los malvados de todos
los mundos salvo Costa de Coral tardan demasiado en cargar el ataque.
Esta revisión reduce el gesto de preparación; mantiene el combate
submarino de Coral de la APK #436 exactamente como estaba.

Base: main `138ee908ee65ed58661276640d34cc982eee27a9`.
Contrato complementario: [persecución reactiva V5](fauna-persecucion-reactiva.md)
y [dirección artística](../../PROMPT_REMASTER_DEFINITIVA.md).
Aplica únicamente a las **21 aventuras normales** W1, W3, W4, W5, W6,
W7 y W8; no cambia guardianes, prólogo, galería, entrenamiento, mandos,
terreno, cámaras, plazas, tallas, recompensas, daño, HP, velocidades
de patrulla/caza, duración del ataque comprometido ni recuperación.

## 1. Contrato de carga

- Medir la duración real anterior del gesto `TELL`, después del rol,
  la talla y el margen especial anterior. El nuevo valor base aplica
  **−34 %** a criatura normal y **−28 %** a talla gigante antes de pisos.
- Talla gigante: altura física >= 88 px o tier forestal >= 2. Piso
  0,60 s. Criatura pesada: altura >= 65 px, táctica singular,
  ataque de golpe de suelo, púas, tinta, caída, rayo, carga o salto
  desde el agua: piso 0,52 s. Resto: piso 0,42 s.
- Primer encuentro de práctica: piso 0,58 s; encuentro de cruce:
  piso 0,52 s. Nunca hacer más largo un ataque.
- En hielo, cristal, pantano, cielo y volcán se conserva el tipo de
  locomoción y la amenaza ambiental propia. Los mínimos de guardias
  y ataques especiales se escalan explícitamente con esta misma regla,
  sin escalar dos veces. Una animación ambiental (marea, tensión de
  vela, crujido, carámbano, salida del fango) no es un temporizador
  ofensivo intercambiable: conservar el momento físico que la activa,
  el margen de paso y el comportamiento de su mecanismo.
- El gesto corporal aprobado se reproduce coherente con la nueva
  cadencia; sin dianas, flechas, textos, detección dibujada ni daño
  anticipado. La percepción y aproximación V5 se mantienen durante
  toda la preparación; no sustituir un ataque más rápido por una
  pausa inmóvil. Mantener el rumbo actual durante el gesto y ajustar
  objetivo, origen y orientación al emitir. Si no tiene línea de
  visión, apoyo, turno o distancia, debe esperar/recolocarse, no
  emitir un ataque injusto. El valor base del gesto no promete
  que una trayectoria imposible se comprometa por reloj.
- La mayor rapidez procede de la preparación, no de subir daño,
  duplicar proyectiles, acortar rearme, eliminar refugios ni
  conceder inmunidad falsa. Preservar contrajuego visible y
  distancia proporcional a anatomía/talla.

## 2. Especificaciones independientes

[01 Bosque](01-bosque-fauna-v2.md) ·
[03 Ruinas](03-ruinas-fauna-v3.md) ·
[04 Hielo](04-hielo-fauna-v5.md) ·
[05 Cristal](05-cristal-fauna-v5.md) ·
[06 Pantano](06-pantano-fauna-v5.md) ·
[07 Cielo](07-cielo-fauna-v5.md) ·
[08 Volcán](08-volcan-fauna-v5.md).

## 3. Aceptación

Medir antes y después en plazas reales de cada bioma: instante de
entrada en TELL, duración base efectiva y primera emisión STRIKE
con línea y apoyo válidos a 30/60 pasos físicos reales, cuerpo
orientado y daño preemisión cero. En los casos de movimiento,
preacelerar o medir velocidad real dentro de la ventana disponible;
no exigir una cantidad de desplazamiento derivada de una carga mucho
más larga, ni aceptar un enemigo inmóvil por reducir dicho intervalo.
Probar táctil clásico 640×360 y normal; girar, esquivar y comprobar
ataques comprometidos, recuperación, amenazas simultáneas y
sectores de mecanismos/refugios. Registrar discrepancias y
limitaciones, no tranquilizar con flags.

La fauna, posiciones, dimensiones, catálogos, colisiones y
progresión de las demás 24 aventuras son idénticas. Coral se
protege expresamente: su política de tiempos y código acuático
aprobados en #436 quedan excluidos. Verificar reglas de fase,
camino, llaves, faroles y jefe. Suite completa CI solo manual,
APK rápida automática. No atribuir una simulación local a
un móvil físico.

La fauna aérea V7 respeta el [techo físico de combate y acceso al pisotón](fauna-altura-combate-v7.md), sin variar rapidez de V6.

**24/12/2026:** [V8 · margen de reacción equilibrado](fauna-carga-equilibrada-v8.md) actualiza el intervalo ofensivo; no invalida los otros contratos ni las pruebas históricas.
