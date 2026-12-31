class_name ForestAdventureMenu
extends Control
## Selección táctil, teclado y mando; solo carga el nivel tras elegirlo.

const PAPER_ART := preload("res://game/ui/menus/adventure_paper.gd")
const MAP_PAINTING: Texture2D = preload("res://game/assets/textures/world_map/adventure_islands_v001.webp")
const PHASE_ATLAS: Texture2D = preload("res://game/assets/textures/world_map/phase_cards_v001.webp")
const PICKER_ICON := preload("res://game/ui/menus/phase_picker_icon.gd")
const THUMBNAIL_SIZE := Vector2(384, 172)
const CARD_HEIGHT := 200.0
const IMAGE_HEIGHT := 139.0
const REPLAY := preload("res://game/features/replay/replay_challenge.gd")
const GUARDIAN_ADVENTURE := preload("res://game/features/bosses/guardian_adventure.gd")
const GUARDIAN_STAR: Texture2D = preload("res://game/assets/textures/guardians/star.png")

@export var world_id: String = "world_01"

var progress: LevelProgress
var level_buttons: Array[Button] = []
var status: Label
var _panel: PanelContainer
var _panel_skin: StyleBoxFlat
var _column: VBoxContainer
var _heading: Label
var _scroll: ScrollContainer
var _entries: GridContainer
var _back: Button
var _image_height := IMAGE_HEIGHT
var _loading: bool = false
var _guardian_overlay: Control
var _guardian_choice: PanelContainer
var _guardian_tier_buttons: Array[Button] = []
var _guardian_cancel: Button


func _ready() -> void:
	if progress == null:
		progress = LevelProgress.new()
	var palette := Theme.new()
	palette.default_font_size = 23
	PAPER_ART.style_enamel(palette)
	theme = palette
	var background := ColorRect.new()
	background.color = PAPER_ART.SHELL
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	_add_island_scene()
	_panel = PanelContainer.new()
	_panel_skin = PAPER_ART.enamel(Color("142e39f6"), Color("c49b58"))
	_panel_skin.set_corner_radius_all(16)
	_panel_skin.set_content_margin_all(18)
	_panel.add_theme_stylebox_override("panel", _panel_skin)
	add_child(_panel)
	_column = VBoxContainer.new()
	_column.add_theme_constant_override("separation", 12)
	_panel.add_child(_column)
	_heading = Label.new()
	_heading.text = WorldCatalog.name_for(world_id)
	_heading.add_theme_font_override("font", PAPER_ART.title_font())
	_heading.add_theme_color_override("font_color", Color("ffe6a3"))
	_heading.add_theme_font_size_override("font_size", 32)
	_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_column.add_child(_heading)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	_scroll.custom_minimum_size.y = 80
	_column.add_child(_scroll)
	var replay_profile := REPLAY.PROFILE.new()
	_entries = GridContainer.new()
	_entries.columns = 2
	_entries.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_entries.add_theme_constant_override("h_separation", 14)
	_entries.add_theme_constant_override("v_separation", 12)
	_scroll.add_child(_entries)
	var catalog := ForestAdventureCatalog.levels_for(world_id)
	for index in catalog.size():
		var level: Dictionary = catalog[index]
		var available: bool = not ForestAdventureCatalog.scene_for(level.id, progress, WorldCatalog.preview_routes()).is_empty()
		var state: String = "Completado · Rejugar" if progress.is_completed(level.id) else "Disponible"
		if not available:
			state = "No disponible"
		var options := HBoxContainer.new()
		options.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		options.add_theme_constant_override("separation", 6)
		_entries.add_child(options)
		var button := _make_card(level, index, available)
		button.accessibility_name = "%s. %s" % [level.name, state]
		if available and REPLAY.PROFILE.is_adventure(level.id) and replay_profile.medal(level.id):
			button.accessibility_description = "Medalla de dominio"
			_badge(button, PICKER_ICON.Kind.MEDAL, 1)
		options.add_child(button)
		level_buttons.append(button)
		if available and REPLAY.PROFILE.is_adventure(level.id) and progress.is_completed(level.id):
			options.add_child(_make_trial(level.id, replay_profile))
	status = Label.new()
	status.add_theme_color_override("font_color", Color("ffedc8"))
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.hide()
	_column.add_child(status)
	_back = Button.new()
	_back.text = "Volver al mapa"
	PICKER_ICON.on_button(_back, PICKER_ICON.Kind.COMPASS, 35)
	_back.custom_minimum_size.y = 54
	_back.add_theme_stylebox_override("normal", PAPER_ART.enamel(Color("29504d"), Color("d4ad6d")))
	_back.pressed.connect(_return_to_map)
	_column.add_child(_back)
	get_viewport().size_changed.connect(_layout)
	_layout()
	_layout.call_deferred()
	var focus_index: int = 0
	# Respetar también perfiles antiguos con victorias no consecutivas.
	# El acceso libre no cambia la etapa recomendada.
	for index in range(1, level_buttons.size()):
		if not level_buttons[index].disabled and progress.is_completed(catalog[index - 1].id):
			focus_index = index
	level_buttons[focus_index].grab_focus()
	_log_ready.call_deferred()



