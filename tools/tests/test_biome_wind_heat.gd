extends "res://tools/tests/test_forest_route.gd"
## Recorre los nuevos obstáculos sobre la geometría real de las seis aventuras.
## Resitúa al principio de cada tramo y aísla enemigos; no simula una partida completa.


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var scratch := "user://wind-heat-%s" % Time.get_ticks_usec()
	for world in [7, 8]:
		for level in range(1, 4):
			var id := "world_%02d_level_%02d" % [world, level]
			var route := "res://game/boot/campaign/world_%02d/level_%02d.tscn" % [world, level]
			main = (load(route) as PackedScene).instantiate()
			main.collection_progress = CollectionProgress.new(scratch)
			root.add_child(main)
			current_scene = main
			stage = main.stage
			hero = main.player
			hero.controls.automatic_run = true
			hero.controls.full_jump = true
			hero.collision_mask = 1
			hero.foot_sensor.collision_mask = 0
			for enemy in stage.enemies:
				enemy.set_physics_process(false)
				enemy.collision_layer = 0
				enemy._contact.monitoring = false
			await step(6)
			check(stage.DEFINITION.level_id == id and stage.level_keys.size() == 3 and not stage.exit_door.is_open,
				id + ": tres llaves originales, salida cerrada")
			check(stage.checkpoint_positions().size() == 2 and is_instance_valid((stage as CampaignStage).campaign_secret),
				id + ": dos faroles y secreto intactos")
			if world == 7:
				await _check_wind(id)
			else:
				await _check_heat(id)
			main.queue_free()
			await process_frame
	DirAccess.remove_absolute(scratch)
	DirAccess.remove_absolute(scratch + ".bak")
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("VIENTO Y CALOR: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _check_wind(id: String) -> void:
	var course := stage.get_node("SkyFlightCourse")
	var gap: Vector2 = course.crossings[0]
	var start := Vector2(gap.x - 62.0, 600.0)
	check(gap.y - gap.x > 1100.0, id + ": campo de vuelo sin cubierta")
	hero.respawn(start)
	await step(8)
	hero.controls.request_tap_jump()
	hero.controls.touch_jump_held = true
	var rose := false
	for i in 430:
		hero.controls.set_virtual_axis(1.0)
		await step(1)
		rose = rose or (course.opened and course.lift > 0.6 and hero.velocity.y < -100.0)
		if hero.position.x > gap.y - 20.0:
			break
	check(rose and course.opened and hero.position.x > gap.y - 20.0 and not hero.dead,
		id + ": una travesía real utiliza el viento, no un ascensor")
	var before: float = course.clock
	paused = true
	await step(12)
	check(is_equal_approx(course.clock, before), id + ": viento detenido durante pausa")
	paused = false
	hero.controls.clear_virtual()


func _check_heat(id: String) -> void:
	var crossings: Array = stage.get_meta(&"obsidian_pressure_crossings", [])
	var number := stage.DEFINITION.level_number
	check(crossings.size() == [4, 6, 7][number - 1], id + ": todas las lenguas de lava y cadenas de roca tienen válvulas")
	for mover in stage.moving_platforms:
		if mover.has_meta(&"heat_crossing"):
			check(not mover.visible and mover.collision_layer == 0, id + ": no queda un transporte automático por lava")
	if crossings.is_empty():
		return
	var crossing: ObsidianVolcano = crossings[0]
	main.settings.classic_touch = true
	main.settings.left_handed = number == 2
	main.settings.show_touch = true
	main.touch.refresh()
	var route_mode := 1 if number == 1 else 2
	var valve: Vector2 = crossing.call("valve_position", route_mode)
	hero.respawn(valve)
	await step(140)
	check(int(crossing.get("mode")) == 0 and not bool(crossing.call("settled")),
		id + ": quedarse quieto junto a la válvula no habilita apoyos")
	_pressure_touch(true)
	await step(18)
	var pressure: float = crossing.get("_pressure")
	check(hero.crouching and int(crossing.get("mode")) == route_mode and pressure > 0.0 and pressure < 0.50,
		id + ": un arrastre clásico hacia abajo gira la válvula, también con lados invertidos")
	paused = true
	await step(12)
	check(is_equal_approx(pressure, float(crossing.get("_pressure"))), id + ": la pausa congela la presión")
	paused = false
	_pressure_touch(false)
	await step(54)
	check(bool(crossing.call("settled")), id + ": no hay que mantener pulsado ni esperar un ciclo periódico")
	if number > 1:
		var low: Array[Rect2] = crossing.call("supports_for", 1)
		var upper: Array[Rect2] = crossing.call("supports_for", 2)
		check(upper[1].position.y <= low[1].position.y - 75.0, id + ": cada circuito construye un itinerario físico distinto")
		hero.respawn(crossing.call("valve_position", 1, true))
		await step(6)
		_pressure_touch(true)
		await step(60)
		_pressure_touch(false)
		await step(4)
		check(int(crossing.get("mode")) == 1 and bool(crossing.call("settled")),
			id + ": la orilla contraria puede rearmar el otro circuito para volver a por una llave")
	stage.respawn_position = stage.checkpoint_positions()[-1]
	stage.respawn_player()
	await step(4)
	# En 8-1 las primeras válvulas también quedan antes del segundo farol.
	check(bool(crossing.call("settled")), id + ": el farol posterior conserva el circuito activado")
	stage.respawn_position = stage.DEFINITION.spawn
	stage.respawn_player()
	await step(4)
	check(int(crossing.get("mode")) == 0, id + ": el farol anterior rearma el circuito")


func _pressure_touch(pressed: bool) -> void:
	var anchor := Vector2(335 if main.settings.left_handed else 941, 335)
	var touch := InputEventScreenTouch.new()
	touch.index = 18
	touch.position = anchor
	touch.pressed = pressed
	root.push_input(touch, true)
	if not pressed:
		return
	var drag := InputEventScreenDrag.new()
	drag.index = touch.index
	drag.position = anchor + Vector2(0, 93)
	drag.relative = Vector2(0, 93)
	root.push_input(drag, true)
