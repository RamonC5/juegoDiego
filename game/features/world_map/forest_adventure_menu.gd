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

@export var world_id: String = "world_01"

var progress: LevelProgress
var level_buttons: Array[Button] = []
var status: Label
var _panel: PanelContainer
var _loading: bool = false


func _ready() -> void:
	if progress == null:
		progress = LevelProgress.new()
	var palette := Theme.new()
	palette.default_font_size = 23
	PAPER_ART.style_buttons(palette, 2)
	theme = palette
	var background := ColorRect.new()
	background.color = PAPER_ART.SHELL
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	_add_island_scene()
	_panel = PanelContainer.new()
	var style: StyleBoxFlat = PAPER_ART.ink_plate(PAPER_ART.PAPER_SOFT, PAPER_ART.EDGE, 0, 15)
	style.content_margin_left = 24
	style.content_margin_right = 24
	style.content_margin_top = 18
	style.content_margin_bottom = 18
	_panel.add_theme_stylebox_override("panel", style)
	add_child(_panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	_panel.add_child(column)
	var title := Label.new()
	title.text = WorldCatalog.name_for(world_id)
	title.add_theme_font_override("font", PAPER_ART.title_font())
	title.add_theme_color_override("font_color", PAPER_ART.INK)
	title.add_theme_font_size_override("font_size", 32)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.custom_minimum_size.y = 100
	column.add_child(scroll)
	var replay_profile := REPLAY.PROFILE.new()
	var entries := GridContainer.new()
	entries.columns = 2
	entries.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	entries.add_theme_constant_override("h_separation", 14)
	entries.add_theme_constant_override("v_separation", 12)
	scroll.add_child(entries)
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
		entries.add_child(options)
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
	status.add_theme_color_override("font_color", PAPER_ART.MUTED_INK)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.hide()
	column.add_child(status)
	var back := Button.new()
	back.text = "Volver al mapa"
	PICKER_ICON.on_button(back, PICKER_ICON.Kind.COMPASS, 35)
	back.custom_minimum_size.y = 54
	back.add_theme_stylebox_override("normal", PAPER_ART.ink_plate(Color("d9b477"), PAPER_ART.EDGE, 5))
	back.pressed.connect(_return_to_map)
	column.add_child(back)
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
	for skin: StringName in [&"normal", &"hover", &"pressed", &"disabled"]:
		var style := get_theme_stylebox(skin, &"Button").duplicate() as StyleBoxFlat
		style.content_margin_top = IMAGE_HEIGHT + 9.0
		style.content_margin_bottom = 7.0
		style.content_margin_left = 12.0
		style.content_margin_right = 12.0
		if level.id.ends_with("_boss") and available and skin == &"normal":
			style.bg_color = Color("e5bd78")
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
	button.button_down.connect(func(): art.position.y = 10)
	button.button_up.connect(func(): art.position.y = 7)
	button.pressed.connect(_request_level.bind(level.id))
	return button


func _badge(button: Button, slot: int, column: int = 0) -> void:
	var stamp := PICKER_ICON.new()
	stamp.kind = slot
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
	button.add_theme_stylebox_override("normal", PAPER_ART.ink_plate(Color("efcf94"), Color("a37443"), 0))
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
	var width: float = minf(984, safe.size.x - 34)
	var height: float = minf(598, safe.size.y - 34)
	_panel.position = safe.position + Vector2((safe.size.x - width) / 2.0, (safe.size.y - height) / 2.0)
	_panel.size = Vector2(width, height)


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
		for audit_index: int in audit_indices:
			if audit_index >= level_buttons.size() or level_buttons[audit_index].disabled:
				continue
			var audit_point := level_buttons[audit_index].get_global_rect().get_center() / get_viewport_rect().size
			print("SUPER_DIEGO_RHYTHM_CARD level=%s_level_%02d center=%.4f,%.4f" % [
				world_id, audit_index + 1, audit_point.x, audit_point.y])


func _adventure_number(id: String) -> String:
	return "%d–%d" % [int(id.get_slice("_", 1)), int(id.get_slice("_", 3))]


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
		REPLAY.clear_request(get_tree())
		_loading = false
		status.text = "No se pudo abrir el nivel. Vuelve a intentarlo."


func _return_to_map() -> void:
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
