extends "res://game/boot/main.gd"

const INTRO_SCENES: Texture2D = preload("res://game/assets/textures/entrance/adventure_scenes_v001.png")


var _dive_guide: Label
var _relief_camera_bias := 0.0
var _surface_camera_bias := 0.0
var _surface_camera_last := Vector2.INF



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
	light.set_shader_parameter("sediment", SHORE_ART.SEDIMENT)
	var slope_light := light.duplicate() as ShaderMaterial
	slope_light.set_shader_parameter("slope_mesh", true)
	for bank in active_stage.get_children():
		if bank is ForestPlatform and bank.sand_texture != null and bank.visible:
			if active_stage.DEFINITION.secret_grove.x >= 0.0 and CoralStage.SECRET_ART.dress_platform(
					bank, active_stage.DEFINITION.secret_grove, active_stage.DEFINITION.level_number):
				continue
			if CoralStage.SECRET_ART.dress_trench_lip(bank, active_stage, light):
				continue
			if _short_coast_shelf(bank, active_stage):
				_dress_shelf(bank)
			else:
				bank.material = light
				if bank.is_ground:
					bank.sand_subsoil_texture = SHORE_ART.SEDIMENT
		if not bank.is_in_group(&"coral_physical_beach") and not bank.is_in_group(&"coral_painted_shelf"):
			continue
		for child in bank.get_children():
			if child is Polygon2D or child is Line2D:
				child.hide()
		var art := SHORE_ART.new()
		art.stage = active_stage
		art.material = slope_light
		bank.add_child(art)


func _short_coast_shelf(bank: ForestPlatform, stage: CoralStage) -> bool:
	# Leave full ground cross-sections, bays built for secrets and ferries
	# alone. Isolated platforms inside and approaching the sea are exposed rock.
	var center := bank.position.x + bank.dimensions.x * 0.5
	if stage.DEFINITION.secret_grove.x >= 0.0 and center > stage.DEFINITION.secret_grove.x - 180.0 \
			and center < stage.DEFINITION.secret_grove.x + 1690.0:
		return false
	var short := bank.dimensions.x <= 460.0 and bank.dimensions.y <= 136.0
	for water in stage.ocean_paths:
		if short and water.shore_distance(center) >= -430.0:
			return true
		if water.covers_x(center) and bank.dimensions.x <= 1100.0 and bank.dimensions.y <= 480.0 \
				and bank.position.y > water.surface_y() + 72.0 and bank.position.y < water.surface_y() + 565.0:
			return true
	return false


func _dress_shelf(bank: ForestPlatform) -> void:
	const ROCK := preload("res://game/assets/textures/environments/costa_de_coral/repisa_v002.webp")
	const OUTCROP := preload("res://game/assets/textures/environments/costa_de_coral/penasco_v002.webp")
	# Hide only the platform's original rectangle. This child's raster is
	# aligned to the same contact surface, independent of collision.
	bank.self_modulate.a = 0.0
	var art := Sprite2D.new()
	art.centered = false
	art.position.y = -2.0
	var large := bank.dimensions.y > 136.0
	art.texture = OUTCROP if large else ROCK
	var visible_depth := bank.dimensions.y + 3.0 if large else clampf(bank.dimensions.y + 3.0, 29.0, 96.0)
	if large:
		visible_depth /= 0.875
		art.position.y = -visible_depth * 0.125
	art.scale = Vector2(bank.dimensions.x, visible_depth) / art.texture.get_size()
	if bank.position.y > CoralWater.BEACH_SURFACE:
		art.modulate = Color("b0dad5")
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
	if player.coral_combat_enabled:
		# Ayuda voluntaria en pausa, nunca sobre la partida.
		guide.text += "Nado: mueve en cualquier dirección. Salto con dirección: impulso al estar sumergido; sin dirección, brazada ascendente. Acción: objetos, ruedas y portones."
		guide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var pause_box: Node = _key_hint.get_parent()
		pause_box.add_child(guide)
		pause_box.move_child(guide, 0)
		return
	guide.text += "Buceo: usa el control de dirección para nadar, también en diagonal. Brazada te impulsa. Acción recoge o lanza; apunta nadando antes de usarla. En modo clásico se mantienen los gestos de las dos mitades. No hay límite de aire.\n"
	match level_definition.level_number:
		1: guide.text += "Espera entre las dos conchas. Cuando el pez espada pliegue las aletas, esquiva la estela por arriba o abajo. La primera llave sigue bajo la balsa."
		2: guide.text += "La morena asoma antes de morder. Al abrirse la medusa, sal del círculo. Descansa junto a la rueda o sube a la superficie."
		3: guide.text += "Atrae al tiburón hacia la roca agrietada. Sube con las burbujas para esquivarlo. Entre dos conchas puedes descansar y volver a intentarlo."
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


