extends "res://tools/tests/test_forest_route.gd"
## Recorrido público: entra en el mar caminando y ataca con el botón Saltar,
## nunca mueve cuerpos, fuerza estados del rival ni invoca el receptor de daño.
const SCENE := preload("res://game/boot/coral_boss.tscn")
const CHILD := preload("res://game/features/bosses/corazan_infantil.gd")
const S := CorazanBoss.State
const ADVENTURE := preload("res://game/features/bosses/guardian_adventure.gd")
var arena: CoralBossStage
var rival: CHILD
var rate := 60
var capture_dir := ""
var seen: Dictionary = {}
var victories := 0
var rows: Array[Dictionary] = []
var thumbs := false
var move_point := Vector2.ZERO
var move_origin := Vector2.ZERO

func _run() -> void:
	if OS.has_environment("CORAZAN_RATE"): rate = int(OS.get_environment("CORAZAN_RATE"))
	if OS.has_environment("CORAZAN_COMPACT"): root.size = Vector2i(640,360)
	for arg in OS.get_cmdline_user_args():
		if arg == "--dos-pulgares": thumbs = true
		if arg.begins_with("--hz="): rate = clampi(int(arg.substr(5)),30,60)
		if arg.begins_with("--capturas="): capture_dir = arg.substr(11)
	if not capture_dir.is_empty() and "--manual-render" in OS.get_cmdline_user_args():
		RenderingServer.render_loop_enabled = false
	Engine.physics_ticks_per_second = rate
	if not capture_dir.is_empty(): DirAccess.make_dir_recursive_absolute(capture_dir)
	root.content_scale_size = Vector2i(1280,720)
	for tier in [1,2,3]:
		await _fight(tier)
	print("CORAZÁN INFANTIL V2 / ",rate," Hz: ",checks," comprobaciones, ",failures," fallos. ", JSON.stringify(rows))
	quit(0 if failures == 0 else 1)

