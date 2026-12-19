extends "res://game/boot/main.gd"

const INTRO_SCENES: Texture2D = preload("res://game/assets/textures/entrance/adventure_scenes_v001.png")


var _dive_guide: Label
var _shore_camera_bias: float


func _create_stage() -> ForestStage:
	var result := CoralStage.new()
	result.ready.connect(_dress_actual_shores.bind(result))
	return result


func _dress_actual_shores(active_stage: CoralStage) -> void:
	const SHORE_ART = preload("res://game/features/levels/coral/coral_beach_art.gd")
	const UNDERSEA = preload("res://game/features/levels/coral/coral_sediment.gdshader")
	var submerged := PackedVector2Array()
	submerged.resize(12)
	var spans := mini(12, active_stage.ocean_paths.size())
	for i in spans:
		var water := active_stage.ocean_paths[i]
		var at := water.position.x
		submerged[i] = Vector2(at, at + water.width)
	var light := ShaderMaterial.new()
	light.shader = UNDERSEA
	light.set_shader_parameter("span_count", spans)
	light.set_shader_parameter("sea_spans", submerged)
	for bank in active_stage.get_children():
		if bank is ForestPlatform and bank.sand_texture != null and bank.visible:
			bank.material = light
			if bank.is_ground:
				bank.sand_subsoil_texture = SHORE_ART.WET_SAND
		if not bank.is_in_group(&"coral_physical_beach"):
			continue
		for child in bank.get_children():
			if child is Polygon2D or child is Line2D:
				child.hide()
		var art := SHORE_ART.new()
		art.stage = active_stage
		art.material = light
		bank.add_child(art)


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
	guide.text += "Buceo: arrastra hacia donde quieras nadar, también en diagonal. Toca en la otra mitad para una brazada ascendente. En los arrecifes, un toque corto en la mitad de movimiento recoge o lanza. Puedes nadar y apuntar antes de lanzar. Teclado y mando conservan sus acciones. No hay límite de aire.\n"
	match level_definition.level_number:
		1: guide.text += "Sigue las conchas del arrecife: alterna por encima de los pilares y por debajo de las rocas. La primera llave sigue bajo la balsa."
		2: guide.text += "Si la corriente te frena, cambia de altura: las dos capas pueden empujar en sentidos opuestos. Las conchas marcan los huecos."
		3: guide.text += "En el faro, sigue las conchas ámbar hasta el fondo de las zanjas y vuelve a subir tras la roca. La Cueva de Marea sigue siendo opcional."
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
	if is_instance_valid(player) and not get_tree().paused:
		var reveal := 0.0
		for water in (stage as CoralStage).ocean_paths:
			if water.covers_x(player.position.x) and water.has_beach_at(player.position.x):
				reveal = water.beach_reveal(player.position)
				break
		# Mostrar algo más de arena y agua al vadear; con nado libre vuelve
		# el seguimiento vertical normal. Sin tirón al cambiar de estado.
		var target := 68.0 * sin(reveal * PI)
		_shore_camera_bias = move_toward(_shore_camera_bias, target, delta * 155.0)
		_camera.position.y += _shore_camera_bias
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
