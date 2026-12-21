class_name CollectionMenu
extends Control
## Cuaderno de tapa fija, páginas desplazables y vista previa que comparte el material del juego.
const MARK := preload("res://game/ui/menus/phase_picker_icon.gd")
const PAPER_ART := preload("res://game/ui/menus/adventure_paper.gd")

signal closed
signal play_requested
var progress: CollectionProgress
var level_id: String = CollectionRewards.FOREST_ID
var total_leaves: int = 0
var total_crystals: int = 3
var _panel: Panel
var _header: HBoxContainer
var _book: MARK
var _title: Label
var _body: HBoxContainer
var _portrait: PanelContainer
var _summary: Label
var _preview: TextureRect
var _equipped_label: Label
var _selection_label: Label
var _helper_label: Label
var _helper_button: Button
var _close_button: Button
var _play_button: Button
var _actions: Dictionary = {}
var _view_buttons: Array[Button] = []
var _cards: Dictionary = {}
var _requirements: Dictionary = {}
var _bars: Dictionary = {}
var _selected: String = "original"
var _status: Label


static func preview_texture() -> Texture2D:
	var texture: Texture2D = preload("res://game/assets/textures/characters/diego/idle_v001.png")
	var atlas := AtlasTexture.new()
	atlas.atlas = texture
	atlas.region = Rect2(texture.get_size() * Vector2(228.0 / 1254.0, 31.0 / 1254.0),
		texture.get_size() * Vector2(246.0 / 1254.0, 596.0 / 1254.0))
	return atlas


func _style(fill: Color, border: Color, padding: int = 14) -> StyleBoxFlat:
	return PAPER_ART.ink_plate(fill, border, padding)


func _button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(120, 52)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.pressed.connect(action)
	return button


func _label(text: String, font_size: int = 18, color: Color = PAPER_ART.MUTED_INK) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var palette := Theme.new()
	palette.default_font_size = 18
	PAPER_ART.style_buttons(palette, 7)
	theme = palette
	var shade := ColorRect.new()
	shade.color = Color(0.055, 0.085, 0.072, 0.87)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	# Un Panel, sin mínimo impuesto por el catálogo: nunca crece fuera del área segura.
	_panel = Panel.new()
	_panel.add_theme_stylebox_override("panel", _style(PAPER_ART.PAPER_SOFT, PAPER_ART.EDGE, 0))
	add_child(_panel)
	PAPER_ART.decorate(_panel, &"spread")
	_header = HBoxContainer.new()
	_header.add_theme_constant_override("separation", 12)
	_panel.add_child(_header)
	_book = MARK.new()
	_book.kind = MARK.Kind.SCROLL
	_book.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_book.custom_minimum_size = Vector2(42, 42)
	_header.add_child(_book)
	_title = _label("Cuaderno de aventuras", 30, PAPER_ART.INK)
	_title.add_theme_font_override("font", PAPER_ART.title_font())
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_header.add_child(_title)
	_play_button = _button("Seguir jugando", func(): play_requested.emit())
	MARK.on_button(_play_button, MARK.Kind.PLAY, 29)
	_play_button.custom_minimum_size.x = 193
	_play_button.add_theme_stylebox_override("normal", _style(Color("d6a858"), PAPER_ART.EDGE, 9))
	_header.add_child(_play_button)
	_close_button = _button("‹  Volver", func(): closed.emit())
	_close_button.accessibility_name = "Volver a la pausa"
	_header.add_child(_close_button)
	_summary = _label("")
	_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_panel.add_child(_summary)
	_body = HBoxContainer.new()
	_body.add_theme_constant_override("separation", 18)
	_panel.add_child(_body)
	_portrait = PanelContainer.new()
	_portrait.add_theme_stylebox_override("panel", _style(Color("e3cb99"), Color("ad8051"), 16))
	_body.add_child(_portrait)
	var portrait_column := VBoxContainer.new()
	portrait_column.add_theme_constant_override("separation", 8)
	_portrait.add_child(portrait_column)
	PAPER_ART.decorate(_portrait, &"cover")
	_selection_label = _label("", 23, PAPER_ART.INK)
	_selection_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_selection_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	portrait_column.add_child(_selection_label)
	_equipped_label = _label("", 17)
	_equipped_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	portrait_column.add_child(_equipped_label)
	_preview = TextureRect.new()
	_preview.texture = preview_texture()
	_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview.accessibility_name = "Diego con la equipación seleccionada"
	portrait_column.add_child(_preview)
	var caption := _label("Equipo de Diego", 17, PAPER_ART.INK)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	portrait_column.add_child(caption)
	var scroll := ScrollContainer.new()
	scroll.name = "RewardScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 12)
	scroll.add_child(list)
	for outfit in CollectionRewards.OUTFITS:
		_add_outfit(list, outfit)
	var helper_card := PanelContainer.new()
	helper_card.add_theme_stylebox_override("panel", _style(Color("e7dcb2"), Color("64754b")))
	list.add_child(helper_card)
	var helper_column := VBoxContainer.new()
	helper_column.add_theme_constant_override("separation", 10)
	helper_card.add_child(helper_column)
	helper_column.add_child(_label("Luci · Tu compañera de aventuras", 22, Color("344228")))
	_helper_label = _label("")
	_helper_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	helper_column.add_child(_helper_label)
	_helper_button = _button("", func():
		if progress.set_helper_enabled(not progress.helper_enabled):
			_status.text = "Luci te acompaña." if progress.helper_enabled else "Luci descansa. Puedes activarla cuando quieras."
	)
	helper_column.add_child(_helper_button)
	_status = _label("Los coleccionables desbloquean equipo sin gastarse.", 17)
	_status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_panel.add_child(_status)
	progress.changed.connect(_on_progress_changed)
	progress.save_failed.connect(func(_error: Error):
		_status.text = "No se ha podido guardar. Tu equipo anterior se conserva."
	)
	resized.connect(_layout)
	visible = false
	refresh()
	_layout.call_deferred()


