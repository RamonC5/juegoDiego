extends "res://tools/tests/test_coral_level_02.gd"
## Evasión, saltos y llaves reales de los tres recorridos. Se aísla el combate.

const ICE := [
	preload("res://game/data/worlds/world_04/level_01.tres"),
	preload("res://game/data/worlds/world_04/level_02.tres"),
	preload("res://game/data/worlds/world_04/level_03.tres"),
]
const PATTERNS := [
	["refugio", "ensayo", "llave", "repisa", "canal", "cresta", "llave", "refugio", "isla", "repisa", "llave", "salida"],
	["refugio", "cresta", "llave", "isla", "repisa", "canal", "llave", "relevo", "canal", "repisa", "llave", "salida"],
	["refugio", "isla", "llave", "cresta", "relevo", "repisa", "llave", "canal", "relevo", "isla", "llave", "salida"],
]


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var selection := int(OS.get_environment("HIELO_SUITE"))
	var first := 0 if selection == 0 else clampi(selection - 1, 0, ICE.size() - 1)
	var end := ICE.size() if selection == 0 else first + 1
	for index in range(first, end):
		if not await _ice_run(index):
			_finish()
			return
		if index < end - 1:
			main.queue_free()
			paused = false
			await step(5)
	_finish()


func _ice_run(index: int) -> bool:
	var def: ForestLevelDefinition = ICE[index]
	var path := "user://ice-test-%d-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec(), index]
	var scene: PackedScene = load("res://game/boot/campaign/world_04/level_%02d.tscn" % (index + 1))
	main = scene.instantiate()
	main.collection_progress = CollectionProgress.new(path + ".collection")
	root.add_child(main)
	current_scene = main
	main.progress = LevelProgress.new(path + ".json")
	stage = main.stage
	hero = main.player
	hero.invulnerability = 99999
	hero.health = 2
	hero.collision_mask = 1
	hero.foot_sensor.collision_mask = 0
	for enemy in stage.enemies:
		enemy.set_physics_process(false)
		enemy.collision_layer = 0
		enemy._contact.monitoring = false
	await step(12)
	check(def.level_id == "world_04_level_%02d" % (index + 1), "Identidad de Hielo 4-%d" % (index + 1))
	check(stage.level_keys.size() == 3 and not stage.exit_door.is_open and def.crystal_positions.size() == 3 and stage.total_crystals >= 3, "Tres llaves obligatorias y tres cristales opcionales de ruta, más los del secreto")
	check(stage.checkpoint_positions().size() == 2 and is_instance_valid(stage.campaign_secret), "Dos faroles reales y el secreto aprobado conserva su escena")
	var platform_index := 0
	for i in def.region_starts.size():
		var raw_x: float = def.region_starts[i].x
		# La versión corta omite el relevo repetido; sus elevadores tampoco
		# están en el array de plataformas que conduce al siguiente reto.
		if stage.route_pacing.omits(raw_x + 1000.0):
			continue
		var x: float = stage.route_pacing.project(raw_x + 1000.0) - 1000.0
		if i in [3, 6, 9]:
			var intended: int = {3: 0, 6: 0, 9: 1}[i]
			if not check(await _move_to(x + 190) and await _wait_floor() and stage.active_checkpoint_index == intended and hero.health == 2,
					"Claro de nieve %d sin curación; solo los extremos guardan" % i):
				return false
		match PATTERNS[index][i]:
			"ensayo":
				var practice: ForestMovingPlatform = stage.moving_platforms[platform_index]
				if not check(await _board_lift(practice) and await _rise(practice)
						and await jump_to(x + 1040, 320) and await _move_to(x + 1640)
						and await _wait_floor() and absf(hero.position.y - 600.0) < 4.0,
						"Ensayo de ascensor sobre suelo firme, con salida a pie"):
					return false
				platform_index += 1
			"llave":
				var up: ForestMovingPlatform = stage.moving_platforms[platform_index]
				var down: ForestMovingPlatform = stage.moving_platforms[platform_index + 1]
				var before: int = stage.collected_keys.size()
				if not check(await _ride_ice_ridge(up, down) and stage.collected_keys.size() == before + 1,
						"Ascensor, llave y descenso: %s" % def.region_names[i]):
					return false
				platform_index += 2
			"canal":
				if not check(await _ice_ferry(stage.moving_platforms[platform_index], 148.0, 607.0), "Transporte: %s" % def.region_names[i]):
					return false
				platform_index += 1
			"isla":
				if not check(await _cross_ice_island(x + 730), "Repisa intermedia: %s" % def.region_names[i]):
					return false
			"relevo":
				if not check(await _cross_ice_relay(stage.moving_platforms[platform_index],
						stage.moving_platforms[platform_index + 1], x + 730), "Dos transportes: %s" % def.region_names[i]):
					return false
				platform_index += 2
		check(stage.exit_door.is_open == (i >= 10), "La salida no adelanta el requisito de llaves")
	if not check(await _move_to(stage.DEFINITION.goal.x - 20) and stage.completed, "Recorrido completo 4-%d" % (index + 1)):
		return false
	check(LevelProgress.new(path + ".json").is_completed(def.level_id), "Victoria persistente por ID")
	return true


