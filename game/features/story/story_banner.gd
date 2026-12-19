extends CanvasLayer
## Breve sobreimpresión no modal de la historia: el juego nunca espera a
## que se lea. El botón reserva su zona ante el capturador de multitacto.

var panel: Panel
var title_label: Label
var line_label: Label
var skip_button: Button
var controls: HeroTouchControls
var _lifetime := -1.0
var _show_skip := false
var _has_message := false


func _ready() -> void:
	layer = 12
	process_mode = Node.PROCESS_MODE_PAUSABLE
	panel = Panel.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", box(Color("132d30ee"), Color("98784d")))
	add_child(panel)
	title_label = label(23, Color("f6d590"))
	line_label = label(21, Color("fff7e5"))
	panel.add_child(title_label)
	panel.add_child(line_label)
	panel.hide()
	get_viewport().size_changed.connect(_layout)
	_layout()


func display(title: String, line: String, seconds: float = 6.0) -> void:
	title_label.text = title
	line_label.text = line
	panel.accessibility_name = title + ". " + line
	_lifetime = seconds
	_has_message = true
	_layout()
	panel.show()


func enable_skip(text: String, action: Callable) -> void:
	_show_skip = true
	skip_button = new_button(text)
	skip_button.focus_mode = Control.FOCUS_NONE
	skip_button.pressed.connect(action)
	add_child(skip_button)
	if is_instance_valid(controls):
		controls.excluded_controls.append(skip_button)
	_layout()


func dismiss_skip() -> void:
	_show_skip = false
	if is_instance_valid(skip_button):
		skip_button.hide()


func _process(delta: float) -> void:
	if _lifetime <= 0.0:
		return
	_lifetime = maxf(0.0, _lifetime - delta)
	if _lifetime == 0.0:
		panel.hide()


func _notification(what: int) -> void:
	if not is_instance_valid(panel):
		return
	if what == NOTIFICATION_PAUSED:
		panel.hide()
		if is_instance_valid(skip_button):
			skip_button.hide()
	elif what == NOTIFICATION_UNPAUSED and _has_message and _lifetime != 0.0:
		panel.show()
		if is_instance_valid(skip_button) and _show_skip:
			skip_button.show()


func _layout() -> void:
	var viewport := get_viewport()
	var rect := viewport.get_visible_rect()
	var safe := DisplayServer.get_display_safe_area()
	if OS.has_feature("android") and safe.has_area():
		rect = viewport.get_screen_transform().affine_inverse() * Rect2(safe)
	var width := maxf(140.0, minf(608.0, rect.size.x - 56.0))
	var body_size := 21 if width >= 480.0 else 17
	title_label.add_theme_font_size_override("font_size", body_size + 2)
	line_label.add_theme_font_size_override("font_size", body_size)
	var text_width := width - 34.0
	var text_height := line_label.get_theme_default_font().get_multiline_string_size(
		line_label.text, HORIZONTAL_ALIGNMENT_CENTER, text_width, body_size).y
	var line_height := maxf(25.0, text_height + 6.0)
	panel.position = Vector2(rect.get_center().x - width / 2.0, rect.position.y + rect.size.y * 0.19)
	panel.size = Vector2(width, 50.0 + line_height)
	title_label.position = Vector2(17, 7)
	title_label.size = Vector2(text_width, 29)
	line_label.position = Vector2(17, 37)
	line_label.size = Vector2(text_width, line_height)
	if is_instance_valid(skip_button):
		# La esquina inferior de la banda queda lejos de Cruceta/Salto.
		skip_button.position = Vector2(rect.get_center().x - 81.0, rect.end.y - 84.0)
		skip_button.size = Vector2(162.0, 54.0)


static func label(size: int, color: Color) -> Label:
	var result := Label.new()
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result.add_theme_color_override("font_color", color)
	result.add_theme_font_size_override("font_size", size)
	return result


static func box(fill: Color, edge: Color) -> StyleBoxFlat:
	var result := StyleBoxFlat.new()
	result.bg_color = fill
	result.border_color = edge
	result.set_border_width_all(2)
	result.set_corner_radius_all(13)
	result.content_margin_left = 22
	result.content_margin_right = 22
	result.content_margin_top = 9
	result.content_margin_bottom = 10
	return result


static func new_button(text: String) -> Button:
	var result := Button.new()
	result.text = text
	result.add_theme_font_size_override("font_size", 19)
	result.add_theme_stylebox_override("normal", box(Color("173c38"), Color("a4c493")))
	result.add_theme_stylebox_override("hover", box(Color("24564a"), Color("ffd97b")))
	result.add_theme_stylebox_override("pressed", box(Color("31705c"), Color("fff0b0")))
	var focus := box(Color.TRANSPARENT, Color("ffe198"))
	focus.set_border_width_all(3)
	result.add_theme_stylebox_override("focus", focus)
	result.custom_minimum_size = Vector2(150, 54)
	result.accessibility_name = text
	return result
