# Cumbres de Hielo · Mundo 4

> Ficha histórica. Para el hielo físico, los dos faroles jugables y las rutas actuales, véase [Cumbres de Hielo · tres tramos](hielo-fases-carambanos-cornisas.md).

Tres rutas principales creadas con los controles, el guardado y la colección de Super Diego. El mundo conserva tres llaves de hielo por aventura, tres faroles sin curación y cristales opcionales. El terreno no modifica la adherencia ni los controles: «hielo» describe el lugar y la lectura de las repisas, no una física nueva.

## Recorridos

| Aventura | Identidad y tramos | Llaves principales | Cristales opcionales |
| --- | --- | --- | --- |
| 4-1 · La senda del deshielo | Refugio, ascensor de ensayo sobre tierra firme, canal con un transporte, garganta con tres repisas protegidas | Ventisca, carámbano y refugio, en tres crestas accesibles por ambos lados | Accesibles desde el ascensor de ensayo y repisas altas cortas |
| 4-2 · Sobre el glaciar | Lomas, cruces separados por islas, dos transportes en torno a una meseta firme y zigzag final | Glaciar, cornisas y grieta azul: las dos últimas en crestas más altas | Intermedios, con un peldaño previo o un salto extra a lo alto de la cornisa |
| 4-3 · Hacia el observatorio | Carámbanos, relevos de doble transporte, ascensores gemelos y un ascenso final al telescopio | Torreón, reloj solar y telescopio; el último tramo conserva una segunda vía de descenso | Máximos, en bancos de salida con escalón intermedio y terrazas más altas |

Los faroles están al inicio de los tramos 4, 7 y 10; se activan al pasar, sin recargar vida. Los transportes regresan y los elevadores son accesibles desde ambos extremos, para poder acudir a llaves omitidas. Las llaves no ocupan las manos ni consumen cristales. Las rutas alternativas de plataformas ofrecen altura segura, no requieren saltos a ciegas; el primer salto con un reto nuevo se hace con suelo firme debajo. Los Terrones y Mofletes conservan el pisotón y el lanzamiento conocidos.

Son doce tramos por aventura. Primera partida, dificultad para un niño de diez años y tiempos de 15–22 minutos siguen pendientes de medir y ajustar; la ruta automática solo acredita contactos, física y persistencia sin enemigos activos. Música temporal compartida con Bosque. Los detalles de entornos, interfaz, mapa y recompensas globales se conectan por separado.

## Secretos aprobados

El 12-12-2026 Ramón confirmó «Apruebo los secretos de los seis mundos». Los datos de los desvíos opcionales señalan sus entradas bajo el recorrido principal; los tres conservan la ruta principal transitable sin recoger ninguna recompensa secreta.

- **4-1:** tras el primer farol, al salir de la zona de ascensores, una cueva lateral resguardada del viento. Diego entra agachado por un túnel bajo, recoge hojas y regresa por peldaños anchos.
- **4-2:** tras el segundo farol, bajo la pasarela helada, un ascensor lento sube a una repisa lateral con un cristal intermedio. Un paso inferior vuelve al camino principal.
- **4-3:** junto al tercer farol, debajo de la terraza del observatorio. Dos plataformas con paradas llevan a un cristal máximo; una rampa larga devuelve a Diego al camino.

## Jefe

[Ventisquín, vigía del observatorio](../jefes/ventisquin.md), aprobado el 12-12-2026 («Apruebo los seis jefes»). Separa el deslizamiento (baja la cabeza) de la ola de nieve (abre las aletas); al frenar deja el medallón expuesto. Reutiliza el combate con objetos lanzados, no añade un requisito de colección.

## Reproducción

`python3 tools/authoring/build_world_04.py` regenera los recursos determinísticamente. `godot --headless --fixed-fps 60 --path . --script tools/tests/test_world_04.gd` ejercita las tres rutas en la composición real del juego con combate aislado, sin teletransporte entre tramos. No sustituye una partida física en Android o Windows.
