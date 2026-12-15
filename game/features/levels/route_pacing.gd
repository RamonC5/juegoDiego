class_name RoutePacing
extends RefCounted
## Compact a copy of the authored route; the level and collectible IDs stay stable.
## A band [left, right, removed_width] is either a shorter flat span or a flat join
## after omitting a repeated obstacle. The authoring tool checks protected features.
const PROFILE := "res://game/data/worlds/route_pacing.json"

var bands: Array[Vector3] = []


static func for_level(level_id: String) -> RoutePacing:
	var pacing := RoutePacing.new()
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(PROFILE))
	if not data is Dictionary:
		push_error("No se pudo cargar el perfil de ritmo de Super Diego.")
		return pacing
	for band in data.get(level_id, []):
		pacing.bands.append(Vector3(float(band[0]), float(band[1]), float(band[2])))
	return pacing


func project(x: float) -> float:
	var result := x
	for band in bands:
		if x <= band.x:
			break
		result -= band.z * clampf((x - band.x) / (band.y - band.x), 0.0, 1.0)
	return result


func original_x(x: float) -> float:
	var removed := 0.0
	for band in bands:
		var start := band.x - removed
		var retained := band.y - band.x - band.z
		if x < start:
			break
		if x < start + retained:
			return band.x + (x - start) * (band.y - band.x) / retained
		removed += band.z
	return x + removed


func omits(x: float) -> bool:
	for band in bands:
		if band.x < x and x < band.y and is_equal_approx(band.z, band.y - band.x):
			return true
	return false


func point(at: Vector2) -> Vector2:
	return Vector2(project(at.x), at.y)


func _points(source: Array[Vector2], omit: bool = false) -> Array[Vector2]:
	var result: Array[Vector2] = []
	for at in source:
		if not omit or not omits(at.x):
			result.append(point(at))
	return result


func _rect(rect: Rect2) -> Rect2:
	var left := project(rect.position.x)
	return Rect2(left, rect.position.y, project(rect.end.x) - left, rect.size.y)


func _rects(source: Array[Rect2]) -> Array[Rect2]:
	var result: Array[Rect2] = []
	for rect in source:
		var mapped := _rect(rect)
		if mapped.size.x > 0.01:
			result.append(mapped)
	return result


func _bridge(before: RootBridgeDefinition) -> RootBridgeDefinition:
	var after := before.duplicate() as RootBridgeDefinition
	after.bridge_rect = _rect(before.bridge_rect)
	after.target_position = point(before.target_position)
	after.pine_position = point(before.pine_position)
	after.recovery_bounds = _rect(before.recovery_bounds)
	return after


func map_hints(before: Dictionary) -> Dictionary:
	var hints := {}
	for x in before:
		if not omits(float(x)):
			hints[project(float(x))] = before[x]
	return hints


func compact(before: ForestLevelDefinition) -> ForestLevelDefinition:
	if bands.is_empty():
		return before
	var after := before.duplicate() as ForestLevelDefinition
	after.width = project(before.width)
	after.spawn = point(before.spawn)
	after.checkpoint = point(before.checkpoint)
	after.checkpoints = _points(before.checkpoints)
	after.goal = point(before.goal)
	after.ground_sections = _rects(before.ground_sections)
	after.raised_platforms = _rects(before.raised_platforms)
	after.recovery_platforms = _rects(before.recovery_platforms)
	after.spring_positions = _points(before.spring_positions, true)
	after.vine_crossings = _points(before.vine_crossings, true)
	after.secret_grove = point(before.secret_grove)
	after.canopy_secret = point(before.canopy_secret)
	after.firefly_nest = point(before.firefly_nest)
	after.fragment_positions = _points(before.fragment_positions)
	after.key_positions = _points(before.key_positions)
	after.crystal_positions = _points(before.crystal_positions)
	after.region_starts = _points(before.region_starts)
	after.route_hints = map_hints(before.route_hints)

	var spawns: Array[Vector4] = []
	var kinds: Array[String] = []
	for index in before.enemy_spawns.size():
		var at := before.enemy_spawns[index]
		if not omits(at.x):
			spawns.append(Vector4(project(at.x), at.y, project(at.z), project(at.w)))
			kinds.append(before.enemy_kinds[index])
	after.enemy_spawns = spawns
	after.enemy_kinds = kinds
	var objects: Array[Vector3] = []
	for at in before.object_spawns:
		if not omits(at.x):
			objects.append(Vector3(project(at.x), at.y, at.z))
	after.object_spawns = objects

	var bridges: Array[RootBridgeDefinition] = []
	for bridge in before.bridges:
		if not omits(bridge.target_position.x):
			bridges.append(_bridge(bridge))
	after.bridges = bridges
	var gates: Array[ForestRootGateDefinition] = []
	for gate in before.root_gates:
		if omits(gate.position.x) or (before.level_id == "world_01_level_01" and gate.gate_id == &"raices_07"):
			continue
		var mapped := gate.duplicate() as ForestRootGateDefinition
		mapped.position = point(gate.position)
		var stations: Array[RootBridgeDefinition] = []
		for station in gate.stations:
			stations.append(_bridge(station))
			# Bosque 1-1 conserva el ensayo de dos dianas. En un portón
			# repetido, basta la primera; no afecta a las llaves ni al barranco.
			if before.level_id == "world_01_level_01" and gate.gate_id == &"raices_03":
				break
		mapped.stations = stations
		gates.append(mapped)
	after.root_gates = gates
	var platforms: Array[MovingPlatformDefinition] = []
	for platform in before.moving_platforms:
		if omits(platform.start_position.x):
			continue
		var mapped := platform.duplicate() as MovingPlatformDefinition
		mapped.start_position = point(platform.start_position)
		mapped.end_position = point(platform.end_position)
		platforms.append(mapped)
	after.moving_platforms = platforms
	return after
