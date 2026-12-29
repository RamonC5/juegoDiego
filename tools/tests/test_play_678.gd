extends "res://tools/tests/test_forest_route.gd"
## Piloto con controles públicos. Nunca cambia una posición ni una vida.
const KEYS := {"left":"move_left", "right":"move_right", "down":"crouch", "jump":"jump", "action":"grab_throw"}
var keyboard := false
var held := {}
var boss: Node
var scratch := "user://rescates-%d" % Time.get_ticks_usec()
var progress := LevelProgress.new(scratch)
var shots := 0
var wins := 0
var previous := ""
var last_tap := 0
var _volcan_landing_goal := NAN


func _run() -> void:
	if "--capture-play" in OS.get_cmdline_user_args():
		root.add_child(preload("res://tools/tests/record_guardians.gd").new())
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	keyboard = "--keys" in OS.get_cmdline_user_args()
	progress.record_completion("world_05_boss", {})
	for w in range(6, 9):
		await load_arena(w)
		var hp := hero.health
		for i in 4200:
			if stage.completed or hero.dead:
				break
			await drive(w)
		check(stage.completed and wins == 1, "%d · victoria única tras %.2f s" % [w, stage.seconds])
		check(hero.health == hp and hero.held_object == null, "Conserva las vidas y manos vacías")
		check(shots == (2 if w == 8 else 1), "Lanzamientos reales %d" % shots)
		check(progress.is_completed("world_%02d_boss" % w), "Perfil actualizado")
		await unload_arena()
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("RESCATES: %d comprobaciones, %d fallos" % [checks, failures])
	quit(int(failures > 0))


func load_arena(w: int) -> void:
	var id := "world_%02d" % w
	for n in range(1, 4):
		progress.record_completion("%s_level_%02d" % [id, n], {})
	var path := ForestAdventureCatalog.scene_for(id + "_boss", progress, true)
	check(not path.is_empty(), "Catálogo " + id)
	main = (load(path) as PackedScene).instantiate()
	main.collection_progress = CollectionProgress.new(scratch + ".collection")
	root.add_child(main)
	main.progress = progress
	main.settings.show_touch = true
	main.settings.classic_touch = false
	main.settings.menu_reduced_motion = keyboard
	main.touch.refresh()
	stage = main.stage
	hero = main.player
	boss = stage.boss
	wins = 0
	shots = 0
	last_tap = 0
	_volcan_landing_goal = NAN
	previous = ""
	boss.defeated.connect(func(): wins += 1)
	for item in stage.pine_stations + stage.object_stations:
		item.thrown.connect(func(): shots += 1)
	await step(5)


func unload_arena() -> void:
	for key in held.keys():
		press(key, false)
	main.queue_free()
	paused = false
	await step(5)


func press(key: String, on: bool) -> void:
	if held.get(key, false) == on:
		return
	held[key] = on
	if keyboard:
		var action := InputEventKey.new()
		action.physical_keycode = main.settings._key_codes(KEYS[key])[0]
		action.pressed = on
		Input.parse_input_event(action)
		Input.flush_buffered_events()
	else:
		var touch := InputEventScreenTouch.new()
		touch.index = KEYS.keys().find(key)
		touch.position = main.touch.control_rect(key).get_center()
		touch.pressed = on
		root.push_input(touch, true)


