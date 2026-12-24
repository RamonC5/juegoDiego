extends "res://tools/tests/test_swamp_camera_preview.gd"
## Ventanas lógicas 640×360: no medir píxeles físicos de un dispositivo.
## Cambia de lienzo en una escena real sin tocar la definición ni física.

func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capturas="):
			_captures = arg.trim_prefix("--capturas=")
	if not _captures.is_empty():
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_captures))
	var scratch := "user://swamp-tiny-%d" % Time.get_ticks_usec()
	var progress := LevelProgress.new(scratch)
	for phase in [1,2,3]:
		game = (load(ForestAdventureCatalog.scene_for("world_06_level_%02d" % phase, progress)) as PackedScene).instantiate()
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
		_check(_in_play_field(hero.position-Vector2(0,40)) and _inside(hero.position), "6-%d: Diego entero en el inicio pequeño" % phase)
		_check(_hud_fits() and game._swamp_tiny_hud, "6-%d: HUD entero mantiene todos los contadores y botones ≥48px" % phase)
		_check(pad.control_rect(&"jump").size.x >= 48.0 and root.get_visible_rect().encloses(pad.control_rect(&"jump")),
			"6-%d: Salto táctil sigue dentro del campo con tamaño mínimo" % phase)
		if phase == 1:
			await _capture("640-inicio")
		var channel: Node2D = stage.get_meta([&"swamp_key_dock",&"swamp_tide_route",&"swamp_course_gate"][phase-1])
		await _place(channel.near_bank + Vector2(-32,-15))
		var water := Vector2(channel.near_bank.x+40,game._swamp_camera_preview.water_y(channel,channel.near_bank.x +40)+25.0)
		_check(_in_play_field(hero.position-Vector2(0,40)) and _in_play_field(water), "6-%d: héroe y agua visibles desde la orilla" % phase)
		if phase == 1:
			await _capture("640-orilla")
		var button := pad.excluded_controls[0] as Button
		var point := button.get_global_rect().get_center()
		_mouse_click(point)
		await _ticks(6)
		print("PAUSA TINY ",phase," ",game._panel.get_global_rect()," resume=",game._resume_button.get_global_rect()," paused=",paused)
		_check(paused and game._menu.visible and root.get_visible_rect().encloses(game._panel.get_global_rect()) and
			root.get_visible_rect().encloses(game._resume_button.get_global_rect()) and game._resume_button.size.y >= 48.0,
			"6-%d: clic de pausa abre panel y Continuar visible" % phase)
		if paused:
			if phase == 1: await _capture("640-pausa")
			_mouse_click(game._settings_action.get_global_rect().get_center())
			await _ticks(6)
			var options = game._settings_screen
			_mouse_click(options.find_child("PageNext",true,false).get_global_rect().get_center())
			await _ticks(4)
			var option: Button = options._switches["left_handed"]
			if phase == 1: await _capture("640-ajustes")
			_check(paused and options.visible and root.get_visible_rect().encloses(option.get_global_rect()) and options.find_children("*","ScrollContainer",true,false).is_empty(), "6-%d: opciones accesibles por página explícita sin scroll" % phase)
			_mouse_click(options.back_button.get_global_rect().get_center())
			await _ticks(6)
			_mouse_click(game._resume_button.get_global_rect().get_center())
			await _ticks(6)
		_check(not paused and not game._menu.visible, "6-%d: clic de Continuar devuelve al control" % phase)
		if paused:
			paused = false
		var at := hero.position
		await _resize(Vector2i(1200,540))
		_check(not game._swamp_tiny_hud and _geometry() == frames and _hud_fits(), "6-%d: al ampliar a móvil típico recupera tamaños originales" % phase)
		_check(hero.position.distance_to(at) < 3.0 and _in_play_field(hero.position-Vector2(0,40)) and _in_play_field(water)
			and game._camera.zoom == Vector2.ONE, "6-%d: resize no teletransporta ni varía zoom" % phase)
		_mouse_click(button.get_global_rect().get_center())
		await _ticks(8)
		print("PAUSA AMPLIA ",game._panel.get_global_rect()," resume=",game._resume_button.get_global_rect()," paused=",paused)
		_check(paused and game._menu.find_children("*","ScrollContainer",true,false).is_empty() and root.get_visible_rect().encloses(game._panel.get_global_rect())
			and root.get_visible_rect().encloses(game._resume_button.get_global_rect()), "6-%d: al ampliar se vuelve a abrir la pausa del modo normal" % phase)
		if paused:
			_mouse_click(game._resume_button.get_global_rect().get_center())
			await _ticks(5)
			if paused:
				paused = false
		_check(not game._menu.visible, "6-%d: Continuar funciona también tras restituir el menú normal" % phase)
		await _resize(Vector2i(1280,720))
		_check(_geometry() == frames and _hud_fits(), "6-%d: restituye el HUD inicial de 1280×720" % phase)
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
	print("PANTANO RESIZE COMPACTO: %d comprobaciones, %d fallos" % [checks, failures])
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
