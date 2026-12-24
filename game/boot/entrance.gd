extends Control
## Entrada -> mapa -> aventura. El nivel no se carga hasta una selección válida.

const MARK := preload("res://game/ui/menus/phase_picker_icon.gd")
const PAPER_ART := preload("res://game/ui/menus/adventure_paper.gd")
const FILM := preload("res://game/boot/entrance_film.gd")
const STORY := preload("res://game/features/story/campaign_story.gd")
const TITLE_COVER := preload("res://game/ui/menus/title_cover_b.gd")
const SETTINGS_ICON := preload("res://game/assets/textures/entrance/settings_icon.svg")
const PROLOGUE_SCENE := "res://game/boot/tuti_prologue.tscn"
const PROLOGUE_LAMP := preload("res://game/assets/textures/environments/campaign/markers/faroles_v002.webp")
const PROLOGUE_HEIGHT := 62.0
const MAP_HEADER_HEIGHT := 76.0
const MAP_SECTION_GAP := 10.0

var initial_page: StringName = &"intro"
var page: StringName = &"intro"
var film_asset := FILM.ASSET
var _film: FILM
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
var _cover: TITLE_COVER
var _cover_clock := 0.0
var _showcase := false
var _settings_button: Button
var _settings_panel: Panel
var _settings_done: Button
var _settings_label: Label


func _ready() -> void:
	settings = ControlSettings.new()
	add_child(settings)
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
	_cover = TITLE_COVER.new()
	_cover.name = "TitleCover"
	add_child(_cover)
	world_map = AdventureWorldMap.new()
	add_child(world_map)
	world_map.world_requested.connect(_request_world)
	_title = _label("", 88, Color("fff2cd"))
	_title.add_theme_font_override("font", PAPER_ART.title_font())
	_hero_title = SuperheroTitle.new()
	_hero_title.name = "SuperDiegoTitle"
	add_child(_hero_title)
	_eyebrow = _label("OCHO MUNDOS · UNA GRAN AVENTURA", 19, Color("e4b968"))
	_eyebrow.name = "TitleEyebrow"
	_subtitle = _label("", 24, Color("c4dcd9"))
	_subtitle.name = "TitleSubtitle"
	_subtitle.autowrap_mode = TextServer.AUTOWRAP_OFF
	_subtitle.clip_text = true
	_subtitle.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_status = _label("", 19, Color("e0e6d9"))
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	play_button = _button("JUGAR", show_map)
	play_button.name = "PlayNow"
	MARK.on_button(play_button, MARK.Kind.PLAY, 48)
	play_button.accessibility_name = "Jugar ahora. Abrir mapa de mundos"
	play_button.add_theme_font_size_override("font_size", 30)
	var primary := _style(Color("174b50"), Color("ffe6a3"))
	play_button.add_theme_stylebox_override("normal", primary)
	play_button.add_theme_color_override("font_color", Color("fff6df"))
	play_button.add_theme_color_override("font_hover_color", Color("fff6df"))
	play_button.add_theme_color_override("font_focus_color", Color("fff6df"))
	play_button.add_theme_color_override("font_pressed_color", Color("fff6df"))
	play_button.add_theme_stylebox_override("hover", _style(Color("286d6b"), Color("fff1c7")))
	var down := PAPER_ART.enamel(Color("153c4c"), Color("ffecaf"), true)
	for state in ["pressed", "hover_pressed"]:
		play_button.add_theme_stylebox_override(state, down)
	play_button.add_theme_color_override("font_hover_pressed_color", Color("fff6df"))
	var ring := PAPER_ART.enamel(Color.TRANSPARENT, Color("142445"), true)
	ring.set_border_width_all(4)
	ring.set_expand_margin_all(2)
	play_button.add_theme_stylebox_override("focus", ring)
	back_button = _button("‹  Inicio", show_intro)
	back_button.name = "BackToIntro"
	motion_button = _button("", _toggle_motion)
	motion_button.name = "ReducedMotion"
	_replay_button = _button("", _play_film)
	_replay_button.name = "ReplayStory"
	MARK.on_button(_replay_button, MARK.Kind.BOOK, 40)
	_replay_button.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
	_replay_button.accessibility_name = "Ver la película de Diego y Tuti subtitulada"
	_settings_button = _button("", _open_settings)
	_settings_button.name = "TitleSettings"
	_settings_button.icon = SETTINGS_ICON
	_settings_button.expand_icon = true
	_settings_button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_settings_button.add_theme_constant_override("icon_max_width",40)
	_settings_button.accessibility_name = "Ajustes de portada"
	_settings_button.tooltip_text = "Ajustes"
	_replay_button.tooltip_text = "Ver historia de Tuti"
	_build_prologue_button()
	_map_final_button = _button("Rescatar a Tuti", _open_mission_final)
	_map_final_button.accessibility_name = "Abrir el desenlace sin repetir la victoria sobre Calderón"
	_build_settings()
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
	var style := PAPER_ART.enamel(fill, border)
	style.content_margin_left = 12
	style.content_margin_right = 12
	return style


