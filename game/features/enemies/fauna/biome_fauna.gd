class_name BiomeFauna
extends RefCounted
## Las patrullas antiguas aportan huecos seguros, no identidades jugables.
## Los recursos de autoría y sus índices originales no se reescriben.
static var _sources := {}
static var _profiles := {}
static var _by_world := {}


static func _source(world: int) -> Script:
	var pair := ((world - 1) >> 1) * 2 + 1
	var path := "res://game/features/enemies/fauna/fauna_%02d_%02d.gd" % [pair, pair + 1]
	if not _sources.has(path) and ResourceLoader.exists(path):
		_sources[path] = load(path)
	return _sources.get(path) as Script


static func roster(world: int) -> Array[Dictionary]:
	if not _by_world.has(world):
		var script := _source(world)
		var entries: Array[Dictionary] = []
		if script != null:
			entries.assign(script.roster(world))
		_by_world[world] = entries
		for entry: Dictionary in entries:
			_profiles[str(entry.id)] = entry
	return _by_world[world]


static func profile(kind: String) -> Dictionary:
	for world in range(1, 9):
		roster(world)
	return _profiles.get(kind, {})


static func populate(level: ForestLevelDefinition, pacing: RoutePacing) -> ForestLevelDefinition:
	var world := int(level.world_id.get_slice("_", 1))
	var entries := roster(world)
	if entries.is_empty():
		return level
	var result := level.duplicate() as ForestLevelDefinition
	var types: Array[String] = level.enemy_kinds.duplicate()
	var spawns: Array[Vector4] = level.enemy_spawns.duplicate()
	var ground: Array[Dictionary] = []
	var flyers: Array[Dictionary] = []
	for entry: Dictionary in entries:
		if entry.habitat == "ground":
			ground.append(entry)
		elif entry.habitat == "air":
			flyers.append(entry)
	assert(not ground.is_empty())
	var land_idx := 0
	var air_idx := 0
	for i in types.size():
		if not flyers.is_empty() and types[i] in EnemyPursuitProfiles.FLYERS:
			types[i] = flyers[air_idx % flyers.size()].id
			air_idx += 1
		else:
			types[i] = ground[land_idx % ground.size()].id
			land_idx += 1
	# Las posiciones expresas ganan a cualquier opción de respaldo.
	var source := _source(world)
	var curated: Array = source.placements(world, level.level_number)
	var sightings := {}
	for kind in types:
		sightings[kind] = true
	for slot: Dictionary in curated:
		sightings[str(slot.id)] = true
	for entry: Dictionary in flyers:
		if sightings.has(entry.id):
			continue
		for i in range(2, spawns.size(), 4):
			var point := spawns[i]
			if point.y >= 530.0 and profile(types[i]).get("habitat") == "ground":
				spawns[i] = Vector4(point.x, point.y - 115.0, point.x - 65.0, point.x + 65.0)
				types[i] = entry.id
				break
	for slot: Dictionary in curated:
		var x := float(slot.x)
		var half := float(slot.half)
		if pacing.omits(x) or pacing.omits(x - half) or pacing.omits(x + half):
			push_error("Fauna: el empalme invade %s en %.0f." % [level.level_id, x])
			continue
		spawns.append(Vector4(pacing.project(x), float(slot.y), pacing.project(x - half), pacing.project(x + half)))
		types.append(str(slot.id))
	result.enemy_spawns = spawns
	result.enemy_kinds = types
	return result
