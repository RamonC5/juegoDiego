# Pruebas de fauna exclusiva por bioma

`tools/tests/test_biome_fauna.gd` carga las 24 escenas a las que conduce el
selector normal. Los desbloqueos se anotan en un perfil temporal; no se
simula una victoria humana ni se abre la campaña mediante previsualización.
La prueba verifica cinco especies con IDs y píxeles propios, y cinco ataques
y cinco movimientos distintos por mundo; cada especie pertenece a un solo mundo y aparece de verdad entre
sus tres aventuras. También comprueba la visibilidad de los sprites ya
compuestos y el reajuste de un malvado al reaparecer.

La comparación usa la definición corta previa al reparto, no coordenadas
inventadas. Mantiene el inicio, la salida, los tres faroles, los tres índices
reales de las llaves y los desvíos y premios opcionales. Se pisa cada farol y
se espera con los malvados activos y sin invulnerabilidad: no debe dañar a Diego
ni empujarlo de la posición de recuperación. Para las ubicaciones nuevas se
comprueba el suelo por consulta física, hueco en aire y rama, agua real de Coral
o fango de una balsa de Pantano. Las ubicaciones de las fichas también deben
sobrevivir al recorte y corresponder a una sola instancia. No se convierte toda
la geometría histórica en ubicaciones nuevas; p. ej., la patrulla anterior de
Bosque 1-3 en torno a x=21100 ya era distinta de una repisa firme simple.

`test_bat_flights.gd` conserva las pruebas de la ruta de Nóctilo, lianas, daño,
pisotón y recuperación sobre una copia explícita del recurso histórico. Además
abre la escena publicada 1-2 y verifica vuelo, pausa, pisotón y reaparición de un
malvado exclusivo. `test_enemy_encounters.gd` separa las 64 plazas adicionales
históricas de la identidad que se les asigna actualmente en el juego.

```sh
for suite in test_enemy_encounters test_bat_flights test_biome_fauna; do
  godot --headless --path . --fixed-fps 60 --script "tools/tests/$suite.gd" || exit 1
done
```

Son pruebas automatizadas de Godot. No sustituyen una partida completa, la
revisión visual en pantalla pequeña ni la prueba en un teléfono físico.
