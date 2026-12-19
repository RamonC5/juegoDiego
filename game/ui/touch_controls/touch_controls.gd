class_name HeroTouchControls
extends Control
## En tierra: saltar en un lado; moverse, trepar, agacharse y coger/lanzar en el otro.
## En el agua: mismo reparto, con dirección libre y una brazada separada.
## Cada contacto conserva su función aunque cruce la mitad de la pantalla.

const NO_POINTER: int = -2
const TAP_SECONDS: float = 0.4
const GUIDE_SECONDS: float = 10.0
# A marcha iniciada, un deslizamiento vertical debe distinguirse de un arrastre diagonal.
const VERTICAL_DOMINANCE: float = 1.34
const CLIMB_RELEASE_RATIO: float = 0.65
const WALK_RESPONSE: float = 0.82
const SWIM_RESPONSE: float = 0.82
const REVERSE_TRAVEL_RATIO: float = 0.34
const REVERSE_ARMED_AXIS: float = 0.62

var input_source: PlayerInputSource
var settings: ControlSettings
var excluded_controls: Array[Control] = []
var _pointers: Dictionary = {}
var _movement_pointer: int = NO_POINTER
var _play_area: Rect2
var _travel: float = 64.0
var _dead_zone: float = 8.0
var _jump_threshold: float = 25.0
var _tap_slop: float = 18.0
var _axis: float = 0.0
var _swim_axis: Vector2 = Vector2.ZERO
var _guide_time: float = GUIDE_SECONDS
var _move_hint: Label
var _action_hint: Label
var _debug_contacts: int = 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_PAUSABLE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_move_hint = _hint_label("←  ●  →")
	_action_hint = _hint_label("Salta · Salta otra vez")
	_move_hint.accessibility_name = "Arrastra para moverte, mantén arriba para trepar por una liana, desliza abajo y a los lados para avanzar agachado o toca para coger o lanzar, también en el aire"
	_action_hint.accessibility_name = "Pulsa una vez para saltar y otra vez en el aire para hacer un doble salto"
	resized.connect(refresh)
	settings.changed.connect(refresh)
	input_source.swimming_changed.connect(_change_medium)
	input_source.virtual_reset.connect(_clear_contacts)
	refresh()
	# El primer ancho disponible puede ser cero: reajustar las etiquetas tras el layout.
	refresh.call_deferred()


func _hint_label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", 20)
	label.add_theme_color_override("font_color", Color("f4f5ed"))
	var background := StyleBoxFlat.new()
	background.bg_color = Color(0.05, 0.13, 0.16, 0.92)
	background.set_corner_radius_all(10)
	label.add_theme_stylebox_override("normal", background)
	add_child(label)
	return label


func refresh() -> void:
	if not is_instance_valid(settings):
		return
	release_all()
	visible = settings.show_touch or DisplayServer.is_touchscreen_available()
	# La zona segura física se convierte al lienzo lógico, también en tablet 4:3.
	var window_size: Vector2i = DisplayServer.window_get_size()
	var safe: Rect2i = DisplayServer.get_display_safe_area()
	var insets := Vector4(0, 0, 0, 0)
	if OS.has_feature("android") and window_size.x > 0 and window_size.y > 0:
		insets = Vector4(maxf(0, safe.position.x * size.x / window_size.x),
			maxf(0, safe.position.y * size.y / window_size.y),
			maxf(0, (window_size.x-safe.end.x) * size.x / window_size.x),
			maxf(0, (window_size.y-safe.end.y) * size.y / window_size.y))
	_play_area = Rect2(Vector2(insets.x, insets.y),
		Vector2(size.x-insets.x-insets.z, size.y-insets.y-insets.w))
	var shortest: float = minf(_play_area.size.x, _play_area.size.y)
	_travel = clampf(shortest * 0.09, 48.0, 80.0) * settings.gesture_scale
	_dead_zone = _travel * 0.12
	_jump_threshold = clampf(shortest * 0.035, 20.0, 36.0) * settings.gesture_scale
	_tap_slop = _jump_threshold * 0.7
	if is_instance_valid(_move_hint):
		var width: float = _play_area.size.x / 2.0 - 24.0
		var left := Vector2(_play_area.position.x+12, _play_area.end.y-90)
		var right := left + Vector2(_play_area.size.x/2.0, 0)
		_move_hint.position = left if settings.left_handed else right
		_action_hint.position = right if settings.left_handed else left
		_move_hint.size = Vector2(width, 76)
		_action_hint.size = Vector2(width, 76)
	_guide_time = GUIDE_SECONDS
	_update_guides()
	queue_redraw()


