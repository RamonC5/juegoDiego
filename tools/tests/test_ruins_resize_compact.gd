extends "res://tools/tests/test_ruins_camera_controls.gd"
## Ventanas lógicas 640×360: no medir píxeles físicos de un dispositivo.
## Cambia de lienzo en una escena real sin tocar la definición ni física.
## Conserva el botón de pausa dentro de la pantalla y el scroll de ajustes.

func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capturas="):
			_captures = arg.trim_prefix("--capturas=")
	if not _captures.is_empty():
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_captures))
	var scratch := "user://ruins-tiny-%d" % Time.get_ticks_usec()
	var progress := LevelProgress.new(scratch)
	for phase in [1,2,3]:
		_tag = "3-%d resize" % phase
		_take_capture = phase == 1
		game = (load(ForestAdventureCatalog.scene_for("world_03_level_%02d" % phase, progress)) as PackedScene).instantiate()
		game.collection_progress = CollectionProgress.new(scratch + ".collection")
		root.add_child(game)
		current_scene = game
		stage = game.stage
		hero = stage.player
		pad = game.touch
		game.settings.classic_touch = true
		game.settings.legacy_touch_zones = false
		game.settings.left_handed = false
		game.settings.show_touch = true
		game._apply_settings()
		pad.refresh()
		hero.collision_mask = 1
		hero.foot_sensor.collision_mask = 0
		for e in stage.enemies:
			e.set_physics_process(false)
			e.collision_layer = 0
			e._contact.monitoring = false
		await _ticks(8)
		var frames := _geometry()
		await _resize(Vector2i(640, 360))
		_check(_hero_visible(), "3-%d: Diego entero en el inicio pequeño" % phase)
		_check(_hud_fits() and game._ruins_tiny_hud, "3-%d: HUD entero mantiene todos los contadores y botones ≥48px" % phase)
		_check(pad.control_rect(&"jump").size.x >= 48.0 and root.get_visible_rect().encloses(pad.control_rect(&"jump")),
			"3-%d: Salto táctil sigue dentro del campo con tamaño mínimo" % phase)
		if phase == 1:
			await _capture("640-inicio")
		var room: Node2D
		var cues: Array[Vector2] = []
		var bank: Vector2
		if phase == 1:
			room = stage.get_node("SunRuinsStation")
			cues = [room.mirror_center(), room.receiver_center()]
			bank = _world(room,room.control_points()[0] - Vector2(32.0,0.0))
		else:
			room = stage.get_meta(&"ruins_sand_decision" if phase == 2 else &"ruins_weight_ascent")
			for point: Vector2 in room.call("mirror_positions"):
				cues.append(point)
			for point: Vector2 in room.call("receiver_positions"):
				cues.append(point)
			bank = _world(room,room.control_points()[0]) if phase == 3 else _world(room,Vector2(98,600))
		await _place(bank)
		_check(_hero_visible() and _points_visible(room,cues), "3-%d: héroe, reflectores y receptor visibles en la aproximación" % phase)
		if phase == 1:
			await _capture("inicial-reflejo")
		var button := pad.excluded_controls[0] as Button
		var point := button.get_global_rect().get_center()
		_mouse_click(point)
		await _ticks(6)
		print("PAUSA TINY ",phase," ",game._panel.get_global_rect()," resume=",game._resume_button.get_global_rect()," paused=",paused)
		_check(paused and game._menu.visible and root.get_visible_rect().encloses(game._panel.get_global_rect()) and
			root.get_visible_rect().encloses(game._resume_button.get_global_rect()) and game._resume_button.size.y >= 48.0,
			"3-%d: clic de pausa abre panel y Continuar visible" % phase)
		if paused:
			var scroll := game._ruins_pause_scroll as ScrollContainer
			var start_scroll := scroll.scroll_vertical
			if phase == 1:
				await _capture("640-pausa")
			var wheel := InputEventMouseButton.new()
			wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
			wheel.pressed = true
			wheel.position = scroll.get_global_rect().get_center()
			wheel.global_position = wheel.position
			var option := game._check_boxes["left_handed"] as CheckBox
			var reachable := false
			for i in 48:
				root.push_input(wheel, true)
				var release := wheel.duplicate() as InputEventMouseButton
				release.pressed = false
				root.push_input(release, true)
				await _ticks(3)
				if scroll.get_global_rect().encloses(option.get_global_rect()):
					reachable = true
					break
			if phase == 1:
				await _capture("640-ajustes")
			_check(reachable and scroll.scroll_vertical > start_scroll, "3-%d: el menú pequeño permite desplazarse hasta opciones" % phase)
			wheel.button_index = MOUSE_BUTTON_WHEEL_UP
			for i in 50:
				root.push_input(wheel, true)
				var release := wheel.duplicate() as InputEventMouseButton
				release.pressed = false
				root.push_input(release, true)
				await _ticks(3)
				if scroll.scroll_vertical == 0:
					break
			await _ticks(6)
			print("SCROLL BACK ",scroll.scroll_vertical," resume=",game._resume_button.get_global_rect())
			_mouse_click(game._resume_button.get_global_rect().get_center())
			await _ticks(6)
		_check(not paused and not game._menu.visible, "3-%d: clic de Continuar devuelve al control" % phase)
		if paused:
			paused = false
		var at := hero.position
		await _resize(Vector2i(1200,540))
		_check(not game._ruins_tiny_hud and _geometry() == frames and _hud_fits(), "3-%d: al ampliar a móvil típico recupera tamaños originales" % phase)
		_check(hero.position.distance_to(at) < 3.0 and _hero_visible() and _points_visible(room,cues)
			and game._camera.zoom == Vector2.ONE * PREVIEW.scale_for_height(540.0), "3-%d: resize no teletransporta; escala fija del nuevo lienzo" % phase)
		_mouse_click(button.get_global_rect().get_center())
		await _ticks(8)
		print("PAUSA AMPLIA ",game._panel.get_global_rect()," resume=",game._resume_button.get_global_rect()," paused=",paused)
		_check(paused and not is_instance_valid(game._ruins_pause_scroll) and root.get_visible_rect().encloses(game._panel.get_global_rect())
			and root.get_visible_rect().encloses(game._resume_button.get_global_rect()), "3-%d: al ampliar se vuelve a abrir la pausa del modo normal" % phase)
		if paused:
			_mouse_click(game._resume_button.get_global_rect().get_center())
			await _ticks(5)
			if paused:
				paused = false
		_check(not game._menu.visible, "3-%d: Continuar funciona también tras restituir el menú normal" % phase)
		await _resize(Vector2i(1280,720))
		_check(_geometry() == frames and _hud_fits() and game._camera.zoom == Vector2.ONE, "3-%d: restituye HUD y zoom inicial de 1280×720" % phase)
		game.process_mode = Node.PROCESS_MODE_DISABLED
		_stop_positional_audio(game)
		await CLEANUP.flush(self)
		current_scene = null
		game.queue_free()
		await physics_frame
		await physics_frame
	for suffix in ["", ".bak", ".tmp", ".collection", ".collection.bak", ".collection.tmp"]:
		if FileAccess.file_exists(scratch + suffix):
			DirAccess.remove_absolute(scratch + suffix)
	await CLEANUP.flush(self)
	print("RUINAS RESIZE COMPACTO: %d comprobaciones, %d fallos" % [checks, failures])
	quit(0 if failures == 0 else 1)

