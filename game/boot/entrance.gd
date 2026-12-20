extends Control
## Entrada -> mapa -> aventura. El nivel no se carga hasta una selección válida.

const PAPER_ART := preload("res://game/ui/menus/adventure_paper.gd")
const FILM := preload("res://game/boot/entrance_film.gd")
const FILM_REVISION := 1
const STORY := preload("res://game/features/story/campaign_story.gd")
const PROLOGUE_SCENE := "res://game/boot/tuti_prologue.tscn"
const PROLOGUE_LAMP := preload("res://game/assets/textures/environments/campaign/markers/faroles_v002.webp")
const PROLOGUE_HEIGHT := 62.0
const MAP_HEADER_HEIGHT := 76.0
const MAP_SECTION_GAP := 10.0

var initial_page: StringName = &"intro"
var page: StringName = &"intro"
var film_state_path := "user://intro_cine.cfg"
var film_asset := FILM.ASSET
var _film: FILM
var _film_seen := false
var settings: ControlSettings
var intro: AdventureIntro
var world_map: AdventureWorldMap
var play_button: Button
var back_button: Button
var motion_button: Button
var _replay_button: Button
var _prologue_button: Button
var _prologue_action: Control
var _map_final_button: Button
var _map_binding: Control
var _title: Label
var _hero_title: SuperheroTitle
var _eyebrow: Label
var _subtitle: Label
var _status: Label
var _loading: bool = false
var _safe := Rect2()


func _ready() -> void:
	settings = ControlSettings.new()
	add_child(settings)
	var film_state := ConfigFile.new()
	if film_state.load(film_state_path) == OK:
		_film_seen = int(film_state.get_value("entrada", "vista", 0)) >= FILM_REVISION
	_build_theme()
	var background := ColorRect.new()
	background.color = Color("0a2933")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	_map_binding = Control.new()
	_map_binding.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map_binding.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_map_binding)
	PAPER_ART.decorate(_map_binding, &"map_edge")
	intro = AdventureIntro.new()
	intro.accessibility_name = "Diego explora ocho escenarios de aventura, escapa de Moflete y esquiva a Nóctilo. Corre, salta y se balancea en una liana. Puedes ir al mapa en cualquier momento."
	add_child(intro)
	world_map = AdventureWorldMap.new()
	add_child(world_map)
	world_map.world_requested.connect(_request_world)
	_title = _label("", 88, Color("fff2cd"))
	_title.add_theme_font_override("font", PAPER_ART.title_font())
	_hero_title = SuperheroTitle.new()
	add_child(_hero_title)
	_eyebrow = _label("OCHO MUNDOS · UNA GRAN AVENTURA", 19, Color("e4b968"))
	_subtitle = _label("", 24, Color("c4dcd9"))
	_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status = _label("", 19, Color("e0e6d9"))
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	play_button = _button("Jugar ahora", _play_now)
	play_button.name = "PlayNow"
	play_button.accessibility_name = "Jugar ahora. Ver la introducción la primera vez y abrir el mapa de mundos"
	play_button.add_theme_font_size_override("font_size", 30)
	var primary := _style(Color("edbb60"), Color("ffe3a3"))
	play_button.add_theme_stylebox_override("normal", primary)
	play_button.add_theme_color_override("font_color", Color("173d37"))
	play_button.add_theme_color_override("font_hover_color", Color("173d37"))
	play_button.add_theme_color_override("font_focus_color", Color("173d37"))
	play_button.add_theme_color_override("font_pressed_color", Color("173d37"))
	play_button.add_theme_stylebox_override("hover", _style(Color("ffdb8c"), Color("fff1c7")))
	back_button = _button("‹  Inicio", show_intro)
	back_button.name = "BackToIntro"
	motion_button = _button("", _toggle_motion)
	motion_button.name = "ReducedMotion"
	_replay_button = _button("Ver historia de Tuti", _play_film.bind(false))
	_replay_button.accessibility_name = "Ver la película de Diego y Tuti subtitulada"
	_build_prologue_button()
	_map_final_button = _button("Rescatar a Tuti", _open_mission_final)
	_map_final_button.accessibility_name = "Abrir el desenlace sin repetir la victoria sobre Calderón"
	get_viewport().size_changed.connect(_layout)
	_apply_motion()
	if initial_page == &"map":
		show_map()
	else:
		show_intro()


func _label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	add_child(label)
	return label


func _button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(80, 52)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.pressed.connect(action)
	add_child(button)
	return button


