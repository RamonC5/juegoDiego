extends RefCounted
## Sitios de recogida opcionales de la campaña. La coordenada histórica es el
## identificador de guardado; la posición jugable se elige con el terreno real.

const CAMPAIGN_TOTAL := [74, 80, 86] # Incluye secretos, cristales y fragmentos.
const MIN_SPACING := 68.0
const STABLE_ROSTER := preload("res://game/features/levels/campaign_pickup_roster.gd")
const VOLCANO := "res://game/features/levels/biomes/obsidian_volcano.gd"
const SKY := "res://game/features/levels/biomes/sky_islands.gd"
const ICE := "res://game/features/levels/biomes/ice_peaks.gd"
const SUN := "res://game/features/levels/biomes/sun_ruins.gd"
const GEODE := "res://game/features/levels/biomes/crystal_caves.gd"

var _stage: ForestStage
var _terrain: Array[Rect2] = []
var _fixed_obstacles: Array[Rect2] = []
var _candidates: Array[Dictionary] = []
var _used: Array[Vector2] = []
var _legacy: Array[Vector2] = []
var _relay_exclusions: Array[Vector2] = []
var _relay_segments: Array[PackedVector2Array] = []


static func build(stage: ForestStage, reserved: int) -> void:
	var design := new()
	design._stage = stage
	design._arrange(maxi(CAMPAIGN_TOTAL[stage.DEFINITION.level_number - 1] - reserved, 0))


func _arrange(budget: int) -> void:
	_prepare_legacy_positions()
	for child in _stage.get_children():
		var tile := child as ForestPlatform
		if tile != null and tile.collision_layer == 1:
			_terrain.append(Rect2(tile.position, tile.dimensions))
	# Los muros de geodas/espejos y troncos no usan ForestPlatform.
	for collider in _stage.find_children("*", "CollisionShape2D", true, false):
		var block := collider as CollisionShape2D
		var body := block.get_parent() as StaticBody2D
		var box := block.shape as RectangleShape2D
		if body != null and not body is ForestPlatform and (body.collision_layer & 1) != 0 and not block.disabled and box != null:
			_fixed_obstacles.append(Rect2(_stage.to_local(block.global_position) - box.size * 0.5, box.size))
	for envelope: Rect2 in _stage.get_meta(&"obsidian_pickup_obstacles", []):
		_fixed_obstacles.append(envelope)
	var level := _stage.DEFINITION
	_prepare_relay_exclusions()
	_build_lesson(level.spawn.x + 130.0)
	_build_biome_sites()
	_build_traverse_sites()
	if budget <= 0:
		return
	_keep_active_roster(level.level_id)
	_choose_near(level.spawn.x + 130.0, ["inicio"])
	_take_feature_sites(budget)
	var special_budget := mini(19 + level.level_number * 2, budget / 3)
	# Repartir los sitios especiales (puntos de salto, viento, buceo...) antes
	# del resto, para no volver a convertir el recorrido en una alfombra.
	var special := _candidates.filter(func(site: Dictionary) -> bool: return site.priority == 3)
	special.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at.x < b.at.x)
	for i in mini(special_budget, special.size()):
		var index := floori((float(i) + 0.5) * special.size() / mini(special_budget, special.size()))
		_take(special[index])
	# Grupos breves, separados por tramos libres. Se alterna el sentido del
	# arco para no sugerir que las piezas son obligatorias ni que marcan el camino.
	var groups := maxi(ceili(float(budget - _used.size()) / 3.0), 1)
	for i in groups:
		var mid := lerpf(level.spawn.x + 650.0, level.goal.x - 280.0, (float(i) + 0.5) / groups)
		for edge: float in [-110.0, 0.0, 110.0]:
			if _used.size() < budget:
				_choose_near(mid + edge)
	# Si una estructura elimina un candidato, completar en los huecos
	# válidos sin crear nuevos identificadores ni superar el presupuesto.
	for site in _candidates:
		if _used.size() >= budget or _legacy.is_empty():
			break
		if site.kind != "inicio":
			_take(site)


func _keep_active_roster(level_id: String) -> void:
	if not STABLE_ROSTER.ROSTER.has(level_id):
		return
	var active := {}
	for id: String in STABLE_ROSTER.ROSTER[level_id].split(" ", false):
		active[id] = true
	var keep: Array[Vector2] = []
	for at in _legacy:
		if active.has("%d/%d" % [int(at.x), int(at.y)]):
			keep.append(at)
	_legacy = keep


