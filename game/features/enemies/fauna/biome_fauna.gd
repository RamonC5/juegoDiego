class_name BiomeFauna
extends RefCounted
## Las patrullas antiguas aportan huecos seguros, no identidades jugables.
## Los recursos de autoría y sus índices originales no se reescriben.
## Orden de presentación: tres iniciales, cuarto en la segunda aventura,
## quinto en la tercera. Guardar este orden separado del catálogo artístico.
const INTRODUCTIONS := {
	1: ["lenguin", "bananeco", "velaluz", "avellanin", "trompiz"],
	2: ["pinzamarea", "brincamar", "rayaleta", "erifaro", "tintapop"],
	3: ["arcilon", "dunizco", "tablizo", "pilastron", "solrueda"],
	4: ["patifilo", "copalud", "estalino", "balumba", "venton"],
	5: ["geodin", "pulsarra", "prismaleta", "resonajo", "esquirlin"],
	6: ["lodolapo", "turbiona", "nenuflig", "raizanco", "cascarisco"],
	7: ["nubalto", "cometin", "paracaidita", "giravela", "trompaviento"],
	8: ["carbonujo", "forjillo", "cenizal", "magmalandra", "obsidionte"],
}
const MIN_NEWCOMER_PROGRESS := 0.20
const INTRO_GROUND_STARTS := [0.0, 0.055, 0.115]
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


static func active_roster(world: int, phase: int) -> Array[Dictionary]:
	roster(world)
	var order: Array = INTRODUCTIONS.get(world, [])
	var result: Array[Dictionary] = []
	for kind: String in order.slice(0, clampi(phase + 2, 3, 5)):
		result.append(_profiles[kind])
	return result


static func newcomer_gate(level: ForestLevelDefinition, entry: Dictionary) -> float:
	var length := level.goal.x - level.spawn.x
	# El límite cubre el borde izquierdo de patrulla MÁS el aviso/alcance.
	# Así no se ve el primer ataque cuando aún se está enseñando el arranque.
	return level.spawn.x + length * MIN_NEWCOMER_PROGRESS + maxf(480.0, float(entry.reach) + 145.0)


static func populate(level: ForestLevelDefinition, pacing: RoutePacing) -> ForestLevelDefinition:
	var world := int(level.world_id.get_slice("_", 1))
	var entries := roster(world)
	if entries.is_empty():
		return level
	# Coral remapea su fauna después de construir las rocas y corrientes
	# reales. No preparar peces o rayas a partir de una altura terrestre.
	if world != 2:
		return _populate_progressive(level, pacing, world)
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