func _build_prologue_button() -> void:
	# La antigua acción de historia tiene un solo destino en el mapa y no
	# forma parte del catálogo de islas ni de sus desbloqueos.
	_prologue_button = _button("Mundo 0 · El farol de Tuti", _open_prologue)
	_prologue_button.name = "PlayTutiPrologue"
	_prologue_button.accessibility_name = "Mundo cero. El farol de Tuti. Jugar prólogo"
	_prologue_button.accessibility_description = "Disponible desde el principio. Puedes volver a jugarlo sin cambiar el avance de los mundos."
	_prologue_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_prologue_button.add_theme_font_size_override("font_size", 25)
	_prologue_button.add_theme_constant_override("h_separation", 13)
	_prologue_button.add_theme_constant_override("icon_max_width", 42)
	var lamp := AtlasTexture.new()
	lamp.atlas = PROLOGUE_LAMP
	lamp.region = Rect2(0, 0, 192, 220)
	lamp.filter_clip = true
	_prologue_button.icon = lamp
	var fills := [Color("4e3827"), Color("624733"), Color("3b2b20")]
	var borders := [Color("d4ae69"), Color("ffe4a0"), Color("ffe4a0")]
	var states := ["normal", "hover", "pressed"]
	for i in states.size():
		var card := _style(fills[i], borders[i])
		card.content_margin_left = 16
		card.border_width_bottom = 3
		_prologue_button.add_theme_stylebox_override(states[i], card)
	# El rótulo de la derecha es decoración del mismo botón, no un segundo foco.
	_prologue_action = Control.new()
	_prologue_action.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prologue_action.draw.connect(_draw_prologue_action)
	_prologue_button.add_child(_prologue_action)


func _draw_prologue_action() -> void:
	var font: Font = _prologue_button.get_theme_default_font()
	var text := "Jugar prólogo  ›"
	var font_size := 19
	var metrics := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size)
	var origin := Vector2(_prologue_action.size.x - metrics.x, (PROLOGUE_HEIGHT - metrics.y) / 2.0 + font.get_ascent(font_size))
	_prologue_action.draw_string(font, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, Color("ffe4a0"))



