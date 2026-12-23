extends "res://tools/tests/test_ruins_camera_controls.gd"
## Segunda pasada UX: aproximación y descenso desde la geometría real.
## Aísla combate como la suite de cámara; nunca activa llaves o óptica por código.
## Matriz de los tres lienzos, entrada teclado/gestos normales y espejo.
## Solo los bancos iniciales se preparan por la recuperación de ForestStage.

func _ruins_hint_text() -> String:
	var guide := game.find_child("PistaRuinas", true, false) as Label
	return guide.text if is_instance_valid(guide) and guide.visible else ""


func _pause_guide(expected: Array[String], label: String, capture := "") -> void:
	var before_at := hero.position
	_key(&"pause", true)
	await _ticks(1)
	_key(&"pause", false)
	await _ticks(5)
	var guide := game.find_child("PistaRuinas", true, false) as Label
	var words := _ruins_hint_text()
	var good := paused and is_instance_valid(guide) and not words.is_empty()
	for word in expected:
		good = good and words.to_lower().contains(word.to_lower())
	var usable: bool = good and root.get_visible_rect().encloses(guide.get_global_rect()) and root.get_visible_rect().encloses(game._resume_button.get_global_rect()) and game._resume_button.size.y >= 48.0
	if good:
		usable = usable and words.length() <= 150 and guide.get_theme_font_size("font_size") >= 17
	_check(good and usable, "%s: pista breve visible al pausar, Continuar entero (%s)" % [label,words])
	if not capture.is_empty():
		await _capture(capture)
	var stopped := _camera_snapshot()
	var at := hero.position
	await _ticks(12)
	_check(paused and hero.position == before_at and hero.position == at and _camera_snapshot() == stopped,
		"%s: consultar pista no mueve ni encuadra Diego" % label)
	_key(&"pause",true)
	await _ticks(1)
	_key(&"pause",false)
	await _ticks(4)
	_check(not paused,"reanuda después de leer pista")
	if paused:
		paused = false


func _landing_readable(room: Node2D, edge: Vector2, support: Rect2, label: String) -> void:
	var on_edge := await _walk(_world(room,edge).x,14.0)
	var on_ground := absf(hero.position.y-edge.y) <= 6.0 and hero.is_on_floor()
	var next_support := Vector2(support.get_center().x,support.position.y)
	var at := _screen(_world(room,next_support))
	var touches := false
	if pad.visible and game.settings.show_touch:
		touches = pad.control_rect(&"jump").has_point(at) or pad.control_rect(&"action").has_point(at)
	var top_visible := _visible(_world(room,next_support))
	print("APOYO ",_tag," ",label," pie=",hero.position," siguiente=",at," cámara=",game._camera.get_screen_center_position()," controles=",touches)
	_check(on_edge and on_ground and top_visible and not touches and _hero_visible(),
		"%s: próximo peldaño descendente visible antes de dejar apoyo, no bajo botones (%s)" % [label,at])
	await _capture(label)
	# Dejar el apoyo con los mismos mandos, no acomodar el cuerpo al
	# siguiente peldaño desde el test. Tiene que aterrizar en su cara.
	var hearts := hero.health
	var goal := Vector2(maxf(next_support.x, edge.x + 65.0), next_support.y)
	var on_next := await _walk(_world(room,goal).x,18.0)
	# La referencia es la plataforma, no un punto exacto del tablero.
	# La zona muerta analógica deja a veces 12,5px hasta el centro.
	var actual := room.to_local(hero.global_position)
	_check(on_next and actual.x >= support.position.x + 12.0 and actual.x <= support.end.x - 12.0
		and absf(actual.y - next_support.y) < 6.0 and hero.is_on_floor()
		and hero.health == hearts and not hero.dead,
		"%s: cae físicamente sobre el apoyo anunciado sin daño" % label)


func _short_turn(station: SunRuinsStation) -> void:
	var control := _world(station,station.control_points()[0])
	if not _check(await _walk(control.x),"llega al primer pedal para ensayar un gesto corto"):
		return
	var before := station.orientation_index
	_crouch(true)
	await _ticks(5)
	_crouch(false)
	await _ticks(4)
	_check(station.orientation_index == before and not station.is_open and hero.is_on_floor(),
		"un gesto demasiado corto no gira ni gasta progreso; se puede consultar pista")
	await _pause_guide(["agáchate","suelta"],"después del intento corto")


func _sand_clues(room: Node2D) -> void:
	var niche: Rect2 = room.get("niche_rect")
	var landing := _world(room, Vector2(niche.get_center().x,niche.position.y))
	if not _check(await _land_on(landing,34.0) and await _walk(landing.x),"llega al nicho real antes de leer la sombra"):
		return
	await _turn(func(): return room.get("selected_route"))
	await _ticks(12)
	if bool(room.call("is_blocked", int(room.get("selected_route")))):
		await _pause_guide(["arena","haz","reflector libre"],"después de elegir espejo tapado")
	else:
		await _pause_guide(["agáchate","suelta"],"orientación desde nicho")
	var warned := false
	for i in 420:
		await _ticks(1)
		if float(room.get("warning_remaining")) > 0.6:
			warned = true
			break
	if _check(warned,"el derrame se anuncia físicamente mientras observa desde nicho"):
		await _pause_guide(["sombra","arena"],"durante aviso real","3-2-pausa-aviso")


