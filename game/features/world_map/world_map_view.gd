class_name AdventureWorldMap
extends Control
## Ilustración raster, hitos numerados y progreso visible sin depender del color.

signal world_requested(world_id: String)

const MARK := preload("res://game/ui/menus/phase_picker_icon.gd")
const PAINTING: Texture2D = preload("res://game/assets/textures/world_map/adventure_islands_v001.webp")
const PAPER_ART := preload("res://game/ui/menus/adventure_paper.gd")
const STORY := preload("res://game/features/story/campaign_story.gd")
const LABEL_SIZE := 19
const LABEL_MIN_SIZE := 12
var map_rect := Rect2()
var world_buttons: Array[Button] = []
var _world_labels: Array[Label] = []
var reduced_motion: bool = false:
	set(value):
		reduced_motion = value
		queue_redraw()
var _clock: float = 0.0
var progress: LevelProgress
var _unlocked: Array[bool] = []
var _earned: Array[bool] = []
var _wins: Array[int] = []
var _secrets: Array[int] = []
var _trim: StyleBoxFlat
var _tile: StyleBoxFlat
var _label_height := 44.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_trim = PAPER_ART.ink_plate(Color("173431"), Color("a67d4e"), 0, 0)
	_trim.set_border_width_all(2)
	_tile = PAPER_ART.enamel(Color("142e39"), Color("826647"))
	_tile.set_border_width_all(2)
	if progress == null:
		progress = LevelProgress.new()
	for index in WorldCatalog.WORLDS.size():
		var world: Dictionary = WorldCatalog.WORLDS[index]
		var unlocked: bool = not WorldCatalog.scene_for(world.id, progress, WorldCatalog.preview_routes()).is_empty()
		_unlocked.append(unlocked)
		var button := Button.new()
		button.name = world.id
		button.accessibility_name = "%s. %s" % [world.name, "Disponible, entrar" if unlocked else WorldCatalog.unavailable_reason(world.id, progress)]
		var earned := progress.is_completed(world.id + "_boss")
		_earned.append(earned)
		var wins := 0
		var secrets := 0
		for number in 3:
			var id := "%s_level_%02d" % [world.id, number + 1]
			if progress.is_completed(id):
				wins |= 1 << number
				if progress.levels[id].get("secret_discovered", false):
					secrets += 1
		_wins.append(wins)
		_secrets.append(secrets)
		var clue: Dictionary = STORY.milestone_for(world.id) if earned else {}
		button.accessibility_description = clue.get("line", world.detail)
		if earned:
			button.accessibility_name += ". " + str(clue.get("title", ""))
		var done := (wins & 1) + ((wins >> 1) & 1) + ((wins >> 2) & 1)
		var state := "Guardián vencido" if earned else ("Guardián disponible" if unlocked else "Guardián no disponible")
		var detail := "%d de 3 aventuras superadas. %s." % [done, state]
		if secrets:
			detail += " Secretos encontrados: %d." % secrets
		button.accessibility_description += ". " + detail
		button.tooltip_text = button.accessibility_name + "\n" + detail
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.add_theme_font_size_override("font_size", 19)
		# Un único botón abarca toda la isla, incluida la ilustración y su rótulo.
		button.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
		button.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
		button.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
		button.pressed.connect(func(): world_requested.emit(world.id))
		for change: Signal in [button.focus_entered, button.focus_exited, button.mouse_entered,
				button.mouse_exited, button.button_down, button.button_up]:
			change.connect(queue_redraw)
		add_child(button)
		world_buttons.append(button)
		var label := Label.new()
		label.text = "%d · %s" % [index + 1, world.name]
		label.autowrap_mode = TextServer.AUTOWRAP_OFF
		label.clip_text = true
		label.max_lines_visible = 1
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", LABEL_SIZE)
		label.add_theme_color_override("font_color", Color("fff2d6") if unlocked else Color("d3c7b1"))
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var card := PAPER_ART.enamel(Color("1d3d44") if unlocked else Color("27343b"), Color("b18c57"), true)
		card.set_corner_radius_all(7)
		card.set_content_margin_all(2)
		card.set_border_width_all(1)
		label.add_theme_stylebox_override("normal", card)
		button.add_child(label)
		_world_labels.append(label)
	resized.connect(_layout)
	_layout()