func _style(fill: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.set_corner_radius_all(14)
	style.set_border_width_all(2)
	style.border_color = border
	style.content_margin_left = 12
	style.content_margin_right = 12
	return style


func _build_theme() -> void:
	var palette := Theme.new()
	palette.default_font_size = 19
	palette.set_stylebox("normal", "Button", _style(Color(0.025, 0.12, 0.14, 0.96), Color("638d88")))
	palette.set_stylebox("hover", "Button", _style(Color("245456"), Color("ffe3a3")))
	palette.set_stylebox("pressed", "Button", _style(Color("346563"), Color("fff2cd")))
	var focus := _style(Color(0, 0, 0, 0), Color("ffe49a"))
	focus.set_border_width_all(4)
	palette.set_stylebox("focus", "Button", focus)
	palette.set_color("font_color", "Button", Color("fff2cd"))
	palette.set_color("font_hover_color", "Button", Color("ffffff"))
	theme = palette


func show_intro() -> void:
	if _loading:
		return
	page = &"intro"
	intro.set_reduced_motion(settings.menu_reduced_motion)
	motion_button.show()
	_eyebrow.show()
	_subtitle.show()
	_status.show()
	# El ciclo explícito del mapa no debe atrapar Tab cuando las islas están ocultas.
	motion_button.focus_next = NodePath()
	motion_button.focus_previous = NodePath()
	intro.show()
	_title.hide()
	_hero_title.show()
	world_map.hide()
	_map_binding.hide()
	play_button.show()
	back_button.hide()
	_replay_button.show()
	_prologue_button.hide()
	_map_final_button.hide()
	_hero_title.restart()
	_subtitle.text = "Sigue los faroles.\nRescata a la abuela Tuti."
	_eyebrow.text = "OCHO MUNDOS · EL RESCATE DE TUTI"
	_status.text = ""
	_layout()
	play_button.grab_focus()
	_log_intro_ready.call_deferred()


func show_map() -> void:
	if _loading:
		return
	page = &"map"
	motion_button.show()
	_eyebrow.show()
	_status.show()
	intro.hide()
	_title.show()
	_hero_title.hide()
	world_map.show()
	_map_binding.show()
	play_button.hide()
	back_button.show()
	_replay_button.hide()
	_prologue_button.show()
	_map_final_button.visible = world_map.progress.is_completed("world_08_boss")
	_map_final_button.text = "Repetir desenlace" if world_map.progress.is_completed(STORY.RESCUE_ID) else "Rescatar a Tuti"
	_title.text = "Elige tu mundo"
	_eyebrow.text = "LAS AVENTURAS DE DIEGO"
	_subtitle.text = ""
	_status.text = "Recorridos de prueba · Los jefes pendientes no están incluidos." if WorldCatalog.preview_routes() else STORY.objective_for_map(world_map.progress)
	_layout()
	_link_map_focus()
	_prologue_button.grab_focus()
	_log_map_ready.call_deferred()


func _link_map_focus() -> void:
	var ordered: Array[Button] = [_prologue_button]
	ordered.append_array(world_map.world_buttons)
	if _map_final_button.visible:
		ordered.append(_map_final_button)
	ordered.append(back_button)
	ordered.append(motion_button)
	for i in ordered.size():
		var button := ordered[i]
		button.focus_next = button.get_path_to(ordered[(i + 1) % ordered.size()])
		button.focus_previous = button.get_path_to(ordered[posmod(i - 1, ordered.size())])
	var forest := world_map.world_buttons[0]
	_prologue_button.focus_neighbor_bottom = _prologue_button.get_path_to(forest)
	for i in world_map.world_buttons.size():
		if WorldCatalog.WORLDS[i].cell.y == 0:
			var island := world_map.world_buttons[i]
			island.focus_neighbor_top = island.get_path_to(_prologue_button)


func _log_intro_ready() -> void:
	var point: Vector2 = play_button.get_global_rect().get_center() / get_viewport_rect().size
	print("SUPER_DIEGO_ENTRANCE_READY play=%.4f,%.4f" % [point.x, point.y])


func _log_map_ready() -> void:
	var point: Vector2 = world_map.world_buttons[0].get_global_rect().get_center() / get_viewport_rect().size
	var locked: Vector2 = world_map.world_buttons[2].get_global_rect().get_center() / get_viewport_rect().size
	print("SUPER_DIEGO_MAP_READY worlds=8 unlocked=world_01,world_02 forest=%.4f,%.4f locked=%.4f,%.4f" % [point.x, point.y, locked.x, locked.y])
	if _prologue_button.is_visible_in_tree():
		var prologue: Vector2 = _prologue_button.get_global_rect().get_center() / get_viewport_rect().size
		print("SUPER_DIEGO_PROLOGUE_TILE center=%.4f,%.4f" % [prologue.x, prologue.y])


func _toggle_motion() -> void:
	settings.menu_reduced_motion = not settings.menu_reduced_motion
	settings.save()
	_apply_motion()


func _play_now() -> void:
	if _film_seen or settings.menu_reduced_motion:
		show_map()
	else:
		_play_film(true)


func _play_film(continue_to_map: bool) -> void:
	if page != &"intro" or is_instance_valid(_film) or _loading:
		return
	page = &"film"
	intro.set_reduced_motion(true)
	for control: Control in [intro, _hero_title, play_button, _replay_button, motion_button, _subtitle, _eyebrow, _status]:
		control.hide()
	_film = FILM.new()
	_film.name = "StoryFilm"
	_film.ended.connect(_finish_film.bind(continue_to_map))
	add_child(_film)
	_film.begin(settings.music_volume, _safe, film_asset)


func _finish_film(viewed: bool, continue_to_map: bool) -> void:
	if not is_instance_valid(_film):
		return
	remove_child(_film)
	_film.queue_free()
	_film = null
	if viewed and not _film_seen:
		_film_seen = true
		var film_state := ConfigFile.new()
		film_state.set_value("entrada", "vista", FILM_REVISION)
		if film_state.save(film_state_path) != OK:
			push_warning("No se pudo guardar la preferencia de la película de entrada.")
	if continue_to_map:
		show_map()
	else:
		show_intro()
		_replay_button.grab_focus()
		if not viewed:
			_status.text = "No se pudo reproducir la historia. Puedes jugar ahora."


func _open_prologue() -> void:
	_open_map_scene(PROLOGUE_SCENE, "Preparando el prólogo…", "No se pudo abrir el prólogo. Vuelve a intentarlo.")


func _open_mission_final() -> void:
	if _loading or not world_map.progress.is_completed("world_08_boss"):
		return
	_loading = true
	var ending: Control = load("res://game/boot/campaign_ending.tscn").instantiate()
	ending.set("progress", world_map.progress)
	get_tree().root.add_child(ending)
	get_tree().current_scene = ending
	queue_free()


func _apply_motion() -> void:
	intro.set_reduced_motion(settings.menu_reduced_motion)
	_hero_title.reduced_motion = settings.menu_reduced_motion
	_hero_title.queue_redraw()
	world_map.reduced_motion = settings.menu_reduced_motion
	motion_button.text = "Movimiento reducido: sí" if settings.menu_reduced_motion else "Movimiento reducido: no"
	motion_button.accessibility_name = motion_button.text + ". Cambiar animación del menú"
	_replay_button.visible = page == &"intro"


func _layout() -> void:
	_safe = Rect2(Vector2.ZERO, get_viewport_rect().size)
	var physical: Rect2i = DisplayServer.get_display_safe_area()
	if OS.has_feature("android") and physical.has_area():
		_safe = get_viewport().get_screen_transform().affine_inverse() * Rect2(physical)
	if page == &"film":
		if is_instance_valid(_film):
			_film.reflow(_safe)
		return
	var margin := Vector2(32, 20)
	var area := Rect2(_safe.position + margin, _safe.size - margin * 2)
	motion_button.position = Vector2(area.end.x - 268, area.position.y)
	motion_button.size = Vector2(268, 52)
	back_button.position = area.position
	back_button.size = Vector2(122, 52)
	_status.position = Vector2(area.position.x, area.end.y - 44)
	_status.size = Vector2(area.size.x, 44)
	if page == &"map":
		_title.add_theme_font_size_override("font_size", 36)
		_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var header_inset := motion_button.size.x + 16.0
		_title.position = Vector2(area.position.x + header_inset, area.position.y + 19)
		_title.size = Vector2(area.size.x - 2.0 * header_inset, 52)
		_eyebrow.position = Vector2(area.position.x + header_inset, area.position.y - 2)
		_eyebrow.size = Vector2(area.size.x - 2.0 * header_inset, 28)
		_eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var prologue_width := minf(area.size.x, 550.0)
		_prologue_button.position = area.position + Vector2((area.size.x - prologue_width) * 0.5, MAP_HEADER_HEIGHT)
		_prologue_button.size = Vector2(prologue_width, PROLOGUE_HEIGHT)
		_prologue_action.position = Vector2(0, 0)
		_prologue_action.size = Vector2(prologue_width - 18.0, PROLOGUE_HEIGHT)
		_prologue_action.queue_redraw()
		# La tarjeta usa su propia fila, nunca tapa las ilustraciones ni los blancos de toque.
		var islands_top := MAP_HEADER_HEIGHT + PROLOGUE_HEIGHT + MAP_SECTION_GAP
		world_map.position = area.position + Vector2(0, islands_top)
		world_map.size = Vector2(area.size.x, area.size.y - islands_top - (56 if _map_final_button.visible else 44))
		if _map_final_button.visible:
			_map_final_button.position = Vector2(area.end.x - 200, area.end.y - 54)
			_map_final_button.size = Vector2(200, 54)
			_status.size.x -= 219.0
	else:
		_title.add_theme_font_size_override("font_size", 88)
		_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_title.position = area.position + Vector2(30, area.size.y * 0.20)
		_title.size = Vector2(area.size.x * 0.43, 220)
		_hero_title.position = _title.position - Vector2(18, 10)
		_hero_title.size = Vector2(area.size.x * 0.43, 230)
		_eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_eyebrow.position = _title.position - Vector2(0, 40)
		_eyebrow.size = Vector2(480, 30)
		_subtitle.position = _title.position + Vector2(0, 225)
		_subtitle.size = Vector2(area.size.x * 0.42, 75)
		play_button.position = _subtitle.position + Vector2(0, 88)
		play_button.size = Vector2(330, 72)
		_replay_button.position = play_button.position + Vector2(0, 87)
		_replay_button.size = Vector2(255, 54)
		intro.position = _safe.position
		intro.size = _safe.size


func _request_world(world_id: String) -> void:
	if _loading:
		return
	var target: String = WorldCatalog.scene_for(world_id, world_map.progress, WorldCatalog.preview_routes())
	if target.is_empty():
		_status.text = WorldCatalog.unavailable_reason(world_id, world_map.progress)
		return
	_open_map_scene(target, "Preparando aventura…", "No se pudo abrir la aventura. Vuelve a intentarlo.")


func _open_map_scene(target: String, wait_text: String, error_text: String) -> void:
	if _loading:
		return
	_loading = true
	_status.text = wait_text
	var controls: Array[Button] = [_prologue_button, back_button, motion_button, _map_final_button]
	controls.append_array(world_map.world_buttons)
	var focused: Control = get_viewport().gui_get_focus_owner()
	for button in controls:
		button.disabled = true
	# Mostrar la carga antes de importar el escenario. Ignorar dobles pulsaciones.
	await get_tree().process_frame
	await get_tree().process_frame
	var error := ERR_FILE_NOT_FOUND
	if ResourceLoader.exists(target, "PackedScene"):
		error = get_tree().change_scene_to_file(target)
	if error != OK:
		_loading = false
		for button in controls:
			button.disabled = false
		if is_instance_valid(focused):
			focused.grab_focus()
		_status.text = error_text


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pause"):
		if page == &"map":
			show_intro()
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_instance_valid(back_button):
		if page == &"map":
			show_intro()


