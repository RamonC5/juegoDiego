extends RefCounted
const FOREST_SIZES := preload("res://game/features/enemies/fauna/forest_size_plan.gd")
const FOREST_COMBAT := preload("res://game/features/enemies/fauna/forest_combat_profile.gd")
## El tamaño táctico se reserva a plazas de paso concretas; no cambia el censo 3–4–5.
## Usa plazas existentes y prioriza un suelo estable y lejos de los faroles.
const PICKS := [
	[3, "trompiz", &"embestida", 106.0, 49.0, "Rasca la tierra; gana altura o espera a que pase."],
	[2, "pinzamarea", &"pinza", 106.0, 43.0, "Cuando levanta la pinza, pasa por arriba o retrocede."],
	[2, "pilastron", &"columna", 116.0, 38.0, "El golpe recorre el suelo; salta cuando baja la columna."],
	[2, "balumba", &"ventisca", 97.0, 46.0, "La onda de nieve va a ras de hielo; sáltala conservando impulso."],
	[2, "geodin", &"faceta", 104.0, 42.0, "Esquiva la embestida y cruza cuando deje de brillar la corona."],
	[2, "raizanco", &"raices", 116.0, 40.0, "Levanta los pies o alcanza la raíz alta antes del pisotón."],
	[2, "giravela", &"vela", 101.0, 39.0, "Deja pasar la embestida o gana altura antes de cruzarte."],
	[2, "carbonujo", &"rodar", 108.0, 54.0, "Se enrolla y rueda sin girar; lánzale al salir del caparazón."],
]

# No es otro enemigo ni se inventa una aparición: usa el obsidionte que
# ya pisa el puente de 8-3. En 8-2 el Carbonujo se mantiene como encuentro
# de rodar en suelo firme, lejos de la maquinaria.
const BRIDGE_OBSIDIONTE := [3, "obsidionte", &"contrapeso", 86.0, 42.0,
	"Cuando eriza las placas, deja que cargue el puente y espera o baja a la repisa fría."]
const CANOPY_DUAL_ROUTE := Vector2(32695.0, 600.0)


static func prepare(stage: ForestStage) -> void:
	var world := int(stage.DEFINITION.world_id.right(2))
	if world < 1 or world > PICKS.size():
		return
	var plan: Array = PICKS[world - 1]
	var layout := stage.DEFINITION
	if world == 8 and layout.level_number == 3:
		var bridge_enemy := int(stage.get_meta(&"volcan_bridge_enemy_index", -1))
		if bridge_enemy >= 0 and bridge_enemy < layout.enemy_kinds.size() \
				and layout.enemy_kinds[bridge_enemy] == BRIDGE_OBSIDIONTE[1]:
			stage.set_meta(&"big_fauna_index", bridge_enemy)
			stage.set_meta(&"big_fauna_plan", BRIDGE_OBSIDIONTE)
		return
	if layout.level_number != int(plan[0]):
		return
	var target := lerpf(layout.spawn.x, layout.goal.x, 0.39)
	if world == 1:
		target = CANOPY_DUAL_ROUTE.x
	if world == 2:
		var passages: Array = stage.get("ocean_passages")
		for item: Dictionary in passages:
			if item.get("habitat") == &"wreck":
				target = Vector2(item.point).x + 340.0
				break
	# Conservar el recién llegado y el encuentro que ya enseña otra regla.
	var entrances: Dictionary = stage.get_meta(&"fauna_entrances", {})
	var journeys: Dictionary = stage.get_meta(&"journey_encounters", {})
	var points := layout.enemy_spawns
	var candidate := -1
	var best := INF
	var safe := stage.authored_rest_positions()
	var secret := layout.secret_grove.x
	for i in points.size():
		if layout.enemy_kinds[i] != str(plan[1]) or entrances.get(i, {}).get("first", false):
			continue
		var point: Vector4 = points[i]
		var at := Vector2(point.x, point.y)
		if at.x < layout.spawn.x + 940.0 or at.x > layout.goal.x - 375.0:
			continue
		if safe.any(func(p: Vector2): return absf(at.x - p.x) < 360.0):
			continue
		if secret > 0.0 and at.x > secret - 200.0 and at.x < secret + 1770.0:
			continue
		if world == 2:
			if not stage.get("ocean_paths").any(func(water: CoralWater):
				return water.covers_x(at.x) and at.y > water.surface_y() + 215.0 and at.y < water.floor_y_at(at.x) - 3.0):
				continue
		elif not layout.ground_sections.any(func(ground: Rect2):
				return absf(at.y - ground.position.y) <= 2.0 and at.x > ground.position.x + 110.0 \
					and at.x < ground.end.x - 110.0):
			continue
		if world == 8:
			var lava: Node2D = stage.get("volcano_lava")
			if is_instance_valid(lava) and lava.pools.any(func(pool: Dictionary):
					return pool.vented and absf(float(pool.vent) - at.x) < 370.0):
				continue
		var score := absf(at.x - target)
		if journeys.has(i):
			score += 1250.0
		if score < best:
			best = score
			candidate = i
	if candidate >= 0:
		if world == 1:
			_set_canopy_station(stage, candidate)
		if world == 2:
			# Pinza guardiana en el mismo claro sumergido, detrás del
			# ancla, sobre la calle inferior grande. No invade la escotilla.
			_set_coral_station(stage, candidate, target + 40.0)
		stage.set_meta(&"big_fauna_index", candidate)
		stage.set_meta(&"big_fauna_plan", plan)