func _add_island_scene() -> void:
	var cell := Vector2i.ZERO
	for world in WorldCatalog.WORLDS:
		if world.id == world_id:
			cell = world.cell
			break
	var panel_texture := AtlasTexture.new()
	panel_texture.atlas = MAP_PAINTING
	var tile := Vector2(MAP_PAINTING.get_size()) / Vector2(4, 2)
	panel_texture.region = Rect2(Vector2(cell) * tile, tile)
	panel_texture.filter_clip = true
	var scene := TextureRect.new()
	scene.texture = panel_texture
	scene.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	scene.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	scene.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scene.modulate = Color(0.65, 0.62, 0.55, 0.47)
	add_child(scene)
	PAPER_ART.decorate(scene, &"map_edge")

func _make_card(level: Dictionary, index: int, available: bool) -> Button:
	var button := Button.new()
	button.text = level.name
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.custom_minimum_size = Vector2(0, CARD_HEIGHT)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.disabled = not available
	button.add_theme_font_size_override("font_size", 22)
	button.clip_text = true
	for skin: StringName in [&"normal", &"hover", &"pressed", &"disabled"]:
		var style := get_theme_stylebox(skin, &"Button").duplicate() as StyleBoxFlat
		style.content_margin_top = IMAGE_HEIGHT + 9.0
		style.content_margin_bottom = 7.0
		style.content_margin_left = 12.0
		style.content_margin_right = 12.0
		if level.id.ends_with("_boss") and available and skin == &"normal":
			style.bg_color = Color("624425")
			style.border_color = Color("e3b867")
		button.add_theme_stylebox_override(skin, style)
	var crop := AtlasTexture.new()
	crop.atlas = PHASE_ATLAS
	crop.filter_clip = true
	crop.region = Rect2(Vector2(index, int(world_id.get_slice("_", 1)) - 1) * THUMBNAIL_SIZE, THUMBNAIL_SIZE)
	var art := TextureRect.new()
	art.name = "ImagenFase"
	art.texture = crop
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.set_anchors_preset(Control.PRESET_TOP_WIDE)
	art.offset_left = 7
	art.offset_right = -7
	art.offset_top = 7
	art.offset_bottom = 7 + IMAGE_HEIGHT
	if not available:
		art.modulate = Color("b4a997")
	button.add_child(art)
	var symbol := PICKER_ICON.Kind.FLAG
	if not available:
		symbol = PICKER_ICON.Kind.LOCK
	elif progress.is_completed(level.id):
		symbol = PICKER_ICON.Kind.COMPLETE
	elif level.id.ends_with("_boss"):
		symbol = PICKER_ICON.Kind.CROWN
	_badge(button, symbol)
	# Solo se desplaza la impresión. El rectángulo de toque conserva su sitio.
	button.button_down.connect(func(): art.position.y = float(art.get_meta("base_y", 7.0)) + 2.0)
	button.button_up.connect(func(): art.position.y = float(art.get_meta("base_y", 7.0)))
	if level.id.ends_with("_boss"):
		button.pressed.connect(_choose_guardian_tier.bind(level.id))
	else:
		button.pressed.connect(_request_level.bind(level.id))
	return button


func _badge(button: Button, slot: int, column: int = 0) -> void:
	var stamp := PICKER_ICON.new()
	stamp.kind = slot
	stamp.set_meta("badge_column", column)
	stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stamp.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	stamp.offset_left = -57 - column * 44
	stamp.offset_right = -13 - column * 44
	stamp.offset_top = 11
	stamp.offset_bottom = 55
	button.add_child(stamp)