func drive(world: int) -> void:
	var p := hero.position
	var goal := p.x
	var jump := false
	var down := false
	var act := false
	var event := "%d:%s:%d" % [boss.phase, boss.task, boss.state]
	if previous != event:
		print(event, " ", p, " HP ", hero.health)
		previous = event
	if boss.state == CampaignBoss.State.OPEN:
		if hero.held_object == null:
			goal = 768
			act = absf(p.x - goal) < 20 and hero.is_on_floor()
		else:
			goal = 840
			act = p.x > 811 and hero.facing > 0 and hero.is_on_floor()
	elif boss.state in [CampaignBoss.State.ATTACK, CampaignBoss.State.WARNING]:
		match boss.task:
			"strike", "dive", "retry":
				goal = 308 if boss.focal_x < 212 else 132
				if world == 7 and boss.task == "retry" and boss.focal_x > 500:
					# La recepción ya es una isla real. Basta apartarse de
					# la marca hacia suelo seguro, no volver al primer borde.
					goal = clampf(boss.focal_x + 155.0, 758.0, 1170.0) if boss.focal_x < 990.0 else boss.focal_x - 153.0
			"wave":
				if world == 7:
					if boss.caught:
						goal = 654
					elif not boss.lift_started:
						goal = 314
						jump = absf(p.x - goal) < 25 and hero.is_on_floor()
					elif p.y > 362 and not boss.passed and p.x < 390:
						goal = 322
					else:
						goal = 657
						act = boss.second and p.y < 270 and absf(p.x - 653) < 50
				else:
					goal = 280
					if boss.state == CampaignBoss.State.ATTACK:
						var distance: float = boss.traveling_x - p.x
						jump = distance > -128 and distance < 144
			"shield", "weight":
				goal = 381
				jump = p.y > 520 or not hero.is_on_floor()
			"bait":
				goal = 584
				jump = p.x < 665 and (p.y > 520 or not hero.is_on_floor())
			"tail":
				goal = 384
			"latch":
				goal = 236
				jump = boss.elapsed > 0.1
			"steam":
				down = true
			"corridor":
				jump = true
				goal = 666
			"return":
				goal = 508
			"pillars":
				goal = [827, 384, 546][boss.closed]
			"cool":
				goal = boss.VENTS[boss.closed]
			"lever":
				goal = 878
				act = p.x > 850
	if world == 8:
		# Los cauces de Calderón son huecos físicos. Saltos cortos desde
		# cada banco, también al regresar por debajo de la pasarela.
		# Antes de encadenar un segundo barranco, frenar sobre su isla.
		# El mismo punto de aterrizaje sirve a 30 y 60 imágenes/s.
		if not is_nan(_volcan_landing_goal):
			if hero.is_on_floor() and p.y>590.0:
				_volcan_landing_goal=NAN
			else:
				goal = _volcan_landing_goal
		if is_nan(_volcan_landing_goal) and not down and not jump and absf(goal-p.x)>20.0 and hero.is_on_floor() and p.y>590.0:
			var travel := signf(goal-p.x)
			for shore: Rect2 in stage.DEFINITION.ground_sections + stage.DEFINITION.raised_platforms:
				if absf(p.y-shore.position.y) > 4.0 or p.x < shore.position.x-8.0 or p.x > shore.end.x+8.0:
					continue
				var edge := shore.end.x if travel > 0.0 else shore.position.x
				if (goal-edge)*travel <= 10.0 or (edge-p.x)*travel >= 42.0:
					continue
				jump = true
				var distance := INF
				for bank: Rect2 in stage.DEFINITION.ground_sections:
					var entry := bank.position.x if travel>0.0 else bank.end.x
					var span := (entry-edge)*travel
					if span>0.0 and span<distance:
						distance=span
						_volcan_landing_goal=clampf(goal,bank.position.x+28.0,bank.end.x-28.0)
				if not is_nan(_volcan_landing_goal):
					goal=_volcan_landing_goal
				break
	# El piloto usa la misma pulsación de salto al acercarse a un
	# precipicio real; no intenta atravesarlo caminando en suelo inexistente.
	if world == 7 and hero.is_on_floor() and absf(goal - p.x) > 24.0:
		var direction := signf(goal - p.x)
		for ground: Rect2 in stage.DEFINITION.ground_sections:
			if p.x >= ground.position.x - 4.0 and p.x <= ground.end.x + 4.0 and absf(p.y - ground.position.y) < 5.0:
				var edge := ground.end.x if direction > 0 else ground.position.x
				if (edge - p.x) * direction < 58.0 and (goal - edge) * direction > 26.0:
					jump = true
	var diff := goal - p.x
	var brake := minf(21.0, absf(hero.velocity.x) * 0.065)
	var axis := signf(diff) if absf(diff) > brake + 4 else 0.0
	if world == 8 and not is_nan(_volcan_landing_goal) and not hero.is_on_floor():
		# La frenada aérea exige anticipación respecto a la de suelo.
		# Contramarcha física (no corrección de posiciones) para aterrizar
		# en el centro del apoyo antes de decidir el salto siguiente.
		var stopping := hero.velocity.x * absf(hero.velocity.x) / (2.0 * hero.tuning.air_acceleration * 1.15)
		var residual := diff - stopping
		axis = signf(residual) if absf(residual)>7.0 else 0.0
	for key in ["down", "left", "right"]:
		if held.get(key, false) and not (key == "down" and down or key == "left" and axis < 0 or key == "right" and axis > 0):
			press(key, false)
	press("left", axis < 0)
	press("right", axis > 0)
	press("down", down)
	press("jump", jump)
	act = act and last_tap <= 0
	press("action", act)
	last_tap = 24 if act else last_tap - 1
	await step(1)
