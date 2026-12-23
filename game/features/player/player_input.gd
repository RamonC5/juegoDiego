class_name PlayerInputSource
extends Node
## Mezcla entradas físicas y táctiles sin modificar el estado global de Input.

signal swimming_changed(in_water: bool)
signal virtual_reset

var enabled: bool = true
var automatic_run: bool = true
var full_jump: bool = false
var swimming: bool = false:
	set(value):
		if swimming == value:
			return
		swimming = value
		_virtual_swim = Vector2.ZERO
		swimming_changed.emit(value)
var aquatic_items: bool = false
# El contexto del cierre se toma al empezar la pulsación; arrastrar o
# mantener Acción desde fuera del alcance no inserta una llave al llegar.
var gate_action_context: Callable
var consumed_gate_action := false
var _virtual_gate_edge := false
var _touch_gate_edge := false
var _held: Dictionary = {}
var _touch_held: Dictionary = {}
var _presses: Dictionary = {}
var _touch_presses: Dictionary = {}
var _blocked_physical: Dictionary = {}
var _virtual_axis: float = 0.0
var _touch_axis: float = 0.0
var _virtual_swim: Vector2 = Vector2.ZERO
var _tap_jumps: Array[bool] = []
var consumed_tap_jump: bool = false
# El contacto sostenido se informa aparte: no añade otro salto a la cola táctil.
var touch_jump_held := false
var touch_variable_jump_held := false
var direct_touch_scheme := false


func _process(_delta: float) -> void:
	# Observar la suelta aunque la acción contextual (trepar) no se consulte fuera de la liana.
	for action in _blocked_physical.keys():
		if not Input.is_action_pressed(action):
			_blocked_physical.erase(action)


func set_virtual_axis(value: float) -> void:
	_virtual_axis = clampf(value, -1.0, 1.0) if enabled else 0.0


func set_touch_axis(value: float) -> void:
	_touch_axis = clampf(value, -1.0, 1.0) if enabled else 0.0


func set_virtual_swim_direction(value: Vector2) -> void:
	_virtual_swim = value.limit_length() if enabled and swimming else Vector2.ZERO


func gate_action_available() -> bool:
	return enabled and gate_action_context.is_valid() and bool(gate_action_context.call())


func set_virtual_action(action: StringName, down: bool) -> void:
	if action == &"grab_throw" and down and not bool(_held.get(action, false)):
		_virtual_gate_edge = gate_action_available()
	_set_action(_held, _presses, action, down)


func set_touch_action(action: StringName, down: bool, gate_context: int = -1) -> void:
	if action == &"grab_throw" and down and not bool(_touch_held.get(action, false)):
		_touch_gate_edge = gate_action_available() if gate_context < 0 else bool(gate_context)
	_set_action(_touch_held, _touch_presses, action, down)


func _set_action(source: Dictionary, presses: Dictionary, action: StringName, down: bool) -> void:
	if down and not bool(source.get(action, false)) and enabled:
		presses[action] = true
	source[action] = down and enabled


func jump_hold() -> bool:
	return enabled and (touch_jump_held or held(&"jump"))


func held(action: StringName) -> bool:
	return enabled and (_physical_held(action) or bool(_held.get(action, false)) \
		or bool(_touch_held.get(action, false)) or (action == &"jump" and touch_variable_jump_held))


func consume(action: StringName) -> bool:
	if action == &"jump":
		consumed_tap_jump = false
		if enabled and not _tap_jumps.is_empty():
			consumed_tap_jump = _tap_jumps.pop_front()
			return true
	var virtual_edge := bool(_presses.get(action, false))
	var touch_edge := bool(_touch_presses.get(action, false))
	var virtual_press := virtual_edge or touch_edge
	_presses.erase(action)
	_touch_presses.erase(action)
	var physical_press: bool = _physical_held(action) and Input.is_action_just_pressed(action)
	if action == &"grab_throw":
		consumed_gate_action = enabled and ((virtual_edge and _virtual_gate_edge) or
			(touch_edge and _touch_gate_edge) or (physical_press and gate_action_available()))
		_virtual_gate_edge = false
		_touch_gate_edge = false
	return enabled and (virtual_press or physical_press)


## Una orden por toque nuevo; el modo anterior pide expresamente la altura completa.
func request_tap_jump(full_height: bool = true) -> void:
	if enabled and _tap_jumps.size() < 2:
		_tap_jumps.append(full_height)


func using_direct_direction() -> bool:
	return enabled and (_physical_held(&"move_left") or _physical_held(&"move_right")
		or (direct_touch_scheme and not is_zero_approx(_touch_axis)))

func discard_jumps() -> void:
	_tap_jumps.clear()
	_presses.erase(&"jump")
	_touch_presses.erase(&"jump")
	consumed_tap_jump = false


func horizontal() -> float:
	if not enabled:
		return 0.0
	var axis: float = Input.get_action_strength(&"move_right") if _physical_held(&"move_right") else 0.0
	axis -= Input.get_action_strength(&"move_left") if _physical_held(&"move_left") else 0.0
	axis += float(bool(_held.get(&"move_right", false)))
	axis -= float(bool(_held.get(&"move_left", false)))
	axis += _virtual_axis + (0.0 if swimming else _touch_axis)
	return clampf(axis, -1.0, 1.0)


func swim_direction() -> Vector2:
	if not enabled or not swimming:
		return Vector2.ZERO
	# Cruceta, teclado, mando y el eje virtual de pruebas conservan sus acciones;
	# el pulgar táctil aporta los dos ejes sin activar agacharse ni trepar.
	var axis := Vector2(horizontal(), _strength(&"crouch") - _strength(&"climb_up"))
	return (axis + _virtual_swim).limit_length()


func _strength(action: StringName) -> float:
	var physical := Input.get_action_strength(action) if _physical_held(action) else 0.0
	return maxf(physical, float(bool(_held.get(action, false))))


func clear_virtual() -> void:
	_held.clear()
	_presses.clear()
	_virtual_gate_edge = false
	consumed_gate_action = false
	_virtual_axis = 0.0
	clear_touch()
	virtual_reset.emit()


func clear_touch() -> void:
	touch_jump_held = false
	touch_variable_jump_held = false
	_tap_jumps.clear()
	consumed_tap_jump = false
	_touch_held.clear()
	_touch_presses.clear()
	_touch_gate_edge = false
	consumed_gate_action = false
	_touch_axis = 0.0
	_virtual_swim = Vector2.ZERO


func block_current_physical() -> void:
	for action in [&"move_left", &"move_right", &"climb_up", &"jump", &"crouch", &"grab_throw", &"run"]:
		if Input.is_action_pressed(action):
			_blocked_physical[action] = true


func _physical_held(action: StringName) -> bool:
	if _blocked_physical.has(action):
		if not Input.is_action_pressed(action):
			_blocked_physical.erase(action)
		return false
	return Input.is_action_pressed(action)


