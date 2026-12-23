extends "res://tools/tests/test_crystal_touch_routes.gd"
## La misma ruta y física con un pulgar mantenido. Magnitud discretizada,
## no vuelve a colocar el dedo en cada corrección del conductor. La
## pulsación de salto se desplaza dentro de su área táctil real.
var _desired_calls := 0
var _gesture_updates := 0
var _ticks_since := 999
var _applied := 0.0
var _applied_down := false
var _hold_ticks := 5
var _jump_count := 0


func _configure_inputs() -> void:
	await super._configure_inputs()
	_desired_calls=0
	_gesture_updates=0
	_ticks_since=999
	_applied=0.0
	_applied_down=false
	_jump_count=0
	_hold_ticks=maxi(4,int(OS.get_environment("CRISTAL_COARSE_TICKS"))) if OS.has_environment("CRISTAL_COARSE_TICKS") else 5
	_move_at += Vector2(-14 if OS.get_environment("CRISTAL_TOUCH_MIRROR")=="1" else 14,17)


func _minimum_touch_events() -> int:
	# La suite de contactos exactos mantiene su umbral propio.
	return 100


func step(count: int) -> void:
	await super.step(count)
	_ticks_since+=count


func _input_axis(value: float) -> void:
	_desired_calls+=1
	_last_axis=value
	var quantized := 0.0 if absf(value)<0.13 else clampf(roundf(value*5.0)/5.0,-1.0,1.0)
	var posture_changed := _want_down!=_applied_down
	var direction_changed := signf(quantized)!=signf(_applied)
	if is_equal_approx(quantized,_applied) and not posture_changed:
		return
	if _ticks_since<_hold_ticks and not posture_changed and not direction_changed:
		return
	_applied=quantized
	_applied_down=_want_down
	_ticks_since=0
	_gesture_updates+=1
	super._input_axis(quantized)
	_last_axis=value


func _input_clear() -> void:
	super._input_clear()
	_applied=0.0
	_applied_down=false
	_ticks_since=999


func _input_jump() -> void:
	var offsets := [Vector2(7,-4),Vector2(-12,6),Vector2(5,9),Vector2(-8,-9)]
	var point:Vector2=_jump_at+offsets[_jump_count%offsets.size()]
	_jump_count+=1
	_touch(11,point,true)
	_touch(11,point,false)


func _finish_inputs() -> void:
	check(_desired_calls>0 and _gesture_updates>20 and _gesture_updates<_desired_calls and _jump_count>8,
		"Pulgar mantenido: menos reposiciones y salto descentrado")
	print("GESTO MANTENIDO CRISTAL ",stage.DEFINITION.level_id," evaluaciones=",_desired_calls,
		" reposiciones reales=",_gesture_updates," saltos descentrados=",_jump_count," ventana ticks=",_hold_ticks)
	await super._finish_inputs()