func _weight_clues(room: Node2D) -> void:
	var controls: Array[Vector2] = room.call("control_points")
	# Se deja deliberadamente sin orientar el espejo superior. No se
	# escribe su índice; el niño puede descubrir que la luz no llega.
	if not _check(await _walk(_world(room,controls[0]).x) and await _turn(func():return room.call("orientation",0))
		and await _walk(_world(room,controls[2]).x),"llega al peso con un reflector todavía sin orientar"):
		return
	await _pause_guide(["contrapeso","mantén"],"antes de elevar lente")
	_crouch(true)
	for i in 190:
		await _ticks(1)
		if float(room.get("lift_fraction")) >= 0.98:
			break
	_check(float(room.get("lift_fraction")) >= 0.98 and not bool(room.get("locked")),"lente elevada sin fijar por luz incompleta")
	await _pause_guide(["figura","oscura","espejo"],"contrapeso a altura sin doble luz","3-3-pausa-peso-fallido")
	_crouch(false)
	await _ticks(12)


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capturas="):
			_captures = arg.trim_prefix("--capturas=")
	if not _captures.is_empty():
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_captures))
	var scratch := "user://ruins-v2-readability-%d" % Time.get_ticks_usec()
	var progress := LevelProgress.new(scratch)
	var orphan_start := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var only_size := int(OS.get_environment("RUINS_V2_HEIGHT"))
	var only_phase := int(OS.get_environment("RUINS_V2_PHASE"))
	var only_mode := OS.get_environment("RUINS_V2_MODE")
	for size: Vector2i in [Vector2i(1280,720),Vector2i(1200,540),Vector2i(640,360)]:
		if only_size > 0 and size.y != only_size:
			continue
		root.size = size
		root.content_scale_size = size
		for mode: String in ["normal","espejo","teclado"]:
			if not only_mode.is_empty() and mode != only_mode:
				continue
			keyboard = mode == "teclado"
			for phase in [1,2,3]:
				if only_phase > 0 and phase != only_phase:
					continue
				_tag = "3-%d %dx%d %s" % [phase,size.x,size.y,mode]
				_take_capture = mode == "normal" and not keyboard
				game = (load(ForestAdventureCatalog.scene_for("world_03_level_%02d" % phase,progress)) as PackedScene).instantiate()
				game.collection_progress = CollectionProgress.new(scratch + "-%d-%d-%s.collection" % [phase,size.y,mode])
				root.add_child(game)
				current_scene = game
				stage = game.stage
				hero = stage.player
				pad = game.touch
				game.settings.classic_touch = true
				game.settings.legacy_touch_zones = false
				game.settings.left_handed = mode == "espejo"
				game.settings.show_touch = true
				game.settings.menu_reduced_motion = mode == "espejo"
				game.settings.full_jump = true
				game._apply_settings()
				pad.refresh()
				hero.collision_mask = 1
				hero.foot_sensor.collision_mask = 0
				for e in stage.enemies:
					e.set_physics_process(false)
					e.collision_layer = 0
					e._contact.monitoring = false
				await _ticks(8)
				if phase == 1:
					var station := stage.get_node("SunRuinsStation") as SunRuinsStation
					await _place(_world(station,station.control_points()[0] - Vector2(92,0)))
					await _pause_guide(["agáchate","suelta","figura"],"primera puerta","3-1-pausa-pista")
					await _short_turn(station)
					await _first()
				else:
					var room: Node2D = stage.get_meta(&"ruins_sand_decision" if phase == 2 else &"ruins_weight_ascent")
					await _place(_world(room,Vector2(-32,600)))
					if phase == 2:
						await _pause_guide(["nicho","sombra"],"aproximación central","3-2-pausa-pista")
						await _sand_clues(room)
						await _sand()
					else:
						await _pause_guide(["espejos","contrapeso"],"aproximación doble luz","3-3-pausa-pista")
						await _weight_clues(room)
						await _weight()
					if int(room.get("passage")) == 1 and not hero.dead:
						await _landing_readable(room,Vector2(658,378),Rect2(641,452,137,30),"3-%d-borde-descenso" % phase)
						await _landing_readable(room,Vector2(759,452),Rect2(740,526,130,30),"3-%d-segundo-peldaño" % phase)
						await _pause_guide(["paso","peldaños"],"salida ya abierta")
					else:
						_check(false,"no se alcanzó la galería para observar el descenso")
				_stop_input()
				await _ticks(5)
				_check(game._camera.zoom == Vector2.ONE * PREVIEW.scale_for_height(size.y),"zoom no pulsa al consultar ayuda")
				game.process_mode = Node.PROCESS_MODE_DISABLED
				_stop_positional_audio(game)
				await CLEANUP.flush(self)
				current_scene = null
				game.queue_free()
				await physics_frame
				await physics_frame
	for phase in [1,2,3]:
		for height in [720,540,360]:
			for mode in ["normal","espejo","teclado"]:
				for suffix in [".collection",".collection.bak",".collection.tmp"]:
					var path: String = scratch + "-%d-%d-%s" % [phase,height,mode] + suffix
					if FileAccess.file_exists(path):
						DirAccess.remove_absolute(path)
	await CLEANUP.flush(self)
	_check(int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) <= orphan_start,"sin huérfanos")
	print("RUINAS UX V2: %d comprobaciones, %d fallos" % [checks,failures])
	quit(0 if failures == 0 else 1)