func _take_feature_sites(budget: int) -> void:
	var positions: Dictionary = _stage.get_meta(&"route_feature_pickups", {})
	var limit := mini(budget, _used.size() + 6)
	for at: Vector2 in positions:
		if _used.size() >= limit:
			break
		var previous := _candidates.size()
		_offer(at, str(positions[at]), 3)
		if _candidates.size() > previous:
			_take(_candidates[-1])



func _build_lesson(at_x: float) -> void:
	var ground := _floor_below(at_x, 560.0)
	if ground != Rect2() and ground.position.y <= 625.0:
		_offer(Vector2(at_x, ground.position.y - 49.0), "inicio", 0)


func _build_traverse_sites() -> void:
	var world := _stage.DEFINITION.world_id
	for old in _legacy:
		var at := _project(old)
		if _water_at(at.x) != null:
			_offer_dive(at)
			continue
		# La altura se mide desde el verdadero apoyo del jugador (incluidas
		# las cornisas añadidas) y no desde una línea ficticia y=600.
		var floor := _floor_below(at.x, 560.0)
		if floor != Rect2() and floor.position.y <= 640.0:
			var style := "salto"
			var heights: Array[float] = [135.0, 160.0, 184.0]
			match world:
				"world_01": heights = [136.0, 168.0, 202.0]
				"world_03": heights = [133.0, 147.0, 188.0]
				"world_04":
					if _on_ice(at.x, floor.position.y):
						heights = [140.0, 187.0, 150.0]
						style = "derrape"
				"world_05": heights = [132.0, 175.0, 204.0]
				"world_06": heights = [133.0, 146.0, 167.0]
				"world_07": heights = [140.0, 177.0, 205.0]
				"world_08": heights = [138.0, 164.0, 145.0]
			var rise: float = heights[posmod(int(at.x / 141.0), 3)]
			_try_jump(Vector2(at.x, floor.position.y - rise), floor.position.y, style)
		# Los premios cerca de una plataforma quedan fuera del alcance desde
		# la pista de abajo; alcanzarlos sirve de premio por explorar arriba.
		if old.y < 495.0:
			_offer_ledge(at, world)


func _offer_ledge(at: Vector2, world: String) -> void:
	var support := _floor_below(at.x, at.y + 21.0)
	if support == Rect2() or support.position.y >= 520.0 or support.position.y - at.y > 78.0:
		return
	var lower := _floor_below(at.x, support.position.y + 34.0)
	if lower == Rect2() or lower.position.y - at.y < 130.0 or lower.position.y - support.position.y > 250.0:
		return
	var label := "cornisa"
	match world:
		"world_01": label = "ramas"
		"world_03": label = "escalones"
		"world_04": label = "borde helado"
		"world_05": label = "geoda"
		"world_06": label = "raíces"
		"world_07": label = "azotea"
		"world_08": label = "basalto"
	_offer(at, label, 2)