func _fight(tier: int) -> void:
	var profile := "user://coral-iv2-%d-%d-%d" % [OS.get_process_id(), rate, tier]
	ADVENTURE.request(self,"world_02",tier)
	main = SCENE.instantiate()
	main.collection_progress = CollectionProgress.new(profile + "-coleccion")
	root.add_child(main)
	current_scene = main
	main.progress = LevelProgress.new(profile + "-partida")
	stage = main.stage
	arena = stage
	hero = main.player
	rival = arena.boss
	victories = 0
	rival.defeated.connect(func(): victories += 1)
	main.settings.menu_reduced_motion = tier == 2
	main.settings.left_handed = tier == 2
	main.settings.show_touch = true
	main.settings.classic_touch = true
	main.settings.legacy_touch_zones = false
	main.touch.refresh()
	await step(4)
	check(rival.health == 2+tier and rival.maximum_health == rival.health,"Vida inicial de aventura %d" % tier)
	check(rival.warning_seconds >= [1.8,1.5,1.2][tier-1]-0.001 and rival.opening_time() >= [4,3.5,3][tier-1]-0.001,
		"Aviso y abertura suficientes")
	check(rival.state == S.INTRO and hero.is_on_floor() and hero.health == hero.maximum_health,"Arranque seguro antes de la amenaza")
	check(arena.dive_waters.has(arena.pool) and arena.pool.surface_landings.size() == 4 and arena.pine_stations.size() == 2 and arena.pool.allow_items,
		"Cuatro salidas, esquiva libre y dos puestos básicos renovables")
	if thumbs:
		move_origin = Vector2(940.0 if main.settings.left_handed else 320.0,430.0)
		_move_touch(move_origin,true)
	var prev_hp := rival.health
	var chips := 0
	var warning := -1.0
	var warned := 0
	var open := 0
	var attacks := 0
	var last := rival.state
	var started := arena.seconds
	var wet := false
	var previous_serial := -1
	var control := &""
	for frame in range(rate*150):
		if rival.state != last:
			if rival.state in [S.CLAW_WARNING,S.BELL_WARNING]:
				warning = arena.seconds
			if rival.state in [S.CLAW,S.WAVE]:
				attacks += 1
				if last in [S.CLAW_WARNING,S.BELL_WARNING] and arena.seconds-warning+2.0/rate>=rival.warning_seconds:
					warned += 1
			if rival.state == S.OPEN:
				open += 1
				check(rival.caught_on_reef,"Contacto real de la pinza con el colisionador del arrecife")
			if OS.has_environment("CORAL_TRACE"): print("TRACE ",frame/float(rate)," ", S.keys()[rival.state], " hp",rival.health, " playa ",hero.position, " pe ",rival.pearl_position())
			last = rival.state
		if hero.dead or arena.completed: break
		if hero.swim_water != arena.pool:
			var x := 1.0 if hero.position.x < 380.0 else -1.0 if hero.position.x > 404.0 else 0.0
			if thumbs: _drag_axis(Vector2(x,0))
			else: hero.controls.set_virtual_axis(x)
		else:
			wet = true
			hero.controls.set_virtual_axis(0)
			# Espera por encima del cauce y nada contra la concha al abrirse.
			var goal := Vector2(411 if rival._reef_left else 1056,494)
			var aim: Vector2 = rival.pearl_position()-hero._swim_combat_shoulder()
			var paddle := rival.state == S.OPEN
			if paddle:
				goal = rival.pearl_position()+Vector2(12,56)
			var diff := goal-hero.position
			var axis := (diff/26.0).limit_length()
			if paddle and aim.length() < 92.0 and hero._swim_combat_depth_ok(arena.pool,true):
				if aim.length() < 0.1: aim = Vector2.LEFT
				axis = aim.normalized()
				if hero.swim_combat_phase == DiegoPlayer.SwimCombatPhase.IDLE and hero.swim_combat_cooldown <= 0.0:
					control = &"jump"
					_tap_jump()
			if thumbs: _drag_axis(axis)
			else: hero.controls.set_virtual_swim_direction(axis)
		if not capture_dir.is_empty() and rival.elapsed > 0.31:
			var face := ""
			match rival.state:
				S.CLAW_WARNING: face = "aviso"
				S.CLAW: face = "carga"
				S.OPEN: face = "perla"
				S.HURT: face = "golpe"
				S.RELEASE: face = "victoria"
			if face != "": await _capture_once(tier,face)
		await step(1)
		if rival.health != prev_hp:
			check(prev_hp-rival.health==1 and hero.swim_combat_serial!=previous_serial and control == &"jump" and wet,
				"Una sola muesca por brazada física y pulsación en aventura %d" % tier)
			previous_serial = hero.swim_combat_serial
			prev_hp = rival.health
			chips += 1
			if main._boss_label.has_method("filled_segments"):
				check(main._boss_label.filled_segments()==rival.health and main._boss_label.segment_count()==rival.maximum_health,"Segmentos del HUD = vida tras impacto")
	if thumbs:
		_move_touch(move_point,false)
		check(wet and previous_serial>0,"Mismo dedo pasa de tierra a nado; otro pulsa Salto en modo espejo %s" % main.settings.left_handed)
	var duration := arena.seconds-started
	check(wet and open>=tier+2 and attacks>=open and warned==attacks,"Pinzas/olas siempre anticipadas y un arrecife por golpe")
	check(stage.completed and victories==1 and chips==tier+2 and hero.health>0,"Victoria jugada en aventura %s" % tier)
	var recovered := LevelProgress.new(profile + "-partida")
	check(recovered.is_completed("world_02_boss") and hero.celebrating and main._next_level_button.visible,
		"Victoria registrada en el ID histórico; rescate continua sin repetir Costa")
	rows.append({"aventura":tier,"segundos":snappedf(duration,0.01),"golpes":chips,"avisos":warned,"corazones":hero.health,"estado":S.keys()[rival.state]})
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	main.queue_free()
	await step(3)

func _tap_jump() -> void:
	var at: Vector2 = main.touch.control_rect(&"jump").get_center()
	for down in [true,false]:
		var event := InputEventScreenTouch.new()
		event.index = 4
		event.position = at
		event.pressed = down
		root.push_input(event,true)

func _capture_once(tier: int, state_name: String) -> void:
	var stem := "corazan-%d-%s-%dx%d" % [tier,state_name,root.size.x,root.size.y]
	if seen.has(stem): return
	seen[stem] = true
	if "--manual-render" in OS.get_cmdline_user_args():
		await process_frame
		RenderingServer.force_draw()
	else:
		await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	check(image != null and not image.is_empty() and image.save_webp(capture_dir.path_join(stem+".webp"),true)==OK,"Captura real "+stem)


func _move_touch(at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = 3
	event.position = at
	event.pressed = down
	move_point = at
	root.push_input(event,true)

func _drag_axis(axis: Vector2) -> void:
	if not main.touch._pointers.has(3): return
	var pointer: Dictionary = main.touch._pointers[3]
	var r: float = main.touch._dead_zone + pow(axis.length(),1.0/main.touch.SWIM_RESPONSE)*(main.touch._travel-main.touch._dead_zone)
	var point := Vector2(pointer.origin)+axis.normalized()*r
	var event := InputEventScreenDrag.new()
	event.index = 3
	event.position = point
	event.relative = point - move_point
	move_point = point
	root.push_input(event,true)
