extends "res://game/boot/main.gd"

const INTRO_SCENES: Texture2D = preload("res://game/assets/textures/entrance/adventure_scenes_v001.png")


var _dive_guide: Label


func _create_stage() -> ForestStage:
	return CoralStage.new()


func _create_backdrop() -> ForestBackdrop:
	var coast := AtlasTexture.new()
	coast.atlas = INTRO_SCENES
	var cell: Vector2 = INTRO_SCENES.get_size() / Vector2(2, 4)
	coast.region = Rect2(Vector2(cell.x, 0) + Vector2(2, 2), cell - Vector2(4, 4))
	coast.filter_clip = true
	var result := ForestBackdrop.new()
	result.background = coast
	return result


func _build_ui() -> void:
	super._build_ui()
	var guide := Label.new()
	guide.text = level_definition.subtitle.to_upper() + "\n"
	guide.text += "Buceo: arrastra en la mitad de movimiento hacia donde quieras nadar, también en diagonal. Toca en la mitad de salto para subir de un impulso. Suelta el movimiento para flotar. Con teclado o mando, usa las direcciones o salto para subir. No hay límite de aire. La primera llave está bajo el agua. "
	if level_definition.level_number == 1:
		guide.text += "Aprende en el primer canal, sin corriente. Después puedes cruzar a nado o por las balsas."
	elif level_definition.level_number == 2:
		guide.text += "La corriente del canal cambia cerca del fondo. Para subir los muelles secos, usa los elevadores."
	else:
		guide.text += "El islote separa dos corrientes opuestas. La primera llave está en el segundo tramo de agua."
	guide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var guide_box: Node = _key_hint.get_parent()
	guide_box.add_child(guide)
	guide_box.move_child(guide, 0)


	if not (stage as CoralStage).dive_waters.is_empty():
		_dive_guide = Label.new()
		_dive_guide.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_dive_guide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_dive_guide.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_dive_guide.add_theme_font_size_override("font_size", 19)
		_dive_guide.add_theme_color_override("font_color", Color("f5fff3"))
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.055, 0.18, 0.25, 0.94)
		style.set_corner_radius_all(10)
		style.content_margin_top = 6
		style.content_margin_bottom = 6
		style.content_margin_left = 10
		style.content_margin_right = 10
		_dive_guide.add_theme_stylebox_override("normal", style)
		_dive_guide.hide()
		_ui.add_child(_dive_guide)


func _process(delta: float) -> void:
	super._process(delta)
	if not is_instance_valid(_dive_guide) or not is_instance_valid(player):
		return
	var near_key := false
	for water in (stage as CoralStage).dive_waters:
		if water.has_key and player.position.x >= water.position.x - 380.0 \
				and player.position.x <= water.position.x + water.width + 95.0:
			near_key = true
			break
	_dive_guide.visible = near_key and not stage.collected_keys.has(0) and not get_tree().paused \
		and not player.dead and not player.celebrating
	if _dive_guide.visible:
		var wet := is_instance_valid(player.swim_water)
		var message: String
		if touch.visible:
			message = "Arrastra en cualquier dirección para nadar · Toca salto para subir" if wet \
				else "Llave bajo el agua · Arrastra abajo para sumergirte"
		else:
			message = "Usa las direcciones para nadar · Salto para subir" if wet \
				else "Llave bajo el agua · Pulsa abajo para sumergirte"
		if _dive_guide.text != message:
			_dive_guide.text = message
		var width := minf(690.0, get_viewport_rect().size.x - 40.0)
		_dive_guide.size = Vector2(width, 0.0)
		_dive_guide.position = Vector2((get_viewport_rect().size.x - width) / 2.0, _top_panel.position.y + _top_panel.size.y + 8.0)
