extends SceneTree
## Vuelo obligatorio real desde el catálogo, con gestos clásicos y espejo.
## La misma caída sin cometa no permite alcanzar la otra orilla.

const AUDIO := preload("res://tools/tests/audio_cleanup.gd")
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var scratch := "user://sky-kite-%d" % Time.get_ticks_usec()
	var progress := LevelProgress.new(scratch)
	ProjectSettings.set_setting("super_diego/preview_routes", true)
	for n in range(1, 4):
		var id := "world_07_level_%02d" % n
		var path := ForestAdventureCatalog.scene_for(id, progress, true)
		var main: Node2D = (load(path) as PackedScene).instantiate()
		main.collection_progress = CollectionProgress.new(scratch + ".collection")
		root.add_child(main)
		current_scene = main
		var stage: ForestStage = main.stage
		var hero: DiegoPlayer = main.player
		hero.controls.full_jump = true
		hero.controls.automatic_run = n != 2
		hero.collision_mask = 1
		hero.foot_sensor.collision_mask = 0
		for enemy in stage.enemies:
			enemy.set_physics_process(false)
			enemy.collision_layer = 0
			enemy._contact.monitoring = false
		await _step(5)
		var course: Node = stage.get_node("SkyFlightCourse")
		var gap: Vector2 = course.crossings[0]
		var start := Vector2(gap.x - 58.0, 600.0)
		var landing := gap.y + 105.0
		_check(course.crossings.size() >= 10 and gap.y - gap.x > 1100.0, n, "travesías obligatorias, no un salto de roca a roca")
		_check(stage.level_keys.size() == 3 and stage.checkpoint_positions().size() == 2,
			n, "llaves y guardados intactos")
		var movement := Vector2(955, 505) if n != 2 else Vector2(265, 505)
		var jump := Vector2(265, 505) if n != 2 else Vector2(955, 505)
		main.settings.classic_touch = true
		main.settings.legacy_touch_zones = true
		main.settings.left_handed = n == 2
		main.touch.refresh()

		hero.respawn(start)
		await _step(7)
		_touch(1, movement, true)
		_drag(1, movement + Vector2(94, 0))
		_touch(2, jump, true)
		_touch(2, jump, false)
		await _step(29)
		_touch(2, jump, true)
		_touch(2, jump, false)
		var matched := false
		for tick in 240:
			await _step(1)
			matched = matched or hero.position.x >= gap.y
			if hero.dead or matched:
				break
		_check(not matched and hero.dead and not course.opened, n, "el doble salto sin cometa no cruza")
		main.touch.release_all()
		hero.respawn(start)
		await _step(9)
		_touch(1, movement, true)
		_drag(1, movement + Vector2(94, 0))
		_touch(2, jump, true)
		var folded := false
		var gave_up_direction := false
		var climbed := false
		var traveled := 0.0
		for tick in 1050:
			await _step(1)
			if not folded and hero.position.x >= gap.y - 22.0:
				folded = true
				_touch(2, jump, false)
			if not gave_up_direction and hero.position.x >= landing - 36.0:
				gave_up_direction = true
				_touch(1, movement + Vector2(94, 0), false)
			climbed = climbed or (course.opened and course.lift > 0.55 and hero.velocity.y < -64.0)
			if course.opened:
				traveled = maxf(traveled, hero.position.x - start.x)
			if hero.dead or (gave_up_direction and hero.is_on_floor()):
				break
		_check(traveled > gap.y - gap.x and climbed, n, "cruce sostenido con ascenso real en una corriente")
		_check(folded and gave_up_direction and not hero.dead and hero.is_on_floor()
			and hero.position.x >= gap.y + 24 and hero.position.x <= landing + 82,
			n, "suelta y aterriza en la isla elegida sin traslados")
		_check(not course.opened and not hero.controls.jump_hold(), n, "aterrizar cierra la vela sin salto fantasma")
		main.touch.release_all()
		hero.respawn(start)
		await _step(7)
		_touch(2, jump, true)
		await _step(23)
		_check(course.opened, n, "un despegue nuevo tras reaparición")
		if n == 1:
			var before := hero.position
			var seconds: float = course.clock
			paused = true
			await _step(12)
			_check(course.clock == seconds and hero.position == before, n, "la pausa congela la posición y el vuelo")
			paused = false
		main.touch.release_all()
		await _step(3)
		_check(not course.opened and not hero.controls.jump_hold(), n, "limpiar contactos cierra la cometa")
		print("COMETA 7-%d · %d travesías, primera %.0f px / %.0f px de avance sostenido" %
			[n, course.crossings.size(), gap.y - gap.x, traveled])
		await AUDIO.flush(self)
		main.queue_free()
		paused = false
		await _step(3)
	await _verify_alisol(progress, scratch)
	for suffix in ["", ".bak", ".collection", ".collection.bak", ".collection.tmp"]:
		DirAccess.remove_absolute(scratch + suffix)
	print("COMETA: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _verify_alisol(progress: LevelProgress, scratch: String) -> void:
	for i in range(1, 4):
		progress.record_completion("world_07_level_%02d" % i, {})
	var boss_path := ForestAdventureCatalog.scene_for("world_07_boss", progress, true)
	if boss_path.is_empty():
		_check(false, 4, "Alisol disponible al completar las tres travesías")
		return
	var main: Node2D = (load(boss_path) as PackedScene).instantiate()
	main.collection_progress = CollectionProgress.new(scratch + ".collection")
	root.add_child(main)
	current_scene = main
	var arena := main.stage as CampaignBossStage
	var hero: DiegoPlayer = main.player
	var course := arena.get_node("AlisolFlightCourse")
	hero.respawn(Vector2(312.0, 529.0))
	hero.controls.full_jump = true
	hero.controls.automatic_run = true
	await _step(10)
	arena.boss._notice("wave", "Corriente")
	hero.controls.request_tap_jump()
	hero.controls.touch_jump_held = true
	hero.controls.set_virtual_axis(1.0)
	var flown := 0
	var seen_wind := false
	for i in 145:
		await _step(1)
		flown += int(course.opened and not hero.is_on_floor())
		seen_wind = seen_wind or (course.opened and course.lift > 0.6)
		if hero.position.x > 741.0:
			break
	_check(flown > 45 and seen_wind and hero.position.x > 741.0 and hero.health == 3,
		4, "Alisol: la cometa permite enlazar las dos ráfagas durante el aviso")
	hero.controls.clear_virtual()
	await _step(14)
	_check(not course.opened and hero.velocity.y > 105.0, 4, "Alisol: soltar fuera de la tobera deja descender antes del lanzamiento")
	await AUDIO.flush(self)
	main.queue_free()
	await _step(4)


func _step(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame


func _touch(index: int, point: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = point
	event.pressed = down
	root.push_input(event, true)


func _drag(index: int, point: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = point
	root.push_input(event, true)


func _check(ok: bool, stage: int, label: String) -> void:
	checks += 1
	failures += int(not ok)
	if not ok:
		push_error("%d: %s" % [stage, label])
