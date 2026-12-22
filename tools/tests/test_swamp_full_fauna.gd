extends "res://tools/tests/test_swamp_route_with_fauna.gd"
## Las tres aventuras enteras desde su spawn original, con las decisiones
## físicas y esquivas por mandos normales. No se preparan estaciones, ni se
## desactivan colisiones de fauna, ni se asignan vidas o invulnerabilidad.
## Para contrastar la otra ruta, PANTANO_ROUTE_ALTERNATE=1 (6-2 y 6-3).
## Los reintentos de farol se comprueban en test_swamp_journey_routes.gd.

var _max_immunity := 0.0
var _masks_intact := true
var _observe := false

func step(count: int) -> void:
	for frame in count:
		await physics_frame
		if _observe and is_instance_valid(hero):
			_max_immunity = maxf(_max_immunity, hero.invulnerability)
			_masks_intact = _masks_intact and hero.collision_mask == 5 and hero.foot_sensor.collision_mask == 64


func _run() -> void:
	root.size = Vector2i(1280,720)
	root.content_scale_size = root.size
	var scratch := "user://swamp-full-live-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	var requested := int(OS.get_environment("PANTANO_TEST_PHASE"))
	var phases := [requested] if requested in [1,2,3] else ([2,3] if _alternate else [1,2,3])
	for phase in phases:
		var id := "world_06_level_%02d" % phase
		var path := ForestAdventureCatalog.scene_for(id, LevelProgress.new(scratch))
		main = (load(path) as PackedScene).instantiate()
		main.collection_progress = CollectionProgress.new(scratch + ".collection")
		root.add_child(main)
		current_scene = main
		main.progress = LevelProgress.new(scratch)
		stage = main.stage
		hero = main.player
		hero.controls.full_jump = true
		hero.controls.automatic_run = true
		_route_pause_done = false
		_route_crossings = 0
		_jumps_avoiding = 0
		_max_immunity = 0.0
		_masks_intact = true
		_track_damage()
		_observe = true
		await step(12)
		check(hero.position.distance_to(stage.DEFINITION.spawn) < 3.0 and stage.collected_keys.is_empty()
			and hero.health == hero.maximum_health and stage.enemies.all(func(enemy): return enemy.is_physics_processing()),
			id + ": inicio legítimo con fauna y sin llaves")
		var traversed := await _journey(phase)
		check(traversed and stage.completed and not hero.dead and stage.collected_keys.size() == 3
			and stage.active_checkpoint_index == 1 and _route_pause_done and LevelProgress.new(scratch).is_completed(id),
			id + ": desde inicio a meta, tres llaves, dos faroles, pausa y victoria guardada")
		check(_masks_intact and _max_immunity <= hero.tuning.invulnerability_seconds + 0.01,
			id + ": máscaras conservadas durante todos los pasos y nunca más inmunidad que la del juego")
		print("VIAJE VIVO %s %s: %.2fs, %d cruces, %d saltos de esquiva, %d impactos, vidas %d/%d, inmunidad máxima %.3fs, completo=%s"
			% [id, "alternativo" if _alternate else "principal", stage.seconds, _route_crossings, _jumps_avoiding,
				_damage_count, hero.health, hero.maximum_health, _max_immunity, traversed])
		# No hay rescate artificial ni ocultación de un intento perdido. Se
		# libera esa escena, y las otras aventuras se ensayan desde su inicio.
		_observe = false
		if paused:
			paused = false
		await CLEANUP.flush(self)
		main.process_mode = Node.PROCESS_MODE_DISABLED
		current_scene = null
		main.queue_free()
		await process_frame
		await step(2)
	for suffix in ["", ".bak", ".tmp", ".new", ".collection", ".collection.bak", ".collection.tmp"]:
		if FileAccess.file_exists(scratch + suffix):
			DirAccess.remove_absolute(scratch + suffix)
	print("PANTANO AVENTURAS CON FAUNA: %d comprobaciones, %d fallos" % [checks,failures])
	quit(0 if failures == 0 else 1)


func _reach_checkpoint(index: int) -> bool:
	var at: Vector2 = stage.checkpoint_positions()[index]
	if not await _navigate(at.x + 55.0):
		return false
	await step(8)
	return check(stage.active_checkpoint_index == index, "Farol real %d con fauna, salud=%d" % [index + 1, hero.health])
