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
		var save := "user://world08-%d-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec(), i + 1]
		main.collection_progress = CollectionProgress.new(save + ".collection")
		root.add_child(main)
		current_scene = main
		main.progress = LevelProgress.new(save + ".json")
		stage = main.stage
		hero = main.player
		var d := stage.DEFINITION
		hero.invulnerability = 0.0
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
		check(stage.checkpoint_positions().size() == 2 and d.crystal_positions.size() == 3, "Dos faroles y tres cristales opcionales")
		var secret := (stage as CampaignStage).campaign_secret
		if not check(await _run_route(d) and LevelProgress.new(save + ".json").is_completed(d.level_id)
				and not secret.solved and hero.health == 2,
				"Ruta 8-%d terminada y persistida" % d.level_number):
			_finish()
			return
		print("VOLCÁN 8-%d: %.1f segundos simulados, sin combate ni reposiciones." % [d.level_number, stage.seconds])
		main.queue_free()
		paused = false
		await step(4)
		for suffix in [".json", ".json.bak", ".collection", ".collection.bak"]:
			DirAccess.remove_absolute(save + suffix)
	print("VOLCÁN: %d comprobaciones, %d fallos" % [checks, failures])
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	quit(0 if failures == 0 else 1)


func _run_route(d: ForestLevelDefinition) -> bool:
	var crossings_seen := 0
	var keys_seen := 0
	for i in d.region_starts.size():
		var start: float = d.region_starts[i].x
		var end: float = d.region_starts[i + 1].x if i + 1 < d.region_starts.size() else d.width
		if i in [4, 8, 12]:
			if not check(await _move_to(start + 187) and stage.active_checkpoint_index == {4: 0, 8: 1, 12: 1}[i]
					and hero.health == 2, "Farol %d sin curación" % (i / 4)):
				return false
		var crossings: Array = stage.get_meta(&"obsidian_pressure_crossings", []).duplicate()
		crossings.sort_custom(func(a: ObsidianVolcano, b: ObsidianVolcano): return a.left_bank < b.left_bank)
		for crossing in crossings:
			if crossing.left_bank < start or crossing.right_bank >= end:
				continue
			var route_mode := 2 if d.level_number > 1 and crossings_seen % 2 == 0 else 1
			if not check(await _cross_pressure(crossing, route_mode),
					"Cruce activado por válvula: %.0f → %.0f; circuito %d" % [crossing.left_bank, crossing.right_bank, route_mode]):
				return false
			crossings_seen += 1
		# La losa cerrada mantiene el paso recto; agacharse para entrar es optativo.
		var secret: CampaignSecret = (stage as CampaignStage).campaign_secret
		if is_instance_valid(secret) and secret.lower and secret.position.x >= start and secret.position.x < end:
			var edge: float = secret.position.x
			if not check(await _move_to(edge + 218) and hero.is_on_floor()
					and absf(hero.position.y - 600.0) < 4.0 and not secret.solved,
					"Paso continuo sobre la losa del secreto sin activarlo"):
				return false
		for slot in d.key_positions.size():
			var key := d.key_positions[slot]
			if key.x <= start or key.x >= end:
				continue
			# Una llave a ras del suelo puede recogerse ya al pasar.
			if not stage.collected_keys.has(slot):
				if key.y < 500:
					if not await _reach_high_key(d, start, key):
						return false
				elif not await _move_to(key.x):
					return false
			keys_seen += 1
			if not check(stage.collected_keys.has(slot) and stage.collected_keys.size() == keys_seen, "Llave %d recogida" % keys_seen):
				return false
			if not check(stage.exit_door.is_open == (keys_seen == 3), "La puerta exige tres llaves"):
				return false
	return check(crossings_seen == [4, 6, 7][d.level_number - 1] and hero.health == 2,
			"Todos los cruces controlados superados sin daño") \
		and await _move_to(d.goal.x - 20) and stage.completed


func _cross_pressure(crossing: ObsidianVolcano, route_mode: int) -> bool:
	var valve: Vector2 = crossing.call("valve_position", route_mode)
	if not await _move_to(valve.x):
		return false
	hero.controls.set_virtual_action(&"crouch", true)
	await step(59)
	hero.controls.clear_virtual()
	await step(2)
	if int(crossing.get("mode")) != route_mode or not bool(crossing.call("settled")):
		return false
	if not await _move_to(crossing.left_bank - 23.0):
		return false
	var decks: Array[Rect2] = crossing.call("supports_for", route_mode)
	for deck in decks:
		if not await jump_to(deck.get_center().x, deck.position.y):
			print("fallo apoyo ", deck, " real ", hero.position)
			return false
	return await jump_to(crossing.right_bank + 70, 600) and hero.health == 2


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
