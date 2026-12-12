extends "res://tools/tests/test_coral_level_01.gd"
## Recorrido con controles físicos y combate aislado; no manipula la posición de Diego.

const ADVENTURES: Array[PackedScene] = [
	preload("res://game/boot/campaign/world_08/level_01.tscn"),
	preload("res://game/boot/campaign/world_08/level_02.tscn"),
	preload("res://game/boot/campaign/world_08/level_03.tscn"),
]


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var only_level: int = int(OS.get_environment("SUPER_DIEGO_TEST_LEVEL_08"))
	for i in ADVENTURES.size():
		if only_level > 0 and i + 1 != only_level:
			continue
		main = ADVENTURES[i].instantiate()
		var d: ForestLevelDefinition = main.level_definition
		var save := "user://world08-%d-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec(), d.level_number]
		main.collection_progress = CollectionProgress.new(save + ".collection")
		root.add_child(main)
		current_scene = main
		main.progress = LevelProgress.new(save + ".json")
		stage = main.stage
		hero = main.player
		hero.invulnerability = 100000.0
		hero.health = 2
		hero.collision_mask = 1
		hero.foot_sensor.collision_mask = 0
		for enemy in stage.enemies:
			enemy.set_physics_process(false)
			enemy.collision_layer = 0
			enemy._contact.monitoring = false
		await step(10)
		check(stage is CampaignStage, "Escena de campaña y terreno temático reales")
		check(d.world_id == "world_08" and d.key_definition.theme_id == &"obsidiana", "Llaves de obsidiana")
		check(stage.level_keys.size() == 3 and not stage.exit_door.is_open, "Puerta cerrada antes de las tres llaves")
		check(stage.checkpoint_positions().size() == 3 and d.crystal_positions.size() == 3, "Tres faroles y tres cristales opcionales")
		if not check(await _run_route(d), "Ruta 8-%d terminada y persistida" % d.level_number):
			_finish()
			return
		main.queue_free()
		paused = false
		await step(4)
		DirAccess.remove_absolute(save + ".json")
		DirAccess.remove_absolute(save + ".collection")
	print("VOLCÁN: %d comprobaciones, %d fallos" % [checks, failures])
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	quit(0 if failures == 0 else 1)


func _run_route(d: ForestLevelDefinition) -> bool:
	for i in d.region_starts.size():
		var start: float = d.region_starts[i].x
		var end: float = d.region_starts[i + 1].x if i + 1 < d.region_starts.size() else d.width
		if i in [4, 8, 12]:
			if not check(await _move_to(start + 187) and stage.active_checkpoint_index == i / 4 - 1
					and hero.health == 2, "Farol %d sin curación" % (i / 4)):
				return false
		for j in range(1, d.ground_sections.size()):
			var left: float = d.ground_sections[j - 1].end.x
			var right: float = d.ground_sections[j].position.x
			if left < start or right >= end or right <= left:
				continue
			var mover: ForestMovingPlatform
			for candidate in stage.moving_platforms:
				if is_equal_approx(candidate.definition.start_position.x, left + 156):
					mover = candidate
					break
			if is_instance_valid(mover):
				if not check(await _cross_ferry(mover), "Cruce por losa: %.0f → %.0f" % [left, right]):
					return false
			elif not check(await _move_to(left - 40) and await jump_to(right + 44, 600), "Salto de basalto: %.0f → %.0f" % [left, right]):
				return false
		# La losa cerrada mantiene el paso recto; agacharse para entrar es optativo.
		var secret: CampaignSecret = (stage as CampaignStage).campaign_secret
		if is_instance_valid(secret) and secret.lower and secret.position.x >= start and secret.position.x < end:
			var edge: float = secret.position.x
			if not check(await _move_to(edge + 218) and hero.is_on_floor()
					and absf(hero.position.y - 600.0) < 4.0 and not secret.solved,
					"Paso continuo sobre la losa del secreto sin activarlo"):
				return false
		for key in d.key_positions:
			if key.x <= start or key.x >= end:
				continue
			var count: int = stage.collected_keys.size()
			if key.y < 500:
				if not await _reach_high_key(d, start, key):
					return false
			elif not await _move_to(key.x):
				return false
			if not check(stage.collected_keys.size() == count + 1, "Llave %d recogida" % (count + 1)):
				return false
			if not check(stage.exit_door.is_open == (count == 2), "La puerta exige tres llaves"):
				return false
	return await _move_to(d.goal.x - 20) and stage.completed and main.progress.is_completed(d.level_id)


func _reach_high_key(d: ForestLevelDefinition, start: float, key: Vector2) -> bool:
	var steps: Array[Rect2] = []
	for shelf in d.raised_platforms:
		if shelf.position.x > start and shelf.end.x < start + 1800:
			steps.append(shelf)
	if steps.size() != 3 or not await _move_to(start + 718):
		return false
	for shelf in steps:
		if not check(await jump_to(shelf.position.x + 82, shelf.position.y), "Repisas a la llave: y %.0f" % shelf.position.y):
			return false
	return await _move_to(key.x) and await _move_to(steps[-1].end.x + 95)
