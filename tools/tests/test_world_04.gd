extends "res://tools/tests/test_coral_level_02.gd"
## Evasión, saltos y llaves reales de los tres recorridos. Se aísla el combate.

const ICE_INPUTS := preload("res://tools/tests/ice_route_inputs.gd")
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
			var intended: int = _expected_farol(x + 190)
			if not check(await _move_to(x + 190) and await _wait_floor() and stage.active_checkpoint_index == intended and hero.health == 2,
					"Claro original %d sin curación; los faroles siguen sus nuevos lugares" % i):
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
				if index == 0 and i == 6:
					var run := stage.get_node("IcePeaksRuns") as IcePeaksRuns
					var count := stage.collected_keys.size()
					var available := run.choice_crest != null and await _move_to(run.choice_crest.position.x - 164.0)
					if not check(available and await ICE_INPUTS.climb_crest(self, run)
							and await _move_to(stage.level_keys[1].position.x + 17.0)
							and stage.collected_keys.size() == count + 1,
							"4-1: la cresta con impulso sustituye al ascensor de ida y recoge su misma llave"):
						return false
					if not check(await _move_to(14977.0) and await _wait_floor() and absf(hero.position.y - 600.0) < 4.0,
							"4-1: la salida de la meseta vuelve físicamente a la pista"):
						return false
					platform_index += 1 # Se conserva el montacargas de vuelta.
				else:
					var up: ForestMovingPlatform = stage.moving_platforms[platform_index]
					var down: ForestMovingPlatform = stage.moving_platforms[platform_index + 1]
					var before: int = stage.collected_keys.size()
					if not check(await _ride_ice_ridge(up, down) and stage.collected_keys.size() == before + 1,
							"Ascensor, llave y descenso: %s" % def.region_names[i]):
						return false
					platform_index += 2
			"canal", "isla", "relevo":
				if not check(await _cross_descent(x + 730.0), "Descenso físico: %s" % def.region_names[i]):
					return false
		check(not stage.exit_door.is_open and stage.exit_door.get("inserted_slots").is_empty(), "Recoger llaves no libera ni adelanta las inserciones")
	if not check(await _cross_extension(false) and await _move_to(GATE_DRIVER.approach_x(stage)) and await GATE_DRIVER.finish(self,stage,hero) and stage.completed, "Recorrido completo 4-%d" % (index + 1)):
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


func _cross_descent(left: float) -> bool:
	var run := stage.get_node("IcePeaksRuns") as IcePeaksRuns
	if run.shelter_crossing != null and is_equal_approx(left, run.shelter_crossing.LEFT):
		return await _move_to(left - 120.0) and await ICE_INPUTS.cross_under_shelter(self, run)
	if run.cornices.size() == 2 and run.cornices[1].relay and is_equal_approx(left, 17720.0):
		return await _move_to(left + 86.0) and await ICE_INPUTS.approach_high_relay(self, run) 			and await ICE_INPUTS.cross_high_relay(self, run)
	for descent in run.descents:
		if absf(descent.position.x - left) > 2.0:
			continue
		hero.controls.automatic_run = true
		hero.controls.full_jump = true
		var last: PackedVector2Array = descent.paths[1]
		var far := left + last[-1].x + 23.0
		var jumps := 0
		hero.controls.set_virtual_axis(1.0)
		for frame in range(1500):
			if hero.dead:
				break
			if hero.position.x > far and hero.is_on_floor():
				hero.controls.clear_virtual()
				return jumps == descent.jump_gaps.size()
			if jumps < descent.jump_gaps.size():
				var lip := left + descent.jump_gaps[jumps].x
				var distance := lip - hero.position.x
				if hero.is_on_floor() and distance < 48.0 and distance > -9.0:
					hero.controls.request_tap_jump()
					jumps += 1
			await step(1)
		hero.controls.clear_virtual()
		return false
	# El compactador de ritmo recorta un tramo completo que ya no cruza.
	return stage.DEFINITION.ground_sections.any(func(rect: Rect2):
		return rect.position.x <= left and rect.end.x >= left)


func _expected_farol(x:float)->int:
	var index:=-1
	var faroles:=stage.checkpoint_positions()
	for i in faroles.size():
		if faroles[i].x<=x+8:index=i
	return index


func _cross_extension(live:bool)->bool:
	var ext:Dictionary=stage.get_meta("campaign_expansion_v4")
	if not await _move_to(float(ext.start)-45):return false
	var driver:=preload("res://tools/tests/ice_expansion_inputs.gd").new()
	var result:Dictionary=await driver.cross(self,stage,hero,live)
	return result.complete and result.elapsed>=105 and result.elapsed<=135 and stage.active_checkpoint_index==1
