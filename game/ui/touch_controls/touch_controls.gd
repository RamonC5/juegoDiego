class_name HeroTouchControls
extends Control
## Gestos analógicos y mando visible; la dirección nunca se convierte en Acción.
## Cada contacto conserva su función aunque se arrastre fuera de su botón.

const MARK := preload("res://game/ui/menus/phase_picker_icon.gd")
const DIRECTIONS := {&"right": 0.0, &"left": PI, &"up": -PI / 2.0, &"down": PI / 2.0}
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
var _button_rects: Dictionary = {}
var _pad_center := Vector2.ZERO
var _pad_unit := 64.0
var _trace_layout := ""
var _pad_direct := Vector2.ZERO
var _pad_style: StyleBoxFlat
var _pad_active_style: StyleBoxFlat
# Per-control presentation only. The original control_rect map is immutable.
var _guardian_fill: Dictionary = {}
var _guardian_styles: Dictionary = {}
const GUARDIAN_MIN_FILL := 0.17
const GUARDIAN_FADE_SPEED := 7.0


func set_guardian_focus(areas: Array[Rect2], delta: float, reduced: bool = false) -> void:
	var changed := false
	for key: StringName in [&"left", &"right", &"up", &"down", &"jump", &"action", &"pad"]:
		var rect := control_rect(key)
		var overlap := 0.0
		if rect.has_area():
			for area in areas:
				var intersect := rect.intersection(area)
				if intersect.has_area():
					overlap = maxf(overlap, intersect.get_area() / rect.get_area())
		var target := lerpf(1.0, GUARDIAN_MIN_FILL, smoothstep(0.01, 0.24, overlap))
		var prior: float = _guardian_fill.get(key, 1.0)
		var next := target if reduced else move_toward(prior, target, delta * GUARDIAN_FADE_SPEED)
		if not is_equal_approx(prior, next):
			_guardian_fill[key] = next
			changed = true
	if changed:
		queue_redraw()


func guardian_fill(key: StringName) -> float:
	return _guardian_fill.get(key, 1.0)


func _guardian_key_style(key: StringName, pressed: bool) -> StyleBoxFlat:
	var base := _pad_active_style if pressed else _pad_style
	var fill := guardian_fill(key)
	if fill >= 0.999:
		return base
	# Reuse one style resource per key and held state, no per-frame allocation.
	var style_key := "%s:%s" % [key, pressed]
	if not _guardian_styles.has(style_key):
		_guardian_styles[style_key] = base.duplicate()
	var style: StyleBoxFlat = _guardian_styles[style_key]
	var tint := base.bg_color
	tint.a *= fill
	style.bg_color = tint
	return style


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_PAUSABLE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pad_style = _key_style(Color("12232fde"), Color("e1e4d590"))
	_pad_active_style = _key_style(Color("553918f9"), Color("ffdb83"))
	_move_hint = _hint_label("←  ●  →")
	_action_hint = _hint_label("Salta · Salta otra vez")
	_move_hint.accessibility_name = "Arrastra para moverte, mantén arriba para trepar y abajo para agacharte. Toca el lado opuesto para coger o lanzar."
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
	input_source.direct_touch_scheme = not settings.classic_touch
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
	_layout_direct()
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
		var age_before: float = pointer.age
		pointer.age += delta
		if pointer.mode == &"action" and age_before <= TAP_SECONDS and pointer.age > TAP_SECONDS:
			queue_redraw()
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
	if not settings.classic_touch:
		return _begin_direct(index, point)
	var separate := not settings.legacy_touch_zones
	var movement_side := _is_classic_movement_side(point)
	var mode: StringName = &"jump"
	if separate and not movement_side:
		mode = &"jump" if control_rect(&"jump").has_point(point) else &"action"
		for contact: Dictionary in _pointers.values():
			if contact.mode == mode:
				return false
	if movement_side:
		mode = &"swim_pending" if input_source.swimming else &"pending"
	_pointers[index] = {"origin": point, "start": point, "point": point,
		"axis_reference": point, "max_distance": 0.0,
		"age": 0.0, "mode": mode, "gate_start": input_source.gate_action_available(), "may_tap": (mode == &"action" and _can_use_action())
			or (not separate and (mode == &"pending"
			or (mode == &"swim_pending" and _can_use_action())))}
	if mode == &"jump":
		input_source.touch_jump_held = true
		input_source.request_tap_jump()
	queue_redraw()
	return true


