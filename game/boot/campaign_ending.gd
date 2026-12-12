extends Control
## Cierre rejugable; no altera guardados ni acredita una victoria nueva.

const MAP := preload("res://game/assets/textures/world_map/adventure_islands_v001.webp")


var progress: LevelProgress


func _ready() -> void:
	if progress == null:
		progress = LevelProgress.new()
	if not progress.is_completed("world_08_boss"):
		_return_to_map.call_deferred()
		return
	var backdrop := TextureRect.new()
	backdrop.texture = MAP
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var cover := ColorRect.new()
	cover.color = Color("081d28bc")
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cover)
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var content := VBoxContainer.new()
	content.custom_minimum_size.x = 360
	content.add_theme_constant_override("separation", 20)
	center.add_child(content)
	_add_label(content, "SUPER DIEGO", 22, Color("f5c982"))
	_add_label(content, "¡Los ocho mundos, a salvo!", 42, Color("fff3dc"))
	_add_label(content, "Diego vuelve al mapa. Las aventuras quedan abiertas para rejugar\ny descubrir lo que se escondía por el camino.", 23, Color("e1f4f4"))
	_add_label(content, "Juego Diego · Creado con Godot\nGracias por jugar", 18, Color("c5dcdb"))
	var back := Button.new()
	back.text = "Volver al mapa"
	back.custom_minimum_size.y = 56
	back.add_theme_font_size_override("font_size", 23)
	back.pressed.connect(_return_to_map)
	content.add_child(back)
	back.grab_focus()


func _add_label(parent: Node, words: String, size: int, color: Color) -> void:
	var label := Label.new()
	label.text = words
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_return_to_map()
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_return_to_map()


func _return_to_map() -> void:
	if not is_inside_tree():
		return
	var map: Control = load("res://game/boot/entrance.tscn").instantiate()
	map.set("initial_page", &"map")
	get_tree().root.add_child(map)
	get_tree().current_scene = map
	queue_free()
