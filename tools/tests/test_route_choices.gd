extends SceneTree
## Las alternativas se prueban en la escena del selector, no en un escenario falso.
const PLANS := preload("res://game/features/levels/route_choices.gd")
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _assert(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)


func _step(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var scratch := "user://route-choice-%d" % Time.get_ticks_usec()
	var progress := LevelProgress.new(scratch)
	ProjectSettings.set_setting("super_diego/preview_routes", true)
	for id: String in PLANS.CHOICES:
		var path := ForestAdventureCatalog.scene_for(id, progress, true)
		var main: Node2D = (load(path) as PackedScene).instantiate()
		main.collection_progress = CollectionProgress.new(scratch + ".collection")
		root.add_child(main)
		current_scene = main
		await _step(6)
		var stage: ForestStage = main.stage
		var hero: DiegoPlayer = main.player
		hero.collision_mask = 1
		hero.foot_sensor.collision_mask = 0
		for enemy in stage.enemies:
			enemy.set_physics_process(false)
			enemy.collision_layer = 0
			enemy._contact.monitoring = false
		_assert(stage.has_meta("route_choice_bounds"), id + ": alternativa presente")
		var bounds: Rect2 = stage.get_meta("route_choice_bounds")
		_assert(stage.DEFINITION.key_positions.size() == 3 and stage.checkpoint_positions().size() == 2 and not stage.exit_door.is_open,
			id + ": los requisitos de salida siguen intactos")
		var bank_covers := false
		for rect: Rect2 in stage.DEFINITION.ground_sections:
			if rect.position.y == 600.0 and rect.position.x <= bounds.position.x - 25.0 and rect.end.x >= bounds.end.x + 25.0:
				bank_covers = true
		_assert(bank_covers, id + ": alternativa íntegra sobre una bancada segura")
		var protected := stage.DEFINITION.key_positions + stage.DEFINITION.checkpoints
		_assert(protected.all(func(at: Vector2): return at.x < bounds.position.x - 75.0 or at.x > bounds.end.x + 75.0),
			id + ": deja libres las llaves y los faroles")
		if stage is CampaignStage:
			var secret := (stage as CampaignStage).campaign_secret
			_assert(secret == null or bounds.end.x < secret.position.x - 100.0 or bounds.position.x > secret.position.x + CampaignSecret.WIDTH + 100.0,
				id + ": no se superpone al secreto")
		var supports := get_nodes_in_group("route_choice_support")
		_assert(supports.size() >= 2, id + ": varios apoyos opcionales")
		if stage.has_meta("route_choice_swim_lanes"):
			var lanes: Vector2 = stage.get_meta("route_choice_swim_lanes")
			await _cross_swim_fork(id, hero, bounds, lanes)
			main.queue_free()
			await _step(2)
			continue
		for item in supports:
			if item is ForestMovingPlatform:
				(item as ForestMovingPlatform).reset_cycle()
				item.set_physics_process(false)
		# La suite de controles puede guardar la marcha sin carrera automática.
		# Comprueba los dos perfiles; a 210 px/s se necesitan más de 200 pasos
		# para recorrer las bancadas más anchas. No dependas de user:// de CI.
		var forest_pass: ForestRootGate
		if id in ["world_01_level_02", "world_01_level_03"] and stage.has_meta(&"forest_rhythm_passage"):
			forest_pass = stage.get_meta(&"forest_rhythm_passage") as ForestRootGate
		for running: bool in [false, true]:
			hero.respawn(Vector2(bounds.position.x - 20.0, 600.0))
			hero.invulnerability = 10.0
			hero.controls.automatic_run = running
			var speed := hero.tuning.run_speed if running else hero.tuning.walk_speed
			var frame_limit := ceili((bounds.size.x + 45.0) / speed * Engine.physics_ticks_per_second) + 60
			var crossed_naturally := false
			var used_jump := false
			if is_instance_valid(forest_pass):
				frame_limit += 200
			var passage: StaticBody2D = forest_pass.get("obstacle") if is_instance_valid(forest_pass) else null
			var net: StaticBody2D
			if id == "world_01_level_03" and is_instance_valid(forest_pass):
				net = stage.get_meta(&"forest_canopy_crossing").get("net")
			for i in frame_limit:
				hero.controls.set_virtual_axis(1.0)
				if is_instance_valid(passage):
					var left_x := passage.global_position.x
					var span: Vector2 = passage.get_meta(&"extent")
					if id == "world_01_level_02":
						hero.controls.set_virtual_action(&"crouch", hero.position.x >= left_x - 56.0
							and hero.position.x <= left_x + span.x + 36.0)
						crossed_naturally = crossed_naturally or (hero.crouching and hero.position.x >= left_x + 25.0
							and hero.position.x <= left_x + span.x - 25.0)
					else:
						if not used_jump and hero.is_on_floor() and hero.position.x >= left_x - 82.0:
							hero.controls.request_tap_jump()
							used_jump = true
						if hero.is_on_floor():
							for contact in hero.get_slide_collision_count():
								crossed_naturally = crossed_naturally or hero.get_slide_collision(contact).get_collider() == net
				await _step(1)
				if hero.position.x > bounds.end.x + 15.0:
					break
			hero.controls.clear_virtual()
			var mode := "carrera" if running else "marcha"
			if is_instance_valid(passage):
				await _step(36)
				_assert(crossed_naturally and hero.position.x > bounds.end.x and not hero.dead and hero.is_on_floor(),
					id + ": la vía baja física funciona en " + mode)
			else:
				_assert(hero.position.x > bounds.end.x and absf(hero.position.y - 600.0) < 3.0 and not hero.dead,
					id + ": pasa por debajo sin salto ni espera en " + mode)

		var candidate: Node2D
		for item in supports:
			if item is ForestVineTarget or item is ForestMovingPlatform:
				candidate = item
				break
		if candidate == null and id.begins_with("world_01"):
			# Este ensayo usa un salto normal desde suelo dentro de bounds;
			# las copas altas de aprendizaje tienen su propia prueba de impulso.
			for item in supports:
				if item is ForestSpringBranch and bounds.has_point(item.position):
					candidate = item
					break
		if candidate == null:
			candidate = supports[0]
		var at: Vector2 = candidate.position
		if candidate is ForestPlatform:
			at.x += (candidate as ForestPlatform).dimensions.x * 0.5
		hero.respawn(Vector2(at.x, 600.0))
		hero.controls.automatic_run = true
		hero.controls.full_jump = false
		await _step(5)
		hero.controls.request_tap_jump()
		var used := false
		for i in 115:
			await _step(1)
			if candidate is ForestVineTarget and not (candidate as ForestVineTarget).intact:
				used = true
				break
			if hero.is_on_floor() and absf(hero.position.y - at.y) < 3.0:
				used = true
				break
		_assert(used, id + ": Diego usa el apoyo o rebote con el salto normal")
		if candidate is ForestMovingPlatform:
			var ferry := candidate as ForestMovingPlatform
			var start_x := hero.position.x
			var start_y := hero.position.y
			ferry.set_physics_process(true)
			await _step(130)
			_assert(hero.position.distance_to(Vector2(start_x, start_y)) > 25.0 and hero.is_on_floor(),
				id + ": la plataforma lleva a Diego entre paradas")
		main.queue_free()
		await _step(2)
	DirAccess.remove_absolute(scratch + ".collection")
	DirAccess.remove_absolute(scratch + ".collection.bak")
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("ELECCIONES: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)

func _cross_swim_fork(id: String, hero: DiegoPlayer, bounds: Rect2, lanes: Vector2) -> void:
	for y: float in [lanes.x, lanes.y]:
		hero.respawn(Vector2(bounds.position.x - 25, y))
		hero.invulnerability = 10.0
		await _step(4)
		var water := hero.swim_water
		_assert(is_instance_valid(water) and water.sealed, id + ": el desvío parte dentro del arrecife")
		var wet_ticks := 0
		for i in 310:
			var correction := clampf((y - hero.position.y) / 42.0, -0.46, 0.46)
			hero.controls.set_virtual_swim_direction(Vector2(1.0, correction).limit_length())
			await _step(1)
			if hero.swim_water == water:
				wet_ticks += 1
			if hero.position.x > bounds.end.x + 17.0:
				break
		hero.controls.clear_virtual()
		_assert(hero.position.x > bounds.end.x and absf(hero.position.y - y) < 23.0 and wet_ticks > 70 and not hero.dead,
			"%s: carril %s cruza nadando de punta a punta (%.0f, %.0f)" % [id, "alto" if y < 400.0 else "bajo", hero.position.x, hero.position.y])