func _make_trial(level_id: String, replay_profile: RefCounted) -> Button:
	var button := Button.new()
	var best: int = replay_profile.best_cs(level_id)
	var mark: String = REPLAY.PROFILE.format_time(best) if best > 0 else "Sin récord"
	var historical:int=replay_profile.historical_cs(level_id)
	if historical>0:
		mark+=" · Ruta anterior: "+REPLAY.PROFILE.format_time(historical)
	button.name = "Contrarreloj" + level_id.right(1)
	button.accessibility_name = "Contrarreloj " + _adventure_number(level_id)
	button.accessibility_description = mark
	button.tooltip_text = "Contrarreloj · " + mark
	button.custom_minimum_size = Vector2(50.0, 53.0)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.add_theme_stylebox_override("normal", PAPER_ART.enamel(Color("364c48"), Color("d4ad6d")))
	var clock := PICKER_ICON.new()
	clock.kind = PICKER_ICON.Kind.CLOCK
	clock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clock.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	button.add_child(clock)
	button.pressed.connect(_request_trial.bind(level_id))
	return button


func _layout() -> void:
	var safe := Rect2(Vector2.ZERO, get_viewport_rect().size)
	var physical: Rect2i = DisplayServer.get_display_safe_area()
	if OS.has_feature("android") and physical.has_area():
		safe = get_viewport().get_screen_transform().affine_inverse() * Rect2(physical)
	var compact := safe.size.x < 900.0 or safe.size.y < 500.0
	var inset := 10.0 if compact else 22.0
	var width: float = minf(1100, safe.size.x - 2.0 * inset)
	var height: float = minf(640, safe.size.y - 2.0 * inset)
	var side := 10.0 if compact else 22.0
	var vertical := 8.0 if compact else 16.0
	var gap := 6.0 if compact else 10.0
	var title_size := 21 if compact else 32
	var back_h := 48.0 if compact else 54.0
	_panel_skin.content_margin_left = side
	_panel_skin.content_margin_right = side
	_panel_skin.content_margin_top = vertical
	_panel_skin.content_margin_bottom = vertical
	_heading.add_theme_font_size_override("font_size", title_size)
	_column.add_theme_constant_override("separation", int(gap))
	_entries.add_theme_constant_override("h_separation", int(gap))
	_entries.add_theme_constant_override("v_separation", int(gap))
	_back.custom_minimum_size.y = back_h
	_back.add_theme_font_size_override("font_size", 17 if compact else 23)
	_back.add_theme_constant_override("icon_max_width", 26 if compact else 35)
	# Dejar sitio para cuatro tarjetas y sus nombres; el scroll queda
	# reservado a ventanas excepcionalmente pequeñas (<320 de alto).
	var title_h := _heading.get_minimum_size().y
	var grid_h := height - 2.0 * vertical - title_h - back_h - gap * 2.0 - 4.0
	var card_h := maxf(78.0, floorf((grid_h - gap) * 0.5))
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED if grid_h >= 162 else ScrollContainer.SCROLL_MODE_AUTO
	_image_height = maxf(36.0, card_h - (41.0 if compact else 54.0))
	for button in level_buttons:
		_layout_card(button, card_h, compact)
	_panel.size = Vector2(width, height)
	_panel.position = safe.position + Vector2((safe.size.x - width) / 2.0, (safe.size.y - height) / 2.0)
	if is_instance_valid(_guardian_choice):
		_layout_guardian_picker(safe)


func _layout_card(button: Button, card_h: float, compact: bool) -> void:
	var edge := 4.0 if compact else 7.0
	button.custom_minimum_size = Vector2(0, card_h)
	button.add_theme_font_size_override("font_size", 14 if compact else 22)
	for skin: StringName in [&"normal", &"hover", &"pressed", &"disabled"]:
		var style := button.get_theme_stylebox(skin) as StyleBoxFlat
		style.content_margin_top = _image_height + edge + 2.0
		style.content_margin_bottom = 3.0
		style.content_margin_left = 6.0 if compact else 12.0
		style.content_margin_right = 6.0 if compact else 12.0
	var art := button.get_node("ImagenFase") as TextureRect
	art.offset_left = edge
	art.offset_right = -edge
	art.offset_top = edge
	art.offset_bottom = edge + _image_height
	art.set_meta("base_y", edge)
	var badge_size := 27.0 if compact else 42.0
	for child in button.get_children():
		if not child.has_meta("badge_column"):
			continue
		var column: int = child.get_meta("badge_column")
		child.offset_right = -edge - 3.0 - column * (badge_size + 3.0)
		child.offset_left = child.offset_right - badge_size
		child.offset_top = edge + 3.0
		child.offset_bottom = child.offset_top + badge_size


