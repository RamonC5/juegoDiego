extends "res://tools/tests/test_coral_level_02.gd"
## Ruta principal de 2-3, accesible tras la aventura anterior.

const DRAFT := preload("res://game/boot/coral_level_03.tscn")
const DRAFT_ID := "world_02_level_03"


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = Vector2i(1280, 720)
	var save := "user://coral03-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	main = DRAFT.instantiate()
	main.collection_progress = CollectionProgress.new(save + ".collection")
	root.add_child(main)
	current_scene = main
	main.progress = LevelProgress.new(save)
	stage = main.stage
	hero = main.player
	check(main._hud_title.text == "2–3" and stage.DEFINITION.level_id == DRAFT_ID, "Identidad de 2-3")
	check(stage.level_keys.size() == 3 and not stage.exit_door.is_open, "Puerta cerrada antes de las tres llaves")
	check(stage.checkpoint_positions().size() == 3, "Tres faroles")
	check(ForestAdventureCatalog.scene_for(DRAFT_ID, main.progress).is_empty(), "2-3 bloqueado en un perfil nuevo")
	main.progress.record_completion("world_02_level_02", {"seconds": 1, "keys": 3})
	check(ForestAdventureCatalog.scene_for(DRAFT_ID, main.progress) == "res://game/boot/coral_level_03.tscn", "2-2 desbloquea 2-3")
	hero.health = 2
	hero.invulnerability = 100000.0
	hero.collision_mask = 1
	hero.foot_sensor.collision_mask = 0
	for enemy in stage.enemies:
		enemy.set_physics_process(false)
		enemy.collision_layer = 0
		enemy._contact.monitoring = false
	await step(10)

	var platform_index: int = 2 # Las dos primeras balsas se ensayan sobre suelo firme.
	for index in stage.DEFINITION.region_starts.size():
		var x: float = stage.DEFINITION.region_starts[index].x
		if index in [4, 8, 12]:
			if not check(await _move_to(x + 185) and stage.active_checkpoint_index == index / 4 - 1
					and hero.health == 2, "Farol %d sin curación" % (index / 4)):
				_finish()
				return
		if index == 8:
			if not check(await _move_to(x + 900) and await jump_to(x + 1140, 600), "La ruta pasa por encima de la cueva"):
				_finish()
				return
		if index in [2, 5, 9, 13]:
			var west: ForestMovingPlatform = stage.moving_platforms[platform_index]
			var east: ForestMovingPlatform = stage.moving_platforms[platform_index + 1]
			var crossed := await _cross_ferry(west)
			if crossed:
				crossed = await _dive_for_first_key(east) if index == 2 else await _cross_ferry(east)
			var label := "Islote, cambio de corriente y llave mediante buceo" if index == 2 else "Relevo de balsas %d" % index
			if not check(crossed, label):
				_finish()
				return
			platform_index += 2
		if index in [3, 6, 7, 10, 12, 14]:
			var up: ForestMovingPlatform = stage.moving_platforms[platform_index]
			var ridge_y: float = up.definition.end_position.y - 35
			if not check(await _board_lift(up) and await _rise(up) and await jump_to(x + 1420, ridge_y)
					and await _move_to(x + 1710) and await _move_to(x + 2560), "Elevador, terraza y descenso %d" % index):
				_finish()
				return
			platform_index += 2
			check(stage.exit_door.is_open == (index >= 12), "La salida abre solo con las tres llaves")

	check(await _move_to(stage.DEFINITION.goal.x - 20) and stage.completed, "Recorrido principal completo")
	check(LevelProgress.new(save).is_completed(DRAFT_ID), "Victoria de 2-3 persistida por ID")
	main.queue_free()
	await step(4)
	main = DRAFT.instantiate()
	main.collection_progress = CollectionProgress.new(save + ".secret")
	root.add_child(main)
	current_scene = main
	stage = main.stage
	hero = main.player
	hero.invulnerability = 100000.0
	hero.collision_mask = 1
	hero.foot_sensor.collision_mask = 0
	check(await _check_tide_cave(), "Tótem, descenso, plataformas, cristal persistente y rampa")
	_finish()


func _check_tide_cave() -> bool:
	var cave: Vector2 = stage.DEFINITION.secret_grove
	if not is_instance_valid(stage.secret_totem) or stage.secret_totem.position.x >= cave.x:
		return false
	hero.respawn(cave + Vector2(-40, 0))
	await step(12)
	var lift: ForestMovingPlatform = stage.moving_platforms[-3]
	lift.reset_cycle()
	if not await _move_to(cave.x + 106):
		return false
	var rode_lift := false
	for frame in 430:
		if lift.carries(hero) and hero.position.y > cave.y + 220:
			rode_lift = true
			break
		await step(1)
	if not check(rode_lift, "El elevador lleva a Diego bajo la cubierta"):
		return false
	# Ambas balsas se ensayan desde suelo seguro, sin encadenar saltos de precisión.
	for ferry_index in [-2, -1]:
		var ferry: ForestMovingPlatform = stage.moving_platforms[ferry_index]
		var start: float = ferry.definition.start_position.x
		if not await _move_to(start):
			return false
		for frame in 600:
			if ferry.carries(hero):
				break
			if hero.is_on_floor() and absf(hero.position.x - ferry.position.x) < 70.0:
				hero.controls.request_tap_jump()
			await step(1)
		if not check(ferry.carries(hero), "Balsa de la cueva %d transporta a Diego" % (ferry_index + 3)):
			return false
		hero.controls.clear_virtual()
		for frame in 620:
			if absf(ferry.position.x - ferry.definition.end_position.x) < 8.0:
				break
			await step(1)
		if not await _move_to(ferry.definition.end_position.x + 110.0):
			return false
		await step(25)
	if not await _move_to(cave.x + 982):
		return false
	if stage.crystals == 0 and not await jump_to(cave.x + 982, cave.y + 239):
		return false
	var saved := "world_02_level_03/crystal/%d/%d" % [int(cave.x + 982), int(cave.y + 187)]
	return stage.crystals == 1 and main.collection_progress.has_item(saved) \
		and await _move_to(cave.x + 1655) and absf(hero.position.y - cave.y) < 4.0
