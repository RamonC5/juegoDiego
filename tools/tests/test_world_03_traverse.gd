extends "res://tools/tests/test_coral_level_02.gd"
## Recorre una aventura con botones reales y sin teletransporte. Se aísla el combate.
## RUINAS_SUITE=1/2/3 permite ejecutar los recorridos por separado.

const ROOM := preload("res://game/features/levels/biomes/solar_pyramid_room.gd")
const SAND_ROOM := preload("res://game/features/levels/biomes/solar_sand_room.gd")
var cleared_rooms := 0

const PATTERNS := [
	["terrace", "crawl", "single", "key_steps", "patrol", "stones", "double", "steps_gap",
	"key_lift", "terrace", "single_high", "stones", "patrol", "crawl_pair", "key_steps", "terrace"],
	["practice_lift", "crawl_pair", "key_lift", "double_high", "patrol", "slab_gap", "steps_gap", "double",
	"key_steps", "single_high", "split_gap", "stones", "patrol", "crawl_pair", "key_lift", "terrace"],
	["single_high", "crawl_pair", "split_gap", "key_steps", "patrol", "double_high", "slab_gap", "crawl_pair",
	"key_lift", "split_gap", "stones", "double_high", "patrol", "slab_gap", "key_lift", "terrace"],
]


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var level_number: int = clampi(int(OS.get_environment("RUINAS_SUITE")), 1, 3)
	var data := load("res://game/data/worlds/world_03/level_%02d.tres" % level_number) as ForestLevelDefinition
	var sequence: Array = PATTERNS[level_number - 1]
	var storage := "user://ruinas-continuous-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	main = load("res://game/boot/campaign/world_03/level_%02d.tscn" % level_number).instantiate()
	main.collection_progress = CollectionProgress.new(storage + ".collection")
	root.add_child(main)
	current_scene = main
	main.progress = LevelProgress.new(storage + ".progress")
	stage = main.stage
	hero = main.player
	hero.invulnerability = 100000
	hero.health = 2
	hero.collision_mask = 1
	hero.foot_sensor.collision_mask = 0
	for enemy in stage.enemies:
		enemy.set_physics_process(false)
		enemy.collision_layer = 0
		enemy._contact.monitoring = false
	await step(10)
	var next_gate: int = 0
	var next_lift: int = 0
	for i in sequence.size():
		var raw_origin: float = data.region_starts[i].x
		var shape: String = sequence[i]
		# La banda corta puede comenzar en los primeros metros del tramo o
		# eliminar una repetición. Usar el ancla de los obstáculos, no la unión.
		if stage.route_pacing.omits(raw_origin + 1000.0):
			continue
		var origin: float = stage.route_pacing.project(raw_origin + 1000.0) - 1000.0
		var ok := true
		if i in [4, 8, 12]:
			ok = await _move_to(origin + 188) and stage.active_checkpoint_index == {4: 0, 8: 0, 12: 1}[i] and hero.health == 2
		if ok and i == 0 and level_number == 3:
			ok = await _solve_sun_gate()
		if ok:
			match shape:
				"crawl", "crawl_pair":
					ok = await _crawl_through(origin, shape == "crawl_pair")
				"single", "double", "single_high", "double_high":
					ok = await _open_gate(stage.root_gates[next_gate], origin)
					next_gate += 1
				"key_steps":
					# La antigua escalera solo conduce al cristal opcional.
					ok = await _move_to(origin + 2310)
				"key_lift":
					# El antiguo mirador tiene paso a nivel del suelo.
					ok = await _move_to(origin + 2480)
					next_lift += 2
				"practice_lift":
					var rise: ForestMovingPlatform = stage.moving_platforms[next_lift]
					var top: float = rise.definition.end_position.y - 32
					ok = await _board_lift(rise) and await _rise(rise) and await jump_to(origin + 1520, top)
					ok = ok and await _move_to(origin + 1760) and await _move_to(origin + 2480)
					await step(65)
					next_lift += 2
				"steps_gap":
					ok = await _move_to(origin + 1240) and await jump_to(origin + 1430, 644)
					ok = ok and await jump_to(origin + 1655, 568) and await jump_to(origin + 1870, 506)
					ok = ok and await jump_to(origin + 2155, 600)
				"slab_gap", "split_gap":
					ok = await _cross_ferry(stage.moving_platforms[next_lift])
					next_lift += 1
					if ok and shape == "split_gap":
						ok = await _cross_ferry(stage.moving_platforms[next_lift])
						next_lift += 1
		if ok and i == 0 and level_number < 3:
			ok = await _solve_sun_gate()
		if not check(ok, "3-%d %s: %s" % [level_number, shape, data.region_names[i]]):
			_finish()
			return
	var won: bool = await _move_to(stage.DEFINITION.goal.x - 20)
	check(won and stage.completed and stage.collected_keys.size() == 3 and cleared_rooms == [4, 3, 3][level_number - 1],
		"Ruta continua, salas propias, tres llaves y victoria")
	check(LevelProgress.new(storage + ".progress").is_completed(data.level_id), "Resultado guardado")
	print("RUINAS 3-%d: %.1f s simulados sin combate; no es duración observada de primera partida." % [level_number, stage.seconds])
	DirAccess.remove_absolute(storage + ".progress")
	DirAccess.remove_absolute(storage + ".collection")
	_finish()


func _move_to(x: float, limit: int = 1800) -> bool:
	for room in stage.get_meta(&"pyramid_chambers", []):
		var shutter: float = room.position.x + ROOM.WALL_X
		if hero.position.x < shutter and x >= shutter and room.passage == 0:
			var crossed: bool = await _solve_chamber(room as ROOM) if room is ROOM else await _solve_sand_chamber(room as SAND_ROOM)
			if not crossed:
				print("No se pudo cruzar %s: %s %s" % [room.name, room.passage, hero.position])
				return false
			cleared_rooms += 1
	return await super._move_to(x, limit)


