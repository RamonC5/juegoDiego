extends RefCounted
## Las regiones describen el hábitat real de cada brazo, no colisión del héroe.
## Las plazas nuevas se añaden después de los planes nativos, conservando el índice
## de las antiguas, y reaparecen por el mismo mecanismo ordinario del farol.

const FORKS := &"campaign_fork_routes_v2"
const SLOTS := &"campaign_fork_fauna_slots_v2"
const REGIONS := &"campaign_fork_fauna_regions_v2"

static func _regions(route: Dictionary) -> Array[Rect2]:
	var result: Array[Rect2] = []
	for rect in route.get("regions", [route.get("territory", Rect2())]):
		if rect is Rect2 and rect.has_area():
			result.append(rect)
	return result

static func _contains(regions: Array[Rect2], point: Vector2) -> bool:
	return regions.any(func(rect: Rect2): return rect.has_point(point))

static func prepare(stage: ForestStage, late := false) -> void:
	if not stage._authored_campaign or stage.DEFINITION.level_number not in [1, 2, 3] \
			or not stage.has_meta(FORKS) or stage.has_meta(SLOTS):
		return
	var routes: Array[Dictionary] = []
	var all_regions: Array[Rect2] = []
	for fork: Dictionary in stage.get_meta(FORKS):
		for route: Dictionary in fork.get("routes", []):
			var regions := _regions(route)
			if regions.is_empty():
				continue
			routes.append({"id": StringName("%s/%s" % [fork.id, route.id]),
				"regions": regions, "encounters": route.get("encounters", [])})
			all_regions.append_array(regions)
	if routes.is_empty():
		return
	var layout := stage.DEFINITION.duplicate() as ForestLevelDefinition
	var points: Array[Vector4] = layout.enemy_spawns.duplicate()
	var kinds: Array[String] = layout.enemy_kinds.duplicate()
	var existing := points.size()
	var slots := {}
	for i in existing:
		var point := Vector2(points[i].x, points[i].y)
		for route in routes:
			if _contains(route.regions, point):
				slots[i] = route
				break
	for route in routes:
		for encounter: Dictionary in route.encounters:
			var idx := int(encounter.get("spawn_index", -1))
			var kind := str(encounter.get("kind", kinds[idx] if idx >= 0 and idx < existing else ""))
			var at: Vector2 = encounter.get("position", Vector2.INF)
			var patrol: Vector2 = encounter.get("patrol", Vector2(at.x - 80.0, at.x + 80.0))
			if not kinds.has(kind) or not at.is_finite() or not _contains(route.regions, at):
				push_error("Fauna bifurcación inválida: %s %s %s" % [stage.DEFINITION.level_id, route.id, at])
				continue
			if idx >= 0:
				if late or idx >= existing or kinds[idx] != kind:
					push_error("Recolocación de fauna inválida: %s %s" % [stage.DEFINITION.level_id, idx])
					continue
				points[idx] = Vector4(at.x, at.y, patrol.x, patrol.y)
			else:
				idx = points.size()
				points.append(Vector4(at.x, at.y, patrol.x, patrol.y))
				kinds.append(kind)
			var slot: Dictionary = route.duplicate()
			slot["support"] = encounter.get("support", Rect2())
			slots[idx] = slot
	layout.enemy_spawns = points
	layout.enemy_kinds = kinds
	stage.DEFINITION = layout
	stage.set_meta(SLOTS, slots)
	stage.set_meta(REGIONS, all_regions)

static func configure(stage: ForestStage, enemy: ForestEnemy, index: int) -> void:
	if not stage.has_meta(SLOTS):
		return
	var slot: Dictionary = stage.get_meta(SLOTS).get(index, {})
	var other_regions: Array[Rect2] = stage.get_meta(REGIONS)
	var transform_regions: Array[Rect2] = []
	for rect: Rect2 in (other_regions if slot.is_empty() else slot.regions):
		transform_regions.append(Rect2(stage.to_global(rect.position), rect.size))
	if slot.is_empty():
		enemy.fork_excluded_regions = transform_regions
		return
	enemy.fork_route_id = slot.id
	enemy.fork_regions = transform_regions
	var bounds: Rect2 = slot.regions[0]
	for rect: Rect2 in slot.regions:
		bounds = bounds.merge(rect)
	var margin := enemy.ground_edge_margin()
	var limits := Vector2(bounds.position.x + margin, bounds.end.x - margin)
	if limits.x > limits.y:
		return
	enemy.pursuit_bounds = Vector2(maxf(enemy.pursuit_bounds.x, limits.x), minf(enemy.pursuit_bounds.y, limits.y))
	enemy.movement_bounds = Vector2(maxf(enemy.movement_bounds.x, limits.x), minf(enemy.movement_bounds.y, limits.y))
	var support: Rect2 = slot.get("support", Rect2())
	if support.has_area() and not enemy.is_flyer():
		enemy.platform_guard = true
		enemy.movement_bounds = Vector2(maxf(limits.x, support.position.x + margin), minf(limits.y, support.end.x - margin))
		enemy.pursuit_bounds = enemy.movement_bounds
	if enemy.movement_bounds.x > enemy.movement_bounds.y:
		enemy.movement_bounds = limits
	if enemy.pursuit_bounds.x > enemy.pursuit_bounds.y:
		enemy.pursuit_bounds = limits
	var patrol := enemy.movement_bounds if not enemy.is_flyer() else enemy.pursuit_bounds
	enemy.patrol = Vector2(clampf(enemy.patrol.x, patrol.x, patrol.y), clampf(enemy.patrol.y, patrol.x, patrol.y))

static func attach_late(stage: ForestStage) -> void:
	if stage.has_meta(SLOTS):
		return
	var old_count := stage.enemies.size()
	prepare(stage, true)
	if not stage.has_meta(SLOTS):
		return
	for i in old_count:
		var enemy := stage.enemies[i]
		if is_instance_valid(enemy):
			configure(stage, enemy, i)
			enemy._roaming_patrol = enemy.patrol
	for i in range(old_count, stage.DEFINITION.enemy_spawns.size()):
		stage.enemies.append(stage._spawn_enemy(i))
