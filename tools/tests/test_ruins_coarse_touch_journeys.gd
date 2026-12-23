extends "res://tools/tests/test_ruins_touch_journeys.gd"
## Recorrido vivo con contactos más plausibles que un corrector por tick:
## mantener la dirección discretizada, reubicar el pulgar solo al cambiar
## magnitud/gesto y desplazarse del centro de Salto. No asigna estados de
## juego, no anula daño. Es un conductor sintético, no prueba humana.
var _desired_calls := 0
var _gesture_updates := 0
var _ticks_since := 999
var _applied := 0.0
var _applied_down := false
var _hold_ticks := 5
var _jump_count := 0


func _configure_controls() -> void:
	await super._configure_controls()
	_desired_calls = 0
	_gesture_updates = 0
	_ticks_since = 999
	_applied = 0.0
	_applied_down = false
	_jump_count = 0
	_hold_ticks = maxi(4, int(OS.get_environment("RUINAS_COARSE_TICKS"))) if OS.has_environment("RUINAS_COARSE_TICKS") else 5
	# Pulgar de movimiento menos centrado en el área; normal y espejo
	# conservan sus propios lados, por debajo de avisos del HUD.
	_move_at += Vector2(-14 if OS.get_environment("RUINAS_TOUCH_MIRROR") == "1" else 14, 17)


func _minimum_touch_events() -> int:
	# La prueba original conserva su umbral de 1.000; no fingir que
	# un conductor que mantiene el dedo casi no produce eventos.
	return 100


func step(count: int) -> void:
	await super.step(count)
	_ticks_since += count


func _input_axis(value: float) -> void:
	_desired_calls += 1
	_last_axis = value
	var quantized := 0.0 if absf(value) < 0.13 else clampf(roundf(value * 5.0) / 5.0, -1.0, 1.0)
	var posture_changed := _want_down != _applied_down
	var direction_changed := signf(quantized) != signf(_applied)
	if is_equal_approx(quantized, _applied) and not posture_changed:
		return
	if _ticks_since < _hold_ticks and not posture_changed and not direction_changed:
		return
	_applied = quantized
	_applied_down = _want_down
	_ticks_since = 0
	_gesture_updates += 1
	super._input_axis(quantized)
	_last_axis = value


func _input_clear() -> void:
	super._input_clear()
	_applied = 0.0
	_applied_down = false
	_ticks_since = 999


func _input_jump() -> void:
	var offsets := [Vector2(7,-4),Vector2(-12,6),Vector2(5,9),Vector2(-8,-9)]
	var point: Vector2 = _jump_at + offsets[_jump_count % offsets.size()]
	_jump_count += 1
	_touch(11, point, true)
	_touch(11, point, false)


func _close_scene() -> void:
	if stage.DEFINITION.level_number in [1,2,3]:
		check(_desired_calls > 0 and _gesture_updates > 20 and _gesture_updates < _desired_calls and _jump_count > 8,
			"Gestos menos frecuentes y saltos descentrados, sin eje virtual")
		print("TOLERANCIA CONTINUA ", stage.DEFINITION.level_id, " evaluaciones=", _desired_calls,
			" reposiciones reales=", _gesture_updates, " saltos descentrados=", _jump_count, " ventana ticks=", _hold_ticks)
	await super._close_scene()