func _add_outfit(list: VBoxContainer, outfit: Dictionary) -> void:
	var accent := Color(outfit.accent)
	var card := PanelContainer.new()
	card.custom_minimum_size.y = 132
	list.add_child(card)
	_cards[outfit.id] = card
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	card.add_child(row)
	var thumbnail := TextureRect.new()
	thumbnail.texture = preview_texture()
	thumbnail.material = PlayerWardrobe.material_for(outfit.id)
	thumbnail.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	thumbnail.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	thumbnail.custom_minimum_size = Vector2(64, 100)
	thumbnail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(thumbnail)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 6)
	row.add_child(info)
	var view_button := _button(outfit.name, _select.bind(outfit.id))
	view_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	view_button.custom_minimum_size = Vector2(0, 48)
	view_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	view_button.add_theme_font_override("font", PAPER_ART.title_font())
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		view_button.add_theme_color_override(state, accent.darkened(0.62))
	view_button.accessibility_name = "Probar " + outfit.name
	view_button.tooltip_text = outfit.description
	info.add_child(view_button)
	_view_buttons.append(view_button)
	var requirement := _label("", 17)
	requirement.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(requirement)
	_requirements[outfit.id] = requirement
	var bar := ProgressBar.new()
	bar.custom_minimum_size.y = 6
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("background", _style(Color("cdb78d"), Color("cdb78d"), 0))
	bar.add_theme_stylebox_override("fill", _style(accent.darkened(0.34), accent.darkened(0.43), 0))
	info.add_child(bar)
	_bars[outfit.id] = bar
	var action := _button("", _equip.bind(outfit.id))
	action.custom_minimum_size.x = 132
	action.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(action)
	_actions[outfit.id] = action


func open() -> void:
	_selected = progress.equipped
	refresh()
	show()
	_layout()
	_close_button.grab_focus()


func _select(id: String) -> void:
	_selected = id
	_preview.material = PlayerWardrobe.material_for(id)
	var outfit: Dictionary = CollectionRewards.outfit(id)
	_preview.accessibility_description = outfit.name + ". " + outfit.description
	_selection_label.text = outfit.name
	_equipped_label.text = "✓ Equipado" if progress.equipped == id else (
		"Disponible para equipar" if progress.is_unlocked(id) else "Vista previa · Bloqueado")
	_equipped_label.add_theme_color_override("font_color", Color(outfit.accent).darkened(0.62))
	var tint := Color(outfit.accent).lerp(Color("e5d09c"), 0.84)
	_portrait.add_theme_stylebox_override("panel", _style(tint, Color(outfit.accent).darkened(0.40), 16))
	_status.text = outfit.description
	for entry in CollectionRewards.OUTFITS:
		var selected: bool = entry.id == id
		_cards[entry.id].add_theme_stylebox_override("panel", _style(
			Color("fff1cb") if selected else Color("ebd8ad"),
			Color(entry.accent).darkened(0.38) if selected else Color("bb9d70"), 12))


