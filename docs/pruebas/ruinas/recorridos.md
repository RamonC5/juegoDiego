# Ruinas del Sol · las tres maniobras en juego real

Capturas **dentro de las escenas de aventura**, con HUD, fauna y colisiones activas, Godot 4.7.2 Compatibility, 1280×720, Mesa llvmpipe (renderizado por software). No son renders de una maqueta. Todas corresponden al árbol de producción de `66b77b57432207645a7f5264096ab7ee03b9717f`, antes de la agrupación de render estático `be3a694` (sin cambiar posiciones de las piezas, colisiones, estados ópticos ni encuadre).

Para observar el tramo focal sin repetir la aventura completa, la sonda arranca una sola vez en suelo firme a la izquierda de la maniobra. A partir de ahí el personaje se desplaza, salta, agacha, gira y recoge objetos con las acciones normales del controlador (la sonda de contactos táctiles reales se ejecuta por separado). No se asigna el estado óptico, la arena, el bloqueo, la posición de la plataforma, el daño ni las colisiones. Las ocho capturas exigen salud completa, invulnerabilidad cero, máscara de Diego 5, sensor de pisotón 64 y escena sin pausa. La sonda comprueba estados antes de disparar la captura. Se inspeccionaron las capturas; WebP mantiene la resolución original.

| Momento | Evidencia mecánica |
| --- | --- |
| [3-1 · Desviar el haz](recorridos/3-1-giro-y-haz-previsto.webp) | El primer giro anticipa una dirección incorrecta. Aunque el haz es visible, no enciende su receptor ni abre la hoja. |
| [3-1 · Reflejo acertado](recorridos/3-1-reflejo-abre-puerta.webp) | El segundo giro hace alcanzar al receptor y la barrera física se retrae. El avatar permanece sobre el suelo. |
| [3-2 · Leer desde el nicho](recorridos/3-2-nicho-sombra-siguiente-derrame.webp) | Diego ha subido realmente al nicho protegido. Un reflector está cubierto, el otro libre y el siguiente derrame anunciado. |
| [3-2 · Arena y oclusión](recorridos/3-2-haz-cortado-por-arena.webp) | A través del selector se escoge deliberadamente el reflector tapado: el tramo termina ante la arena y la puerta no se abre. |
| [3-2 · Rectificar](recorridos/3-2-haz-libre-y-galeria-abierta.webp) | Se gira hacia el reflector libre, se alcanza el receptor y la galería queda transitable. |
| [3-3 · Peso parcial](recorridos/3-3-lente-subiendo-antes-del-enclavamiento.webp) | La lente y su losa de apoyo suben por carga continua; sin enclavar. Soltar a destiempo devuelve físicamente la lente a una cota inferior. |
| [3-3 · Dos haces](recorridos/3-3-dos-haces-fijados.webp) | Mantener el contrapeso y las orientaciones correctas produce los dos impactos reales, el enclavamiento y la apertura. |
| [3-3 · Ascenso y llave](recorridos/3-3-llave-tras-el-ascenso.webp) | Salto a salto desde el contrapeso, Diego alcanza el apoyo junto a la llave y la recoge físicamente; contador 1/3 en este recorrido focal, no victoria artificial. |

Repetir tras importar los assets, en una sesión de ventana (no headless):

```bash
godot --audio-driver Dummy --rendering-method gl_compatibility \
  --resolution 1280x720 --fixed-fps 60 --path . \
  --script tools/tests/capture_ruins_route_moments.gd -- /ruta/a/capturas
```

Resultado: ocho capturas/0 fallos. `--fixed-fps 60` se refiere al reloj de render de la prueba, no a una medición de rendimiento en Android. En la evidencia focal no se simula que se hayan recogido llaves anteriores; los recorridos completos se verifican aparte desde spawn hasta meta y guardado, con y sin fauna para distinguir reintentos deliberados del daño natural. La comodidad y el ritmo de una primera partida en un teléfono físico y por una persona siguen pendientes de prueba humana.
