extends "res://tools/tests/test_forest_ride_mount.gd"
## Arranque de 1-2, Acción/Salto táctiles clásicos y apoyos de la aventura real.
## Las posiciones dirigidas acercan al jugador a los casos de terreno lejanos;
## no sustituyen física, formas, animación ni dibujo del juego.

const MAX_DROP := 260.0

func _step(count: int) -> void:
	for i in count:
		await physics_frame


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var progress := LevelProgress.new(scratch + ".progress")
	var menu: ForestAdventureMenu = (load("res://game/boot/forest_adventures.tscn") as PackedScene).instantiate()
	menu.progress = progress
	root.add_child(menu)
	current_scene = menu
	await _step(8)
	var point := menu.level_buttons[1].get_global_rect().get_center()
	_touch(0, point, true)
	await _step(2)
	_touch(0, point, false)
	await _step(12)
	if not current_scene is Node2D or current_scene.scene_file_path != "res://game/boot/forest_level_02.tscn":
		_check(false, "El selector táctil abre 1-2")
		quit(1)
		return
	main = current_scene
	stage = main.stage
	hero = main.player
	pad = main.touch
	mount = stage.forest_ride_mount
	_check(is_instance_valid(mount), "La aventura real contiene a Ramón")
	main.settings.show_touch = true
	main.settings.classic_touch = true
	main.settings.legacy_touch_zones = false
	main.settings.left_handed = false
	main.settings.full_jump = true
	main.settings.automatic_run = true
	main._apply_settings()
	pad.refresh()
	# Aislar el ensayo de sombra de encuentros, no del suelo ni las colisiones.
	hero.collision_mask = 1
	for enemy in stage.enemies:
		enemy.collision_layer = 0
		enemy._contact.monitoring = false
		enemy.set_physics_process(false)
	await _step(8)
	var original := _shadow()
	_check(original.visible and absf(original.position.y - mount.global_position.y) < 3.0,
		"Ramón en espera conserva sombra de apoyo")
	var origin := Vector2(310, 420)
	_touch(0, origin, true)
	_drag(0, origin + Vector2(115, 0))
	for i in 45:
		await _step(1)
		if hero.position.x >= 263.0:
			break
	_touch(0, origin + Vector2(115, 0), false)
	await _step(12)
	await _tap(&"action")
	await process_frame
	if not _check(mount.rider == hero and not hero.sprite.visible,
		"Un toque Acción monta y sustituye los dos actores por el rig sentado"):
		await _finish()
		return
	var old_shape := hero.body_collision.shape
	var old_keys := stage.level_keys.duplicate()
	var old_checkpoints := stage.checkpoint_positions()
	await _capture_shadow("01-suelo")
	await _jump_case()
	await _platform_case()
	# El agarre automático de las lianas provocaría desmontaje antes de llegar
	# al vacío. Se aísla solo ese sensor durante el ensayo geométrico del borde;
	# las pruebas de lianas/montura existentes cubren la transición real.
	var saved_vines := hero.swinging_vines.duplicate()
	hero.swinging_vines.clear()
	await _edge_case()
	var last_support := mount._last_ground
	main.settings.left_handed = true
	main._apply_settings()
	pad.refresh()
	var steer := Vector2(960, 420)
	_touch(2, steer, true)
	_drag(2, steer + Vector2(0, 92))
	await _step(3)
	await _tap(&"action")
	_touch(2, steer + Vector2(0, 92), false)
	await _step(5)
	await process_frame
	var shadow := _shadow()
	_check(mount.rider == null and hero.sprite.visible and mount.global_position.distance_to(last_support) < 1.0,
		"Desmontaje clásico espejado desde el aire restaura el sprite y el último apoyo")
	_check(shadow.visible and absf(shadow.position.y - last_support.y) < 4.0,
		"Solo Ramón proyecta su sombra en el apoyo al que regresó")
	hero.swinging_vines.assign(saved_vines)
	stage.respawn_player()
	await _step(8)
	shadow = _shadow()
	_check(mount.rider == null and shadow.visible and absf(shadow.position.y - mount.position.y) < 4.0,
		"Reaparición vuelve a proyectar sobre suelo real, sin huella fantasma")
	_check(hero.body_collision.shape == old_shape and stage.level_keys == old_keys and stage.checkpoint_positions() == old_checkpoints,
		"El efecto no modifica cápsula, llaves ni faroles")
	await _finish()


