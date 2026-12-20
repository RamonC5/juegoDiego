extends "res://tools/tests/test_world_05_routes.gd"
## Recorre la onda física de todos los fosos de las aventuras reales 5-1…5-3.

const ECHO := preload("res://game/features/levels/biomes/crystal_bridge.gd")


func _run() -> void:
	save_path = "user://crystal-echo-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	for number in range(1, 4):
		main = load("res://game/boot/campaign/world_05/level_%02d.tscn" % number).instantiate()
		main.collection_progress = CollectionProgress.new(save_path)
		root.add_child(main)
		current_scene = main
		stage = main.stage
		hero = main.player
		hero.invulnerability = 100000.0
		hero.collision_mask = 1
		hero.foot_sensor.collision_mask = 0
		for enemy in stage.enemies:
			enemy.set_physics_process(false)
			enemy.collision_layer = 0
			enemy._contact.monitoring = false
		await step(6)
		check(stage.bridges.size() == [1, 2, 4][number - 1], "5-%d instala las ondas en cada foso de placas" % number)
		for bridge in stage.bridges:
			var echo := bridge as ECHO
			if check(echo != null and not echo.decks.is_empty(), "5-%d los apoyos visibles tienen colisión individual" % number):
				await _check_wave(echo, number)
		await preload("res://tools/tests/audio_cleanup.gd").flush(self)
		main.queue_free()
		paused = false
		await step(6)
	for extension in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(save_path + extension)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("ONDAS DE CRISTAL: %d comprobaciones, %d fallos." % [checks, failures])
	quit(0 if failures == 0 else 1)


func _check_wave(echo: ECHO, number: int) -> void:
	var label := "5-%d %s" % [number, echo.definition.mechanism_id]
	var left := echo.position.x
	var right := echo.definition.bridge_rect.end.x
	hero.respawn(Vector2(left - 85.0, 600.0))
	await step(12)
	check(echo.state == RootBridge.State.CLOSED and echo.wave_age < 0 and not _has_support(echo),
		label + ": la orilla sola no desbloquea el puente")
	hero.respawn(Vector2(echo.definition.pine_position.x - 75.0, 600.0))
	await step(6)
	check(await play_station(echo.definition), label + ": el orden grabado activa el mecanismo real")
	await step(40)
	check(echo.state == RootBridge.State.OPEN and not _has_support(echo),
		label + ": resolver las losas no crea un puente permanente")
	check(await move_along(left - 74.0) and echo.wave_direction == 1 and not echo.decks[0].disabled and echo.decks[-1].disabled,
		label + ": la onda sale primero de la orilla que se pisa")
	if echo.crossing == ECHO.Crossing.WAVE:
		check(echo._teaching_pulse > 0.0, label + ": el destello de iniciación sale de la placa al apoyo")
	paused = true
	var before := echo.wave_age
	await step(32)
	check(is_equal_approx(before, echo.wave_age), label + ": la pausa congela la ventana")
	paused = false
	if echo.crossing == ECHO.Crossing.TERRACES:
		await step(43)
		check(echo.decks[2].get_parent().position.y < -54.0 and echo.decks[0].get_parent().position.y == 0.0,
			label + ": la cresta sube apoyos físicos a cotas diferentes")
		check(absf(echo._shape_offsets[1] - echo._shape_offsets[3]) > 25.0,
			label + ": las dos cornisas alternan físicamente, no oscilan a la vez")
	check(await cross_crystal(echo, 1, right + 176.0) and absf(hero.position.y - 600.0) < 3.0,
		label + ": cruza toda la cresta sin caer ni saltarse las losas")
	await step(448)
	check(echo.wave_age < 0.0 and not _has_support(echo), label + ": toda la pasarela expira y vuelve a ser un foso")
	check(await move_along(right + 72.0) and echo.wave_direction == -1 and not echo.decks[-1].disabled and echo.decks[0].disabled,
		label + ": vuelve a salir en sentido inverso sin repetir la partitura")
	check(await cross_crystal(echo, -1, left - 160.0) and absf(hero.position.y - 600.0) < 3.0,
		label + ": permite volver a una llave pendiente")
	if echo.crossing == ECHO.Crossing.FORK:
		await _use_upper_branch(echo, label, left, right)
	echo.restore_open()
	await step(4)
	check(echo.state == RootBridge.State.OPEN and echo.wave_age < 0.0 and not _has_support(echo),
		label + ": el guardado solo restaura el desbloqueo, no una ola antigua")
	echo.reset_closed()
	await step(4)
	check(echo.state == RootBridge.State.CLOSED and not _has_support(echo) and not echo._relay_lit, label + ": el rearme deja el foso cerrado")


func _use_upper_branch(echo: ECHO, label: String, left: float, right: float) -> void:
	main.settings.classic_touch = true
	main.settings.legacy_touch_zones = true
	main.settings.left_handed = echo.get_index() % 2 == 0
	main.settings.show_touch = true
	main.settings.gesture_scale = 1.0
	main.touch.refresh()
	for direction: int in [1, -1]:
		var start := left - 76.0 if direction == 1 else right + 76.0
		if not check(await move_along(start), label + ": llega a la veta sin recolocarse"):
			return
		# La llegada del salto puede alcanzar el x deseado todavía
		# en el aire. El gesto de la rama solo se lee en suelo de orilla.
		await step(28)
		var point := Vector2(328 if main.settings.left_handed else 941, 335)
		var event := InputEventScreenTouch.new()
		event.index = 9
		event.position = point
		event.pressed = true
		root.push_input(event, true)
		var drag := InputEventScreenDrag.new()
		drag.index = 9
		drag.position = point + Vector2(0, 108)
		root.push_input(drag, true)
		await step(6)
		event = InputEventScreenTouch.new()
		event.index = 9
		event.position = point
		event.pressed = false
		root.push_input(event, true)
		if not check(echo.upper_branch and echo._relay_lit and echo.wave_direction == direction,
				label + ": agacharse dirige el eco al arco alto desde ambas orillas"):
			return
		var exit := right + 170.0 if direction == 1 else left - 161.0
		if not check(await cross_crystal(echo, direction, exit),
				label + ": cruza el arco alto real sin cambiar de ramal en el aire"):
			return


func _has_support(echo: ECHO) -> bool:
	for collider in echo.decks:
		if not collider.disabled:
			return true
	return false