func _is_classic_movement_side(point: Vector2) -> bool:
	return ((point.x < _play_area.get_center().x) != settings.left_handed) != settings.legacy_touch_zones


func _can_use_action() -> bool:
	return not input_source.swimming or input_source.aquatic_items or input_source.gate_action_available()


func _action_pulse(gate_context: int = -1) -> void:
	if OS.has_feature("android") and OS.is_debug_build():
		print("SUPER_DIEGO_ACTION_TOUCH")
	input_source.set_touch_action(&"grab_throw", true, gate_context)
	input_source.set_touch_action(&"grab_throw", false)


func _move_pointer(index: int, point: Vector2) -> void:
	var pointer: Dictionary = _pointers[index]
	if not settings.classic_touch:
		pointer.point = point
		_sync_direct()
		queue_redraw()
		return
	var previous: Vector2 = pointer.point
	pointer.point = point
	pointer.max_distance = maxf(pointer.max_distance, point.distance_to(pointer.start))
	if pointer.mode in [&"action", &"jump"]:
		queue_redraw()
		return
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
	if not settings.classic_touch:
		# El pulgar de dirección sigue siendo el mismo. Un salto mantenido
		# no se transforma en un nuevo toque o en una orden guardada.
		_sync_direct()
		queue_redraw()
		return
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
	if not settings.classic_touch:
		_pointers.erase(index)
		if _movement_pointer == index:
			_movement_pointer = NO_POINTER
		_sync_direct()
		queue_redraw()
		return
	if not canceled:
		_move_pointer(index, point)
	var pointer: Dictionary = _pointers[index]
	var is_action_tap: bool = pointer.mode == &"action" and _can_use_action() 		and _play_area.has_point(point) and not _is_classic_movement_side(point) 		and not control_rect(&"jump").has_point(point)
	if settings.legacy_touch_zones:
		is_action_tap = pointer.mode == &"pending" or (pointer.mode == &"swim_pending"
			and input_source.swimming and _can_use_action())
	if not canceled and is_action_tap and bool(pointer.may_tap) \
			and pointer.max_distance <= _tap_slop and pointer.age <= TAP_SECONDS:
		# Confirmar al soltar evita disparar al deslizar o al cruzar el botón Salto.
		_action_pulse(int(pointer.get("gate_start", false)))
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
	_pad_direct = Vector2.ZERO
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
	if not is_instance_valid(settings) or not is_instance_valid(input_source):
		return
	if not settings.classic_touch:
		_draw_direct()
		return
	# Acción admite toda su mitad, excepto el botón dedicado al salto.
	if not settings.legacy_touch_zones:
		var action_held := false
		for contact: Dictionary in _pointers.values():
			action_held = action_held or (contact.mode == &"action"
				and contact.max_distance <= _tap_slop and contact.age <= TAP_SECONDS)
		_draw_action_keys(action_held)
	for pointer in _pointers.values():
		var point: Vector2 = pointer.point
		if pointer.mode == &"swim":
			var origin: Vector2 = pointer.origin
			var tip := origin + (point - origin).limit_length(_travel)
			draw_arc(origin, _travel, 0, TAU, 48, Color(0.08, 0.27, 0.33, 0.72), 5, true)
			draw_arc(origin, _travel, 0, TAU, 48, Color(0.68, 0.94, 1.0, 0.76), 1.6, true)
			draw_line(origin, tip, Color(0.75, 0.95, 1.0, 0.76), 2.5, true)
			MARK.paint(self, MARK.Kind.SET, tip, 23)
		elif pointer.mode in [&"move", &"climb"]:
			var origin: Vector2 = pointer.origin
			draw_line(origin-Vector2(_travel, 0), origin+Vector2(_travel, 0), Color("142e37"), 14, true)
			draw_line(origin-Vector2(_travel, 0), origin+Vector2(_travel, 0), Color("d5e6df"), 2, true)
			MARK.paint(self, MARK.Kind.SET, origin + Vector2(clampf(point.x - origin.x, -_travel, _travel), 0), 26)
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




