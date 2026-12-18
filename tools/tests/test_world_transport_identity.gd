extends SceneTree
## Los pasajeros tienen colisión real; se compara exactamente el mismo
## transporte con el control neutro y con su acción propia.

const AUDIO_CLEANUP := preload("res://tools/tests/audio_cleanup.gd")
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var scratch := "user://world-transport-%d" % Time.get_ticks_usec()
	var progress := LevelProgress.new(scratch)
	ProjectSettings.set_setting("super_diego/preview_routes", true)
	for world in range(1, 9):
		for level in range(1, 4):
			var id := "world_%02d_level_%02d" % [world, level]
			var path := ForestAdventureCatalog.scene_for(id, progress, true)
			var game: Node2D = (load(path) as PackedScene).instantiate()
			game.collection_progress = CollectionProgress.new(scratch + ".collection")
			root.add_child(game)
			current_scene = game
			await _step(6)
			var stage: ForestStage = game.stage
			var hero: DiegoPlayer = game.player
			hero.collision_mask = 1
			hero.foot_sensor.collision_mask = 0
			for enemy in stage.enemies:
				enemy.set_physics_process(false)
				enemy.collision_layer = 0
				enemy._contact.monitoring = false
			_check(stage.level_keys.size() == 3 and stage.checkpoint_positions().size() == 3 and not stage.exit_door.is_open,
				id + ": se mantienen requisitos y descansos")
			var real_targets := stage.throw_targets.filter(func(target: ForestThrowTarget): return target.collision_layer == 64)
			var only_forest := (not real_targets.is_empty() and not stage.pine_stations.is_empty()) if world == 1 				else (real_targets.is_empty() and stage.pine_stations.is_empty())
			_check(only_forest, id + ": solo Bosque tiene dianas de combate y munición asociada")
			for platform in stage.moving_platforms:
				_check((platform.get_script() != null and platform.get_script().resource_path.ends_with("moving_platform.gd")) == (world == 1),
					id + ": su soporte visible corresponde al mundo")
			if level == 1 and world == 2:
				await _check_coral(stage, hero)
			elif level == 1 and world == 3:
				await _check_solar(stage, hero)
			elif level == 2 and world == 5:
				await _check_quartz(stage, hero)
			await AUDIO_CLEANUP.flush(self)
			game.queue_free()
			paused = false
			await _step(3)
	for suffix in ["", ".bak", ".tmp", ".collection", ".collection.bak", ".collection.tmp"]:
		if FileAccess.file_exists(scratch + suffix):
			DirAccess.remove_absolute(scratch + suffix)
	print("PASOS Y TRANSPORTES: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _check_coral(stage: ForestStage, hero: DiegoPlayer) -> void:
	var ferry := stage.moving_platforms[0]
	await _board(ferry, hero, 0.0)
	var neutral := float(ferry.get("_rate"))
	_check(ferry.carries(hero) and is_equal_approx(neutral, 1.0), "Coral: en el centro se cruza sin manipular la barca")
	await _board(ferry, hero, ferry.definition.width * 0.31)
	await _step(12)
	var fast := float(ferry.get("_rate"))
	_check(ferry.carries(hero) and fast > 1.14, "Coral: en la proa, el movimiento de la barca acelera")
	await _board(ferry, hero, -ferry.definition.width * 0.31)
	await _step(12)
	_check(ferry.carries(hero) and float(ferry.get("_rate")) < 0.86, "Coral: en la popa, la misma barca ofrece una llegada lenta")


func _check_solar(stage: ForestStage, hero: DiegoPlayer) -> void:
	var slab := stage.moving_platforms[0]
	await _board(slab, hero, 0.0)
	hero.controls.set_virtual_action(&"crouch", true)
	await _step(26)
	var time := slab.elapsed
	await _step(15)
	_check(slab.carries(hero) and hero.crouching and is_equal_approx(slab.elapsed, time),
		"Ruinas: Diego frena una losa física al agacharse encima")
	hero.controls.set_virtual_action(&"crouch", false)
	await _step(19)
	_check(not hero.crouching and slab.elapsed > time + 0.10, "Ruinas: ponerse de pie suelta el freno")


func _check_quartz(stage: ForestStage, hero: DiegoPlayer) -> void:
	var quartz := stage.moving_platforms[0]
	await _board(quartz, hero, 0.0)
	await _step(42)
	_check(quartz.carries(hero) and float(quartz.get("_charge")) > 0.9 and float(quartz.get("_rate")) >= 1.4,
		"Cristal: el centro de la geoda acelera tras sostener una postura quieta")
	var step_aside := quartz.position + Vector2(108.0, -6.0)
	hero.respawn(step_aside)
	await _step(26)
	_check(float(quartz.get("_charge")) < 0.25, "Cristal: dejar la faceta central descarga la resonancia")


func _board(platform: ForestMovingPlatform, hero: DiegoPlayer, offset: float) -> void:
	platform.reset_cycle()
	hero.respawn(platform.definition.start_position + Vector2(offset, -14.0))
	await _step(12)


func _step(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame


func _check(ok: bool, label: String) -> bool:
	checks += 1
	failures += int(not ok)
	if not ok:
		push_error(label)
	return ok