func _update_camera(delta: float) -> void:
	super._update_camera(delta)
	if is_instance_valid(player) and not get_tree().paused:
		var coast := stage as CoralStage
		var water := coast.water_at(player.position.x)
		var shoreline := water != null and water.sealed
		_camera.limit_bottom = 2280
		if shoreline and player.position.y >= 600.0:
			# Sobre el bajío la cámara no empuja el horizonte hacia arriba:
			# primero se ve bajar el cuerpo. Sigue la zambullida ya sumergido.
			var feet := player.position.y
			var wade := 360.0 + maxf(0.0, feet - 712.0)
			var height := get_viewport_rect().size.y
			var dive := feet - minf(240.0, height / 3.0)
			var framing := lerpf(wade, dive, smoothstep(712.0, 965.0, feet))
			# La pantalla compacta no puede recortar al propio nadador
			# durante la transición sobre el bajío. Mantener el plano
			# gradual a 720 y dejar el cuerpo legible en 640×360.
			if height < 720.0:
				framing = maxf(framing, feet - 49.0 - height * 0.5 + 54.0)
			# Anticipar la siguiente terraza sólo dentro del relieve de
			# campaña. Derivar el vistazo de la velocidad física, no del
			# sentido pulsado; amortiguar tanto al entrar como al salir.
			var target := 0.0
			if stage._authored_campaign and not coast.relief_at(player.position.x,160.0).is_empty() \
				and player.position.y > water.surface_y()+110.0 and player.swim_water == water:
				target = clampf(player.velocity.y * 0.17, -48.0, 62.0)
			_relief_camera_bias = move_toward(_relief_camera_bias,target,delta*140.0)
			var half := height * 0.5
			_camera.position.y = clampf(framing+_relief_camera_bias,feet-half+35.0,feet-49.0+half-65.0)
		else:
			_relief_camera_bias = move_toward(_relief_camera_bias,0.0,delta*140.0)
		if coast.has_meta(&"coral_v9_dive_spans"):
			_preview_surface_receivers(coast, delta)


## V9 · Mirar la recepción y el agua desde las plataformas altas, no
## perseguir la línea de flotación al invertir el mando. El vistazo sólo
## afecta a la cámara de las tres aventuras mixtas; conserva el encuadre
## histórico una vez sumergido y la física del jugador en todo momento.
func _preview_surface_receivers(coast: CoralStage, delta: float) -> void:
	var feet := player.position
	var half := get_viewport_rect().size.y * 0.5
	if _surface_camera_last.is_finite() and feet.distance_to(_surface_camera_last) > 400.0:
		_surface_camera_bias = 0.0
	_surface_camera_last = feet
	var nearby := 0.0
	var sea_y := CoralWater.BEACH_SURFACE
	# Incluso al saltar desde el borde seco, mostrar la caída al canal.
	# Buscar por distancia a agua real (no a un sprite de fondo).
	for channel in coast.dive_waters:
		var distance := maxf(channel.position.x-feet.x, feet.x-channel.position.x-channel.width)
		var proximity := 1.0-smoothstep(0.0, 360.0, maxf(0.0,distance))
		if proximity > nearby:
			nearby = proximity
			sea_y = channel.surface_y()
	var weight := nearby * (1.0-smoothstep(sea_y-96.0, sea_y-18.0, feet.y))
	var base := _camera.position.y
	var maximum := maxf(0.0, feet.y-94.0+half-56.0-base)
	var desired := clampf(sea_y+36.0-half-base,0.0,minf(maximum,190.0))
	var target := desired * weight if not player.controls.swimming else 0.0
	_surface_camera_bias = move_toward(_surface_camera_bias,target,delta*300.0)
	# Fade continuo a la altura de entrada, incluso con una recepción
	# rápida: nunca aplicar el vistazo seco a un nadador sumergido.
	_camera.position.y += clampf(_surface_camera_bias,0.0,maximum)*weight



## El aviso inicial genérico de colección era una instrucción sobre la
## partida (y ocupaba media pantalla compacta). En las aventuras mixtas
## no se repite el tutorial del Bosque. Los avisos de premio real siguen.
func _show_reward_toast(text: String, introduction := false) -> void:
	if introduction and is_instance_valid(stage) and stage.has_meta(&"coral_v9_dive_spans"):
		return
	super._show_reward_toast(text, introduction)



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
			if settings.classic_touch:
				message = "Arrastra en cualquier dirección para nadar · Toca salto para subir" if wet \
					else "Llave bajo el agua · Arrastra abajo para sumergirte"
			else:
				message = "Control de dirección para nadar · Brazada para subir" if wet \
					else "Llave bajo el agua · Dirige a Diego hacia abajo"
		else:
			message = "Usa las direcciones para nadar · Salto para subir" if wet \
				else "Llave bajo el agua · Pulsa abajo para sumergirte"
		if _dive_guide.text != message:
			_dive_guide.text = message
		var width := minf(690.0, get_viewport_rect().size.x - 40.0)
		_dive_guide.size = Vector2(width, 0.0)
		_dive_guide.position = Vector2((get_viewport_rect().size.x - width) / 2.0, _top_panel.position.y + _top_panel.size.y + 8.0)