func _layout_direct() -> void:
	_button_rects.clear()
	if _play_area.size.x < 260.0 or _play_area.size.y < 180.0:
		return
	var short_side := minf(_play_area.size.y, _play_area.size.x)
	_pad_unit = clampf(short_side * 0.104 * settings.gesture_scale, 46.0,
		minf(97.0, _play_area.size.x * 0.138))
	var side := 1.0 if settings.left_handed else -1.0
	var left := _play_area.position.x
	var right := _play_area.end.x
	var bottom := _play_area.end.y
	var pad_side := right if settings.left_handed else left
	var button_side := left if settings.left_handed else right
	_pad_center = Vector2(pad_side - side * (_pad_unit * 1.5 + 13.0), bottom - _pad_unit * 1.5 - 12.0)
	var directions := {
		&"left": Vector2.LEFT, &"right": Vector2.RIGHT, &"up": Vector2.UP, &"down": Vector2.DOWN,
	}
	for key: StringName in directions:
		var offset: Vector2 = directions[key]
		_button_rects[key] = _centered_rect(_pad_center + offset * _pad_unit, _pad_unit - 5.0)
	_button_rects[&"pad"] = _centered_rect(_pad_center, _pad_unit * 3.0)
	var jump_size := _pad_unit * 1.31
	var action_size := maxf(_pad_unit * 1.02, 48.0)
	var jump_x := button_side + side * (13.0 + jump_size * 0.5)
	var action_x := jump_x + side * (jump_size * 0.5 + action_size * 0.5 + 14.0)
	_button_rects[&"jump"] = _centered_rect(Vector2(jump_x, bottom - jump_size * 0.5 - 17.0), jump_size)
	_button_rects[&"action"] = _centered_rect(Vector2(action_x, bottom - action_size * 0.5 - 46.0), action_size)
	if OS.has_feature("android") and OS.is_debug_build():
		var line := "SUPER_DIEGO_TOUCH mode=legacy"
		if settings.classic_touch and not settings.legacy_touch_zones:
			var at := control_rect(&"jump").get_center() / size
			line = "SUPER_DIEGO_TOUCH mode=classic jump=%.5f,%.5f" % [at.x, at.y]
		elif not settings.classic_touch:
			var fields := PackedStringArray()
			for key: StringName in [&"left", &"right", &"down", &"jump", &"action"]:
				var at := control_rect(key).get_center() / size
				fields.append("%s=%.5f,%.5f" % [key, at.x, at.y])
			line = "SUPER_DIEGO_PAD " + " ".join(fields)
		if _trace_layout != line:
			_trace_layout = line
			print(line)


func _centered_rect(center: Vector2, width: float) -> Rect2:
	var square := Vector2.ONE * width
	return Rect2(center - square * 0.5, square)


## Coordenadas del lienzo lógico, también usadas para probar el APK sin trucos.
func control_rect(key: StringName) -> Rect2:
	return _button_rects.get(key, Rect2())


func _key_style(fill: Color, outline: Color) -> StyleBoxFlat:
	var visual := StyleBoxFlat.new()
	visual.bg_color = fill
	visual.border_color = outline
	visual.set_border_width_all(2)
	visual.border_width_bottom = 4
	visual.set_corner_radius_all(14)
	return visual


func _begin_direct(index: int, point: Vector2) -> bool:
	var mode: StringName
	if control_rect(&"jump").has_point(point):
		mode = &"jump"
	elif control_rect(&"action").has_point(point):
		mode = &"action"
	elif control_rect(&"pad").has_point(point):
		mode = &"pad"
	else:
		return false
	# Un botón no se vuelve a disparar si recibe otra huella sin soltarse.
	for pointer: Dictionary in _pointers.values():
		if pointer.mode == mode:
			return false
	_pointers[index] = {"mode": mode, "point": point, "age": 0.0}
	if mode == &"pad":
		_movement_pointer = index
	elif mode == &"jump":
		input_source.request_tap_jump(false)
	elif mode == &"action" and _can_use_action():
		_action_pulse()
	_sync_direct()
	queue_redraw()
	return true


