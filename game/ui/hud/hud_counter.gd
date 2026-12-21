class_name HudCounter
extends PanelContainer
## Icono reconocible y cantidad; los gestos atraviesan todo el contador.

var value_label: Label
var icon: TextureRect
var caption: String
var _filled := 0
var _slots := 0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(108, 48)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("23415b")
	style.shadow_color = Color("0b1326a0")
	style.shadow_size = 2
	style.shadow_offset = Vector2(1, 2)
	style.set_corner_radius_all(15)
	style.set_border_width_all(2)
	style.border_color = Color("568285")
	style.content_margin_left = 9
	style.content_margin_right = 9
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	add_theme_stylebox_override("panel", style)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 7)
	add_child(row)
	icon = TextureRect.new()
	icon.custom_minimum_size = Vector2(34, 34)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	value_label = Label.new()
	value_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	value_label.add_theme_font_size_override("font_size", 26)
	value_label.add_theme_color_override("font_shadow_color", Color("18232b"))
	value_label.add_theme_constant_override("shadow_offset_y", 2)
	value_label.add_theme_color_override("font_color", Color("fff4d7"))
	row.add_child(value_label)


func configure(texture: Texture2D, label: String) -> void:
	icon.texture = texture
	caption = label
	if label == "Energía" or label == "Llaves de paso":
		# La información principal se lee antes sin ocupar una fila extra.
		var chip := get_theme_stylebox("panel").duplicate() as StyleBoxFlat
		chip.bg_color = Color("293747") if label == "Energía" else Color("423a31")
		chip.border_color = Color("d38c89") if label == "Energía" else Color("e5bd78")
		add_theme_stylebox_override("panel", chip)
		value_label.add_theme_font_size_override("font_size", 28)
	accessibility_name = label
	value_label.accessibility_name = label


func set_count(current: int, total: int, details: String = "") -> void:
	if caption == "Energía" or caption == "Llaves de paso":
		if _filled != current or _slots != total:
			_filled = current
			_slots = total
			queue_redraw()
	value_label.text = "%d / %d" % [current, total]
	var description: String = "%s: %d de %d" % [caption, current, total]
	if not details.is_empty():
		description += ". " + details
	tooltip_text = description
	accessibility_description = description
	value_label.accessibility_description = description


func _draw() -> void:
	# La fila de engastes se lee incluso sin distinguir el color de la gema.
	if _slots <= 0 or _slots > 8:
		return
	var step := (size.x - 32.0) / float(_slots)
	var light := Color("ff9ba5") if caption == "Energía" else Color("ffdf80")
	for i in _slots:
		var left := Vector2(18.0 + step * i, size.y - 5.0)
		var right := left + Vector2(step - 4.0, 0)
		draw_line(left, right, Color("10192d"), 4.0, true)
		if i < _filled:
			draw_line(left, right, light, 2.5, true)
			draw_line(left, left.lerp(right, 0.32), Color("fff7db"), 1.5, true)
