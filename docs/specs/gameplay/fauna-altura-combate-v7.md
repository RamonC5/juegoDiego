# Fauna V7 · Altura de combate aérea alcanzable

**Decisión de Ramón (23/12/2026, 21:11 CET):** dificultaba derrotar a los voladores que ganaban altura cuando Diego intentaba alcanzarles. Cambiar las ocho especificaciones y el comportamiento por mundo. Base main `dc6fe60c8962b6978a1347190eb9e42158587e17` (APK #437).

## Contrato de juego

- Una criatura aérea que adquiere visión de Diego fija su cota de combate en su posición física en ese instante. Mientras dura visión/memoria no sube durante persecución ni preparación, aunque Diego salte, doble salte o se eleve. Puede bajar hacia él manteniendo el avance lateral y los ataques reactivos V6.
- La física limita objetivo y movimiento real, incluida la inercia; no transporta al enemigo ni modifica colisiones, golpe, tallas, animación de alas o mandos. El ataque aéreo comprometido puede descender; durante la recuperación de un picado solo se permite elevarse a la cota auténtica de despegue, nunca por encima del techo del encuentro. Al perder visión y memoria y regresar físicamente a su corredor, vuelve a su patrulla original. Los cruces de escenario (eco, vela) siguen corredores propios no reactivos, sin evasión ascendente del protagonista.
- El objetivo es que Diego pueda alcanzar el cuerpo con salto/objeto, no facilitar la victoria mediante daño ficticio ni desactivar ataque. Si una barrera o lava impide mantener una cota legal, el enemigo espera o se recoloca en su medio sin atravesar el obstáculo. Mantener el tiempo de preparación V6 y la separación de fases, puentes, plataformas, llaves, faroles y guardianes.
- La condición aérea es **habitat=air real**, no el método histórico `is_flyer()` que también agrupa animales acuáticos y perchas. Bananeco permanece en árbol. Coral conserva profundidad, impulso submarino y saltos físicos de peces; Turbiona sigue bajo el agua.

## Por mundo

[Bosque](01-bosque-fauna-v2.md) · [Coral](02-coral-combate-submarino.md) · [Ruinas](03-ruinas-fauna-v3.md) · [Hielo](04-hielo-fauna-v5.md) · [Cristal](05-cristal-fauna-v5.md) · [Pantano](06-pantano-fauna-v5.md) · [Cielo](07-cielo-fauna-v5.md) · [Volcán](08-volcan-fauna-v5.md).

Verificar adquisiciones en escenas reales, salto/doble salto con mandos clásicos, movimiento horizontal real, límites de altura antes/durante ataque, recuperación, muerte por sensor de pisotón o ataque a distancia y rutas de soporte. Probar 30/60 Hz y compacto de forma focal. La prueba completa en CI sigue siendo manual; push a main compila y comprueba la integridad del APK. No atribuir una simulación a un teléfono físico.

**24/12/2026:** [V8 · margen de reacción equilibrado](fauna-carga-equilibrada-v8.md) actualiza el intervalo ofensivo; no invalida los otros contratos ni las pruebas históricas.