func _shadow() -> Dictionary:
	var node := mount.get_node_or_null("SombraEnTerreno") as Node2D
	if not is_instance_valid(node):
		# Contraste con la implementación previa: los dos círculos se emitían
		# en ForestRideMount._draw(), radio 43 y centro local (0,-2).
		return {"visible": true, "position": mount.to_global(Vector2(0, -2.0)),
			"radius": 43.0, "strength": 1.0, "left": -43.0, "right": 43.0}
	return {"visible": node.visible, "position": node.global_position, "radius": node.get("_radius"),
		"strength": node.get("_strength"), "left": node.get("_left"), "right": node.get("_right")}


func _jump_case() -> void:
	var origin := hero.position
	var initial := _shadow()
	var captured := false
	var captured_rise := false
	var flutter_ticks := 0
	var samples := 0
	var ground_samples := 0
	var max_error := 0.0
	var peak := 0.0
	var min_strength := 1.0
	_button(1, &"jump", true)
	for frame in 160:
		await _step(1)
		var height := origin.y - hero.position.y
		peak = maxf(peak, height)
		flutter_ticks += int(mount.pose == &"flutter")
		var sample := _shadow()
		if height > 30.0 and height < MAX_DROP - 12.0:
			samples += 1
			if sample.visible:
				ground_samples += 1
				max_error = maxf(max_error, absf(sample.position.y - origin.y))
			if height > 95.0:
				min_strength = minf(min_strength, sample.strength)
			if not captured_rise and height > 82.0 and height < 107.0:
				captured_rise = true
				await _capture_shadow("02-ascenso")
			if not captured and hero.velocity.y > -100.0 and height > 100.0:
				captured = true
				_check(sample.visible and absf(sample.position.y - origin.y) < 4.0 and sample.position.y > hero.position.y + 100.0,
					"En el ápice, queda en el suelo a más de 100 px de los pies")
				_check(sample.strength < initial.strength - 0.18 and sample.radius < initial.radius - 3.0,
					"En el aire, sombra más tenue y de menor huella")
				await _capture_shadow("03-apice")
		if frame > 20 and hero.is_on_floor():
			break
	_button(1, &"jump", false)
	await _step(10)
	var landing := _shadow()
	print("SALTO pico=", peak, " muestras=", samples, " error_y_max=", max_error, " intensidad_min=", min_strength,
		" flutter=", flutter_ticks)
	_check(captured and peak >= 129.0 and ground_samples == samples and max_error < 4.0 and samples > 20,
		"Toda trayectoria del salto conserva la huella en el mismo terreno físico")
	_check(flutter_ticks > 0 and hero.is_on_floor() and mount.rider == hero and hero.position.distance_to(origin) < 3.0,
		"Despegue, aleteo y aterrizaje reales conservan física y montura")
	_check(landing.visible and is_equal_approx(landing.strength, initial.strength) and absf(landing.radius - initial.radius) < 0.01,
		"Al aterrizar recupera el contacto de la sombra")
	await _capture_shadow("04-recepcion")
	_button(1, &"jump", true)
	await _step(16)
	var at_pause := _shadow()
	var hero_pause := hero.position
	paused = true
	await _step(10)
	_check(_shadow() == at_pause and hero.position == hero_pause,
		"La pausa congela la proyección y la montura")
	paused = false
	_button(1, &"jump", false)
	await _step(100)


