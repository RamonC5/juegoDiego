extends "res://tools/tests/test_ruins_tactical_routes.gd"
## Pistas bajo demanda del ataque ya anunciado. Se usa el Arcilón real,
## no se fuerza TELL ni se cambia su impacto. Pausa táctil normal/espejo
## conserva la trayectoria comprometida, reloj y cámara.

var _caps := ""


func _tap(button: Control, index: int) -> void:
	var point := button.get_global_rect().get_center()
	for down in [true,false]:
		var event := InputEventScreenTouch.new()
		event.index = index
		event.position = point
		event.pressed = down
		root.push_input(event,true)
		await _step(1)
	await _step(4)


func _capture(label: String) -> void:
	if _caps.is_empty():
		return
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	var size := root.get_visible_rect().size
	var path := _caps.path_join("%dx%d-%s.webp" % [int(size.x),int(size.y),label])
	_check(frame != null and frame.save_webp(path,false,0.9) == OK,"captura real "+path.get_file())


func _view_tell(actor: BiomeEnemy, clue: String, offset := 100.0) -> void:
	await _isolated_start(actor,offset)
	if not _check(await _wait_tell(actor),"%s avisa naturalmente" % actor.kind):
		return
	var before := hero.position
	var health := hero.health
	var button := main.touch.excluded_controls[0] as Button
	await _tap(button,83)
	var guide := main.find_child("PistaRuinas",true,false) as Label
	var good := paused and is_instance_valid(guide) and guide.is_visible_in_tree() and guide.text.contains(clue)
	_check(good and root.get_visible_rect().encloses(guide.get_global_rect()) and root.get_visible_rect().encloses(main._resume_button.get_global_rect()),
		"pista de contrajuego visible y Continuar accesible: "+clue)
	var time := actor.remaining
	var path: Variant = _current_path(actor)
	var camera := [main._camera.position,main._camera.get_screen_center_position(),main._camera.zoom,main.backdrop.camera_x,main.backdrop.camera_y]
	await _step(20)
	_check(paused and actor.action == BiomeEnemy.Action.TELL and actor.remaining == time and _current_path(actor) == path
		and hero.position == before and hero.health == health and camera == [main._camera.position,main._camera.get_screen_center_position(),main._camera.zoom,main.backdrop.camera_x,main.backdrop.camera_y],
		"consultar la pista congela aviso, parábola, actor, energía y cámara")
	if main.settings.left_handed:
		await _capture(str(actor.design.get("ruins_tactic", &"escarabajo"))+"-pausa")
	if paused:
		await _tap(main._resume_button,84)
	_check(not paused and not main._menu.visible and not guide.is_visible_in_tree(),"reanuda sin texto de ayuda sobre el juego")
	if paused:
		paused = false


func _current_path(actor: BiomeEnemy) -> Variant:
	if actor.kind == "dunizco":
		return [actor.get("_gallery_start"),actor.get("_gallery_end")]
	return actor.get("_puff_path")


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capturas="):
			_caps = arg.trim_prefix("--capturas=")
	if not _caps.is_empty():
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_caps))
	var scratch := "user://ruins-pause-tactics-%d" % Time.get_ticks_usec()
	var progress := LevelProgress.new(scratch)
	var orphan_start := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	for size: Vector2i in [Vector2i(1280,720),Vector2i(1200,540),Vector2i(640,360)]:
		root.size = size
		root.content_scale_size = size
		for mirror in [false,true]:
			await _open(progress,scratch+"-%d-%d" % [size.y,int(mirror)],1)
			main.settings.classic_touch = true
			main.settings.legacy_touch_zones = false
			main.settings.show_touch = true
			main.settings.left_handed = mirror
			main.settings.menu_reduced_motion = mirror
			main.settings.full_jump = false
			main._apply_settings()
			main.touch.refresh()
			await _step(5)
			var button := main.touch.excluded_controls[0] as Button
			await _tap(button,83)
			var guide := main.find_child("PistaRuinas",true,false) as Label
			_check(paused and is_instance_valid(guide) and not guide.text.contains("Polvo"),"sin pista de ataque antes del aviso real")
			if paused:
				await _tap(main._resume_button,84)
			for tactic: StringName in [&"sand_loft",&"sand_skim"]:
				var selected: BiomeEnemy
				for actor: ForestEnemy in stage.enemies:
					if actor is BiomeEnemy and actor.kind == "arcilon" and actor.design.get("ruins_tactic",&"") == tactic:
						selected = actor
						break
				if _check(is_instance_valid(selected),"plaza histórica con táctica "+str(tactic)):
					await _view_tell(selected,"Polvo alto: cambia de sitio." if tactic == &"sand_loft" else "Polvo raso: salta.")
			await _close_room()
			# El escarabajo de la galería exterior tiene su propio nicho;
			# la ayuda no se repite fuera de un aviso real.
			await _open(progress,scratch+"-scarab-%d-%d" % [size.y,int(mirror)],2)
			main.settings.classic_touch = true
			main.settings.legacy_touch_zones = false
			main.settings.show_touch = true
			main.settings.left_handed = mirror
			main.settings.menu_reduced_motion = mirror
			main._apply_settings()
			main.touch.refresh()
			await _step(5)
			var scarab: BiomeEnemy
			for actor: ForestEnemy in stage.enemies:
				if actor is BiomeEnemy and actor.kind == "dunizco" and actor.design.get("ruins_variant",&"") == &"scarab":
					scarab = actor
					break
			if _check(is_instance_valid(scarab),"escarabajo de galería real"):
				await _view_tell(scarab,"Escarabajo: salta o espera en el nicho.",-90.0)
			await _close_room()
	for size in [720,540,360]:
		for mirror in [0,1]:
			for suffix in [".collection",".collection.bak",".collection.tmp"]:
				for prefix in ["","-scarab"]:
					var path: String = scratch + prefix + "-%d-%d" % [size,mirror] + suffix
					if FileAccess.file_exists(path):
						DirAccess.remove_absolute(path)
	await CLEAN.flush(self)
	_check(int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) <= orphan_start,"sin huérfanos")
	print("RUINAS PAUSA TACTICA V2: %d comprobaciones, %d fallos" % [checks,failures])
	quit(0 if failures == 0 else 1)