func _resize(size: Vector2i) -> void:
	root.size = size
	root.content_scale_size = size
	await _ticks(9)

func _geometry() -> Array:
	var result := []
	for counter: HudCounter in [game._health_counter, game._keys_card, game._leaves_counter, game._crystals_counter]:
		result.push_back([counter.custom_minimum_size, counter.icon.custom_minimum_size, counter.value_label.get_theme_font_size("font_size")])
	result.push_back(game._wardrobe_button.custom_minimum_size)
	return result

func _hud_fits() -> bool:
	var viewport := root.get_visible_rect()
	if not viewport.encloses(game._top_panel.get_global_rect()):
		print("HUD TOP INVALID ",game._top_panel.get_global_rect())
		return false
	for counter: HudCounter in [game._health_counter, game._keys_card, game._leaves_counter, game._crystals_counter]:
		if not counter.visible or not viewport.encloses(counter.get_global_rect()):
			print("HUD COUNT INVALID ",counter.caption," ",counter.get_global_rect())
			return false
	for button: Button in pad.excluded_controls:
		if not button.visible:
			continue
		if not viewport.encloses(button.get_global_rect()) or button.size.x < 48.0 or button.size.y < 48.0:
			print("HUD BUTTON INVALID ",button.text," ",button.get_global_rect())
			return false
	return true

func _mouse_click(at: Vector2) -> void:
	var hover := InputEventMouseMotion.new()
	hover.position = at
	hover.global_position = at
	root.push_input(hover, true)
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.position = at
	press.global_position = at
	press.pressed = true
	press.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(press, true)
	var release := press.duplicate() as InputEventMouseButton
	release.pressed = false
	release.button_mask = 0
	root.push_input(release, true)
