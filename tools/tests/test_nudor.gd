extends "res://tools/tests/test_forest_route.gd"
## Contratos, ciclo completo y lanzamientos reales desde la mano de Diego.

var arena: ForestBossStage
var boss: NudorBoss
var wins: int = 0
var rate := 60
var compact := false
var negative := false
var capture_dir := ""


func ticks(seconds: float) -> int:
	return maxi(1, roundi(seconds * rate))


func _layout_play() -> void:
	root.size = Vector2i(640, 360) if compact else Vector2i(1280,720)
	root.content_scale_size = Vector2i(1280,720)


func _touch_direction(key: StringName, pressing: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.position = main.touch.control_rect(key).get_center()
	event.index = 7
	event.pressed = pressing
	root.push_input(event, true)


func _capture(name: String) -> void:
	if capture_dir.is_empty() or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(capture_dir.path_join(name + ".png"))


func pulse(action: StringName, after: int = 30) -> void:
	hero.controls.set_virtual_action(action, true)
	await step(1)
	hero.controls.set_virtual_action(action, false)
	await step(maxi(1, roundi(after * rate / 60.0)))


func wait_state(target: NudorBoss.State, maximum: int = 1100, after_cycle: int = -1) -> bool:
	for frame in maximum:
		if boss.state == target and boss.cycles > after_cycle:
			return true
		await step(1)
	return false


func _run() -> void:
	var requested := OS.get_environment("NUDOR_RATE")
	if not requested.is_empty():
		Engine.physics_ticks_per_second = int(requested)
	rate = Engine.physics_ticks_per_second
	compact = OS.has_environment("NUDOR_COMPACT")
	negative = OS.has_environment("NUDOR_NEGATIVE")
	capture_dir = OS.get_environment("NUDOR_CAPTURE_DIR")
	if not capture_dir.is_empty():
		DirAccess.make_dir_recursive_absolute(capture_dir)
	if "--capture-play" in OS.get_cmdline_user_args():
		root.add_child(preload("res://tools/tests/record_guardians.gd").new())
	var storage: String = "user://nudor-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	var progress := LevelProgress.new(storage + ".json")
	check(not ForestAdventureCatalog.scene_for("world_01_boss", progress).is_empty(), "Nudor disponible con perfil nuevo")
	progress.record_completion("world_01_level_03", {})
	check(progress.is_completed("world_01_level_03") and not progress.is_completed("world_01_level_01")
		and not progress.is_completed("world_01_boss"), "Tener acceso no inventa victorias en el perfil")
	progress.record_completion("world_01_level_01", {})
	progress.record_completion("world_01_level_02", {})
	progress = LevelProgress.new(storage + ".json")
	check(not ForestAdventureCatalog.scene_for("world_01_boss", progress).is_empty(), "El guardado v1 conserva el acceso al encuentro")
	check(ForestAdventureCatalog.next_after("world_01_level_02", progress).ends_with("forest_level_03.tscn"), "Continuar desde 1-2 abre 1-3")
	check(ForestAdventureCatalog.next_after("world_01_level_03", progress).ends_with("forest_boss.tscn"), "Continuar desde 1-3 abre Nudor")
	var menu := ForestAdventureMenu.new()
	menu.progress = progress
	root.add_child(menu)
	for view in [Vector2i(1280, 720), Vector2i(960, 540), Vector2i(1024, 768)]:
		root.size = view
		root.content_scale_size = view
		await step(4)
		check(menu.level_buttons.size() == 4 and menu.level_buttons[3].has_focus(), "Selector con cuatro destinos y foco en Nudor %s" % view)
		check(menu._panel.get_global_rect().end.y <= view.y and menu._panel.position.y >= 0, "Selector y salida dentro de pantalla %s" % view)
	menu.queue_free()
	_layout_play()
	await step(2)
	main = load("res://game/boot/forest_boss.tscn").instantiate()
	main.collection_progress = CollectionProgress.new(storage + ".collection")
	root.add_child(main)
	main.progress = progress
	stage = main.stage
	arena = stage as ForestBossStage
	hero = main.player
	boss = arena.boss
	main.settings.classic_touch = false
	main.settings.legacy_touch_zones = false
	main.settings.left_handed = compact
	main.settings.show_touch = true
	main.touch.refresh()
	boss.defeated.connect(func(): wins += 1)
	await step(10)
	check(arena.checkpoint_positions().is_empty() and arena.level_keys.is_empty(), "El claro no añade un cuarto farol ni otras tres llaves")
	check(arena.pine_stations.size() == 2 and not main._keys_card.visible, "Dos fuentes renovables y HUD de jefe")
	check(not boss.has_method("receive_stomp"), "Nudor no admite daño por pisotón")
	for view in [Vector2i(1280, 720), Vector2i(960, 540), Vector2i(1024, 768)]:
		root.size = view
		root.content_scale_size = view
		await step(3)
		check(main._boss_label.get_global_rect().end.x <= view.x and main._boss_label.size.x >= 160, "HUD del jefe dentro de pantalla %s" % view)
	_layout_play()
	await step(3)
	await _capture("01-entrada")
	var clock: float = boss.state_seconds
	paused = true
	await step(30)
	check(is_equal_approx(clock, boss.state_seconds), "Pausa congela el reloj del ataque")
	paused = false
	for pine in arena.pine_stations:
		pine.global_position = Vector2(-500, 900)
	await step(10)
	check(arena.pine_stations[0].state == ThrowableObject.State.FREE and arena.pine_stations[1].state == ThrowableObject.State.FREE, "Ambas piñas perdidas vuelven al claro")
	check(await wait_state(NudorBoss.State.SWEEP_WARNING) and boss.cycles == 0, "Primera acción anunciada")
	hero._die()
	main._resume()
	await step(3)
	check(not hero.dead and boss.state == NudorBoss.State.INTRO and boss.health == 1, "Reintento limpio")
	if not await _first_root():
		_finish()
		return
	var object := arena.object_stations[0]
	boss.receive_thrown_hit(object)
	check(boss.health == 1, "Objeto libre no daña")
	await pulse(&"grab_throw")
	check(hero.held_object == object, "Recogida real de una piña en la derecha")
	boss.receive_thrown_hit(object)
	check(boss.health == 1, "Objeto sostenido no daña")
	await pulse(&"grab_throw", 40)
	boss.receive_thrown_hit(object)
	check(boss.health == 0 and wins == 0 and boss.state == NudorBoss.State.HURT, "Una piña rompe el cierre sin victoria")
	if not await wait_state(NudorBoss.State.LURE, 100):
		check(false, "Segunda fase")
		_finish()
		return
	await _move(372)
	check(await wait_state(NudorBoss.State.SLAM_WARNING, 60), "Segunda horquilla opuesta")
	await _move(586)
	if not check(await wait_state(NudorBoss.State.SWEEP_WARNING, 200) and boss.second_root_jammed
			and boss.bound_by_seam and not boss.final_sweep_cleared, "Dos raíces atrapadas; nuevo barrido desde izquierda"):
		_finish()
		return
	check(boss._sweep_end() > boss._sweep_start() and not boss.vine.visible, "Barrido inverso y liana aún bloqueada")
	await _capture("03-raices-y-contrabarrido")
	if negative:
		# Salir del carril antes del ataque pero no saltar: no debe regalarlo.
		await _move(260)
		var saved_cycle := boss.cycles
		check(await wait_state(NudorBoss.State.SWEEP_WARNING, ticks(8.0), saved_cycle) and boss.second_root_jammed
			and boss.bound_by_seam and not boss.final_sweep_cleared, "No saltar repite solo el barrido; raíces conservadas")
		await _move(586)
		# Si el cruce al volver ocurre muy tarde, esperar una nueva advertencia.
		if boss.state != NudorBoss.State.SWEEP_WARNING or boss.state_seconds > boss._warning_time() - 0.18:
			var next_cycle := boss.cycles
			await _move(260)
			await wait_state(NudorBoss.State.SWEEP_WARNING, ticks(8.0), next_cycle)
			await _move(586)
	while boss.state == NudorBoss.State.SWEEP_WARNING and boss.state_seconds < boss._warning_time() - 0.05:
		await step(1)
	await pulse(&"jump", 20)
	if not check(await wait_state(NudorBoss.State.SWING, ticks(5.0)) and boss.final_sweep_cleared,
			"Salto real sobre el nuevo barrido y liana habilitada con ambas raíces"):
		_finish()
		return
	await _capture("04-liana-anclada")
	await _move(586)
	await pulse(&"jump", 18)
	for tick in 80:
		if hero.attached_vine != null:
			break
		await step(1)
	check(hero.attached_vine == boss.vine, "Agarre por proximidad real")
	await step(ticks(4.5))
	check(wins == 0 and boss.state == NudorBoss.State.SWING and not boss.left_cinched, "Colgarse sin empujar no gana ni fija nudos")
	if negative:
		_touch_direction(&"right", true)
		for i in ticks(6.7):
			if boss.vine.grip_global_position().x >= boss.RIGHT_NOTCH:
				break
			await step(1)
		_touch_direction(&"right", false)
		check(boss.vine.grip_global_position().x >= boss.RIGHT_NOTCH and not boss.left_cinched
			and boss.state == NudorBoss.State.SWING, "Tirar primero a la derecha no cierra el nudo")
	_touch_direction(&"left", true)
	var left_reached := false
	for i in ticks(7.5):
		if boss.left_cinched:
			left_reached = true
			break
		await step(1)
	_touch_direction(&"left", false)
	if not check(left_reached and wins == 0 and boss.state == NudorBoss.State.SWING,
			"El botón táctil de izquierda tensa la primera cuerda sin resolver el final"):
		_finish()
		return
	await _capture("05-nudo-izquierdo")
	var prior_grip := boss.vine.grip_global_position()
	paused = true
	await step(ticks(0.35))
	check(boss.vine.grip_global_position().is_equal_approx(prior_grip) and boss.left_cinched,
		"Pausa conserva la tensión, el péndulo y el primer nudo")
	paused = false
	if negative:
		# Soltar la liana accidentalmente no deshace la primera tensión.
		await pulse(&"jump", 18)
		check(hero.attached_vine != boss.vine and boss.left_cinched and wins == 0,
			"Soltar la liana conserva el primer nudo sin ganar")
		for i in ticks(3.0):
			if hero.is_on_floor():
				break
			await step(1)
		await _move(586)
		# El extremo ya no está en x586 al volver; acompañar su oscilación
		# con el mando, como se haría al saltar en una aventura normal.
		for attempt in 3:
			if hero.attached_vine == boss.vine:
				break
			await pulse(&"jump", 1)
			for i in ticks(1.3):
				if hero.attached_vine == boss.vine:
					break
				var dx := boss.vine.grip_global_position().x - hero.position.x
				hero.controls.set_virtual_axis(clampf(dx / 30.0,-1.0,1.0))
				await step(1)
				if hero.is_on_floor():
					break
			hero.controls.clear_virtual()
		if not check(hero.attached_vine == boss.vine and boss.left_cinched, "Reagarrar físicamente la liana recupera solo el último tirón"):
			_finish()
			return
	_touch_direction(&"right", true)
	check(await wait_state(NudorBoss.State.RELEASE, ticks(9.0)), "El botón táctil contrario tensa ambas raíces y cierra el nudo")
	_touch_direction(&"right", false)
	hero.controls.clear_virtual()
	await step(ticks(2.2))
	await _capture("06-desenlace")
	boss.skip_sequence()
	check(arena.completed and wins == 1 and hero.celebrating and hero.held_object == null, "Victoria única, manos vacías")
	check(progress.is_completed("world_01_boss") and hero.health == hero.maximum_health, "Victoria sin daños guardada")
	print("Duración Nudor (incluye prueba de espera sin impulso): ", arena.seconds, " Hz=", rate, " compact=", compact, " extra=", negative)
	_finish()


func _move(x: float) -> void:
	for frame in 260:
		if absf(hero.position.x - x) <= 5.0:
			break
		hero.controls.set_virtual_axis(clampf((x - hero.position.x) / 24.0, -1.0, 1.0))
		await step(1)
	hero.controls.set_virtual_axis(0.0)
	await step(4)


func _first_root() -> bool:
	hero.controls.full_jump = true
	await _move(756)
	if not check(await wait_state(NudorBoss.State.SWEEP_WARNING, 260), "Llega a la horquilla y espera el barrido"):
		return false
	while boss.state == NudorBoss.State.SWEEP_WARNING and boss.state_seconds < 1.48:
		await step(1)
	await pulse(&"jump", 20)
	if not check(await wait_state(NudorBoss.State.SLAM_WARNING, 230), "Salta el barrido y fija la grieta"):
		return false
	var target := boss.slam_x
	await _move(868)
	check(is_equal_approx(target, boss.slam_x), "La grieta no sigue a Diego")
	if not check(await wait_state(NudorBoss.State.OPEN, 180) and boss.root_jammed and not boss.attack_bounds().has_area(),
			"Raíz encajada sin daño"):
		return false
	await _capture("02-raiz-y-cierre")
	return true