func _layout() -> void:
	if world_buttons.is_empty():
		return
	var available := Vector2(maxf(1, size.x - 12), maxf(1, size.y - 4))
	# Los ocho blancos siguen el mismo recorrido serpenteante, pero sus
	# ilustraciones se recortan individualmente (sin estirar ni invadir).
	var painted_size := Vector2(minf(available.x, available.y * (3.4 if available.y < 282.0 else 2.45)), available.y)
	map_rect = Rect2((size - painted_size) * 0.5, painted_size)
	var cell_size := painted_size / Vector2(4, 2)
	var compact := cell_size.y < 145.0
	_label_height = 34.0 if compact else 42.0
	var inset := Vector2(4, 3) if compact else Vector2(7, 5)
	var longest := 1.0
	var font := _world_labels[0].get_theme_default_font()
	for label in _world_labels:
		longest = maxf(longest, font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, LABEL_SIZE).x)
	var font_size := clampi(floori(LABEL_SIZE * (cell_size.x - inset.x * 2.0 - 12) / longest), 10, LABEL_SIZE)
	for index in world_buttons.size():
		var cell: Vector2i = WorldCatalog.WORLDS[index].cell
		var button: Button = world_buttons[index]
		button.size = cell_size - inset * 2.0
		button.position = map_rect.position + Vector2(cell) * cell_size + inset
		var label: Label = _world_labels[index]
		label.add_theme_font_size_override("font_size", font_size)
		label.position = Vector2(3.0, button.size.y - _label_height - 3.0)
		label.size = Vector2(button.size.x - 6, _label_height)
	queue_redraw()


func _process(delta: float) -> void:
	if not is_visible_in_tree() or reduced_motion:
		return
	_clock += delta
	for button in world_buttons:
		if button.has_focus() or button.is_hovered():
			queue_redraw()
			return


func _draw() -> void:
	if not map_rect.has_area():
		return
	draw_style_box(_trim, map_rect.grow(3.0))
	var src_cell := Vector2(PAINTING.get_size()) / Vector2(4.0, 2.0)
	for i in world_buttons.size():
		var button := world_buttons[i]
		var tracked := button.has_focus() or button.is_hovered()
		var rect := Rect2(button.position, button.size)
		draw_style_box(_tile, rect)
		var art := Rect2(rect.position + Vector2(4, 4), Vector2(rect.size.x - 8, rect.size.y - _label_height - 7))
		if art.has_area():
			var source := Rect2(Vector2(WorldCatalog.WORLDS[i].cell) * src_cell, src_cell)
			# Recorte proporcional centrado en el relieve, no deformación.
			var ratio := art.size.x / art.size.y
			var cropped := Vector2(minf(source.size.x, source.size.y * ratio), minf(source.size.y, source.size.x / ratio))
			source = Rect2(source.get_center() - cropped * 0.5, cropped)
			draw_texture_rect_region(PAINTING, art, source, Color.WHITE if _unlocked[i] else Color("a39c97"))
			var icon := MARK.Kind.LOCK if not _unlocked[i] else (MARK.Kind.COMPLETE if _earned[i] else MARK.Kind.PLAY)
			var side := clampf(art.size.y * 0.25, 16, 36)
			var icon_pos := art.end - Vector2(side * 0.64, side * 0.6)
			MARK.paint(self, icon, icon_pos, side * (0.88 if button.button_pressed else 1.0))
			if _unlocked[i]:
				_draw_progress(i, art.position + Vector2(9, art.size.y - 10), clampf(art.size.y * 0.13, 8, 18))
		if tracked:
			draw_rect(rect.grow(1.0), Color("ffe6a3"), false, 3.0, true)


func _draw_progress(index: int, at: Vector2, side: float) -> void:
	# La corona disponible no se presenta como un candado falso.
	var stride := side * 1.06
	var count := 4 + int(_secrets[index] > 0)
	draw_rect(Rect2(at - Vector2(side * 0.5, side * 0.65),
		Vector2(stride * count + side * 0.3, side * 1.30)), Color("142432dd"))
	for number in 3:
		var won := (_wins[index] & (1 << number)) != 0
		MARK.paint(self, MARK.Kind.SET if won else MARK.Kind.EMPTY, at + Vector2(number * stride, 0), side)
	MARK.paint(self, MARK.Kind.COMPLETE if _earned[index] else MARK.Kind.CROWN, at + Vector2(3.0 * stride, 0), side)
	if _secrets[index]:
		MARK.paint(self, MARK.Kind.CHEST, at + Vector2(4.0 * stride, 0), side)
