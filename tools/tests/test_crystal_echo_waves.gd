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
		await preload("res://tools/tests/audio_cleanup.gd").retire_scene(self, main)
	for extension in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(save_path + extension)
	await preload("res://tools/tests/audio_cleanup.gd").flush(self)
	print("ONDAS DE CRISTAL: %d comprobaciones, %d fallos." % [checks, failures])
	quit(0 if failures == 0 else 1)


func _check_wave(echo: ECHO, number: int) -> void:
	var label := "5-%d %s" % [number, echo.definition.mechanism_id]
	var left := echo.position.x
	var right := echo.definition.bridge_rect.end.x
	var heard: Array[int] = []
	var pins: Array[bool] = []
	var launch_cues: Array[bool] = []
	echo.resonance_pulsed.connect(func(note: int):
		heard.append(note)
		if note == 0:
			launch_cues.append(echo.pulse_count == 1 and echo.wave_age <= 0.001 and echo._teaching_pulse > 0.0)
		else:
			pins.append(echo.pinned))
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
	check(echo.pulse_count == 1 and heard == [0], label + ": un único eco sale de la placa real, espera recepción")
	if echo.crossing == ECHO.Crossing.WAVE:
		check(launch_cues == [true], label + ": el destello de iniciación sale de la placa al apoyo en el tick de contacto")
	paused = true
	var before := echo.wave_age
	await step(32)
	check(is_equal_approx(before, echo.wave_age), label + ": la pausa congela la ventana")
	paused = false
	if echo.crossing != ECHO.Crossing.WAVE:
		for tick in 150:
			if absf(echo.support_rect(echo.reception_index()).position.y - echo._height_goal(echo.reception_index())) <= 1.0:
				break
			await step(1)
		var box := echo.support_rect(echo.reception_index())
		var shape := echo.decks[echo.reception_index()]
		check(box.position.y < -15.0 and echo.support_rect(0).position.y == 0.0,
			label + ": pulso bajo eleva la recepción física a otra cota")
		check(absf(shape.global_position.y - echo.global_position.y - (shape.shape as RectangleShape2D).size.y * 0.5 - box.position.y) <= 1.0
			and echo.art_surface(echo.reception_index()).position.distance_to(box.position) <= 0.01,
			label + ": cara visible toma la cota del collider")
		check(echo.decks[2].disabled and not echo.pinned,
			label + ": la recepción alta no se fija ni abre el resto sin aterrizar")
	# Repetir desde suelo seguro. El reloj corre aunque se elija no
	# cruzar; debe anunciar el retiro completo con margen >=1 s.
	check(await move_along(left - 174.0), label + ": apartarse de la placa conserva un retorno firme")
	var warning_at := -1.0
	var removed_at := -1.0
	for tick in 820:
		if echo.warning_active and warning_at < 0.0:
			warning_at = echo.wave_age
		if echo.decks[0].disabled and removed_at < 0.0 and warning_at >= 0.0:
			removed_at = echo.wave_age
		if echo.pulse_count == 0:
			break
		await step(1)
	check(warning_at >= 0.0 and removed_at - warning_at >= 1.0 and not _has_support(echo),
		label + ": aviso previo verificable antes de desaparecer el primer apoyo (%.3fs)" % (removed_at - warning_at))
	check(await move_along(left - 74.0) and echo.pulse_count == 1 and heard == [0, 0],
		label + ": repetir la pista desde la placa no acumula ondas")
	check(await cross_crystal(echo, 1, right + 176.0) and absf(hero.position.y - 600.0) < 3.0,
		label + ": cruza toda la cresta sin caer ni saltarse las losas")
	check(heard.size() >= 3 and heard[2] == 1 and pins == [echo.crossing != ECHO.Crossing.WAVE],
		label + ": el segundo pulso procede del apoyo real; fija la altura solo donde corresponde")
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