static func _populate_progressive(level: ForestLevelDefinition, pacing: RoutePacing, world: int) -> ForestLevelDefinition:
	var result := level.duplicate() as ForestLevelDefinition
	var types: Array[String] = level.enemy_kinds.duplicate()
	var spawns: Array[Vector4] = level.enemy_spawns.duplicate()
	var active := active_roster(world, level.level_number)
	var newcomer: Dictionary = active.back() if level.level_number > 1 else {}
	var newcomer_id := str(newcomer.get("id", ""))
	var ground: Array[Dictionary] = []
	var flyers: Array[Dictionary] = []
	var seen := {}
	var initial_flyers: Array[int] = []
	var initial_ground: Array[int] = []
	for entry in active:
		if entry.habitat == "ground":
			ground.append(entry)
		elif entry.habitat == "air":
			flyers.append(entry)
	for i in spawns.size():
		if types[i] in EnemyPursuitProfiles.FLYERS and not flyers.is_empty():
			initial_flyers.append(i)
		else:
			initial_ground.append(i)
	initial_flyers.sort_custom(func(a: int, b: int) -> bool: return spawns[a].x < spawns[b].x)
	initial_ground.sort_custom(func(a: int, b: int) -> bool: return spawns[a].x < spawns[b].x)

	var source := _source(world)
	for slot: Dictionary in source.placements(world, level.level_number):
		var kind := str(slot.id)
		if not active.any(func(entry: Dictionary) -> bool: return entry.id == kind):
			continue
		var x := float(slot.x)
		var half := float(slot.half)
		if pacing.omits(x) or pacing.omits(x - half) or pacing.omits(x + half):
			push_error("Fauna: el empalme invade %s en %.0f." % [level.level_id, x])
			continue
		var point := Vector4(pacing.project(x), float(slot.y), pacing.project(x - half), pacing.project(x + half))
		var replace := -1
		if slot.get("replace_nearby_ground", false):
			var distance := 1800.0
			for i in initial_ground:
				var previous := spawns[i]
				if i < level.enemy_spawns.size() - 3 and absf(previous.x - point.x) < distance \
						and previous.y > 548.0:
					replace = i
					distance = absf(previous.x - point.x)
		if replace < 0:
			spawns.append(point)
			types.append(kind)
		else:
			spawns[replace] = point
			types[replace] = kind
			initial_ground.erase(replace)
		seen[kind] = int(seen.get(kind, 0)) + 1

	for i in initial_flyers:
		var air := _pick_local(flyers, active, level, spawns[i].x, seen, "")
		types[i] = str(air.id)
		seen[types[i]] = int(seen.get(types[i], 0)) + 1
	# Los voladores antiguos no se quedan en un cameo cuando llega el tipo
	# protagonista. Repartirlos entre los patios existentes, sin añadir
	# cuerpos: cada vuelo reserva el lugar antes ocupado por una patrulla.
	var occupied_air: Array[float] = []
	for i in initial_flyers:
		occupied_air.append(spawns[i].x)
	for i in range(level.enemy_spawns.size(), types.size()):
		if str(_profiles[types[i]].habitat) == "air":
			occupied_air.append(spawns[i].x)
	var target_per_air := clampi(ceili(float(spawns.size()) * 0.19 / maxi(1, flyers.size())), 3, 8)
	for entry in flyers:
		var occurrences := int(seen.get(entry.id, 0))
		for step in range(occurrences, target_per_air):
			var ratio := lerpf(0.18, 0.84, float(step) / maxf(1.0, float(target_per_air - 1)))
			var target := lerpf(level.spawn.x, level.goal.x, ratio)
			var promoted := _find_air_slot(level, initial_ground, spawns, occupied_air, target)
			if promoted < 0:
				break
			var at := spawns[promoted]
			spawns[promoted] = Vector4(at.x, at.y - 115.0, at.x - 65.0, at.x + 65.0)
			types[promoted] = str(entry.id)
			seen[types[promoted]] = int(seen.get(types[promoted], 0)) + 1
			occupied_air.append(at.x)
			initial_ground.erase(promoted)

	# Repetir al especialista por todo el segundo y tercer tramo, no como
	# una única pareja al final. Los otros lugares siguen equilibrados.
	var champion_slots := {}
	if not newcomer.is_empty() and newcomer.habitat == "ground":
		var gate := newcomer_gate(level, newcomer)
		var available: Array[int] = []
		for i in initial_ground:
			if spawns[i].z >= gate:
				available.append(i)
		var total := initial_ground.size()
		var share := 0.52 if ground.size() == 2 else 0.43
		var quota := ceili(float(total) * share)
		for count in seen.values():
			quota = maxi(quota, int(count) + 1)
		quota = mini(quota, available.size())
		for step in quota:
			var index := floori(float(available.size()) * float(step) / float(quota))
			champion_slots[available[index]] = true
	for i in initial_ground:
		var entry := newcomer if champion_slots.has(i) else _pick_local(ground, active, level, spawns[i].x, seen, newcomer_id)
		types[i] = str(entry.id)
		seen[types[i]] = int(seen.get(types[i], 0)) + 1

	result.enemy_kinds = types
	result.enemy_spawns = spawns
	return result


static func _pick_local(candidates: Array[Dictionary], ordered: Array[Dictionary], level: ForestLevelDefinition,
		x: float, seen: Dictionary, excluded: String) -> Dictionary:
	var selected := {}
	var least := 999999
	for entry in candidates:
		var kind := str(entry.id)
		if kind == excluded:
			continue
		var rank := ordered.find(entry)
		var gate: float = INTRO_GROUND_STARTS[rank] if rank >= 0 and rank < 3 else 0.0
		if x < lerpf(level.spawn.x, level.goal.x, gate):
			continue
		var seen_count := int(seen.get(kind, 0))
		if seen_count < least:
			selected = entry
			least = seen_count
	if selected.is_empty():
		for entry in candidates:
			if str(entry.id) != excluded:
				return entry
	return selected


static func _find_air_slot(level: ForestLevelDefinition, candidates: Array[int], spawns: Array[Vector4],
		occupied: Array[float], target: float) -> int:
	var protected := level.checkpoints + level.key_positions
	var best := -1
	var distance := INF
	var historical_end := level.enemy_spawns.size() - (2 if level.level_number == 1 else 3)
	for i in candidates:
		var position := spawns[i]
		var at := position.x
		if i >= historical_end or position.y < 530.0 or at < lerpf(level.spawn.x, level.goal.x, 0.14):
			continue
		if protected.any(func(pos: Vector2): return absf(at - pos.x) < 510.0) \
				or occupied.any(func(x: float): return absf(at - x) < 460.0):
			continue
		if level.secret_grove.x > 0.0 and at > level.secret_grove.x - 650.0 and at < level.secret_grove.x + 2190.0:
			continue
		var support := level.ground_sections.any(func(rect: Rect2):
			return at - 180.0 > rect.position.x and at + 180.0 < rect.end.x)
		var empty := not level.raised_platforms.any(func(rect: Rect2):
			return rect.grow(35.0).intersects(Rect2(at - 102.0, position.y - 199.0, 204.0, 90.0)))
		if support and empty and absf(at - target) < distance:
			best = i
			distance = absf(at - target)
	return best