func _solve_chamber(room: ROOM) -> bool:
	var x := room.position.x
	if not await super._move_to(x + room._plate_data[0].x):
		return false
	hero.controls.set_virtual_action(&"crouch", true)
	await step(28)
	hero.controls.clear_virtual()
	await step(4)
	if room.lit == 0:
		return false
	if not await jump_to(x + 187.0, 526.0) or not await jump_to(x + 283.0, 452.0):
		return false
	if room.phase == 3 and room.room_number >= 2:
		if not await super._move_to(x + room._plate_data[1].x):
			return false
		hero.controls.set_virtual_action(&"crouch", true)
		await step(16)
		hero.controls.clear_virtual()
		await step(4)
		if room.lit != 2:
			return false
	var high_x := x + float(room._plate_data[room._selector_start].x if room._selector_start >= 0 else 360.0)
	if not await jump_to(high_x, room.CREST) or not await super._move_to(high_x):
		return false
	if room._selector_start >= 0:
		hero.controls.set_virtual_action(&"crouch", true)
		await step(27)
		hero.controls.clear_virtual()
		await step(4)
	return room.passage == room.OPEN_HIGH and await super._move_to(x + 617.0) 		and absf(hero.position.y - room.CREST) < 4.0


func _solve_sand_chamber(room: SAND_ROOM) -> bool:
	if room == null:
		return false
	var x := room.position.x
	if not await super._move_to(x + SAND_ROOM.LEVER_X):
		return false
	if room.phase == 3 or room.variant == 1:
		hero.controls.set_virtual_action(&"crouch", true)
		await step(24)
		hero.controls.clear_virtual()
		await step(4)
	if room.phase == 2:
		await step(143)
		if room.passage != room.OPEN_HIGH or not room._low_buried:
			return false
		if (not await _climb_sand_support(x + 185.0, 535.0)
				or not await _climb_sand_support(x + 283.0, 454.0)
				or not await _climb_sand_support(x + 397.0, ROOM.CREST)):
			return false
	else:
		await step(93)
		if not await jump_to(x + 140.0, 548.0) or not await jump_to(x + 258.0, 454.0):
			return false
		if room.variant != 0:
			if not await super._move_to(x + SAND_ROOM.LEFT_X + 19.0):
				return false
			hero.controls.set_virtual_action(&"crouch", true)
			await step(22)
			hero.controls.clear_virtual()
		await step(91)
		if not room._second or room.passage != room.OPEN_HIGH or not await jump_to(x + 404.0, ROOM.CREST):
			return false
	return await super._move_to(x + 617.0) and absf(hero.position.y - ROOM.CREST) < 4.0


func _climb_sand_support(x: float, y: float) -> bool:
	# La duna permite saltarse un borde; no repetir hacia abajo si el salto
	# ya aterrizó sobre la siguiente terraza física.
	if hero.is_on_floor() and hero.position.y <= y + 4.0:
		return true
	if await jump_to(x, y):
		return true
	return hero.is_on_floor() and hero.position.y < y - 4.0


func _solve_sun_gate() -> bool:
	var sun := stage.get_node_or_null("SunRuinsStation") as SunRuinsStation
	if sun == null:
		return false
	for index in sun.discs.size():
		if not await _move_to(sun.discs[index]):
			return false
		hero.controls.set_virtual_action(&"crouch", true)
		await step(30)
		hero.controls.clear_virtual()
		await step(4)
		if sun.aligned != index + 1:
			return false
	return check(sun.is_open and await _move_to(sun.shutter_x + 75.0),
		"Puerta principal abierta mediante el orden real de los espejos")


func _crawl_through(origin: float, two: bool) -> bool:
	for left in ([1010.0, 1810.0] if two else [1260.0]):
		var width: float = (310.0 if left == 1010.0 else 460.0) if two else 390.0
		if not await _move_to(origin + left - 50.0):
			return false
		hero.controls.set_virtual_action(&"crouch", true)
		hero.controls.set_virtual_axis(1)
		var reached := false
		for attempt in 570:
			if hero.position.x > origin + left + width + 60:
				reached = true
				break
			if hero.dead:
				break
			await step(1)
		hero.controls.clear_virtual()
		await step(10)
		if not reached:
			return false
	return true


func _ascend(first: float, count: int, destination: float) -> bool:
	if not await _move_to(first + 78):
		return false
	for i in count:
		if not await jump_to((first + 200 * i + 105) if i < count - 1 else destination, 515 - 78 * i):
			return false
	return true


func _open_gate(gate: ForestRootGate, origin: float) -> bool:
	for n in gate.definition.stations.size():
		var station: RootBridgeDefinition = gate.definition.stations[n]
		if station.pine_position.y < 500.0:
			var first := origin + (960 if n == 0 else 1860)
			if not await _ascend(first, 2, station.pine_position.x):
				return false
		elif not await _move_to(station.pine_position.x):
			return false
		await step(6)
		# Desde la terraza, aterrizar al subir puede alinear el espejo
		# directamente. Si se llegó caminando, basta un salto en el sitio.
		if not stage.activated_mechanisms.has(station.mechanism_id):
			hero.controls.request_tap_jump()
			await step(72)
		if not stage.activated_mechanisms.has(station.mechanism_id):
			return false
		# From the high tiers, continue past the ledge to the sand before another climb.
		if station.pine_position.y < 500.0:
			var descend: float = origin + (1780 if n == 0 else 2715)
			if not await _move_to(descend):
				return false
			await step(55)
	return gate.is_open and await _move_to(gate.position.x + 100)
