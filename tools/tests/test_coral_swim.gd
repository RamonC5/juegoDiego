extends "res://tools/tests/test_forest_route.gd"
## Entrada por un punto conocido del canal para aislar gestos, físicas y estado.
## Las tres pruebas de ruta complementarias llegan sin saltar de ubicación.


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var scratch := "user://swim-test-%d" % Time.get_ticks_usec()
	for number in range(1, 4):
		main = (load("res://game/boot/coral_level_%02d.tscn" % number) as PackedScene).instantiate()
		main.collection_progress = CollectionProgress.new(scratch)
		root.add_child(main)
		current_scene = main
		stage = main.stage
		hero = main.player
		main.settings.classic_touch = true
		main.settings.legacy_touch_zones = true
		main.settings.left_handed = number == 2
		main.touch.refresh()
		main.touch.visible = true
		var water: CoralWater
		for candidate in (stage as CoralStage).dive_waters:
			if candidate.has_key:
				water = candidate
				break
		if not check(water != null and stage.level_keys.size() == 3 and stage.checkpoint_positions().size() == 2,
				"2-%d: canal obligatorio y tres llaves/faroles" % number):
			_finish()
			return
		var key := stage.level_keys[0]
		var key_x := key.position.x
		hero.respawn(Vector2(key_x + 42.0, CoralWater.SURFACE + 23.0))
		await step(48)
		check(hero.swim_water == water and not key.taken and hero.health == hero.maximum_health
				and absf(hero.position.y - CoralWater.SURFACE - DiegoPlayer.SWIM_SURFACE_DRAFT) < 10.0
				and hero.body_collision.global_position.y > CoralWater.SURFACE + 20.0,
				"2-%d: flotar sumerge el centro del cuerpo sin recoger la llave ni quitar vidas" % number)
		if number == 2:
			check(water.current_at(CoralWater.SURFACE) < 0 and water.current_at(CoralWater.FLOOR) > 0,
				"2-2: corriente opuesta arriba y abajo")
		if number == 3:
			var first := (stage as CoralStage).dive_waters[0]
			check(first.current_at(CoralWater.SURFACE) > 0 and water.current_at(CoralWater.SURFACE) < 0,
				"2-3: el islote divide corrientes opuestas")
		var movement := Vector2(335 if main.settings.left_handed else 925, 350)
		var lower := movement + Vector2(0, 73)
		# El toque se realiza en la mitad inferior de Brazada, fuera de
		# los controles superiores y posibles avisos temporales.
		var jump := Vector2(925 if main.settings.left_handed else 335, 520)
		_touch(7, movement, true)
		_drag(7, lower)
		await step(23)
		var paused_y := hero.position.y
		var paused_x := hero.position.x
		main._toggle_pause()
		await step(35)
		check(paused and hero.position.distance_to(Vector2(paused_x, paused_y)) < 0.1 and hero.swim_water == water,
			"2-%d: pausa detiene corriente y nado en el canal" % number)
		main._resume()
		await step(2)
		check(not paused and not hero.controls.held(&"crouch"), "2-%d: reanudar descarta el contacto anterior" % number)
		_touch(8, movement, true)
		_drag(8, lower)
		for frame in 205:
			var move_x := clampf((key_x - hero.position.x) * 0.66 - water.current_at(hero.position.y) * 0.19,
				-71.0, 71.0)
			_drag(8, lower + Vector2(move_x, 0.0))
			await step(1)
			if key.taken:
				_touch(8, lower + Vector2(move_x, 0.0), false)
				break
		var deep := hero.position.y
		check(key.taken and stage.collected_keys.has(0) and hero.swim_water == water
				and deep > CoralWater.SURFACE + 205.0 and not stage.exit_door.is_open,
			"2-%d: el gesto real alcanza la llave bajo agua%s" % [number, " con mitades invertidas" if number == 2 else ""])
		var serial := hero.swim_combat_serial
		_touch(9, jump, true)
		_touch(9, jump, false)
		await step(1)
		var launched := hero.velocity.y < -100.0 and hero._swim_kick_seconds > 0.0
		var physical_block := false
		for i in 23:
			await step(1)
			for index in hero.get_slide_collision_count():
				var hit := hero.get_slide_collision(index)
				physical_block = physical_block or (hit.get_collider() is BiomeEnemy and hit.get_normal().y > 0.60)
		# Con la fauna v5 una criatura puede alcanzar la llave y bloquear
		# la ascensión. La orden de brazada siempre inicia físicamente;
		# sin obstáculo debe ganar altura, con él no la atraviesa.
		check(launched and hero.swim_combat_serial == serial and hero.health == hero.maximum_health
				and (hero.position.y < deep - 42.0 or physical_block),
			"2-%d: brazada neutra ascendente sin golpe%s" % [number, " (fauna bloquea el paso)" if physical_block else ""])
		stage.respawn_player()
		await step(4)
		check(not is_instance_valid(hero.swim_water) and hero.position.distance_to(stage.respawn_position) < 1.0
				and stage.collected_keys.has(0) and hero.sprite.rotation == 0.0,
			"2-%d: reaparece seco y conserva la llave" % number)
		main.queue_free()
		await step(4)
	DirAccess.remove_absolute(scratch)
	print("BUCEO COSTA: %d comprobaciones, %d fallos" % [checks, failures])
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	quit(0 if failures == 0 else 1)


func _touch(index: int, point: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = point
	event.pressed = pressed
	root.push_input(event, true)


func _drag(index: int, point: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = point
	root.push_input(event, true)
