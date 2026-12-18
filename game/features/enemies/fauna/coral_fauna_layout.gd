extends RefCounted
## Sitios de fauna solo para las aventuras con volúmenes marinos nuevos.
## Los encuentros de balsa y los soportes del cangrejo/erizo no se reescriben.

const KEY_BUFFER := 306.0
const REST_BUFFER := 465.0
const SECRET_RIGHT := 1690.0


static func prepare(stage: ForestStage) -> void:
	var ocean: Variant = stage.get("ocean_paths")
	if not ocean is Array or ocean.is_empty():
		return
	var before := stage.DEFINITION
	var after := before.duplicate() as ForestLevelDefinition
	var terrain: Array[Rect2] = []
	for child in stage.get_children():
		if child is ForestPlatform:
			var platform := child as ForestPlatform
			terrain.append(Rect2(platform.position, platform.dimensions))
	var types: Array[String] = []
	var points: Array[Vector4] = []
	var occupied: Array[Vector4] = []
	for index in before.enemy_kinds.size():
		var kind: String = before.enemy_kinds[index]
		if kind != "rayaleta":
			occupied.append(before.enemy_spawns[index])
	for index in before.enemy_kinds.size():
		var kind: String = before.enemy_kinds[index]
		var point := before.enemy_spawns[index]
		if kind == "rayaleta":
			# Las antiguas repisas aéreas pasan a carriles marinos, no se deja
			# una raya voladora junto a un farol seco ni dentro de una pared.
			var moved := _find_site(stage, ocean, terrain, occupied, point.x, "rayaleta", 690.0)
			if not is_finite(moved.x):
				continue
			point = moved
			occupied.append(point)
		elif kind in ["pinzamarea", "erifaro"]:
			point = _actual_ground(terrain, point)
			if not is_finite(point.x):
				continue
		points.append(point)
		types.append(kind)

	# Tres sectores a distintas profundidades, separados de las llaves y refugios.
	# Usar x del recorrido compactado evita desplazar una segunda vez los sitios.
	for entry: Array in [
		["brincamar", 0.21], ["tintapop", 0.34],
		["brincamar", 0.57], ["tintapop", 0.73], ["brincamar", 0.86],
	]:
		var site := _find_site(stage, ocean, terrain, occupied, before.width * float(entry[1]), str(entry[0]), 2690.0)
		if is_finite(site.x):
			points.append(site)
			types.append(str(entry[0]))
			occupied.append(site)
	after.enemy_kinds = types
	after.enemy_spawns = points
	stage.DEFINITION = after


static func _find_site(stage: ForestStage, ocean: Array, terrain: Array[Rect2],
		occupied: Array[Vector4], preferred: float, kind: String, search: float) -> Vector4:
	var half := 83.0 if kind == "rayaleta" else (51.0 if kind == "brincamar" else 45.0)
	var height := 49.0
	var radius := 0.0
	while radius <= search:
		var signs := [1.0] if is_zero_approx(radius) else [-1.0, 1.0]
		for direction: float in signs:
			var x := preferred + direction * radius
			if not _safe_x(stage.DEFINITION, x, half):
				continue
			var volume := _volume_at(ocean, x, half + 72.0)
			if volume == null:
				continue
			var floor := _floor_below(terrain, volume, x, half)
			var ceiling := volume.surface_y()
			var preferred_y := lerpf(ceiling, floor, 0.51 if kind == "rayaleta" else (0.78 if kind == "brincamar" else 0.84))
			for offset: float in [0.0, -72.0, 69.0, -130.0, 117.0]:
				var y := preferred_y + offset
				if y < ceiling + 151.0 or y > floor - 48.0:
					continue
				var bounds := Rect2(x - half - 37.0, y - height - 19.0, 2.0 * (half + 37.0), height + 40.0)
				if not _overlaps_support(terrain, bounds) and not _near_other(occupied, x, y):
					return Vector4(x, y, x - half, x + half)
		radius += 86.0
	return Vector4(INF, INF, INF, INF)


static func _volume_at(ocean: Array, x: float, margin: float) -> CoralWater:
	for volume: CoralWater in ocean:
		if volume.covers_x(x - margin) and volume.covers_x(x + margin) and volume.floor_y() - volume.surface_y() > 270.0:
			return volume
	return null


static func _floor_below(terrain: Array[Rect2], water: CoralWater, x: float, half: float) -> float:
	var floor := water.floor_y()
	for support: Rect2 in terrain:
		if support.end.x > x - half and support.position.x < x + half and support.position.y > water.surface_y() + 140.0:
			floor = minf(floor, support.position.y)
	return floor


static func _safe_x(level: ForestLevelDefinition, x: float, half: float) -> bool:
	if x - half < level.spawn.x + REST_BUFFER or x + half > level.goal.x - REST_BUFFER:
		return false
	if level.secret_grove.x > 0.0 and x + half >= level.secret_grove.x - 370.0 			and x - half <= level.secret_grove.x + SECRET_RIGHT:
		return false
	for lantern in level.checkpoints:
		if absf(x - lantern.x) <= REST_BUFFER + half:
			return false
	for key in level.key_positions:
		if absf(x - key.x) <= KEY_BUFFER + half:
			return false
	return true


static func _overlaps_support(terrain: Array[Rect2], bounds: Rect2) -> bool:
	# La caja incluye la patrulla y margen de aleta, incluidos los colliders
	# reales del arrecife, que no siempre existen en la definición de autoría.
	for section: Rect2 in terrain:
		if section.intersects(bounds):
			return true
	return false


static func _actual_ground(terrain: Array[Rect2], at: Vector4) -> Vector4:
	var next := Rect2()
	var found := false
	for support: Rect2 in terrain:
		# Ignorar paredes, y no bajar a un fondo nuevo si se conserva la repisa.
		if support.position.y < at.y - 1.0 or support.position.x + 34.0 >= at.x \
				or support.end.x - 34.0 <= at.x:
			continue
		if not found or support.position.y < next.position.y:
			next = support
			found = true
	if not found:
		return Vector4(INF, INF, INF, INF)
	if is_equal_approx(next.position.y, at.y):
		return at
	return Vector4(at.x, next.position.y, maxf(at.z, next.position.x + 34.0),
		minf(at.w, next.end.x - 34.0))


static func _near_other(occupied: Array[Vector4], x: float, y: float) -> bool:
	for member: Vector4 in occupied:
		if absf(x - member.x) < 280.0 and absf(y - member.y) < 101.0:
			return true
	return false
