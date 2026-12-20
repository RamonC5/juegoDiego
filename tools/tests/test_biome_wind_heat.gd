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
	if stage.DEFINITION.level_number == 2:
		await _return_via_sail(course)
	elif stage.DEFINITION.level_number == 3:
		check(course.fronts.size() >= 3, "7-3: frentes propios, sin velas móviles de 7-2")
		for index: int in course.fronts:
			var front: Rect2 = course.fronts[index]
			check(course.obstructions[index].size() > 0 and front.end.y < 455.0,
				"7-3: cada frente deja una entrada de sotavento por debajo del techo")


func _return_via_sail(course: Node) -> void:
	check(course.relays.size() == 3, "7-2: tres velas físicas de enlace")
	var first: int = course.relays.keys()[0]
	var relay: ForestMovingPlatform = course.relays[first]
	var gap: Vector2 = course.crossings[first]
	var closed := 0
	for vent: Rect2 in course.jets[first]:
		closed += int(not bool(course.call("current_open", first, vent)))
	check(closed >= 1 and not relay.get("linked"), "7-2: las cintas centrales aún están cerradas")
	hero.respawn(Vector2(gap.y + 55.0, 600.0))
	await step(8)
	var boarded := false
	var carried := 0
	var momentum_start := hero.position.x
	hero.controls.request_tap_jump()
	for tick in 1760:
		if hero.dead:
			break
		var aim := gap.x - 68.0
		var keep := hero.position.x > gap.x + 23.0
		if relay.carries(hero):
			if not boarded:
				momentum_start = hero.position.x
			boarded = true
			carried += 1
			if carried < 12:
				hero.controls.touch_jump_held = false
				hero.controls.set_virtual_axis(0.0)
				await step(1)
				continue
			hero.controls.request_tap_jump()
		elif not boarded:
			var deck: Vector2 = relay.position
			aim = deck.x
			keep = absf(hero.position.x - deck.x) > 160.0
			if not keep and hero.position.y > deck.y + 15.0 and hero.jumps_used < 2:
				hero.controls.request_tap_jump()
		hero.controls.touch_jump_held = keep
		var ahead := aim - (hero.position.x + hero.velocity.x * 0.14)
		hero.controls.set_virtual_axis(clampf(ahead / 32.0, -1.0, 1.0))
		await step(1)
		if hero.is_on_floor() and hero.position.x < gap.x - 23.0:
			break
	hero.controls.clear_virtual()
	check(boarded and carried >= 12 and bool(relay.get("linked"))
		and momentum_start > gap.x + 100 and not hero.dead and hero.is_on_floor()
		and hero.position.x < gap.x - 23.0, "7-2: se puede abrir el enlace desde la orilla contraria y cruzar físicamente a la izquierda")
	check(course.jets[first].all(func(vent: Rect2): return course.call("current_open", first, vent)),
		"7-2: la apertura desbloquea las cintas centrales")
	course.call("_reset_after_respawn", Vector2(gap.y + 155.0, 600.0))
	check(bool(relay.get("linked")), "7-2: un guardado posterior conserva el enlace")
	course.call("_reset_after_respawn", Vector2(gap.x - 155.0, 600.0))
	check(not bool(relay.get("linked")), "7-2: un guardado anterior rearma el enlace")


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
	main.settings.legacy_touch_zones = true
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
		if number == 2:
			check(not (crossing.call("steam_indices") as Array).is_empty(),
				"8-2: el circuito alto tiene ascensor de vapor activado por contacto")
		else:
			check(absf(float(crossing.call("lava_surface")) - 724.0) < 1.0,
				"8-3: con galería alta la lava mantiene el cauce y el límite de calor")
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
		if number == 3:
			check(float(crossing.call("lava_surface")) > 864.0 and (crossing.get("_basalt_decks") as Array).all(
				func(deck: StaticBody2D) -> bool: return deck.collision_layer == 1),
				"8-3: la derivación baja la superficie de calor y revela apoyos físicos bajos")
			var decks: Array[Rect2] = crossing.call("supports_for", 1).duplicate()
			decks.reverse()
			var returned := true
			for deck in decks:
				returned = await jump_to(deck.get_center().x, deck.position.y)
				if not returned:
					break
			if returned:
				returned = await jump_to(crossing.left_bank - 59.0, 600.0)
			check(returned and not hero.dead, "8-3: retorno físico por el cauce desviado")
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
