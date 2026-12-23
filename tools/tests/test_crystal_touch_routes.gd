extends "res://tools/tests/test_world_05_routes.gd"
## Exactamente el itinerario de campaña, traducido a pulsaciones y arrastres
## de pantalla. Por defecto fauna viva; CRISTAL_TOUCH_ISOLATE=1 permite la
## pasada de geometría con entradas reales. Sin alterar el motor de control.
var _move_at := Vector2.ZERO
var _jump_at := Vector2.ZERO
var _finger := false
var _want_down := false
var _last_axis := 0.0
var _only_touch := true
var _events := 0
var _observe := false
var _health_last := 0
var _hits := 0
var _heals := 0
var _max_invulnerability := 0.0
var _mask := 0
var _foot_mask := 0
var _masks_intact := true


func _viewport_size() -> Vector2i:
	return Vector2i(640,360) if OS.get_environment("CRISTAL_TOUCH_COMPACT")=="1" else Vector2i(1200,540)


func _run() -> void:
	_live = OS.get_environment("CRISTAL_TOUCH_ISOLATE")!="1"
	await super._run()


func _configure_inputs() -> void:
	var mirror := OS.get_environment("CRISTAL_TOUCH_MIRROR")=="1"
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
	var play: Rect2 = main.touch._play_area
	_move_at = play.position + play.size*Vector2(0.74 if mirror else 0.26,0.65)
	_jump_at = main.touch.control_rect(&"jump").get_center()
	_finger = false
	_want_down = false
	_last_axis = 0.0
	_only_touch = true
	_events = 0
	_health_last=hero.health
	_hits=0
	_heals=0
	_max_invulnerability=hero.invulnerability
	_mask=hero.collision_mask
	_foot_mask=hero.foot_sensor.collision_mask
	_masks_intact=true
	_observe = true


func _minimum_touch_events() -> int:
	return 1000


func _finish_inputs() -> void:
	_input_clear()
	check(_only_touch and _events>_minimum_touch_events(), "Solo entradas de pantalla; sin eje ni pulsaciones virtuales")
	print("GESTOS CRISTAL ",stage.DEFINITION.level_id," espejo=",OS.get_environment("CRISTAL_TOUCH_MIRROR")=="1",
		" eventos=",_events," (automatizados, no número de gestos de una persona)")
	if _live:
		check(_masks_intact and _max_invulnerability<=1.51 and _heals==0,
			"Fauna viva: máscaras intactas, sin inmunidad añadida ni restaurar corazones")
		print("CONTACTOS CRISTAL ",stage.DEFINITION.level_id," golpes=",_hits,
			" curas=",_heals," inmunidad máxima=",snappedf(_max_invulnerability,0.001))
	_observe=false


func step(count: int) -> void:
	for frame in count:
		await super.step(1)
		if _observe and is_instance_valid(hero):
			_only_touch = _only_touch and is_zero_approx(hero.controls._virtual_axis) and hero.controls._held.is_empty()
			if _live and not stage.completed:
				_hits += maxi(_health_last-hero.health,0)
				_heals += maxi(hero.health-_health_last,0)
				_health_last=hero.health
				_max_invulnerability=maxf(_max_invulnerability,hero.invulnerability)
				_masks_intact=_masks_intact and hero.collision_mask==_mask and hero.foot_sensor.collision_mask==_foot_mask


func _touch(id: int, point: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index=id
	event.position=point
	event.pressed=down
	root.push_input(event,true)
	_events+=1


func _drag(point: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index=10
	event.position=point
	root.push_input(event,true)
	_events+=1


func _input_axis(value: float) -> void:
	_last_axis=value
	if _finger:
		_touch(10,_move_at,false)
		_finger=false
	if absf(value)<0.13 and not _want_down:
		return
	_touch(10,_move_at,true)
	_finger=true
	var vertical := Vector2(0,80) if _want_down else Vector2.ZERO
	if _want_down:
		_drag(_move_at+vertical)
	if absf(value)>=0.13:
		var pixels := signf(value)*maxf(15.0,6.0+pow(absf(value),1.0/0.82)*43.0)
		_drag(_move_at+vertical+Vector2(pixels,0))


func _input_jump() -> void:
	_touch(11,_jump_at,true)
	_touch(11,_jump_at,false)


func _input_down(pressed: bool) -> void:
	_want_down=pressed
	_input_axis(_last_axis)


func _input_clear() -> void:
	if _finger:
		_touch(10,_move_at,false)
	_finger=false
	_want_down=false
	_last_axis=0.0
	main.touch.release_all()


func _gate_input_mode() -> String:
	return "touch"