func _build_biome_sites() -> void:
	var definition := _stage.DEFINITION
	# Las plataformas de los desvíos ya construidas proporcionan una cota
	# superior verificable. No se toca la opción principal ni sus llaves.
	var fork: Rect2 = _stage.get_meta("route_choice_bounds", Rect2())
	var lanes: Vector2 = _stage.get_meta("route_choice_swim_lanes", Vector2.ZERO)
	if lanes != Vector2.ZERO:
		_offer(Vector2(fork.position.x + fork.size.x * 0.24, lanes.x), "arrecife alto", 3)
		_offer(Vector2(fork.position.x + fork.size.x * 0.64, lanes.y), "arrecife bajo", 3)
	elif fork.has_area():
		for tile in _terrain:
			if tile.position.y < 524.0 and tile.position.x >= fork.position.x 					and tile.end.x <= fork.end.x and tile.position.y > 280.0:
				_offer_ledge(tile.get_center() - Vector2(0, tile.size.y * 0.5 + 48.0), definition.world_id)
	for child in _stage.get_children():
		var script: Variant = child.get_script()
		if script == null:
			continue
		match script.resource_path:
			SUN:
				for x: float in child.get("discs"):
					if bool(child.get("relay_enabled")):
						_offer_relay_jump(x)
					else:
						_try_jump(Vector2(x - 76.0, 435.0), 600.0, "junto al espejo", 3)
			GEODE:
				var base := (child as Node2D).position
				for offset in [-530.0, -356.0, -235.0]:
					_try_jump(Vector2(base.x + offset, 430.0), 600.0, "eco de notas", 3)
			SKY:
				var flow: Rect2 = child.get("reaches")
				var landing: Rect2 = child.get("landing")
				_offer(Vector2(flow.position.x + 85.0, landing.position.y - 12.0), "columna de aire", 3)
				_offer(Vector2(landing.position.x + 49.0, landing.position.y - 49.0), "repisa de viento", 3)
			VOLCANO:
				var decks: Array[Rect2] = child.get("surfaces")
				var warm: Array[int] = child.get("warm_slots")
				for i in decks.size():
					var deck := decks[i]
					if not warm.has(i):
						_offer(Vector2(deck.get_center().x, deck.position.y - 154.0), "salto entre refugios", 3)
	for edge in definition.ground_sections:
		if definition.world_id == "world_06":
			# La orilla del siguiente tronco premia el salto de desembarco,
			# no una línea flotante de premios sobre el barro.
			var at := Vector2(edge.position.x + 78.0, edge.position.y - 153.0)
			if _floor_below(at.x, 560.0) != Rect2():
				_offer(at, "desembarco", 3)
		elif definition.world_id == "world_01":
			for vine_x in definition.vine_crossings:
				if absf(edge.position.x - vine_x.x) < 2250.0:
					_try_jump(Vector2(edge.position.x + 103.0, edge.position.y - 166.0), edge.position.y, "salida de liana", 3)
	for at in definition.spring_positions:
		_offer(at - Vector2(0, 223.0), "rebote", 3)


func _prepare_relay_exclusions() -> void:
	# Únicamente los relés integrados en las tres aventuras reales.
	# Incluye los 14 pedales históricos: un sol sobre su reflejo
	# ambiguo parecía parte del mecanismo en el pórtico de 3-1.
	if not _stage._authored_campaign or _stage.DEFINITION.world_id != "world_03":
		return
	for target: ForestThrowTarget in _stage.throw_targets:
		if not target.has_method("collection_light_clearance"):
			continue
		var clearance: Dictionary = target.call("collection_light_clearance")
		for mark: Vector2 in clearance.get("marks", []):
			_relay_exclusions.append(_stage.to_local(target.to_global(mark)))
		for segment: PackedVector2Array in clearance.get("segments", []):
			_relay_segments.append(PackedVector2Array([
				_stage.to_local(target.to_global(segment[0])), _stage.to_local(target.to_global(segment[1]))]))
	# Los reflectores de entrada de 3-2/3-3 también tienen un barrido.
	var sun := _stage.get_node_or_null("SunRuinsStation") as Node2D
	if not is_instance_valid(sun) or not bool(sun.get("relay_enabled")):
		return
	for i in (sun.get("discs") as Array).size():
		var source: Vector2 = sun.call("relay_source", i)
		var mirror: Vector2 = sun.call("relay_mirror", i)
		var receiver: Vector2 = sun.call("relay_receiver", i)
		# La montura alta conserva su zona de aproximación inferior
		# despejada. El jugador debe distinguir pedal, postes y luz;
		# conservar esa franja evita reasignar todo el roster histórico.
		var lower: Vector2 = sun.call("relay_support_clearance_offset")
		for mark: Vector2 in [source + lower, mirror + lower, receiver + lower]:
			_relay_exclusions.append(_stage.to_local(sun.to_global(mark)))
		_relay_segments.append(PackedVector2Array([_stage.to_local(sun.to_global(source + lower)), _stage.to_local(sun.to_global(mirror + lower))]))
		_relay_segments.append(PackedVector2Array([_stage.to_local(sun.to_global(mirror + lower)), _stage.to_local(sun.to_global(receiver + lower))]))
		for mark: Vector2 in [source, mirror, receiver]:
			_relay_exclusions.append(_stage.to_local(sun.to_global(mark)))
		# Reservar los corredores que el jugador debe leer: tramo de
		# incidencia, reflexión válida e inicial incorrecta (que se
		# disipa). El sol no puede confundirse con un receptor activo.
		_relay_segments.append(PackedVector2Array([_stage.to_local(sun.to_global(source)), _stage.to_local(sun.to_global(mirror))]))
		_relay_segments.append(PackedVector2Array([_stage.to_local(sun.to_global(mirror)), _stage.to_local(sun.to_global(receiver))]))
		var direction := (mirror - source).normalized()
		var bounds: Rect2 = sun.call("_relay_bounds", i)
		# Reservar también el arco barrido al girar. Paso angular de .04:
		# a 230 px, dos muestras separan como máximo 18.4 px (el haz
		# reflejado gira el doble); el margen cubre todo el movimiento.
		for sample in 9:
			var normal := Vector2.from_angle(float(sun.call("_relay_angle", i)) - 0.32 + float(sample) * 0.04)
			var outgoing := direction - 2.0 * direction.dot(normal) * normal
			var length := 230.0
			# Igual límite geométrico del relé, sin asumir que una raya
			# decorativa atraviesa el suelo o continúa en otra cámara.
			if absf(outgoing.x) > 0.001:
				length = minf(length, ((bounds.end.x if outgoing.x > 0.0 else bounds.position.x) - mirror.x) / outgoing.x)
			if absf(outgoing.y) > 0.001:
				length = minf(length, ((bounds.end.y if outgoing.y > 0.0 else bounds.position.y) - mirror.y) / outgoing.y)
			var end := mirror + outgoing * maxf(0.0, length)
			_relay_segments.append(PackedVector2Array([_stage.to_local(sun.to_global(mirror)), _stage.to_local(sun.to_global(end))]))
			# Mantener libre el tramo inferior de acceso que ya se
			# reservaba antes de elevar la montura.
			var lower_bounds := Rect2(bounds.position + lower, Vector2(bounds.size.x, bounds.size.y - lower.y))
			var low_length := 230.0
			var low_mirror := mirror + lower
			for axis in 2:
				if absf(outgoing[axis]) > 0.001:
					low_length = minf(low_length, ((lower_bounds.end[axis] if outgoing[axis] > 0.0 else lower_bounds.position[axis]) - low_mirror[axis]) / outgoing[axis])
			var low_end := low_mirror + outgoing * maxf(0.0, low_length)
			_relay_segments.append(PackedVector2Array([_stage.to_local(sun.to_global(low_mirror)), _stage.to_local(sun.to_global(low_end))]))