func _build_theme() -> void:
	var palette := Theme.new()
	palette.default_font_size = 19
	PAPER_ART.style_enamel(palette)
	theme = palette


func show_intro() -> void:
	if _loading:
		return
	page = &"intro"
	_settings_panel.hide()
	motion_button.hide()
	_eyebrow.hide()
	_subtitle.hide()
	_status.show()
	# El montaje anterior se conserva para pruebas históricas, no se presenta.
	intro.hide()
	_show_title_cover()
	_cover.set_suspended(false)
	_cover.set_reduced(settings.menu_reduced_motion)
	_title.hide()
	_hero_title.show()
	world_map.hide()
	_map_binding.hide()
	play_button.show()
	back_button.hide()
	_replay_button.show()
	_settings_button.show()
	_prologue_button.hide()
	_map_final_button.hide()
	_hero_title.restart()
	_status.text = ""
	_layout()
	_link_intro_focus()
	play_button.grab_focus()
	_log_intro_ready.call_deferred()


func show_map() -> void:
	if _loading:
		return
	page = &"map"
	_settings_panel.hide()
	_settings_button.hide()
	_cover.set_suspended(true)
	_cover.hide()
	intro.set_process(false)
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
	_status.text = "Revisión gráfica · 24 aventuras abiertas. Completa las tres de cada mundo para ver a su guardián." if WorldCatalog.preview_routes() else STORY.objective_for_map(world_map.progress)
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
	var ruins: Vector2 = world_map.world_buttons[2].get_global_rect().get_center() / get_viewport_rect().size
	var available := PackedStringArray()
	for world: Dictionary in WorldCatalog.WORLDS:
		if not WorldCatalog.scene_for(world.id, world_map.progress, WorldCatalog.preview_routes()).is_empty():
			available.append(world.id)
	print("SUPER_DIEGO_MAP_READY worlds=8 unlocked=%s forest=%.4f,%.4f ruins=%.4f,%.4f" % [",".join(available), point.x, point.y, ruins.x, ruins.y])
	if OS.has_feature("android") and OS.is_debug_build():
		for index: int in [0, 2, 3, 4, 5, 6, 7]:
			var island: Button = world_map.world_buttons[index]
			if island.disabled:
				continue
			var audit_point := island.get_global_rect().get_center() / get_viewport_rect().size
			print("SUPER_DIEGO_RHYTHM_ISLAND world=%s center=%.4f,%.4f" % [
				WorldCatalog.WORLDS[index].id, audit_point.x, audit_point.y])
	if _prologue_button.is_visible_in_tree():
		var prologue: Vector2 = _prologue_button.get_global_rect().get_center() / get_viewport_rect().size
		print("SUPER_DIEGO_PROLOGUE_TILE center=%.4f,%.4f" % [prologue.x, prologue.y])


func _toggle_motion() -> void:
	settings.menu_reduced_motion = not settings.menu_reduced_motion
	settings.save()
	_apply_motion()


func _play_film() -> void:
	if page != &"intro" or is_instance_valid(_film) or _loading:
		return
	page = &"film"
	intro.set_reduced_motion(true)
	intro.set_process(false)
	_cover.set_suspended(true)
	for control: Control in [intro, _cover, _hero_title, play_button, _replay_button, motion_button, _subtitle, _eyebrow, _status, _settings_button, _settings_panel]:
		control.hide()
	_film = FILM.new()
	_film.name = "StoryFilm"
	_film.ended.connect(_finish_film)
	add_child(_film)
	_film.begin(settings.music_volume, _safe, film_asset)


func _finish_film(viewed: bool) -> void:
	if not is_instance_valid(_film):
		return
	remove_child(_film)
	_film.queue_free()
	_film = null
	show_intro()
	_replay_button.grab_focus()
	if not viewed:
		_status.text = "No se pudo reproducir la historia. Puedes jugar ahora."
		_layout()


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
	if page == &"intro" and is_instance_valid(_cover):
		_cover.set_reduced(settings.menu_reduced_motion)


func _link_intro_focus() -> void:
	var ordered: Array[Button] = [_replay_button, play_button, _settings_button]
	for i in ordered.size():
		var button := ordered[i]
		var before := ordered[posmod(i-1,ordered.size())]
		var after := ordered[(i+1)%ordered.size()]
		button.focus_next = button.get_path_to(after)
		button.focus_previous = button.get_path_to(before)
		button.focus_neighbor_top = button.get_path_to(before)
		button.focus_neighbor_bottom = button.get_path_to(after)
		button.focus_neighbor_left = NodePath()
		button.focus_neighbor_right = NodePath()


func _show_title_cover() -> void:
	_showcase = false
	_cover_clock = 0.0
	_cover.show()
	intro.set_process(false)