func _log_ready() -> void:
	# Una selección rápida puede retirar el menú durante el layout diferido.
	# No consultar su rectángulo ni anunciar una tarjeta de una escena antigua.
	var tree := get_tree()
	if tree == null:
		return
	await tree.process_frame
	await tree.process_frame
	if not is_inside_tree() or level_buttons.is_empty() or not is_instance_valid(level_buttons[0]):
		return
	var point: Vector2 = level_buttons[0].get_global_rect().get_center() / get_viewport_rect().size
	print("SUPER_DIEGO_LEVELS_READY first=%.4f,%.4f world=%s" % [point.x, point.y, world_id])
	var audit_indices: Array = {"world_01": [1, 2], "world_03": [0, 1, 2], "world_04": [1], "world_05": [0, 1, 2], "world_06": [0, 1, 2], "world_07": [0, 1, 2], "world_08": [2]}.get(world_id, [])
	if OS.has_feature("android") and OS.is_debug_build():
		if level_buttons.size() == 4 and not level_buttons[3].disabled:
			var guardian_point := level_buttons[3].get_global_rect().get_center() / get_viewport_rect().size
			print("SUPER_DIEGO_GUARDIAN_CARD world=%s center=%.4f,%.4f" % [world_id, guardian_point.x, guardian_point.y])
		for audit_index: int in audit_indices:
			if audit_index >= level_buttons.size() or level_buttons[audit_index].disabled:
				continue
			var audit_point := level_buttons[audit_index].get_global_rect().get_center() / get_viewport_rect().size
			print("SUPER_DIEGO_RHYTHM_CARD level=%s_level_%02d center=%.4f,%.4f" % [
				world_id, audit_index + 1, audit_point.x, audit_point.y])


func _adventure_number(id: String) -> String:
	return "%d–%d" % [int(id.get_slice("_", 1)), int(id.get_slice("_", 3))]


## Una arena y un ID por mundo, con tres retos accesibles desde el mapa.
## La opción más sencilla se enfoca primero; las estrellas dan una lectura
## intuitiva de la intensidad con o sin lectura, no son la vida del jefe.
func _choose_guardian_tier(id: String) -> void:
	if _loading or is_instance_valid(_guardian_overlay):
		return
	_guardian_overlay = Control.new()
	_guardian_overlay.name = "GuardianAdventurePicker"
	_guardian_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_guardian_overlay)
	var dim := ColorRect.new()
	dim.color = Color("101f2bdd")
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_guardian_overlay.add_child(dim)
	_guardian_choice = PanelContainer.new()
	_guardian_choice.add_theme_stylebox_override("panel", PAPER_ART.enamel(Color("142e39"), Color("d4ad6d")))
	_guardian_overlay.add_child(_guardian_choice)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	_guardian_choice.add_child(column)
	var title := Label.new()
	title.text = "Elige tu reto"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", PAPER_ART.title_font())
	title.add_theme_color_override("font_color", Color("ffe6a3"))
	title.custom_minimum_size.y = 32
	column.add_child(title)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	column.add_child(row)
	_guardian_tier_buttons.clear()
	for index in range(1, 4):
		var button := Button.new()
		button.name = "GuardianTier%d" % index
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size.y = 92
		button.accessibility_name = ["Aventura fácil", "Aventura media", "Aventura desafiante"][index - 1]
		button.text = ["Explorar", "Aventura", "Desafío"][index - 1]
		button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		var style := PAPER_ART.enamel([Color("27554f"), Color("5e5b29"), Color("6c3e3a")][index - 1], Color("e7b66b"))
		style.content_margin_top = 49
		style.content_margin_bottom = 8
		button.add_theme_stylebox_override("normal", style)
		for skin: StringName in [&"hover", &"pressed"]:
			var bright := style.duplicate() as StyleBoxFlat
			bright.bg_color = bright.bg_color.lightened(0.1)
			button.add_theme_stylebox_override(skin, bright)
		var stars := HBoxContainer.new()
		stars.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stars.alignment = BoxContainer.ALIGNMENT_CENTER
		button.add_child(stars)
		stars.set_anchors_preset(Control.PRESET_TOP_WIDE)
		stars.offset_top = 8
		stars.offset_bottom = 44
		for slot in 3:
			var medal := TextureRect.new()
			medal.texture = GUARDIAN_STAR
			medal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			medal.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			medal.custom_minimum_size = Vector2(32, 32)
			medal.mouse_filter = Control.MOUSE_FILTER_IGNORE
			medal.modulate = Color.WHITE if slot < index else Color(0.35,0.41,0.43,0.65)
			stars.add_child(medal)
		button.pressed.connect(_select_guardian_tier.bind(id, index))
		row.add_child(button)
		_guardian_tier_buttons.append(button)
	_guardian_cancel = Button.new()
	_guardian_cancel.text = "Volver"
	_guardian_cancel.custom_minimum_size.y = 48
	_guardian_cancel.pressed.connect(_close_guardian_picker)
	column.add_child(_guardian_cancel)
	# Teclado, mando y Tab quedan en el diálogo; no se puede activar una
	# aventura de debajo del modal por navegación de foco.
	var focus_ring: Array[Button] = _guardian_tier_buttons.duplicate()
	focus_ring.append(_guardian_cancel)
	for index in focus_ring.size():
		var item := focus_ring[index]
		var before := focus_ring[posmod(index - 1, focus_ring.size())]
		var after := focus_ring[posmod(index + 1, focus_ring.size())]
		item.focus_previous = item.get_path_to(before)
		item.focus_next = item.get_path_to(after)
		item.focus_neighbor_left = item.get_path_to(before)
		item.focus_neighbor_right = item.get_path_to(after)
		item.focus_neighbor_top = item.get_path_to(_guardian_cancel if item != _guardian_cancel else _guardian_tier_buttons[0])
		item.focus_neighbor_bottom = item.focus_neighbor_top
	_layout()
	_guardian_tier_buttons[0].grab_focus()
	if OS.has_feature("android") and OS.is_debug_build():
		_log_guardian_choice.call_deferred()


