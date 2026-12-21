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
	check(stage.checkpoint_positions().size() == 2, "Dos faroles")
	check(not ForestAdventureCatalog.scene_for(DRAFT_ID, main.progress).is_empty(), "2-3 disponible en un perfil nuevo")
	main.progress.record_completion("world_02_level_02", {"seconds": 1, "keys": 3})
	check(ForestAdventureCatalog.scene_for(DRAFT_ID, main.progress) == "res://game/boot/coral_level_03.tscn", "Guardar 2-2 conserva el destino de 2-3")
	hero.health = 2
	hero.invulnerability = 100000.0
	hero.collision_mask = 1
	hero.foot_sensor.collision_mask = 0
	for enemy in stage.enemies:
		enemy.set_physics_process(false)
		enemy.collision_layer = 0
		enemy._contact.monitoring = false
	await step(10)

	await _verify_banks_and_lanterns()
	var cave: float = stage.DEFINITION.secret_grove.x
	hero.respawn(Vector2(cave - 75.0, 600.0))
	await step(7)
	check(await _move_to(cave - 24.0) and await jump_to(cave + 195.0, 600.0)
		and await _move_to(cave + 1480.0) and await jump_to(cave + 1600.0, 600.0),
		"La ruta seca pasa por encima de la Cueva de Marea")
	await _verify_ocean_keys_and_goal()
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
