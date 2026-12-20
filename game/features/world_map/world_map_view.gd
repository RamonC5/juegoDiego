class_name AdventureWorldMap
extends Control
## Ilustración raster, hitos numerados y candados independientes del color.

signal world_requested(world_id: String)

const PAINTING: Texture2D = preload("res://game/assets/textures/world_map/adventure_islands_v001.webp")
const PAPER_ART := preload("res://game/ui/menus/adventure_paper.gd")
const STORY := preload("res://game/features/story/campaign_story.gd")
const LABEL_SIZE := 19
const LABEL_MIN_SIZE := 15
var map_rect := Rect2()
var world_buttons: Array[Button] = []
var _world_labels: Array[Label] = []
var reduced_motion: bool = false
var _clock: float = 0.0
var progress: LevelProgress
var _unlocked: Array[bool] = []
var _earned: Array[bool] = []
var _shackle: StyleBoxFlat
var _trim: StyleBoxFlat


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shackle = PAPER_ART.ink_plate(Color("ecd4a0"), Color("ecd4a0"), 0, 3)
	_shackle.set_border_width_all(0)
	_trim = PAPER_ART.ink_plate(Color("173431"), Color("a67d4e"), 0, 0)
	_trim.set_border_width_all(2)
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
		var clue: Dictionary = STORY.milestone_for(world.id) if earned else {}
		button.accessibility_description = clue.get("line", world.detail)
		if earned:
			button.accessibility_name += ". " + str(clue.get("title", ""))
		button.tooltip_text = button.accessibility_name
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.add_theme_font_size_override("font_size", 19)
		# Un único botón abarca toda la isla, incluida la ilustración y su rótulo.
		button.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
		button.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
		button.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
		button.pressed.connect(func(): world_requested.emit(world.id))
		add_child(button)
		world_buttons.append(button)
		var label := Label.new()
		label.text = "%d · %s\n%s" % [index + 1, world.name, ("PISTA ENCONTRADA" if earned else "ENTRAR") if unlocked else "BLOQUEADO"]
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", LABEL_SIZE)
		label.add_theme_color_override("font_color", PAPER_ART.INK if unlocked else Color("fff1cb"))
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var card := PAPER_ART.ink_plate(Color("f0daaa") if unlocked else Color(0.075, 0.13, 0.13, 0.96),
			Color("9b6433") if unlocked else Color("967b56"), 0, 9)
		label.add_theme_stylebox_override("normal", card)
		button.add_child(label)
		_world_labels.append(label)
	resized.connect(_layout)
	_layout()


func _layout() -> void:
	if world_buttons.is_empty():
		return
	var available := Vector2(maxf(1, size.x - 24), maxf(1, size.y - 8))
	var factor: float = minf(available.x / PAINTING.get_width(), available.y / PAINTING.get_height())
	var painted_size := Vector2(PAINTING.get_size()) * factor
	map_rect = Rect2((size - painted_size) * 0.5, painted_size)
	var cell_size := painted_size / Vector2(4, 2)
	# Dejar sitio dentro de las ocho tarjetas tras reservar la fila del prólogo.
	# Medir los nombres en vez de dejar que un rótulo ensanche y pise otra isla.
	var longest := 1.0
	var font: Font = _world_labels[0].get_theme_default_font()
	for label in _world_labels:
		longest = maxf(longest, font.get_string_size(label.text.get_slice("\n", 0), HORIZONTAL_ALIGNMENT_LEFT, -1.0, LABEL_SIZE).x)
	var font_size := clampi(floori(LABEL_SIZE * (cell_size.x - 24.0) / longest), LABEL_MIN_SIZE, LABEL_SIZE)
	for index in world_buttons.size():
		var cell: Vector2i = WorldCatalog.WORLDS[index].cell
		var button: Button = world_buttons[index]
		button.size = cell_size - Vector2(12, 8)
		button.position = map_rect.position + Vector2(cell) * cell_size + Vector2(6, 4)
		var label: Label = _world_labels[index]
		if label.get_theme_font_size("font_size") != font_size:
			label.add_theme_font_size_override("font_size", font_size)
		label.position = Vector2(0, button.size.y - 62)
		label.size = Vector2(button.size.x, 62)
	queue_redraw()


func _process(delta: float) -> void:
	if is_visible_in_tree() and not reduced_motion:
		_clock += delta
		queue_redraw()


func _draw() -> void:
	if not map_rect.has_area():
		return
	draw_style_box(_trim, map_rect.grow(5.0))
	draw_texture_rect(PAINTING, map_rect, false)
	draw_rect(map_rect, Color(0.98, 0.71, 0.35, 0.05), true)
	var cell_size := map_rect.size / Vector2(4, 2)
	for index in WorldCatalog.WORLDS.size():
		var world: Dictionary = WorldCatalog.WORLDS[index]
		var cell: Vector2 = Vector2(world.cell)
		var center := map_rect.position + (cell + Vector2(0.5, 0.31)) * cell_size
		var unlocked: bool = _unlocked[index]
		var earned: bool = _earned[index]
		if unlocked:
			var pulse: float = 0.0 if reduced_motion else sin(_clock * 2.2) * 2.0
			draw_circle(center, 23 + pulse, Color(1, 0.81, 0.46, 0.22), true, -1.0, true)
			draw_circle(center + Vector2(0, 2), 20.0, Color("694326"), true, -1.0, true)
			draw_circle(center, 19.0, Color("e6bd77"), true, -1.0, true)
			draw_arc(center, 15.0, 0, TAU, 28, Color("fff0bc"), 1.0, true)
			if earned:
				draw_polyline(PackedVector2Array([center + Vector2(-7, 0), center + Vector2(-2, 5),
					center + Vector2(7, -6)]), Color("294435"), 3.0, true)
			else:
				draw_colored_polygon(PackedVector2Array([center + Vector2(-4, -8),
					center + Vector2(8, 0), center + Vector2(-4, 8)]), Color("57361d"))
		else:
			draw_circle(center, 19.5, Color(0.064, 0.10, 0.10, 0.95), true, -1.0, true)
			draw_arc(center, 18.0, 0, TAU, 28, Color("bd9564"), 1.2, true)
			draw_arc(center + Vector2(0, -4), 6.0, PI, TAU, 16, Color("ecd4a0"), 2.5, true)
			draw_style_box(_shackle, Rect2(center + Vector2(-8, -4), Vector2(16, 13)))
			draw_circle(center + Vector2(0, 2), 2.0, Color("30281e"), true, -1.0, true)