func _process(delta: float) -> void:
	for pointer in _pointers.values():
		pointer.age += delta
	if _guide_time > 0:
		_guide_time = maxf(0, _guide_time-delta)
		_update_guides()


func _update_guides() -> void:
	if not is_instance_valid(_move_hint):
		return
	for label in [_move_hint, _action_hint]:
		label.visible = false
		label.modulate.a = minf(1, _guide_time)


func _can_read() -> bool:
	return visible and not get_tree().paused and is_instance_valid(input_source) and input_source.enabled


func _input(event: InputEvent) -> void:
	# Un contacto ya capturado se libera incluso sobre el HUD o fuera de su zona.
	if event is InputEventScreenTouch and event.pressed and _debug_contacts < 6 \
		and OS.has_feature("android") and OS.is_debug_build():
		_debug_contacts += 1
		print("SALTO_TOUCH_DOWN point=%s area=%s visible=%s enabled=%s paused=%s" % [
			event.position, _play_area, visible, is_instance_valid(input_source) and input_source.enabled, get_tree().paused])
	if not _can_read():
		return
	var index: int = NO_POINTER
	if event is InputEventScreenTouch and _pointers.has(event.index):
		index = event.index
		if not event.pressed or event.canceled:
			_end_pointer(index, event.position, event.canceled)
	elif event is InputEventScreenDrag and _pointers.has(event.index):
		index = event.index
		_move_pointer(index, event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.device != InputEvent.DEVICE_ID_EMULATION and _pointers.has(-1):
		index = -1
		if not event.pressed:
			_end_pointer(index, event.position, false)
	elif event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION and _pointers.has(-1):
		index = -1
		_move_pointer(index, event.position)
	if index != NO_POINTER:
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	# Los menús reciben los nuevos contactos antes que el juego.
	if not _can_read():
		return
	var accepted: bool = false
	if event is InputEventScreenTouch and event.pressed and not event.canceled:
		accepted = _begin_pointer(event.index, event.position)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and event.device != InputEvent.DEVICE_ID_EMULATION:
		accepted = _begin_pointer(-1, event.position)
	if accepted:
		get_viewport().set_input_as_handled()


func _begin_pointer(index: int, point: Vector2) -> bool:
	if not _play_area.has_point(point) or _pointers.has(index):
		return false
	for control in excluded_controls:
		if is_instance_valid(control) and control.is_visible_in_tree() and control.get_global_rect().has_point(point):
			return false
	var movement_side: bool = (point.x >= _play_area.get_center().x) != settings.left_handed
	var mode: StringName = &"jump"
	if movement_side:
		mode = &"swim_pending" if input_source.swimming else &"pending"
	_pointers[index] = {"origin": point, "start": point, "point": point,
		"axis_reference": point, "max_distance": 0.0,
		"age": 0.0, "mode": mode, "may_tap": mode == &"pending"
			or (mode == &"swim_pending" and input_source.aquatic_items)}
	if not movement_side:
		input_source.touch_jump_held = true
		input_source.request_tap_jump()
	queue_redraw()
	return true


func _move_pointer(index: int, point: Vector2) -> void:
	var pointer: Dictionary = _pointers[index]
	var previous: Vector2 = pointer.point
	pointer.point = point
	pointer.max_distance = maxf(pointer.max_distance, point.distance_to(pointer.start))
	if input_source.swimming:
		_move_in_water(index, pointer)
	else:
		_move_on_land(index, pointer, previous)
	_sync_virtual()
	queue_redraw()


func _move_on_land(index: int, pointer: Dictionary, previous: Vector2) -> void:
	var point: Vector2 = pointer.point
	if pointer.mode == &"pending":
		var offset: Vector2 = point - pointer.start
		if offset.y >= _jump_threshold and offset.y > absf(offset.x) * VERTICAL_DOMINANCE:
			pointer.mode = &"crouch"
			pointer.origin.x = point.x
			pointer.crouch_y = point.y
		elif -offset.y >= _jump_threshold and -offset.y > absf(offset.x) * VERTICAL_DOMINANCE:
			if _movement_pointer == NO_POINTER:
				_movement_pointer = index
				pointer.mode = &"climb"
			else:
				pointer.mode = &"ignored"
		elif absf(offset.x) > _tap_slop and absf(offset.x) * VERTICAL_DOMINANCE >= absf(offset.y):
			if _movement_pointer == NO_POINTER:
				_movement_pointer = index
				pointer.mode = &"move"
			else:
				pointer.mode = &"ignored"
	if pointer.mode == &"climb":
		var climb_delta: float = point.y - float(pointer.axis_reference.y)
		if climb_delta >= -_jump_threshold * CLIMB_RELEASE_RATIO:
			pointer.mode = &"move"
			pointer.axis_reference = point
	if pointer.mode == &"move":
		var offset: Vector2 = point - pointer.axis_reference
		var vertical_threshold := _jump_threshold * (1.22 if offset.y > 0 else 1.0)
		if absf(offset.y) >= vertical_threshold and absf(offset.y) > absf(offset.x) * VERTICAL_DOMINANCE:
			if offset.y > 0.0:
				pointer.mode = &"crouch"
				pointer.crouch_y = point.y
			else:
				pointer.mode = &"climb"
		elif absf(offset.x) >= _jump_threshold * 0.60 and absf(offset.x) * 1.12 >= absf(offset.y):
			# Seguir el trazo horizontal reciente evita acumular deriva vertical durante la marcha.
			pointer.axis_reference = point
	if pointer.mode == &"crouch" and point.y < float(pointer.crouch_y) - _jump_threshold:
		# Deslizar arriba libera la postura con el mismo contacto, sin pedir un salto.
		pointer.mode = &"move" if _movement_pointer in [NO_POINTER, index] else &"ignored"
		if _movement_pointer == NO_POINTER:
			_movement_pointer = index
			pointer.origin.x = point.x
		pointer.origin.y = point.y
		pointer.axis_reference = point
	# Agacharse no ocupa el eje hasta arrastrar horizontalmente: permite uno o dos dedos.
	if pointer.mode == &"crouch" and _movement_pointer == NO_POINTER \
			and absf(point.x - pointer.origin.x) > _dead_zone:
		_movement_pointer = index
	if _movement_pointer == index and pointer.mode in [&"move", &"climb", &"crouch"]:
		_update_land_axis(pointer, point - previous)


func _update_land_axis(pointer: Dictionary, delta: Vector2) -> void:
	var point: Vector2 = pointer.point
	var offset: float = point.x - pointer.origin.x
	var direction := float(pointer.get("axis_sign", 0.0))
	var peak := float(pointer.get("axis_peak_x", point.x))
	# Solo un retroceso horizontal decidido adelanta el neutro. Una corrección
	# pequeña desacelera, y un gesto vertical no invierte la marcha.
	if direction != 0.0:
		if (point.x - peak) * direction > 0.0:
			pointer.axis_peak_x = point.x
		elif bool(pointer.get("reverse_armed", false)) and offset * direction >= -_dead_zone \
				and (peak - point.x) * direction >= _travel * REVERSE_TRAVEL_RATIO \
				and delta.x * direction < 0.0 and absf(delta.x) > absf(delta.y) * 1.15:
			pointer.origin.x = peak - direction * _dead_zone
			pointer.axis_reference = point
			offset = point.x - pointer.origin.x
	if absf(offset) > _travel:
		pointer.origin.x = point.x - signf(offset) * _travel
		offset = point.x - pointer.origin.x
	_axis = signf(offset) * _travel_amount(absf(offset), WALK_RESPONSE)
	var new_direction := signf(_axis)
	if new_direction != 0.0 and new_direction != direction:
		pointer.axis_sign = new_direction
		pointer.axis_peak_x = point.x
		pointer.reverse_armed = false
	if absf(_axis) >= REVERSE_ARMED_AXIS:
		pointer.reverse_armed = true


func _travel_amount(distance: float, curve: float) -> float:
	return pow(clampf((distance - _dead_zone) / (_travel - _dead_zone), 0.0, 1.0), curve)


func _axis_offset(value: float, curve: float) -> float:
	return 0.0 if is_zero_approx(value) else signf(value) * (_dead_zone + \
		pow(absf(value), 1.0 / curve) * (_travel - _dead_zone))


func _move_in_water(index: int, pointer: Dictionary) -> void:
	var point: Vector2 = pointer.point
	if pointer.mode == &"swim_bias" and point.y < float(pointer.origin.y) - _jump_threshold:
		pointer.mode = &"ignored"
	if pointer.mode == &"swim_pending" and point.distance_to(pointer.origin) > maxf(_dead_zone, _tap_slop * 0.56):
		if _movement_pointer == NO_POINTER:
			_movement_pointer = index
			pointer.mode = &"swim"
		else:
			pointer.mode = &"ignored"
	if _movement_pointer == index and pointer.mode == &"swim":
		_update_swim_axis(pointer)


func _update_swim_axis(pointer: Dictionary) -> void:
	var offset: Vector2 = pointer.point - pointer.origin
	if offset.length_squared() > _travel * _travel:
		offset = offset.limit_length(_travel)
		pointer.origin = Vector2(pointer.point) - offset
	_swim_axis = offset.normalized() * _travel_amount(offset.length(), SWIM_RESPONSE)


func _change_medium(in_water: bool) -> void:
	# Mantener al propietario del gesto y el impulso horizontal. Si se bucea
	# desde una balsa con abajo sostenido, convertir ese abajo en dirección real
	# en el mismo paso físico, no esperar a otro movimiento del dedo.
	var axis_before := _axis
	var swim_before := _swim_axis
	_axis = 0.0
	_swim_axis = Vector2.ZERO
	if in_water and _movement_pointer == NO_POINTER:
		for index: int in _pointers:
			if _pointers[index].mode == &"crouch":
				_movement_pointer = index
				break
	for index: int in _pointers:
		var pointer: Dictionary = _pointers[index]
		if pointer.mode == &"jump":
			continue
		var point: Vector2 = pointer.point
		var previous_mode: StringName = pointer.mode
		pointer.may_tap = false
		pointer.axis_reference = point
		pointer.axis_sign = 0.0
		pointer.axis_peak_x = point.x
		pointer.reverse_armed = false
		if in_water:
			pointer.origin = point
			if index == _movement_pointer:
				var y := 0.0
				if previous_mode == &"crouch":
					y = clampf(point.y - float(pointer.start.y), _travel * 0.72, _travel)
				elif previous_mode == &"climb":
					y = -clampf(float(pointer.start.y) - point.y, _travel * 0.66, _travel)
				pointer.mode = &"swim"
				pointer.origin -= Vector2(_axis_offset(axis_before, SWIM_RESPONSE), y).limit_length(_travel)
				_update_swim_axis(pointer)
			elif previous_mode == &"crouch":
				pointer.mode = &"swim_bias"
			elif previous_mode == &"pending":
				pointer.mode = &"swim_pending"
		else:
			pointer.origin = point
			pointer.start = point
			if index == _movement_pointer:
				pointer.mode = &"move"
				pointer.origin.x -= _axis_offset(swim_before.x, WALK_RESPONSE)
				_update_land_axis(pointer, Vector2.ZERO)
			elif previous_mode in [&"swim_pending", &"swim_bias"]:
				pointer.mode = &"pending"
	_sync_virtual()
	queue_redraw()


func _end_pointer(index: int, point: Vector2, canceled: bool) -> void:
	if not canceled:
		_move_pointer(index, point)
	var pointer: Dictionary = _pointers[index]
	var is_action_tap: bool = pointer.mode == &"pending" or (pointer.mode == &"swim_pending"
		and input_source.swimming and input_source.aquatic_items)
	if not canceled and is_action_tap and bool(pointer.may_tap) \
			and pointer.max_distance <= _tap_slop and pointer.age <= TAP_SECONDS:
		# El toque se reconoce al soltar; no dispara una acción al iniciar un salto.
		input_source.set_touch_action(&"grab_throw", true)
		input_source.set_touch_action(&"grab_throw", false)
	_pointers.erase(index)
	if _movement_pointer == index:
		_movement_pointer = NO_POINTER
		_axis = 0
		_swim_axis = Vector2.ZERO
	_sync_virtual()
	queue_redraw()


func _sync_virtual() -> void:
	input_source.touch_jump_held = false
	for pointer in _pointers.values():
		if pointer.mode == &"jump":
			input_source.touch_jump_held = true
			break
	if input_source.swimming:
		input_source.set_touch_axis(0.0)
		input_source.set_touch_action(&"run", false)
		input_source.set_touch_action(&"crouch", false)
		input_source.set_touch_action(&"climb_up", false)
		var swim := _swim_axis
		if absf(swim.y) < 0.08:
			for pointer in _pointers.values():
				if pointer.mode == &"swim_bias":
					swim.y = 0.70
					break
		input_source.set_virtual_swim_direction(swim)
		return
	input_source.set_touch_axis(_axis)
	input_source.set_touch_action(&"run", absf(_axis) >= 0.95)
	var crouching: bool = false
	var climbing: bool = false
	for pointer in _pointers.values():
		crouching = crouching or pointer.mode == &"crouch"
		climbing = climbing or pointer.mode == &"climb"
	input_source.set_touch_action(&"crouch", crouching)
	input_source.set_touch_action(&"climb_up", climbing)


func release_all() -> void:
	if is_instance_valid(input_source):
		input_source.clear_virtual()
	else:
		_clear_contacts()


func _clear_contacts() -> void:
	_pointers.clear()
	_movement_pointer = NO_POINTER
	_axis = 0
	_swim_axis = Vector2.ZERO
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		release_all()
	elif what == NOTIFICATION_PAUSED:
		# Una pausa del árbol solo cancela los contactos gestionados por este HUD.
		# El menú pausa también a Diego por separado; otras entradas no son del HUD.
		_clear_contacts()
		if is_instance_valid(input_source):
			input_source.clear_touch()


func _draw() -> void:
	# Solo hay trazos mientras se toca; no existen objetivos fijos que acertar.
	for pointer in _pointers.values():
		var point: Vector2 = pointer.point
		if pointer.mode == &"swim":
			var origin: Vector2 = pointer.origin
			var tip := origin + (point - origin).limit_length(_travel)
			draw_arc(origin, _travel, 0, TAU, 48, Color(0.08, 0.27, 0.33, 0.72), 5, true)
			draw_arc(origin, _travel, 0, TAU, 48, Color(0.68, 0.94, 1.0, 0.76), 1.6, true)
			draw_line(origin, tip, Color(0.75, 0.95, 1.0, 0.76), 2.5, true)
			draw_circle(tip, 8, Color("ffdc90"))
		elif pointer.mode in [&"move", &"climb"]:
			var origin: Vector2 = pointer.origin
			draw_line(origin-Vector2(_travel, 0), origin+Vector2(_travel, 0), Color("142e37"), 14, true)
			draw_line(origin-Vector2(_travel, 0), origin+Vector2(_travel, 0), Color("d5e6df"), 2, true)
			draw_circle(origin+Vector2(clampf(point.x-origin.x, -_travel, _travel), 0), 11, Color("ffdc90"))
			if pointer.mode == &"climb":
				var tip: Vector2 = origin - Vector2(0, _travel)
				draw_line(origin, tip, Color("ffdc90"), 4, true)
				draw_line(tip+Vector2(-9, 11), tip, Color("ffdc90"), 4, true)
				draw_line(tip+Vector2(9, 11), tip, Color("ffdc90"), 4, true)
		elif pointer.mode == &"jump":
			draw_line(pointer.start, point, Color("ffdc90"), 4, true)
			draw_line(point+Vector2(-9, 11), point, Color("ffdc90"), 4, true)
			draw_line(point+Vector2(9, 11), point, Color("ffdc90"), 4, true)
		elif pointer.mode == &"crouch":
			draw_line(pointer.start, point, Color("ffdc90"), 4, true)
			draw_line(point+Vector2(-9, -11), point, Color("ffdc90"), 4, true)
			draw_line(point+Vector2(9, -11), point, Color("ffdc90"), 4, true)
		else:
			draw_arc(point, 14, 0, TAU, 32, Color("ffdc90"), 2, true)



