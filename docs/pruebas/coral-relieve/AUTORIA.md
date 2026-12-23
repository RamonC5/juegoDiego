# Costa de Coral — comparación de perfiles y autoría

Referencia: main `fd09cbb`, inventario físico de cada aventura
instanciada por su escena de campaña. Candidato: primer montaje de
`CoralReliefLayout` (26 parcelas). Este análisis compara la geometría
observada; no confunde la cuadrícula de rayos con el recorrido de Diego.

## Mapa de parcelas

| Aventura | Cap. 1 | Cap. 2 | Cap. 3 |
|---|---|---|---|
| 2-1 | Rompiente coral, cala de terrazas | Paso de coral, jardín del arco, jardín de orilla | Cascada de burbujas, gruta de sotavento, rocas de regreso, arrecife final |
| 2-2 | Muelles escalonados, rada de elevador, tablas de marea | Costillas del pecio, bodega en remanso, arco de puerto | Repisas de polea, puerta en remanso |
| 2-3 | Acantilado de espuma, terrazas de descenso, valle de abanicos | Espolón de tiburón, escalón de cañón, boca de desfiladero | Repisa de faro, remanso de cueva, ascenso final |

Los contornos son distintos entre sí y en cada fase alternan rampas,
terrazas, fosos suaves y arcos cuando corresponde. No se añade distancia
horizontal. Cada perfil termina exactamente en la cota original del
mar; las pendientes no cambian la superficie horizontal del agua.
Los descensos sí abren espacio inferior nuevo dentro del límite
exterior de profundidad, especialmente en 2-3. En 2-1/2-2 los
primeros apoyos de cada par emergido están a Y609–612, junto a la línea
Y618, y permiten alcanzar la segunda plataforma (Y543–554) desde la
primera. Las piezas sólidas tienen intradós y esquinas biseladas; las
maderas emergidas flotan y las rocas/arcos se apoyan visualmente hacia
el plano posterior. La ruta inferior debe permanecer transitable.

## Comparación de geometría observada

Se comparan las columnas medidas por el inventario a separación de
160 px dentro de las parcelas, sobre volúmenes oceánicos sellados.
La normal se mide en la primera superficie que atraviesa el raycast,
no necesariamente en el fondo si existe una plataforma superpuesta.

| Medida | 2-1 | 2-2 | 2-3 |
|---|---:|---:|---:|
| Parcelas aceptadas | 9 | 8 | 9 |
| Anchura de perfil nueva, px | 14.050 | 9.210 | 7.975 |
| Columnas comparables | 90 | 58 | 52 |
| Normales inclinadas (abs(nx) ≥0,10), referencia → candidato | 0 → 38 | 0 → 27 | 0 → 14 |
| Columnas con primera superficie cambiada ≥60 px | 34 | 26 | 14 |
| Pasajes registrados, referencia → candidato | 19 → 36 | 14 → 30 | 15 → 38 |
| Proporción horizontal marina (sin cambios) | 71,89 % | 73,01 % | 64,87 % |
| Fauna ordinaria / predadores (sin cambios) | 49 / 13 | 42 / 17 | 39 / 11 |

La proyección de las 26 coordenadas deja un margen de 448 px a las
playas físicas, ≥105 px a llaves, ≥90 px a bifurcación anterior,
≥26 px a zanjas y ≥100 px a dominios originales de predadores. No se
sustituye la persecución del tiburón, los canales ni pecios originales.
Las restricciones de objetos, premios especiales y recorrido de
elevadores limitan localmente la altura del relieve; el contorno
no puede ascender sobre sus apoyos. Las conchas normales que de otro
modo quedarían enterradas se reubican mediante el colocador del
stage conservando ID de colección.

El modelo geométrico del perfil (simulación de los mismos nudos,
muestreo y reservas) indica cambios de cota de hasta 184 px en 2-1,
309 px en el acceso al pecio de 2-2, y 213/258/250 px en los tramos
acantilado, abanicos y ascenso de 2-3. No son mediciones de salto o
duración. El espolón corto de 2-3 se corrigió a depresión de 112 px
porque una plataforma existente limitaba la cresta a ~31 px. Se
ajustó además la posición del arco de sotavento para no solapar
su repisa original y se propusieron arcos submarinos adicionales en
las cotas abiertas de 2-3. Estos últimos ajustes de autoría son
posteriores a la primera cuadrícula; requieren la prueba final.

Si se consideran pasajes, fauna ordinaria y encuentros especiales,
no quedan tramos de más de 1.650 px entre elementos de interés en
2-1 y 2-3. Los dos encontrados en 2-2 (1.793 y 1.830 px) incluyen
ambos dos elevadores y plataforma de recuperación, y el primero
también una llave. Esta lectura de inventario no demuestra duración
del recorrido ni que todas las decisiones sean igualmente interesantes.

**Alcance de esta evidencia:** inventario de geometría real por rayos
más comprobación estática de autoría. Las pruebas de colisiones,
ocupación de corredores, saltos, agua y combate se consignan por
separado; no se ha medido rendimiento en un móvil ni ejecutado un
playtest humano.