func _log_guardian_choice() -> void:
	# Audit only: wait for the real container layout, never move its buttons.
	var tree := get_tree()
	if tree == null:
		return
	await tree.process_frame
	await tree.process_frame
	if not is_inside_tree() or _guardian_tier_buttons.is_empty() or not is_instance_valid(_guardian_choice):
		return
	for index in _guardian_tier_buttons.size():
		var at := _guardian_tier_buttons[index].get_global_rect().get_center() / get_viewport_rect().size
		print("SUPER_DIEGO_GUARDIAN_TIER world=%s tier=%d center=%.4f,%.4f" % [world_id, index + 1, at.x, at.y])


func _layout_guardian_picker(safe: Rect2) -> void:
	var compact := safe.size.x < 900.0 or safe.size.y < 500.0
	for button in _guardian_tier_buttons:
		button.add_theme_font_size_override("font_size", 17 if compact else 24)
	_guardian_choice.size = Vector2(minf(670.0, safe.size.x - 32.0), 210.0)
	_guardian_choice.position = safe.get_center() - _guardian_choice.size * 0.5


func _close_guardian_picker() -> void:
	if not is_instance_valid(_guardian_overlay):
		return
	_guardian_overlay.hide()
	_guardian_overlay.queue_free()
	_guardian_overlay = null
	_guardian_choice = null
	_guardian_tier_buttons.clear()
	if not level_buttons.is_empty():
		level_buttons[-1].grab_focus()


func _select_guardian_tier(id: String, tier: int) -> void:
	_close_guardian_picker()
	GUARDIAN_ADVENTURE.request(get_tree(), world_id, tier)
	_request_level(id)


func _request_trial(id: String) -> void:
	if not REPLAY.PROFILE.is_adventure(id) or not progress.is_completed(id):
		return
	_request_level(id, true)


func _request_level(id: String, trial := false) -> void:
	if _loading:
		return
	var target: String = ForestAdventureCatalog.scene_for(id, progress, WorldCatalog.preview_routes())
	if target.is_empty():
		status.show()
		status.text = "Esta aventura no está disponible."
		return
	_loading = true
	status.show()
	status.text = "Preparando contrarreloj…" if trial else "Preparando aventura…"
	await get_tree().process_frame
	if trial:
		REPLAY.request_tree(get_tree(), id)
	else:
		REPLAY.clear_request(get_tree())
	var error: Error = get_tree().change_scene_to_file(target)
	if error != OK:
		GUARDIAN_ADVENTURE.clear(get_tree())
		REPLAY.clear_request(get_tree())
		_loading = false
		status.text = "No se pudo abrir el nivel. Vuelve a intentarlo."


func _return_to_map() -> void:
	if is_instance_valid(_guardian_overlay):
		_close_guardian_picker()
		return
	if _loading:
		return
	_loading = true
	var entrance: Control = load("res://game/boot/entrance.tscn").instantiate()
	entrance.set("initial_page", &"map")
	get_tree().root.add_child(entrance)
	get_tree().current_scene = entrance
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pause"):
		_return_to_map()
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		# La notificación se propaga por la raíz. El mapa nuevo no debe
		# recibir también el mismo Atrás y saltar directamente a la portada.
		_return_to_map.call_deferred()
