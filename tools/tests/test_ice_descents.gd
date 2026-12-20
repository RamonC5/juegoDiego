extends "res://tools/tests/test_ice_banked_routes.gd"
## Efectos físicos de cada descenso de la ruta obligatoria en ambos sentidos.

func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	for number in range(1, 4):
		main = load("res://game/boot/campaign/world_04/level_%02d.tscn" % number).instantiate()
		main.collection_progress = CollectionProgress.new(_profile)
		root.add_child(main)
		current_scene = main
		stage = main.stage
		hero = main.player
		hero.collision_mask = 1
		hero.foot_sensor.collision_mask = 0
		for enemy in stage.enemies:
			enemy.set_physics_process(false)
			enemy.collision_layer = 0
			enemy._contact.monitoring = false
		await step(6)
		var run := stage.get_node("IcePeaksRuns") as IcePeaksRuns
		check(run.descents.size() == [1, 3, 4][number - 1] and run.snow_bays.size() == 4 and stage.checkpoint_positions().size() == 2,
			"4-%d conserva cuatro bancos de nieve, dos guardados y tiene descensos reales" % number)
		for descent in run.descents:
			await _cross_descent(descent, number, false)
			await _cross_descent(descent, number, true)
		main.queue_free()
		paused = false
		await step(6)
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(_profile + suffix)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("DESCENSOS DE HIELO: %d comprobaciones, %d fallos." % [checks, failures])
	quit(0 if failures == 0 else 1)


func _cross_descent(descent: Node2D, number: int, reverse: bool) -> void:
	var direction := -1.0 if reverse else 1.0
	var left := descent.position.x
	var last_path: PackedVector2Array = descent.paths[1]
	var right := left + last_path[-1].x - 2.0
	hero.respawn(Vector2(right + 125.0 if reverse else left - 140.0, 600.0))
	main.settings.left_handed = reverse
	main.settings.classic_touch = true
	main.settings.show_touch = true
	main.touch.refresh()
	hero.controls.automatic_run = not reverse
	hero.controls.full_jump = true
	await step(6)
	var thumb := Vector2(945 if reverse else 335, 350)
	var tap: Vector2 = main.touch.control_rect(&"jump").get_center()
	var drag_end := thumb + Vector2(direction * 105.0, 0)
	_drag(thumb, drag_end)
	var gaps: Array[Vector2] = descent.jump_gaps.duplicate()
	if reverse:
		gaps.reverse()
	var taps := 0
	var sliding_pose := false
	var finished := false
	for frame in range(360):
		if taps < gaps.size():
			var lip := left + (gaps[taps].y if reverse else gaps[taps].x)
			var approach := (lip - hero.position.x) * direction
			if hero.is_on_floor() and approach < 48.0 and approach > -9.0:
				_tap(tap)
				taps += 1
		await step(1)
		var pitch: Vector2 = descent.touched(hero.global_position)
		sliding_pose = sliding_pose or (hero.ice_rink_active and pitch != Vector2.INF and not hero.crouching)
		if (hero.position.x < left - 12.0 if reverse else hero.position.x > right + 12.0) and hero.is_on_floor():
			finished = true
			break
		if hero.dead:
			break
	_touch(7, drag_end, false)
	check(finished and taps == gaps.size() and sliding_pose and not hero.dead,
		"4-%d %s %s cruza al pautar saltos y se desliza erguido (%d/%d saltos; %s)" % [number, descent.name,
		"en regreso" if reverse else "en avance", taps, gaps.size(), hero.position])