func _equip(id: String) -> void:
	if progress.equip(id):
		_selected = id
		refresh()
		_status.text = "¡%s equipado! Lo verás al seguir jugando." % CollectionRewards.outfit(id).name


func _on_progress_changed() -> void:
	# La recogida actualiza el HUD mientras se juega. El vestuario pausado
	# se pone al día en open(); no repinta todas las tarjetas fuera de vista.
	if is_visible_in_tree():
		refresh()

func refresh() -> void:
	if not is_instance_valid(_summary):
		return
	var next: Dictionary = progress.next_reward()
	var next_text: String = "¡Todos los trajes desbloqueados!" if progress.unlocked_outfits().size() == CollectionRewards.OUTFITS.size() else (
		"Próximo: %s · %s" % [next.name, _requirement_for(next)])
	_summary.text = "%d / %d equipaciones · %d / %d %s · %d / %d cristales · %d / 3 fragmentos\n%s" % [
		progress.unlocked_outfits().size(), CollectionRewards.OUTFITS.size(),
		progress.count_in_manifest("leaf", level_id), total_leaves, BiomeCollectionArt.name_for(level_id),
		progress.count_in_manifest("crystal", level_id),
		total_crystals, progress.count("fragment", CollectionRewards.FOREST_ID), next_text]
	for outfit in CollectionRewards.OUTFITS:
		var action: Button = _actions[outfit.id]
		var unlocked: bool = progress.is_unlocked(outfit.id)
		var equipped: bool = progress.equipped == outfit.id
		action.disabled = not unlocked or equipped
		action.text = "✓ Equipado" if equipped else ("Equipar" if unlocked else "Bloqueado")
		action.accessibility_name = outfit.name + ". " + str(outfit.get("rarity", "Equipo")) + ": " + action.text
		var requirement: Label = _requirements[outfit.id]
		requirement.text = ("En uso · " if equipped else "Desbloqueado · ") if unlocked else "Pendiente · "
		if outfit.has("rarity"):
			requirement.text += str(outfit.rarity) + " · "
		requirement.text += _requirement_for(outfit)
		var bar: ProgressBar = _bars[outfit.id]
		bar.max_value = maxi(1, int(outfit.leaves))
		bar.value = bar.max_value if unlocked else mini(progress.count("leaf"), int(outfit.leaves))
	_helper_label.text = "Desbloqueada · Señala secretos y acerca coleccionables próximos." if progress.helper_unlocked() else (
		"Fragmentos: %d / 3 · Busca en Bosque 1–1: primeras repisas, gruta y lianas." % progress.count("fragment", CollectionRewards.FOREST_ID))
	_helper_button.disabled = not progress.helper_unlocked()
	_helper_button.text = ("Dejar descansar a Luci" if progress.helper_enabled else "Activar a Luci") if progress.helper_unlocked() else "Luci está bloqueada · Reúne tres fragmentos"
	_select(_selected)


func _requirement_for(outfit: Dictionary) -> String:
	if int(outfit.leaves) == 0:
		return "Desde el inicio"
	return "%d / %d coleccionables acumulados" % [mini(progress.count("leaf"), int(outfit.leaves)), int(outfit.leaves)]


func _layout() -> void:
	if not is_instance_valid(_panel):
		return
	var safe := Rect2(Vector2.ZERO, get_viewport_rect().size)
	var physical: Rect2i = DisplayServer.get_display_safe_area()
	if OS.has_feature("android") and physical.has_area():
		safe = get_viewport().get_screen_transform().affine_inverse() * Rect2(physical)
	_panel.size = Vector2(minf(1140, safe.size.x - 24), minf(680, safe.size.y - 24))
	_panel.position = safe.position + (safe.size - _panel.size) / 2.0
	_book.visible = _panel.size.x >= 850
	_title.add_theme_font_size_override("font_size", 22 if _panel.size.x < 850.0 else 30)
	_header.position = Vector2(20, 16)
	_header.size = Vector2(_panel.size.x - 40, 56)
	_summary.position = Vector2(20, 84)
	_summary.size = Vector2(_panel.size.x - 40, 56)
	_body.position = Vector2(20, 148)
	_body.size = Vector2(_panel.size.x - 40, maxf(100, _panel.size.y - 202))
	_portrait.custom_minimum_size.x = clampf(_panel.size.x * 0.25, 150, 280)
	_status.position = Vector2(20, _panel.size.y - 40)
	_status.size = Vector2(_panel.size.x - 40, 28)
