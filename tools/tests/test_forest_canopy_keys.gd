extends "res://tools/tests/test_forest_spring_route.gd"
## Prueba producción y tacto clásico (incluido modo zurdo), aislando choques
## de fauna. La colocación prepara cada tramo, no reemplaza los saltos.

func _run() -> void:
	var scratch := "user://canopy-tests-%d" % OS.get_process_id()
	var progress := LevelProgress.new(scratch)
	for i in range(1, 4):
		var id := "world_01_level_%02d" % i
		var path := ForestAdventureCatalog.scene_for(id, progress)
		_assert(ResourceLoader.exists(path, "PackedScene"), id + ": acceso por el selector normal")
		main = (load(path) as PackedScene).instantiate()
		main.collection_progress = CollectionProgress.new(scratch + ".collection")
		main.progress = progress
		root.add_child(main)
		current_scene = main
		stage = main.stage
		hero = main.player
		main.settings.classic_touch = true
		main.settings.left_handed = i == 2
		main.touch.refresh()
		await _step(6)
		var area: Vector2 = main.touch.size
		move_at = Vector2(area.x * (0.25 if i == 2 else 0.75), area.y * 0.66)
		tap_at = Vector2(area.x * (0.80 if i == 2 else 0.20), area.y * 0.66)
		hero.controls.full_jump = false
		hero.controls.automatic_run = false
		hero.collision_mask = 1
		hero.foot_sensor.collision_mask = 0
		for enemy in stage.enemies:
			enemy.set_physics_process(false)
			enemy.collision_layer = 0
			enemy._stomp.collision_layer = 0
			enemy._contact.monitoring = false
		var sites: Array = stage.get_meta(&"canopy_key_routes", [])
		_assert(sites.size() == 3 and stage.checkpoint_positions().size() == 2, id + ": tres ascensos y dos faroles")
		for slot in sites.size():
			var key := stage.level_keys[slot]
			await _neutral_at(Vector2(key.position.x, 600.0))
			_tap()
			await _step(21)
			_tap()
			await _step(70)
			_assert(not key.taken, "%s #%d: ni el salto doble bajo la copa evita el ascenso (%s)" % [id, slot, hero.position])
			var steps: Array = sites[slot]
			await _neutral_at(Vector2(steps[0].x, 600.0))
			for at: Vector2 in steps:
				if key.taken:
					break
				_tap()
				for frame in 112:
					var d := at.x - hero.position.x
					_direction(signf(d) if absf(d) > 16.0 else 0.0)
					await _step()
					if key.taken or (frame > 10 and hero.is_on_floor() and absf(hero.position.y - at.y) < 20.0):
						break
					if frame == 22 and hero.velocity.y > -170.0 and hero.position.y > at.y - 14.0:
						_tap()
				_direction(0)
			_assert(key.taken and stage.collected_keys.has(slot), "%s #%d: llegar con las pulsaciones clásicas, sin salto largo forzado (%s)" % [id, slot, hero.position])
		if i >= 2:
			var vine: ForestSwingingVine
			for candidate in hero.swinging_vines:
				if candidate.deliberate_grip:
					vine = candidate
					break
			_assert(is_instance_valid(vine), id + ": ruta lateral de liana registrada")
			if is_instance_valid(vine):
				await _neutral_at(Vector2(vine.position.x, 600.0))
				_tap()
				await _step(24)
				_assert(not is_instance_valid(hero.attached_vine), id + ": no roba un salto al pasar cerca")
				await _neutral_at(Vector2(vine.position.x, 600.0))
				_touch(0, move_at, true)
				var up := InputEventScreenDrag.new()
				up.index = 0
				up.position = move_at - Vector2(0, 1.4 * float(main.touch._travel))
				root.push_input(up, true)
				_tap()
				for frame in 32:
					await _step()
					if hero.attached_vine == vine:
						break
				_assert(hero.attached_vine == vine, id + ": se agarra al pedir trepa con el gesto clásico")
				_touch(0, up.position, false)
		_assert(stage.exit_door.is_open and stage.collected_keys.size() == 3, id + ": la salida depende solo de sus tres llaves")
		progress.record_completion(id, {})
		main.queue_free()
		await _step(4)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("LLAVES EN LAS COPAS: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)
