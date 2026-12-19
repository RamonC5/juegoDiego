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
		for j in range(1, d.ground_sections.size()):
			var left: float = d.ground_sections[j - 1].end.x
			var right: float = d.ground_sections[j].position.x
			if left < start or right >= end or right <= left:
				continue
			var crossing: ObsidianVolcano
			for candidate in stage.moving_platforms:
				if is_equal_approx(candidate.definition.start_position.x, left + 156) and candidate.has_meta(&"heat_crossing"):
					crossing = candidate.get_meta(&"heat_crossing")
					break
			if is_instance_valid(crossing):
				if not check(await _cross_thermal(crossing), "Cruce por roca térmica: %.0f → %.0f" % [left, right]):
					return false
				crossings_seen += 1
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
	return check(crossings_seen == [3, 4, 5][d.level_number - 1] and hero.health == 2,
			"Todos los cruces térmicos superados sin daño") \
		and await _move_to(d.goal.x - 20) and stage.completed


func _cross_thermal(crossing: ObsidianVolcano) -> bool:
	if not await _move_to(crossing.left_bank - 45):
		return false
	for index in crossing.surfaces.size():
		var deck := crossing.surfaces[index]
		if crossing.warm_slots.has(index):
			# Observa el ciclo desde el refugio. No se toca el reloj ni se
			# fuerza la fase; espera a que quepan la entrada y la salida.
			var slot := crossing.warm_slots.find(index)
			var safe_window := false
			for tick in 650:
				var phase := fposmod(crossing.seconds + crossing.clocks[slot],
					crossing.cold_seconds + crossing.WARNING_SECONDS + crossing.hot_seconds)
				if phase < crossing.cold_seconds - 2.2:
					safe_window = true
					break
				await step(1)
			if not safe_window:
				return false
		if not await jump_to(deck.get_center().x, deck.position.y):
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