## Corredores de auditoría horneados

El primer planteamiento de tres puntos por parcela podía dibujar un
segmento recto a través de una repisa o elevador antiguo (11 parcelas
en el análisis). Se mantuvo la intención de los capítulos y se
calcularon una sola vez, en las escenas reales, rutas que rodean esas
geometrías mediante caja conservadora de 66×115, margen de piso,
obstáculos y aristas comprobadas cada 24 px. Los puntos se simplifican
sin perder la variación de cota. Este cálculo de autoría no añade
pasajes al mapa, enemigos, balizas, ni IA en tiempo de juego.

El probe Godot 4.7.2 produjo **26/26 corredores**, 146 puntos en total,
sin fallo de generación. Los datos se hornearon en `ROUTES`, indexados
por ID de parcela, y la ejecución normal del juego sólo copia esos
puntos. Si una futura compactación cambia los extremos, la auditoría
devuelve una ruta vacía para detectar la necesidad de regenerarlos;
no busca otro camino en el móvil.

| Fase | Cálculo de rutas en el probe, ms | Montaje con el prototipo calculando, ms |
|---|---:|---:|
| 2-1 | 104,1 | 629,8 |
| 2-2 | 102,9 | 353,6 |
| 2-3 | 80,0 | 246,0 |

Se elimina ese trabajo de búsqueda del flujo de entrada al juego.
Estas cifras son tiempo puntual en el host, no una comparación de
FPS ni una estimación de rendimiento de Android.

Regeneración explícita de los datos (sólo desarrollo):

    godot --headless --path . --fixed-fps 60 --script tools/tests/probe_coral_relief_routes.gd -- --out=/tmp/coral-relief-routes-bake.json

La comprobación de la caja no sustituye al recorrido con Diego:
el arnés vivo usa controles y cápsula reales, fauna, corrientes,
colisiones y vida activa.

## Alternativas reales al corredor principal (segunda hornada)

El mismo probe de desarrollo, ya con los datos principales horneados,
verificó de nuevo **26/26 rutas**, coincidentes con la versión estática.
Se probaron candidatos de estrato distinto con una preferencia
explícita por arriba o abajo según la escena. El probe exige una
separación vertical media ≥110 px, al menos cuatro de siete cortes
interiores con esa separación y ausencia de intersección de la
cápsula física de Diego al muestrear cada segmento a ≤24 px contra
los colliders reales de campaña. No cambia máscaras, suelo, fauna ni
velocidad. No se incluyen rutas que no pasen esos criterios.

| Fase / parcela | Alternativa respecto a la principal | Separación media (px) | Cortes ≥110 |
|---|---|---:|---:|
| 2-1 Paso de coral | superior | 367,4 | 7/7 |
| 2-1 Jardín del arco | inferior | 161,3 | 5/7 |
| 2-1 Jardín de orilla | superior | 229,8 | 7/7 |
| 2-1 Gruta de sotavento | superior | 126,3 | 6/7 |
| 2-2 Muelles escalonados | inferior | 434,8 | 7/7 |
| 2-2 Costillas del pecio | superior | 346,0 | 7/7 |
| 2-2 Bodega en remanso | superior | 546,1 | 7/7 |
| 2-2 Arco del puerto | inferior | 330,8 | 7/7 |
| 2-3 Valle de abanicos | superior | 232,0 | 5/7 |
| 2-3 Escalón de cañón | superior | 166,0 | 7/7 |
| 2-3 Boca del desfiladero | superior | 671,7 | 7/7 |
| 2-3 Repisa del faro | superior | 166,8 | 7/7 |

**12 corredores alternativos**, 41 puntos horneados, cuatro por fase.
El espolón corto de 2-3 no ofreció una segunda ruta con la separación
y el margen exigidos sin invadir su apoyo; se preservó el corredor único
en ese tramo en vez de simular un hueco. En 2-3 las alternativas
superiores contrastan con los recorridos más profundos; las inferiores
solicitadas que no cabían bajo los apoyos viejos no se forzaron.
En Bodega, el punto de paso nominal se sustituyó por (22402,1258),
que pertenece a su corredor sin penetraciones, tras reproducir el
solape del punto anterior (22337,7,1463,5) con un collider antiguo.
No se cambió ese corredor ni la geometría.

La reejecución del probe con las rutas principales estáticas registró
montaje 810,8/281,1/192,3 ms en el host ocupado por otras pruebas.
No es un ensayo A/B controlado de velocidad de montaje y no se usa
para reclamar mejora de FPS; el hecho comprobable es que no se invoca
el buscador durante el montaje normal. La segunda hornada es sólo
auditoría física con cápsula de desarrollo: las trayectorias con fauna,
mandos y corriente se prueban después con movimiento real.

    godot --headless --path . --fixed-fps 60 --script tools/tests/probe_coral_relief_routes.gd -- --verify --out=/tmp/primary.json --alt-out=/tmp/alternate.json
