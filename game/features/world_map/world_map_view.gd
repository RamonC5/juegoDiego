class_name AdventureWorldMap
extends Control
## Ilustración raster, hitos numerados y candados independientes del color.

signal world_requested(world_id: String)

const MARK := preload("res://game/ui/menus/phase_picker_icon.gd")
const PAINTING: Texture2D = preload("res://game/assets/textures/world_map/adventure_islands_v001.webp")
const PAPER_ART := preload("res://game/ui/menus/adventure_paper.gd")
const STORY := preload("res://game/features/story/campaign_story.gd")
const LABEL_SIZE := 19
const LABEL_MIN_SIZE := 15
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


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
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
		var state := "Guardián vencido" if earned else ("Guardián disponible" if done == 3 and unlocked else "Guardián pendiente")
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
		label.text = "%d · %s\n%s" % [index + 1, world.name, ("PISTA ENCONTRADA" if earned else "ENTRAR · %d/3" % done) if unlocked else "BLOQUEADO"]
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
	draw_style_box(_trim, map_rect.grow(5.0))
	draw_texture_rect(PAINTING, map_rect, false)
	var cell_size := map_rect.size / Vector2(4, 2)
	_draw_route(cell_size)
	for i in world_buttons.size():
		var button := world_buttons[i]
		var tracked := button.has_focus() or button.is_hovered()
		var lift := sin(_clock * 2.4) * 3.0 if tracked and not reduced_motion else 0.0
		var center := button.position + Vector2(button.size.x * 0.5, (button.size.y - 62) * 0.47)
		var side := clampf(cell_size.x * 0.23, 36, 57)
		var icon := MARK.Kind.LOCK
		if _unlocked[i]:
			icon = MARK.Kind.COMPLETE if _earned[i] else MARK.Kind.PLAY
		if button.button_pressed:
			side *= 0.87
		elif tracked:
			side *= 1.12
		MARK.paint(self, icon, center + Vector2(0, lift), side)
		if _unlocked[i]:
			var rail := Vector2(center.x, button.position.y + button.size.y - 80)
			_draw_progress(i, rail)
		if tracked:
			MARK.corners(self, Rect2(button.position, button.size - Vector2(0, 62)), 34)
	MARK.corners(self, map_rect.grow(10), 30)


func _draw_progress(index: int, at: Vector2) -> void:
	# La posición de cada engaste identifica la aventura, incluso en perfiles discontinuos.
	var start := at - Vector2(37, 0)
	draw_line(start - Vector2(5, 0), at + Vector2(42, 0), Color("102235d9"), 18, true)
	for number in 3:
		var won := (_wins[index] & (1 << number)) != 0
		MARK.paint(self, MARK.Kind.SET if won else MARK.Kind.EMPTY, start + Vector2(23 * number, 0), 22)
	var badge := MARK.Kind.CROWN if _earned[index] or _wins[index] == 7 else MARK.Kind.LOCK
	MARK.paint(self, badge, at + Vector2(36, -1), 28)
	if _secrets[index]:
		MARK.paint(self, MARK.Kind.CHEST, at + Vector2(67, -1), 29)


func _draw_route(cell: Vector2) -> void:
	# Pasos en el agua entre islas contiguas. Un nudo conserva el giro del 4 al 5.
	for i in range(1, world_buttons.size()):
		var previous := Vector2(WorldCatalog.WORLDS[i - 1].cell)
		var next := Vector2(WorldCatalog.WORLDS[i].cell)
		var gap := map_rect.position + (previous + next + Vector2(1, 0.67)) * cell * 0.5
		if previous.y != next.y:
			var shore := Vector2(map_rect.end.x, map_rect.get_center().y)
			MARK.paint(self, MARK.Kind.KNOT, shore, 34)
			continue
		var active := _unlocked[i]
		for step in [-2, -1, 0, 1, 2]:
			var at := gap + Vector2(step * 14, step * step * 2 - 4)
			MARK.paint(self, MARK.Kind.SET if active else MARK.Kind.EMPTY, at, 11)