func _build_settings() -> void:
	_settings_panel = Panel.new()
	_settings_panel.name = "TitleSettingsPanel"
	_settings_panel.add_theme_stylebox_override("panel", PAPER_ART.enamel(Color("142e42f5"),Color("e1c68a")))
	add_child(_settings_panel)
	_settings_label = Label.new()
	_settings_label.text="Ajustes"
	_settings_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_settings_label.add_theme_font_size_override("font_size",24)
	_settings_panel.add_child(_settings_label)
	_settings_done = Button.new()
	_settings_done.text="Volver"
	_settings_done.custom_minimum_size = Vector2(90,52)
	_settings_done.pressed.connect(_close_settings)
	_settings_panel.add_child(_settings_done)
	_settings_panel.hide()


func _open_settings() -> void:
	if page!=&"intro":
		return
	_cover.set_suspended(true)
	for b:Button in [play_button,_replay_button,_settings_button]:
		b.hide()
	motion_button.reparent(_settings_panel,false)
	motion_button.show()
	_settings_panel.show()
	_layout_title()
	motion_button.focus_next=motion_button.get_path_to(_settings_done)
	motion_button.focus_previous=motion_button.get_path_to(_settings_done)
	_settings_done.focus_next=_settings_done.get_path_to(motion_button)
	_settings_done.focus_previous=_settings_done.get_path_to(motion_button)
	motion_button.grab_focus()


func _close_settings() -> void:
	if not _settings_panel.visible:
		return
	motion_button.reparent(self,false)
	motion_button.hide()
	_settings_panel.hide()
	_cover.set_suspended(false)
	for b:Button in [play_button,_replay_button,_settings_button]:
		b.show()
	_layout_title()
	_link_intro_focus()
	_settings_button.grab_focus()


func _layout() -> void:
	_safe = FILM.safe_area(get_viewport())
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
		motion_button.add_theme_font_size_override("font_size", 19)
		_eyebrow.add_theme_font_size_override("font_size", 19)
		_status.add_theme_font_size_override("font_size", 19)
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
		_layout_title()


func _layout_title() -> void:
	var screen:=get_viewport_rect().size
	_cover.position=Vector2.ZERO
	_cover.size=screen
	_cover.reflow(_safe)
	intro.position=_safe.position
	intro.size=_safe.size
	var inset:=Vector2(clampf(_safe.size.x*0.04,14.0,52.0),clampf(_safe.size.y*0.027,8.0,20.0))
	var area:=Rect2(_safe.position+inset,_safe.size-inset*2.0)
	var compact:=area.size.y<460.0
	var logo_h:=area.size.y*0.255
	var logo_w:=minf(area.size.x*0.74,logo_h*3.15)
	_hero_title.position=Vector2(area.get_center().x-logo_w*0.5,area.position.y)
	_hero_title.size=Vector2(logo_w,logo_h)
	var play_height:=clampf(area.size.y*0.105,52.0,78.0)
	var width:=minf(area.size.x*0.43,420.0)
	var icon_side:=clampf(play_height,52.0,64.0)
	var gap:=clampf(area.size.x*0.016,10.0,22.0)
	var y:=area.end.y-play_height
	if not _status.text.is_empty():
		y-=32.0
	play_button.position=Vector2(area.get_center().x-width*0.5,y)
	play_button.size=Vector2(width,play_height)
	play_button.add_theme_font_size_override("font_size",25 if compact else 36)
	play_button.add_theme_constant_override("icon_max_width",32 if compact else 44)
	_replay_button.position=Vector2(play_button.position.x-gap-icon_side,y+(play_height-icon_side)*0.5)
	_replay_button.custom_minimum_size=Vector2(48,48)
	_replay_button.size=Vector2.ONE*icon_side
	_replay_button.add_theme_constant_override("icon_max_width",icon_side*0.68)
	_settings_button.custom_minimum_size=Vector2(48,48)
	_settings_button.position=Vector2(play_button.position.x+width+gap,y+(play_height-icon_side)*0.5)
	_settings_button.size=Vector2.ONE*icon_side
	_settings_button.add_theme_constant_override("icon_max_width",icon_side*0.68)
	_status.position=Vector2(area.position.x,area.end.y-30.0)
	_status.size=Vector2(area.size.x,30.0)
	_status.add_theme_font_size_override("font_size",13 if compact else 17)
	if _settings_panel.visible:
		var pw:=minf(380.0,area.size.x-16.0)
		var ph:=minf(224.0,area.size.y-16.0)
		_settings_panel.position=area.get_center()-Vector2(pw,ph)*0.5
		_settings_panel.size=Vector2(pw,ph)
		_settings_label.position=Vector2(12,9)
		_settings_label.size=Vector2(pw-24,36)
		motion_button.position=Vector2(14,56)
		motion_button.size=Vector2(pw-28,52)
		motion_button.add_theme_font_size_override("font_size",16 if compact else 20)
		_settings_done.position=Vector2(14,ph-66)
		_settings_done.size=Vector2(pw-28,52)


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
		if page == &"intro" and _settings_panel.visible:
			_close_settings()
		elif page == &"map":
			show_intro()
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_instance_valid(back_button) and not _loading:
		if page == &"map":
			show_intro()
		elif page == &"intro" and _settings_panel.visible:
			_close_settings()
		elif page == &"intro" and OS.has_feature("android"):
			get_tree().quit()