static func _set_canopy_station(stage: ForestStage, index: int) -> void:
	var layout := stage.DEFINITION
	var previous := layout.enemy_spawns[index]
	# Bajo la copa existe un paso alto y puede esquivarse al guardián por
	# encima. No cambiar una plaza que dejara de ser válida si cambia el mapa.
	if absf(previous.x - CANOPY_DUAL_ROUTE.x) > 250.0 or absf(previous.y - CANOPY_DUAL_ROUTE.y) > 2.0:
		return
	var post := CANOPY_DUAL_ROUTE
	var patrol := Vector2(post.x - 100.0, post.x + 98.0)
	if not layout.ground_sections.any(func(ground: Rect2):
		return absf(ground.position.y - post.y) < 2.0 and ground.position.x + 140.0 < patrol.x \
			and patrol.y < ground.end.x - 140.0):
		return
	if stage.authored_rest_positions().any(func(clear: Vector2): return absf(post.x - clear.x) < 460.0):
		return
	var placements: Array[Vector4] = layout.enemy_spawns.duplicate()
	for i in placements.size():
		if i != index and absf(placements[i].x - post.x) < 265.0 and absf(placements[i].y - post.y) < 95.0:
			return
	var updated := layout.duplicate() as ForestLevelDefinition
	placements[index] = Vector4(post.x, post.y, patrol.x, patrol.y)
	updated.enemy_spawns = placements
	stage.DEFINITION = updated


static func _set_coral_station(stage: ForestStage, index: int, x: float) -> void:
	var layout := stage.DEFINITION
	var previous := layout.enemy_spawns[index]
	var ocean: Array = stage.get("ocean_paths")
	for child in stage.get_children():
		var support := child as ForestPlatform
		if support == null or not support.is_ground or absf(support.position.y - previous.y) > 2.0:
			continue
		if x - support.position.x < 165.0 or support.position.x + support.dimensions.x - x < 165.0:
			continue
		if not ocean.any(func(w: CoralWater): return w.covers_x(x - 130.0) and w.covers_x(x + 130.0)):
			continue
		var placements: Array[Vector4] = layout.enemy_spawns.duplicate()
		if placements.any(func(p: Vector4): return absf(p.x - x) < 185.0 and absf(p.y - previous.y) < 135.0):
			return
		placements[index] = Vector4(x, previous.y, x - 96.0, x + 96.0)
		var updated := layout.duplicate() as ForestLevelDefinition
		updated.enemy_spawns = placements
		stage.DEFINITION = updated
		return



static func profile(stage: ForestStage, index: int, design: Dictionary) -> Dictionary:
	if index != int(stage.get_meta(&"big_fauna_index", -1)):
		return FOREST_COMBAT.profile(stage, design, FOREST_SIZES.profile(stage, index, design))
	var plan: Array = stage.get_meta(&"big_fauna_plan", [])
	if plan.is_empty():
		return design
	if FOREST_COMBAT.applies(stage) and plan[1] == "trompiz" and plan[2] == &"embestida":
		# Conservar el gigante de la copa; el clamp compartido de 215 px
		# reducía el alcance respecto al Trompiz normal. Su perfil anatómico
		# tiene ahora presupuesto real y aviso proporcional a su talla, sin
		# afectar las pinzas, ondas o embestidas de los otros siete mundos.
		var sized := design.merged({"tactical_size": plan[2], "height": plan[3],
			"half_width": plan[4], "counter": plan[5]}, true)
		return FOREST_COMBAT.profile(stage, design, sized)
	if plan[2] == &"contrapeso":
		# La altura cambia cómo se atraviesa el tablero, no cuánto daño hace.
		# Golpe breve sobre el tablero y descanso largo: el carril inferior
		# queda fuera de su alcance y se conserva la masa física anterior.
		return design.merged({"tactical_size": plan[2], "height": plan[3], "half_width": plan[4],
			"counter": plan[5], "windup": 1.18, "recovery": 2.7}, true)
	return design.merged({
		"tactical_size": plan[2], "height": plan[3], "half_width": plan[4], "counter": plan[5],
		"windup": maxf(float(design.windup), 1.0), "recovery": maxf(float(design.recovery), 2.05),
		"reach": clampf(float(design.reach) + 35.0, 112.0, 215.0),
		"attack": "charge" if plan[2] == &"rodar" else design.attack,
	}, true)