func _offer_relay_jump(x: float) -> void:
	# Un sol señala un salto lateral, nunca tapa la medalla ni el haz.
	# Ensayar alternativas fuera del conjunto de fuentes/espejos de TODOS
	# los relés próximos antes de ofrecer el punto al roster histórico.
	for offset: Vector2 in [Vector2(-120,-190), Vector2(122,-186), Vector2(-150,-162), Vector2(145,-155)]:
		var before := _candidates.size()
		_try_jump(Vector2(x, 600.0) + offset, 600.0, "junto al espejo", 3)
		if _candidates.size() > before:
			return


func _try_jump(at: Vector2, floor_y: float, label: String, priority: int = 0) -> void:
	for tile in _terrain:
		if tile.position.x - 16.0 <= at.x and tile.end.x + 16.0 >= at.x 				and tile.position.y < floor_y - 22.0 and tile.end.y > at.y - 40.0:
			return # Evita que una cornisa sustituya el salto por caminar arriba.
	_offer(at, label, priority)


func _offer_dive(at: Vector2) -> void:
	var water: CoralWater = _water_at(at.x)
	if not water.sealed or not water.covers_x(at.x - 270.0) or not water.covers_x(at.x + 270.0):
		return
	var surface := water.play_surface_y(at.x)
	var depth := water.floor_y_at(at.x) - surface
	if depth < 210.0:
		return
	var fractions := [0.36, 0.56, 0.75]
	var factor: float = fractions[posmod(int(at.x / 132.0), fractions.size())]
	var submerged := Vector2(at.x, surface + clampf(depth * factor, 126.0, depth - 76.0))
	_offer(submerged, "buceo", 2)