func _platform_case() -> void:
	var platform: ForestPlatform
	for child in stage.get_children():
		if child is ForestPlatform and not child.is_ground and child.position.y >= 410.0 and child.position.y <= 510.0 \
				and child.dimensions.x >= 140.0:
			platform = child
			break
	if not _check(is_instance_valid(platform), "Hay plataforma unilateral real para probar el salto"):
		return
	var x := platform.global_position.x + platform.dimensions.x * 0.5
	var y := platform.global_position.y
	var below := y + platform.dimensions.y + 12.0
	hero.global_position = Vector2(x, below)
	hero.velocity = Vector2.ZERO
	await _step(2)
	var shadow := _shadow()
	_check(not shadow.visible or shadow.position.y >= hero.position.y - 2.0,
		"Al pasar por debajo no proyecta el techo unilateral")
	hero.global_position = Vector2(x, y - 70.0)
	hero.velocity = Vector2.ZERO
	await _step(2)
	shadow = _shadow()
	_check(shadow.visible and absf(shadow.position.y - y) < 4.0 and shadow.position.y - hero.position.y > 55.0,
		"En caída, elige la primera plataforma y no el suelo del fondo")
	await _capture_shadow("05-repisa")
	for frame in 80:
		await _step(1)
		if hero.is_on_floor() and absf(hero.position.y - y) < 2.0:
			break
	shadow = _shadow()
	_check(hero.is_on_floor() and absf(hero.position.y - y) < 2.0 and shadow.visible and absf(shadow.position.y - y) < 4.0,
		"El apoyo coincide con la plataforma donde aterriza de verdad")
	# Comprobar la posición del cuerpo transportado, que corresponde al
	# contacto físico del AnimatableBody2D (no la cota visual del tick siguiente).
	var moving: ForestMovingPlatform
	for child in stage.get_children():
		if child is ForestMovingPlatform and child.definition.width >= 95.0:
			moving = child
			break
	if _check(is_instance_valid(moving), "Hay tronco viajero real"):
		hero.global_position = moving.global_position - Vector2(0, 8.0)
		hero.velocity = Vector2.ZERO
		await _step(8)
		var matched := 0
		var first := moving.global_position
		for wait_tick in 240:
			if moving.global_position.distance_to(first) > 15.0:
				break
			await _step(1)
		first = moving.global_position
		for tick in 35:
			await _step(1)
			var now := _shadow()
			if moving.carries(hero) and now.visible and absf(now.position.y - hero.position.y) < 3.0:
				matched += 1
		_check(matched >= 30 and first.distance_to(moving.global_position) > 30.0, "Sombra coincide con contacto del tronco viajero (%d/35; recorrido %.1f)" % [matched, first.distance_to(moving.global_position)])


func _floor_at(x: float, y: float) -> Dictionary:
	var ray := PhysicsRayQueryParameters2D.create(Vector2(x, y - 2.0), Vector2(x, y + MAX_DROP), 1)
	return mount.get_world_2d().direct_space_state.intersect_ray(ray)


func _edge_case() -> void:
	var edge := Vector2.ZERO
	for child in stage.get_children():
		if child is ForestPlatform and child.is_ground and absf(child.global_position.y - 600.0) < 0.1:
			var right: float = child.global_position.x + child.dimensions.x
			var there := _floor_at(right + 85.0, 550.0)
			var lip := _floor_at(right + 20.0, 590.0)
			if there.is_empty() and lip.is_empty() and right > 440.0:
				edge = Vector2(right, child.global_position.y)
				break
	if not _check(edge != Vector2.ZERO, "Se encuentra borde físico sin suelo en la aventura"):
		return
	hero.global_position = edge - Vector2(6.0, 3.0)
	hero.velocity = Vector2.ZERO
	await _step(8)
	var shadow := _shadow()
	_check(mount.rider == hero and hero.is_on_floor() and shadow.visible and shadow.left < -22.0 and shadow.position.x + shadow.right < edge.x + 1.0,
		"La huella se recorta en la orilla física, sin pintar sobre el barranco")
	await _capture_shadow("06-borde")
	hero.global_position = edge + Vector2(16.0, -23.0)
	hero.velocity = Vector2.ZERO
	await _step(2)
	shadow = _shadow()
	_check(mount.rider == hero and shadow.visible and shadow.position.x + shadow.right < edge.x + 1.0,
		"Al salir de la orilla, solo queda proyección parcial en tierra")
	hero.global_position = edge + Vector2(85.0, -45.0)
	hero.velocity = Vector2.ZERO
	await _step(2)
	shadow = _shadow()
	_check(mount.rider == hero and not hero.is_on_floor() and not shadow.visible,
		"Sobre vacío real la sombra desaparece, no acompaña los pies en el aire")
	await _capture_shadow("07-vacio")
	print("BORDE ", edge, " posición en hueco ", hero.position, " montura ", mount.position)


func _capture_shadow(name: String) -> void:
	var out := OS.get_environment("SUPER_DIEGO_MOUNT_SHADOW_CAPTURE")
	if out.is_empty() or DisplayServer.get_name() == "headless":
		return
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))


func _finish() -> void:
	main.process_mode = Node.PROCESS_MODE_DISABLED
	await CLEANUP.flush(self)
	current_scene = null
	main.queue_free()
	await process_frame
	await _step(2)
	print("SOMBRA DE RAMÓN: %d comprobaciones; %d fallos." % [checks, failures])
	quit(int(failures > 0))
