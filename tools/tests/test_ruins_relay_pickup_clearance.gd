extends "res://tools/tests/test_world_03_traverse.gd"
## El premio opcional no es la medalla ni la trayectoria del relé. Se
## comprueba la luz visible REAL antes/durante/después de orientar, no
## solo una distancia entre centros calculada en el autor.

var _minimum := INF
var _segments := 0


func _check_beams(sun: SunRuinsStation) -> void:
	for ray: Dictionary in sun.beam_paths:
		var a := stage.to_local(sun.to_global(Vector2(ray.from)))
		var b := stage.to_local(sun.to_global(Vector2(ray.to)))
		_segments += 1
		for item in stage.collectibles:
			if not item.has_meta(&"route_pickup"):
				continue
			var point := Geometry2D.get_closest_point_to_segment(item.position, a, b) if a.distance_squared_to(b) > 0.0001 else a
			_minimum = minf(_minimum, item.position.distance_to(point))


func _run() -> void:
	root.size = Vector2i(1280,720)
	root.content_scale_size = root.size
	var scratch := "user://ruins-relay-clearance-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	for phase in [2,3]:
		var level := "world_03_level_%02d" % phase
		main = (load(ForestAdventureCatalog.scene_for(level, LevelProgress.new(scratch))) as PackedScene).instantiate()
		main.collection_progress = CollectionProgress.new(scratch + ".collection")
		root.add_child(main)
		current_scene = main
		stage = main.stage
		hero = main.player
		hero.collision_mask = 1
		hero.foot_sensor.collision_mask = 0
		hero.controls.full_jump = true
		for enemy in stage.enemies:
			enemy.set_physics_process(false)
			enemy.collision_layer = 0
			enemy._contact.monitoring = false
		var sun := stage.get_node("SunRuinsStation") as SunRuinsStation
		if not check(sun.relay_enabled, level + ": relés reales"):
			await _close_focal()
			continue
		hero.respawn(Vector2(2250.0 if phase == 2 else 1815.0, 585.0))
		await step(15)
		_minimum = INF
		_segments = 0
		for index in sun.discs.size():
			# En 3-2 la losa de práctica sube justo a la izquierda del
			# primer pedal. Llegar por su flanco derecho y esperar el
			# suelo evita confundir cercanía horizontal con apoyo real.
			var target := sun.discs[index] + (35.0 if phase == 2 and index == 0 else 0.0)
			if not check(await _walk_on(target, SunRuinsStation.FLOOR_Y), "Llega físicamente al relé %d" % (index + 1)):
				break
			await step(8)
			_check_beams(sun)
			_set_down(true)
			for tick in 32:
				await step(1)
				_check_beams(sun)
			_input_clear()
			for tick in 180:
				_check_beams(sun)
				if sun.aligned == index + 1 and sun.relay_hits[index]:
					break
				await step(1)
			check(sun.aligned == index + 1 and sun.relay_hits[index], "Giro real y receptor %d iluminado" % (index + 1))
			sun.queue_redraw()
		check(_segments > 6 and _minimum >= 33.99, "%s ningún sol se superpone al corredor de los rayos visibles; mínima %.2f px en %d muestras" % [level,_minimum,_segments])
		check(stage.total_leaves + stage.total_crystals + stage.fragments.size() == [74,80,86][phase-1], "Conserva el presupuesto de colección")
		await _close_focal()
	for suffix in ["", ".bak", ".tmp", ".new", ".collection", ".collection.bak", ".collection.tmp"]:
		if FileAccess.file_exists(scratch + suffix):
			DirAccess.remove_absolute(scratch + suffix)
	print("RUINAS CLARIDAD DE SOLES Y RELÉS: %d comprobaciones, %d fallos." % [checks,failures])
	quit(0 if failures == 0 else 1)


func _close_focal() -> void:
	_input_clear()
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	main.process_mode = Node.PROCESS_MODE_DISABLED
	current_scene = null
	main.queue_free()
	await process_frame
	await physics_frame