func _offer(at: Vector2, label: String, priority: int) -> void:
	var level := _stage.DEFINITION
	if at.x < level.spawn.x + 88.0 or at.x > level.goal.x - 160.0:
		return
	if _relay_exclusions.any(func(mark: Vector2): return mark.distance_squared_to(at) < 62.0 * 62.0):
		return
	for beam: PackedVector2Array in _relay_segments:
		if Geometry2D.get_closest_point_to_segment(at, beam[0], beam[1]).distance_squared_to(at) < 44.0 * 44.0:
			return
	for rect in _terrain:
		if rect.grow(20.0).has_point(at):
			return
	for wall in _fixed_obstacles:
		if wall.grow(21.0).has_point(at):
			return
	for key in level.key_positions:
		if key.distance_squared_to(at) < 95.0 * 95.0:
			return
	for clearing in level.checkpoints:
		if clearing.distance_squared_to(at) < 125.0 * 125.0:
			return
	_candidates.append({"at": at, "kind": label, "priority": priority})


func _choose_near(x: float, allowed: Array = []) -> void:
	var best: Dictionary = {}
	var distance := INF
	for site in _candidates:
		if not allowed.is_empty() and not allowed.has(site.kind):
			continue
		var distance_to_x := absf(site.at.x - x) - 62.0 * float(site.priority)
		if distance_to_x < distance and _fits(site.at):
			best = site
			distance = distance_to_x
	if not best.is_empty():
		_take(best)


func _fits(at: Vector2) -> bool:
	for previous in _used:
		if absf(previous.x - at.x) < MIN_SPACING and previous.distance_squared_to(at) < 82.0 * 82.0:
			return false
	return true


func _take(site: Dictionary) -> void:
	var at: Vector2 = site.at
	if not _fits(at) or _legacy.is_empty():
		return
	var index := 0
	var distance := INF
	for i in _legacy.size():
		var old := _project(_legacy[i])
		var score := absf(old.x - at.x) + 0.38 * absf(old.y - at.y)
		if score < distance:
			index = i
			distance = score
	var legacy := _legacy[index]
	_legacy.remove_at(index)
	_used.append(at)
	var input := at
	if _stage.DEFINITION.world_id == "world_02":
		# CoralStage eleva el mar respecto a los datos originales. La cota
		# ofrecida ya se midió en el terreno actual: aplicar el traslado una vez.
		input -= _stage.call("ocean_point", Vector2(at.x, 0.0)) - Vector2(at.x, 0.0)
	_stage._add_collectible(input, false, legacy)
	_stage.collectibles[-1].set_meta(&"route_pickup", site.kind)


func _prepare_legacy_positions() -> void:
	var stage := _stage
	var source := stage.DEFINITION if stage.original_definition == null else stage.original_definition
	var points: Array[Vector2] = []
	for section in source.ground_sections:
		var x := section.position.x + 310.0
		while x < section.end.x - 140.0:
			points.append(Vector2(minf(x, source.goal.x - 130.0), 551.0))
			if x >= source.goal.x - 130.0:
				break
			x += 190.0
	for section in source.raised_platforms:
		for offset: float in [65.0, 130.0, 195.0]:
			if offset < section.size.x - 20.0:
				points.append(section.position + Vector2(offset, -45.0))
	for i in source.ground_sections.size() - 1:
		var edge := source.ground_sections[i].end.x
		for offset: float in [0.0, 60.0, 120.0]:
			points.append(Vector2(edge + offset, 490.0 if offset == 60.0 else 525.0))
	var seen := {}
	for old in points:
		var id := Vector2i(old)
		if not seen.has(id) and (stage.original_definition == null or not stage.route_pacing.omits(old.x)):
			seen[id] = true
			_legacy.append(old)


func _project(old: Vector2) -> Vector2:
	return _stage.route_pacing.point(old) if _stage.original_definition != null else old


func _floor_below(x: float, y: float) -> Rect2:
	var next := Rect2()
	var limit := INF
	for tile in _terrain:
		if tile.position.x + 21.0 <= x and tile.end.x - 21.0 >= x 				and tile.position.y >= y and tile.position.y < limit:
			next = tile
			limit = tile.position.y
	return next


func _water_at(x: float) -> CoralWater:
	return _stage.call("water_at", x) as CoralWater if _stage.DEFINITION.world_id == "world_02" else null


func _on_ice(x: float, y: float) -> bool:
	var course := _stage.get_node_or_null("IcePeaksRuns")
	return course != null and course.get_script().resource_path == ICE 		and bool(course.call("_region_at", Vector2(x, y)))
