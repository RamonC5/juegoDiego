extends SceneTree
## Regresión de la superficie: cuerpo, torso pintado y estado de nado en el
## mar y en el canal de cada aventura, y la cámara cerrada de Corazán.
## Fixtures locales para aislar la maniobra: ni recorrido ni prueba humana.
const AUDIO := preload("res://tools/tests/audio_cleanup.gd")
var checks := 0
var failures := 0
var rate := 60.0
var game: Node2D

func _initialize() -> void:
	_run.call_deferred()

func _step(seconds: float) -> void:
	for frame in maxi(1, roundi(seconds * rate)):
		await physics_frame
		await process_frame

func _check(ok: bool, label: String) -> void:
	checks += 1
	failures += int(not ok)
	print("%s %s" % ["OK" if ok else "FALLO", label])

func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	rate = float(Engine.get_frames_per_second())
	rate = float(Engine.physics_ticks_per_second) if rate < 25.0 else rate
	var requested := OS.get_environment("CORAL_SURFACE_RATE")
	if not requested.is_empty():
		rate = float(requested)
	for n in range(1, 5):
		var path := "res://game/boot/coral_level_%02d.tscn" % n if n < 4 else "res://game/boot/coral_boss.tscn"
		game = (load(path) as PackedScene).instantiate()
		root.add_child(game)
		current_scene = game
		await _step(0.10)
		var stage := game.stage as CoralStage
		var hero := game.player as DiegoPlayer
		# Solo se desconecta el combate en esta sonda de movimiento; la arena,
		# rampas, balsas, corrientes, entrada y colisiones siguen estando.
		hero.collision_mask = 1
		hero.foot_sensor.collision_mask = 0
		for enemy in stage.enemies:
			enemy.set_physics_process(false)
			enemy.collision_layer = 0
			enemy._contact.monitoring = false
		for hunter in stage.hunters:
			hunter.set_physics_process(false)
		if stage is CoralBossStage:
			# No trasladar la antigua sonda de nado al combate seco. Las seis
			# sondas de superficie de las aventuras siguen ejecutándose abajo.
			_check(stage.pool==null and stage.dive_waters.is_empty() and not hero.coral_combat_enabled and not hero.swim_combat_resolver.is_valid(),
				"Corazán: sin corriente, agua activa ni receptor de brazada")
			hero.controls.request_tap_jump()
			var jumped:=false
			var dry:=true
			for i in roundi(rate*1.6):
				await _step(1./rate)
				jumped=jumped or hero.position.y<stage.FLOOR_Y-60
				dry=dry and not hero.controls.swimming and hero.swim_water==null
			_check(jumped and dry and hero.is_on_floor(),"Corazán: salto terrestre completo y vuelta a apoyo")
		else:
			var ocean := stage.ocean_paths[0]
			await _surface(ocean, hero, ocean.position.x + 660.0, "2-%d mar" % n)
			await _shallow_turn(ocean, hero, "2-%d bajío" % n)
			var channel := stage.dive_waters.filter(func(w: CoralWater): return not w.sealed)[0] as CoralWater
			await _surface(channel, hero, channel.position.x + channel.width * 0.5, "2-%d canal" % n)
			for mirrored in [false, true]:
				await _touch_surface(ocean, hero, ocean.position.x + 660.0, "2-%d mar" % n, mirrored)
		await AUDIO.flush(self)
		game.queue_free()
		await _step(0.10)
	print("SUPERFICIE CORAL: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)

func _surface(water: CoralWater, hero: DiegoPlayer, x: float, label: String) -> void:
	for direction in [-1.0, 1.0]:
		hero.respawn(Vector2(x, water.visible_surface_y() + 180.0))
		await _step(0.10)
		hero.controls.set_virtual_action(&"climb_up", true)
		await _step(1.0)
		hero.controls.set_virtual_action(&"climb_up", false)
		var depth_after_rise := hero.global_position.y - water.visible_surface_y()
		hero.controls.set_virtual_axis(direction)
		await _step(0.30)
		var min_torso := INF
		var min_capsule := INF
		var horizontal_visible := true
		var active := true
		for frame in roundi(0.28 * rate):
			await _step(1.0 / rate)
			active = active and hero.swim_water == water and hero.controls.swimming
			min_torso = minf(min_torso, hero.swim_rig.to_global(hero.swim_rig._local(Vector2(350, 333))).y - water.visible_surface_y())
			min_capsule = minf(min_capsule, hero.body_collision.global_position.y - water.visible_surface_y())
			horizontal_visible = horizontal_visible and hero.swim_rig.visible and absf(hero.facing_node.transform.basis_xform(Vector2.UP).normalized().x) > 0.80
		print("SUPERFICIE %s dirección=%+.0f pies=%.2f torso_min=%.2f cápsula_min=%.2f" % [label, direction, depth_after_rise, min_torso, min_capsule])
		_check(active and horizontal_visible and min_torso >= 5.0 and min_capsule >= 12.0,
			label + ": braza horizontal anclada en agua tras mantener arriba")
		if direction > 0.0:
			await _capture(label, x + 120.0)
		hero.controls.clear_virtual()
		await _step(0.60)
		_check(hero.swim_water == water and hero.controls.swimming
			and hero.body_collision.global_position.y >= water.visible_surface_y() + 12.0,
			label + ": reposo conserva cuerpo en agua")
	# Una cámara sellada no admite atravesar el límite ni al encadenar brazadas.
	hero.respawn(Vector2(x, water.visible_surface_y() + 155.0))
	await _step(0.05)
	hero.controls.set_virtual_action(&"jump", true)
	var dry := false
	var no_air_swimming := true
	for tick in roundi(0.95 * rate):
		await _step(1.0 / rate)
		if hero.global_position.y < water.visible_surface_y() - 0.5:
			no_air_swimming = no_air_swimming and not hero.controls.swimming and not hero.swim_rig.visible
			dry = dry or (not hero.controls.swimming and hero.sprite.visible)
	var kick_depth := hero.global_position.y - water.visible_surface_y()
	if water.sealed:
		_check(hero.swim_water == water and kick_depth >= 65.0,
			label + ": brazadas no atraviesan la superficie sellada")
	else:
		_check(dry and no_air_swimming,
			label + ": la brazada emerge y ningún fotograma sobre el agua conserva el modo de nado")
	hero.controls.clear_virtual()
	if not water.sealed:
		await _step(1.2)
		# La balsa puede cruzar justo debajo de la caída. No atravesarla:
		# aterrizar seco sobre la cubierta y volver a bucear con Abajo es
		# igualmente una transición física real.
		if not hero.controls.swimming and hero.is_on_floor():
			var ferry: ForestMovingPlatform
			for i in hero.get_slide_collision_count():
				var platform := hero.get_slide_collision(i).get_collider() as ForestMovingPlatform
				if platform != null and platform.is_ferry:
					ferry = platform
					break
			_check(ferry != null and hero.sprite.visible and not hero.swim_rig.visible,
				label + ": la caída sobre la balsa conserva apoyo real y pose seca")
			hero.controls.set_virtual_action(&"crouch", true)
			await _step(0.8)
			hero.controls.clear_virtual()
			await _step(0.25)
		_check(hero.swim_water == water and hero.controls.swimming and hero.swim_rig.visible
			and hero.body_collision.global_position.y > water.visible_surface_y() + 12.0,
			label + ": al caer recupera la natación dentro del agua")

func _shallow_turn(water: CoralWater, hero: DiegoPlayer, label: String) -> void:
	# Apoyar en la arena sumergida mantiene el calado parcial mientras
	# una orden abajo casi vertical cruza la discontinuidad angular ±PI.
	hero.respawn(Vector2(water.position.x + 164.0, water.visible_surface_y() + 65.0))
	await _step(0.10)
	hero.controls.set_virtual_swim_direction(Vector2(0.13, 1.0).normalized())
	await _step(0.36)
	var before := hero.facing_node.transform.basis_xform(Vector2.UP).normalized()
	var max_turn := 0.0
	var partial := false
	for tick in roundi(0.24 * rate):
		hero.controls.set_virtual_swim_direction(Vector2(-0.13 if tick < roundi(0.12 * rate) else 0.13, 1.0).normalized())
		await _step(1.0 / rate)
		var after := hero.facing_node.transform.basis_xform(Vector2.UP).normalized()
		max_turn = maxf(max_turn, absf(before.angle_to(after)))
		before = after
		partial = partial or (hero.swim_water == water and hero.swim_rig.visible
			and hero.global_position.y - water.visible_surface_y() < 82.0)
	_check(partial and max_turn <= DiegoPlayer.SWIM_TURN_SPEED / rate + 0.09,
		label + ": gira abajo en ±PI sin salto angular (máximo %.3f rad)" % max_turn)
	hero.controls.clear_virtual()

func _touch_surface(water: CoralWater, hero: DiegoPlayer, x: float, label: String, mirrored: bool) -> void:
	game.settings.left_handed = mirrored
	game.settings.gesture_scale = 1.0
	game.settings.classic_touch = true
	game.settings.legacy_touch_zones = true
	game.settings.show_touch = true
	game.touch.refresh()
	hero.respawn(Vector2(x, water.visible_surface_y() + 180.0))
	await _step(0.10)
	var origin := Vector2(335 if mirrored else 945, 350)
	_touch(origin, true)
	_drag(origin + Vector2(0, -72))
	await _step(1.0)
	_drag(origin + Vector2(72, 0))
	await _step(0.50)
	var torso: float = hero.swim_rig.to_global(hero.swim_rig._local(Vector2(350, 333))).y
	_check(hero.swim_water == water and hero.swim_rig.visible and game.touch._pointers.has(6)
		and hero.controls.swim_direction().x > 0.65 and torso >= water.visible_surface_y() + 5.0,
		label + ": control táctil real conserva calado al pasar de arriba a lado, espejo=" + str(mirrored))
	_touch(origin + Vector2(72, 0), false)
	await _step(0.12)
	_check(hero.controls.swim_direction().is_zero_approx(), label + ": soltar el pulgar limpia la dirección")

func _touch(point: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = 6
	event.position = point
	event.pressed = down
	root.push_input(event, true)

func _drag(point: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = 6
	event.position = point
	root.push_input(event, true)

func _capture(label: String, x: float) -> void:
	var destination := OS.get_environment("CORAL_SURFACE_CAPTURE")
	if destination.is_empty() or DisplayServer.get_name() == "headless" or not label.begins_with("2-1"):
		return
	DirAccess.make_dir_recursive_absolute(destination)
	var camera := root.get_camera_2d()
	camera.position = Vector2(x, 360.0)
	camera.reset_smoothing()
	camera.force_update_scroll()
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	frame.save_png(destination.path_join(label.replace(" ", "-") + ".png"))