func _sync_direct() -> void:
	var pressed_jump := false
	for pointer: Dictionary in _pointers.values():
		pressed_jump = pressed_jump or pointer.mode == &"jump"
	input_source.touch_jump_held = pressed_jump
	input_source.touch_variable_jump_held = pressed_jump and not input_source.swimming
	_pad_direct = Vector2.ZERO
	if _pointers.has(_movement_pointer):
		var point: Vector2 = _pointers[_movement_pointer].point
		_pad_direct = (point - _pad_center) / _pad_unit
	var in_water := input_source.swimming
	var axis := signf(_pad_direct.x) if absf(_pad_direct.x) >= 0.44 else 0.0
	input_source.set_touch_axis(0.0 if in_water else axis)
	input_source.set_touch_action(&"run", false)
	input_source.set_touch_action(&"crouch", not in_water and _pad_direct.y >= 0.59)
	input_source.set_touch_action(&"climb_up", not in_water and _pad_direct.y <= -0.59)
	var aim := _pad_direct.limit_length()
	# Mantiene diagonales continuas y un centro físicamente neutro.
	var amount := smoothstep(0.10, 0.91, aim.length())
	input_source.set_virtual_swim_direction(aim.normalized() * amount if in_water else Vector2.ZERO)


func _draw_direct() -> void:
	if _button_rects.is_empty():
		return
	var in_water := input_source.swimming
	if in_water:
		var radius := _pad_unit * 1.12
		var water_back := Color("12232fbc")
		water_back.a *= guardian_fill(&"pad")
		draw_circle(_pad_center, radius, water_back, true, -1.0, true)
		draw_arc(_pad_center, radius, 0, TAU, 48, Color("c2e6e9a1"), 2, true)
		for direction: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			var end := _pad_center + radius * direction
			draw_line(end - direction * 11.0, end - direction * 5.0, Color("c2e6e9ce"), 2.0, true)
		var tip := _pad_center + _pad_direct.limit_length() * radius * 0.67
		MARK.paint(self, MARK.Kind.SET, tip, radius * 0.55)
	else:
		_draw_key(&"left", "", _pad_direct.x <= -0.44, 0.0)
		_draw_key(&"right", "", _pad_direct.x >= 0.44, 0.0)
		_draw_key(&"up", "", _pad_direct.y <= -0.59, 0.0)
		_draw_key(&"down", "", _pad_direct.y >= 0.59, 0.0)
	var action_held := false
	for pointer: Dictionary in _pointers.values():
		action_held = action_held or pointer.mode == &"action"
	_draw_action_keys(action_held)


func _draw_action_keys(action_held: bool) -> void:
	_draw_key(&"jump", "BRAZADA" if input_source.swimming else "SALTO", input_source.touch_jump_held, 0.205)
	if _can_use_action():
		_draw_key(&"action", "ACCIÓN", action_held, 0.23)


func _draw_key(key: StringName, label: String, pressed: bool, relative_type: float) -> void:
	var rect := control_rect(key)
	if not rect.has_area():
		return
	draw_style_box(_guardian_key_style(key, pressed), rect)
	var center := rect.get_center()
	if pressed:
		center.y += 2.0
	if DIRECTIONS.has(key):
		draw_set_transform(center, DIRECTIONS[key])
		MARK.paint(self, MARK.Kind.ARROW, Vector2.ZERO, rect.size.x * (0.56 if pressed else 0.64),
			Color(1.0, 1.0, 1.0, lerpf(0.62, 1.0, guardian_fill(key))))
		draw_set_transform(Vector2.ZERO)
		return
	var symbol := MARK.Kind.ACTION if key == &"action" else (MARK.Kind.WAVE if input_source.swimming else MARK.Kind.BOOT)
	MARK.paint(self, symbol, center - Vector2(0, rect.size.y * 0.159), rect.size.x * (0.46 if pressed else 0.52),
		Color(1.0, 1.0, 1.0, lerpf(0.62, 1.0, guardian_fill(key))))
	var font := ThemeDB.fallback_font
	var font_size := maxi(13, roundi(rect.size.x * relative_type))
	while font_size > 11 and font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > rect.size.x - 6:
		font_size -= 1
	var baseline := center.y + rect.size.y * 0.204 + (font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5
	draw_string(font, Vector2(rect.position.x, baseline), label, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, font_size, Color("fff4df"))
