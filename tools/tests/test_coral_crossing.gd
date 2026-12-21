extends "res://tools/tests/test_coral_ocean_route.gd"
## --fixed-fps 30 y 60, física intacta. Reutiliza el itinerario de arrecifes,
## pero conserva colisiones, enemigos y daño en las tres escenas completas.
## Las pruebas de muerte son locales y se ejecutan en otra instancia.
## SUPER_DIEGO_TEST_CORAL_OCEAN=1, 2 o 3 prepara solo el progreso previo
## a esa aventura. Sin filtro, únicamente se prepara Bosque.

var swim_paused := false


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var path := "user://crossing-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	var progress := LevelProgress.new(path)
	for suffix in ["level_01", "level_02", "level_03", "boss"]:
		progress.record_completion("world_01_" + suffix, {})
	var only := int(OS.get_environment("SUPER_DIEGO_TEST_CORAL_OCEAN"))
	for number in range(1, 4):
		var id := "world_02_level_%02d" % number
		if only == 0 or only == number:
			await _open_and_verify(number, id, progress, path)
		elif number < only:
			progress.record_completion(id, {})
	if only in [0, 3]:
		var scene := ForestAdventureCatalog.scene_for("world_02_boss", LevelProgress.new(path))
		if _check(scene == "res://game/boot/coral_boss.tscn", "Corazán disponible al recargar"):
			game = load(scene).instantiate()
			root.add_child(game)
			await process_frame
			_check(game.stage is CoralBossStage, "Carga la arena de Corazán")
			await _close()
	for suffix in ["", ".bak", ".tmp", ".collection", ".collection.bak", ".collection.tmp"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(path + suffix)
	print("TRAVESÍA DE CORAL: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _open(number: int, progress: LevelProgress, path: String) -> void:
	game = load("res://game/boot/coral_level_%02d.tscn" % number).instantiate()
	game.collection_progress = CollectionProgress.new(path + ".collection")
	root.add_child(game)
	current_scene = game
	game.progress = progress
	stage = game.stage
	hero = game.player
	await _step(6)


func _close() -> void:
	await AUDIO_CLEANUP.flush(self)
	game.queue_free()
	paused = false
	await process_frame
	await process_frame


func _open_and_verify(number: int, id: String, progress: LevelProgress, path: String) -> void:
	await _open(number, progress, path)
	swim_paused = false
	hero.health_changed.connect(func(h): print("Salud ", h, " en ", hero.position))
	await _full_reef_route(id, path)
	print("%s · %.2f segundos de juego · %s · salud %d · llaves %s" %
		[id, stage.seconds, hero.position, hero.health, stage.collected_keys])
	_check(swim_paused and stage.completed, id + ": pausa durante el nado y meta")
	var saved := CollectionProgress.new(path + ".collection")
	_check(saved.count("leaf", id) > 0 and saved.collected == game.collection_progress.collected,
		id + ": persisten las recogidas")
	await _close()
	await _open(number, progress, path)
	for index in 2:
		var lamp: Vector2 = stage.checkpoint_positions()[index]
		hero.respawn(lamp - Vector2(115, 0), 2)
		_check(await _walk_to(lamp.x + 82) and stage.active_checkpoint_index == index
			and hero.health == 2, "%s: farol %d sin curación" % [id, index + 1])
		hero._die()
		for tick in 150:
			await physics_frame
			if paused:
				break
		_check(paused and hero.dead, id + ": menú de derrota")
		game._resume_button.pressed.emit()
		_check(not paused and not hero.dead and hero.position == lamp + Vector2(55, 0),
			"%s: vuelve al farol %d" % [id, index + 1])
	await _close()


func _dry_cross_grotto(x: float) -> bool:
	match stage.DEFINITION.level_number:
		1: return await super._dry_cross_grotto(x)
		2: return (await _walk_to(x - 25.0) and await _jump_to(x + 205.0, 600.0)
			and await _walk_to(x + 1342.0) and await _jump_to(x + 1555.0, 600.0))
		_: return (await _walk_to(x - 24.0) and await _jump_to(x + 195.0, 600.0)
			and await _walk_to(x + 1480.0) and await _jump_to(x + 1600.0, 600.0))


func _step(frames: int) -> void:
	for frame in frames:
		if is_instance_valid(hero) and not hero.dead and hero.is_on_floor() and not is_instance_valid(hero.swim_water):
			for enemy in stage.enemies:
				if not is_instance_valid(enemy) or enemy.collision_layer == 0:
					continue
				var diff: Vector2 = enemy.position - hero.position
				if diff.x > 0 and diff.x < 155 and absf(diff.y) < 110:
					hero.controls.request_tap_jump()
					break
		if is_instance_valid(hero) and is_instance_valid(hero.swim_water) and hero.swim_water.sealed and hero.is_on_wall():
			for i in hero.get_slide_collision_count():
				if hero.get_slide_collision(i).get_collider() is BiomeEnemy:
					hero.controls.request_tap_jump()
		# Subir al paso del segundo tiburón antes de volver a la zanja.
		if stage.DEFINITION.level_number == 3 and is_instance_valid(hero.swim_water):
			if 23290.0 < hero.position.x and hero.position.x < 23300.0:
				hero.controls.request_tap_jump()
		# La brazada también sirve para abandonar la línea de embestida.
		if stage.DEFINITION.level_number == 1 and is_instance_valid(hero.swim_water) and hero.swim_water.sealed:
			for hunter in stage.hunters:
				if hunter.state == "warn" and hunter.elapsed >= 0.53 and hunter.elapsed - 1.0 / Engine.physics_ticks_per_second < 0.53:
					hero.controls.request_tap_jump()
		await physics_frame
		if (not swim_paused and is_instance_valid(hero.swim_water) and hero.velocity.length() > 100
				and stage.hunters.any(func(h): return h.state == "attack")):
			swim_paused = true
			var at: Vector2 = hero.position
			var seconds: float = stage.seconds
			var clocks: Array = stage.hunters.map(func(h): return h.elapsed)
			game._toggle_pause()
			for tick in 8:
				await process_frame
			_check(paused and hero.position == at and stage.seconds == seconds
				and clocks == stage.hunters.map(func(h): return h.elapsed), "Pausa durante un ataque")
			game._resume_button.pressed.emit()


func _steer_to(water: CoralWater, target: Vector2, key_index: int) -> bool:
	if not water.sealed and target.x == water.position.x + 90.0:
		target.y = CoralWater.SURFACE + 31.0
	# Pasar por arriba de las patrullas antes de recuperar la ruta de arrecifes.
	if stage.DEFINITION.level_number == 1 and absf(target.x - 43545.5) < 280:
		target.y = 720.0
	if stage.DEFINITION.level_number == 1 and target.x == 41717.0:
		for x in [40150.0, 40570.0]:
			if not await super._steer_to(water, Vector2(x, 790.0), -1):
				return false
	if stage.DEFINITION.level_number == 2 and target.x == 20972.0:
		for x in [20150.0, 20590.0]:
			if not await super._steer_to(water, Vector2(x, 740.0), -1):
				return false
	# Nadar bajo Tintapop y usar una brazada para salir de la boca de la morena.
	if stage.DEFINITION.level_number == 3 and target.x in [35585.0, 35795.0, 36022.0] and target.y > 1500:
		target.y = 1615.0
	if stage.DEFINITION.level_number == 3 and target.x == 36038.0:
		hero.controls.request_tap_jump()
	# Rozar el fondo de la segunda zanja deja la descarga por encima.
	if stage.DEFINITION.level_number == 3 and target.x in [11390.0, 11642.0] and target.y > 1500:
		target.y = 1620.0
	if stage.DEFINITION.level_number == 3 and target.x in [16406.0, 16784.0]:
		target.y = 790.0
	if stage.DEFINITION.level_number == 3 and target.x == stage.route_pacing.project(16406.0):
		for x in [15000.0, 15700.0]:
			if not await super._steer_to(water, Vector2(x, 790.0), -1):
				return false
	return await super._steer_to(water, target, key_index)


func _swim_span(water: CoralWater, reposition: bool) -> Vector2:
	var result := await super._swim_span(water, reposition)
	# Tras el segundo farol de 2-3, volver por el menú de derrota y repetir
	# la última zanja desde la arena. No saltar tramos anteriores ni dar salud.
	if (hero.dead and stage.active_checkpoint_index == 1
			and is_equal_approx(water.position.x - stage.checkpoint_positions()[1].x, 430.0)):
		var keys: Array = stage.collected_keys.duplicate()
		for tick in 150:
			if paused:
				break
			await physics_frame
		if not _check(paused, "Aparece el menú de derrota durante la travesía"):
			return result
		game._resume_button.pressed.emit()
		_check(hero.position == stage.respawn_position and stage.collected_keys == keys,
			"Regreso al farol sin perder las llaves")
		if await _walk_to(water.position.x - 32.0):
			result = await super._swim_span(water, false)
	return result
