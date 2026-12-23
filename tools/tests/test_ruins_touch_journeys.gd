extends "res://tools/tests/test_ruins_journey_routes.gd"
## La misma ruta continua y las mismas decisiones, pero toda orden de juego
## se traduce a contactos reales del HUD táctil clásico separado.
## RUINAS_TOUCH_MIRROR=1 intercambia los lados. También acepta
## RUINAS_ALTERNATE=1 y RUINAS_SUITE=1|2|3. Fauna y daño siempre activos.
var _move_at := Vector2.ZERO
var _jump_at := Vector2.ZERO
var _finger := false
var _want_down := false
var _last_axis := 0.0
var _only_touch := true
var _events := 0


func _viewport_size() -> Vector2i:
	return Vector2i(1200, 540)


func _run() -> void:
	live = true
	await super._run()


func _configure_controls() -> void:
	var mirror := OS.get_environment("RUINAS_TOUCH_MIRROR") == "1"
	main.settings.classic_touch = true
	main.settings.legacy_touch_zones = false
	main.settings.left_handed = mirror
	main.settings.show_touch = true
	main.settings.gesture_scale = 1.0
	main.settings.full_jump = true
	main.settings.automatic_run = true
	main._apply_settings()
	main.touch.refresh()
	await process_frame
	_move_at = Vector2(900 if mirror else 300, 315)
	_jump_at = main.touch.control_rect(&"jump").get_center()
	_finger = false
	_want_down = false
	_last_axis = 0.0
	_only_touch = true
	_events = 0


func step(count: int) -> void:
	for frame in count:
		await super.step(1)
		if _observe and is_instance_valid(hero):
			_only_touch = _only_touch and is_zero_approx(hero.controls._virtual_axis) and hero.controls._held.is_empty()


func _minimum_touch_events() -> int:
	# La suite continua original corrige casi por tick; una sonda
	# de tolerancia separada prueba gestos menos frecuentes.
	return 1000


func _close_scene() -> void:
	if stage.DEFINITION.level_number in [1, 2, 3]:
		check(_only_touch and _events > _minimum_touch_events(), "Solo contactos de pantalla; sin eje ni acciones virtuales durante el recorrido")
		print("GESTOS RUINAS ", stage.DEFINITION.level_id, " espejo=", OS.get_environment("RUINAS_TOUCH_MIRROR") == "1",
			" eventos=", _events, " (contactos automatizados, no cantidad de gestos humana)")
	await super._close_scene()


func _touch(id: int, point: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = id
	event.position = point
	event.pressed = down
	root.push_input(event, true)
	_events += 1


func _drag(point: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = 10
	event.position = point
	root.push_input(event, true)
	_events += 1


func _input_axis(value: float) -> void:
	_last_axis = value
	if _finger:
		_touch(10, _move_at, false)
		_finger = false
	if absf(value) < 0.13 and not _want_down:
		return
	_touch(10, _move_at, true)
	_finger = true
	# El mismo dedo conserva la postura al arrastrar lateralmente.
	var vertical := Vector2(0, 80) if _want_down else Vector2.ZERO
	if _want_down:
		_drag(_move_at + vertical)
	if absf(value) >= 0.13:
		var pixels := signf(value) * maxf(15.0, 6.0 + pow(absf(value), 1.0 / 0.82) * 43.0)
		_drag(_move_at + vertical + Vector2(pixels, 0))


func _input_jump() -> void:
	_touch(11, _jump_at, true)
	_touch(11, _jump_at, false)


func _set_down(pressed: bool) -> void:
	_want_down = pressed
	_input_axis(_last_axis)


func _input_clear() -> void:
	if _finger:
		_touch(10, _move_at, false)
	_finger = false
	_want_down = false
	_last_axis = 0.0
	main.touch.release_all()


func _board_lift(lift: ForestMovingPlatform) -> bool:
	if not await _move_to(lift.definition.start_position.x):
		return false
	for frame in 720:
		if lift.carries(hero):
			_input_clear()
			return true
		if hero.is_on_floor() and lift.position.y >= lift.definition.start_position.y - 20.0:
			_input_jump()
		await step(1)
	return false


func _board_ferry(ferry: ForestMovingPlatform) -> bool:
	var left := ferry.definition.start_position.x - 156.0
	if not await _move_to(left - 29.0):
		return false
	for frame in 850:
		if ferry.position.x < ferry.definition.start_position.x + 4.0:
			break
		await step(1)
	_input_jump()
	for frame in 95:
		_guide(ferry.position.x)
		await step(1)
		if ferry.carries(hero):
			break
		if hero.dead:
			break
	_input_clear()
	return ferry.carries(hero)


func _gate_input_mode() -> String:
	return "touch"
