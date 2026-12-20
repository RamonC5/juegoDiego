extends "res://tools/tests/test_forest_route.gd"
## Recorre las tres escenas reales de Cumbres con toques inyectados. Se
## desactiva el contacto enemigo para aislar las colisiones de las dos rutas.

const RUN_UP := [1373.0, 8735.0, 25218.0]
const BOARD_AT := [0.0, 8812.0, 25334.0]
const LAND := [Rect2(1975, 448, 215, 30), Rect2(9530, 516, 212, 43), Rect2(26304, 360, 305, 32)]
var _profile := "user://ice-bank-%d" % Time.get_ticks_usec()
var _launches := 0
var _launch_speed := 0.0


func _run() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	for number in range(1, 4):
		main = load("res://game/boot/campaign/world_04/level_%02d.tscn" % number).instantiate()
		main.collection_progress = CollectionProgress.new(_profile)
		root.add_child(main)
		current_scene = main
		stage = main.stage
		hero = main.player
		hero.collision_mask = 1
		hero.foot_sensor.collision_mask = 0
		for enemy in stage.enemies:
			enemy.set_physics_process(false)
			enemy.collision_layer = 0
			enemy._contact.monitoring = false
		await step(6)
		var run := stage.get_node("IcePeaksRuns") as IcePeaksRuns
		if not check(run.bank != null and stage.checkpoint_positions().size() == 2
				and run.snow_bays.size() == 4 and stage.level_keys.size() == 3,
				"4-%d conserva dos faroles, cuatro zonas de nieve y tres llaves" % number):
			quit(1)
			return
		run.bank.launched.connect(_on_launch)
		await _try_route(run, number, true, &"timed", false)
		await _try_route(run, number, false, &"timed", true)
		await _try_route(run, number, true, &"none", false)
		await _try_route(run, number, true, &"early", false)
		main.queue_free()
		paused = false
		await step(4)
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(_profile + suffix)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("CURVAS DE CUMBRES: %d comprobaciones, %d fallos." % [checks, failures])
	quit(0 if failures == 0 else 1)


func _on_launch(impulse: Vector2) -> void:
	_launches += 1
	_launch_speed = impulse.x


func _try_route(run: IcePeaksRuns, number: int, auto_run: bool, attempt: StringName, left_handed: bool) -> void:
	var index := number - 1
	var land: Rect2 = LAND[index]
	var speed_up := 0.0
	_launches = 0
	_launch_speed = 0.0
	hero.respawn(Vector2(RUN_UP[index], 600.0))
	main.settings.left_handed = left_handed
	main.settings.classic_touch = true
	main.settings.legacy_touch_zones = true
	main.settings.show_touch = true
	main.settings.gesture_scale = 1.0
	main.touch.refresh()
	hero.controls.automatic_run = auto_run
	hero.controls.full_jump = false
	await step(6)
	var thumb := Vector2(335 if left_handed else 945, 350)
	var tap := Vector2(945 if left_handed else 335, 350)
	var drag_end := thumb + Vector2(104.0 if auto_run else 60.0, 0)
	_drag(thumb, drag_end)
	var entered := number == 1
	var jumped := false
	var bank_contact := false
	var upright := false
	var upper := false
	var arrived_below := false
	var warnings := 0
	for frame in range(480):
		if attempt != &"none" and not entered and hero.position.x >= BOARD_AT[index]:
			entered = true
			_tap(tap)
		var takeoff_x := run.bank.profile[-1].x - 30.0 if attempt == &"timed" else run.bank.lip_x - 52.0
		if attempt != &"none" and not jumped and hero.position.x >= run.bank.position.x + takeoff_x:
			jumped = true
			_tap(tap)
		await step(1)
		var local := run.bank.to_local(hero.global_position)
		var on_bank := hero.is_on_floor() and local.x >= 40.0 and local.x < run.bank.profile[-1].x 			and absf(local.y - run.bank.surface_y(local.x)) <= 6.0
		if on_bank:
			bank_contact = true
			speed_up = maxf(speed_up, hero.velocity.x)
			upright = upright or (run.sliding and hero.sprite.animation == &"idle" and not hero.crouching)
		if hero.is_on_floor() and hero.position.x >= land.position.x - 15.0 				and hero.position.x < land.end.x and absf(hero.position.y - land.position.y) <= 5.0:
			upper = true
		if hero.position.x > land.end.x + 82.0 and hero.is_on_floor() and absf(hero.position.y - 600.0) < 3.0:
			arrived_below = true
			break
		if hero.dead:
			break
		if frame == 8:
			_touch(7, drag_end, false)
			paused = true
			var before := hero.position
			await step(5)
			warnings += int(hero.position != before)
			paused = false
			_drag(thumb, drag_end)
	_touch(7, drag_end, false)
	if attempt == &"timed":
		check(bank_contact and upright and warnings == 0, "4-%d llega erguido al peralte y pausa sin desplazamiento · carrera %s" % [number, auto_run])
		check(_launches == 1 and _launch_speed >= run.bank.takeoff.x and upper,
			"4-%d un toque en el borde convierte el impulso en aterrizaje alto · carrera %s" % [number, auto_run])
		if number == 3 and auto_run:
			check(speed_up > hero.tuning.run_speed * 1.10,
				"4-3 la bajada aporta velocidad física por encima de la pista llana")
		if auto_run:
			var prizes := 0
			for prize in stage.collectibles:
				if prize.get_meta(&"route_pickup", "") == "derrape en la curva" and prize.taken:
					prizes += 1
			check(prizes >= 1, "4-%d la ruta alta entrega un copo de su colección real" % number)
	else:
		var message := "al saltar pronto" if attempt == &"early" else "sin salto"
		check(_launches == 0 and not upper, "4-%d %s no hay impulso automático ni atajo" % [number, message])
	check(arrived_below and not hero.dead and not stage.exit_door.is_open,
		"4-%d ambas rutas desembocan en el suelo sin muerte ni apertura de la salida" % number)


func _drag(from: Vector2, to: Vector2) -> void:
	_touch(7, from, true)
	var drag := InputEventScreenDrag.new()
	drag.index = 7
	drag.position = to
	root.push_input(drag, true)


func _tap(at: Vector2) -> void:
	_touch(8, at, true)
	_touch(8, at, false)


func _touch(index: int, at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = at
	event.pressed = down
	root.push_input(event, true)