# En el hielo los objetivos de maniobra son posiciones de paso, no de espera.
func _move_to(x: float, limit: int = 1800) -> bool:
	hero.controls.automatic_run = true
	hero.controls.full_jump = true
	for frame in limit:
		if stage.completed:
			return true
		if hero.dead:
			return false
		var diff: float = x - hero.position.x
		if absf(diff) < 8.0:
			hero.controls.set_virtual_axis(0)
			return true
		hero.controls.set_virtual_axis(signf(diff))
		await step(1)
	hero.controls.clear_virtual()
	return false


func _board_lift(lift: ForestMovingPlatform) -> bool:
	var x := lift.definition.start_position.x
	if not await _move_to(x - 110.0):
		return false
	hero.controls.request_tap_jump()
	for frame in 92:
		var diff := x - hero.position.x
		hero.controls.set_virtual_axis(clampf(diff / 30.0, -1.0, 1.0))
		await step(1)
		if lift.carries(hero):
			hero.controls.clear_virtual()
			return true
	hero.controls.clear_virtual()
	return false


func _wait_floor() -> bool:
	for i in 85:
		if hero.is_on_floor():
			return true
		await step(1)
	return false


func _ride_ice_ridge(up: ForestMovingPlatform, down: ForestMovingPlatform) -> bool:
	var start: float = up.definition.start_position.x
	var end: float = down.definition.start_position.x
	var top: float = up.definition.end_position.y - 39
	return await _board_lift(up) and await _rise(up) and await jump_to(start + 205, top) \
		and await _move_to((start + end) / 2.0) and await _move_to(end + 322) and await _wait_floor() \
		and absf(hero.position.y - 600.0) < 4.0


func _ice_ferry(ferry: ForestMovingPlatform, offset: float, y: float) -> bool:
	var left: float = ferry.definition.start_position.x - offset
	var right: float = ferry.definition.end_position.x + offset
	return await _move_to(left - 35) and await _board_ice_ferry(ferry) \
		and await _ride_ice_ferry(ferry) and await jump_to(right + 58, y - 7.0)


func _board_ice_ferry(ferry: ForestMovingPlatform) -> bool:
	for frame in 900:
		if absf(ferry.position.x - ferry.definition.start_position.x) < 5.0:
			break
		await step(1)
	hero.controls.request_tap_jump()
	for frame in 84:
		var diff: float = ferry.position.x - hero.position.x
		hero.controls.set_virtual_axis(signf(diff) if absf(diff) > 16 else 0.0)
		await step(1)
		if ferry.carries(hero):
			hero.controls.clear_virtual()
			return true
	hero.controls.clear_virtual()
	return false


func _ride_ice_ferry(ferry: ForestMovingPlatform) -> bool:
	for frame in 760:
		if ferry.carries(hero) and ferry.position.distance_to(ferry.definition.end_position) < 8.0:
			return true
		await step(1)
	return false


func _cross_ice_island(left: float) -> bool:
	return await _move_to(left - 40) and await jump_to(left + 170, 637) \
		and await _move_to(left + 240) and await jump_to(left + 405, 577) \
		and await _move_to(left + 553) and await jump_to(left + 745, 630) \
		and await _move_to(left + 823) and await jump_to(left + 1045, 600)


func _cross_ice_relay(first: ForestMovingPlatform, second: ForestMovingPlatform, left: float) -> bool:
	if not await _move_to(left - 35) or not await _board_ice_ferry(first) \
			or not await _ride_ice_ferry(first) or not await jump_to(left + 566, 502) \
			or not await _move_to(left + 685):
		return false
	for frame in 1000:
		if second.position.distance_to(second.definition.end_position) < 5.0:
			break
		await step(1)
	if not await jump_to(second.definition.end_position.x, 521) or not second.carries(hero):
		return false
	return await _wait_relay_return(second) and await jump_to(left + 1285, 600)

func _wait_relay_return(ferry: ForestMovingPlatform) -> bool:
	for frame in 1000:
		if ferry.carries(hero) and ferry.position.distance_to(ferry.definition.start_position) < 8.0:
			return true
		await step(1)
	return false
