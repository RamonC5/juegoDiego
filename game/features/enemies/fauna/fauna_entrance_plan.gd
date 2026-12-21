extends RefCounted
## Elige cuerpos que ya existen: ningún cambio de catálogo, índices, colisión
## de escenario ni patrulla. Cada tramo tiene un gesto de llegada propio.

const BIOMES := [&"hojas", &"arrecife", &"arena", &"nieve", &"veta", &"fango", &"nube", &"grieta"]
const SIGNATURES := [
	["bananeco", "avellanin", "velaluz"],
	["rayaleta", "rayaleta", "tintapop"],
	["dunizco", "arcilon", "solrueda"],
	["estalino", "balumba", "venton"],
	["prismaleta", "resonajo", "prismaleta"],
	["lodolapo", "nenuflig", "turbiona"],
	["nubalto", "giravela", "trompaviento"],
	["carbonujo", "magmalandra", "obsidionte"],
]
const BEATS := [[0.26, 0.61], [0.46, 0.73], [0.39, 0.58, 0.82]]
const ISOLATION := 620.0


static func prepare(stage: ForestStage) -> void:
	var route := stage.DEFINITION
	var world := int(route.world_id.get_slice("_", 1))
	var phase := route.level_number
	if world < 1 or world > BIOMES.size() or phase not in [1, 2, 3]:
		return
	var sites := route.enemy_spawns
	# El adversario que carga el puente real no puede emerger de una
	# grieta de terreno fijo. Elegir otra plaza del mismo reparto.
	var bridge_load := int(stage.get_meta(&"volcan_bridge_enemy_index", -1))
	var plan: Dictionary = {}
	var newcomer := ""
	if phase > 1:
		newcomer = str(BiomeFauna.active_roster(world, phase).back().id)
		var first := -1
		for i in sites.size():
			if i != bridge_load and route.enemy_kinds[i] == newcomer and _safe_site(stage, sites[i], true) \
					and (first < 0 or sites[i].x < sites[first].x):
				first = i
		if first >= 0:
			plan[first] = {"cue": BIOMES[world - 1], "first": true}
	for beat: float in BEATS[phase - 1]:
		var best := INF
		var candidate := -1
		var target := lerpf(route.spawn.x, route.goal.x, beat)
		for i in sites.size():
			if i == bridge_load or not _safe_site(stage, sites[i]) or plan.has(i):
				continue
			var x := sites[i].x
			if absf(x - target) > (route.goal.x - route.spawn.x) * 0.16:
				continue
			var spaced := true
			for prior in plan:
				spaced = spaced and absf(x - sites[prior].x) >= ISOLATION
			if not spaced:
				continue
			var kind := route.enemy_kinds[i]
			if world == 2 and kind not in ["rayaleta", "tintapop", "brincamar"]:
				continue
			var preference := 2500.0 if kind == SIGNATURES[world - 1][phase - 1] else 0.0
			var score := absf(x - target) - preference
			if score < best:
				best = score
				candidate = i
		if candidate >= 0:
			plan[candidate] = {"cue": BIOMES[world - 1], "first": false}
	stage.set_meta(&"fauna_entrances", plan)


static func _safe_site(stage: ForestStage, site: Vector4, first := false) -> bool:
	var place := stage.DEFINITION
	var length := place.goal.x - place.spawn.x
	if site.z < place.spawn.x + maxf(1100.0, length * 0.12) or site.w > place.goal.x - 700.0:
		return false
	# Conservar el primer ejemplar ya validado. Este puede verse desde
	# fuera del farol, pero no inicia su aviso ni combate dentro de sus
	# 112 px seguros. Las demás llegadas se espacian con un margen mayor.
	var rest_margin := ForestEnemy.SANCTUARY_RADIUS if first else 450.0
	for safe in stage.authored_rest_positions():
		if site.z < safe.x + rest_margin and site.w > safe.x - rest_margin:
			return false
	for key in place.key_positions:
		if site.z < key.x + 190.0 and site.w > key.x - 190.0:
			return false
	if place.secret_grove.x > 0.0 and site.w > place.secret_grove.x - 420.0 \
			and site.z < place.secret_grove.x + 1830.0:
		return false
	return true
