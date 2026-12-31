extends Control
## Fichas informativas de munición de la arena o recompensa de una etapa.
## No modifica desbloqueos, controles ni navegación de la pantalla de pausa.
const ART := preload("res://game/ui/menus/adventure_paper.gd")
var cards: Array[Panel] = []


func setup(items: Array[Dictionary]) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for card in cards:
		remove_child(card)
		card.queue_free()
	cards.clear()
	for item in items:
		var frame := Panel.new()
		frame.name = "ArsenalCard%d" % cards.size()
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ready: bool = bool(item.ready)
		var fill := Color("244b4c") if ready else Color("273846")
		frame.add_theme_stylebox_override("panel", ART.enamel(fill, Color("d4ad6d") if ready else Color("70838e")))
		frame.accessibility_name = str(item.name) + ". " + str(item.status)
		var icon := TextureRect.new()
		icon.name = "Objeto"
		icon.texture = item.texture
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.modulate = Color.WHITE if ready else Color(0.82,0.82,0.82,0.85)
		frame.add_child(icon)
		var name_label := Label.new()
		name_label.name = "Nombre"
		name_label.text = str(item.name)
		name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_label.max_lines_visible = 2
		name_label.clip_text = true
		name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		name_label.add_theme_color_override("font_color", Color("fff3d4"))
		name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(name_label)
		var state_label := Label.new()
		state_label.name = "Estado"
		state_label.text = str(item.status)
		state_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		state_label.max_lines_visible = 2
		state_label.clip_text = true
		state_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		state_label.add_theme_color_override("font_color", Color("c9f3dc") if ready else Color("cddbe0"))
		state_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(state_label)
		add_child(frame)
		cards.append(frame)
	layout()


func layout() -> void:
	if cards.is_empty() or size.x < 10 or size.y < 10:
		return
	var compact := size.y < 320 or size.x < 780
	var gutter := 7.0 if compact else 14.0
	var columns := 2 if cards.size() > 1 else 1
	var rows := ceili(float(cards.size()) / columns)
	var box := Vector2((size.x - gutter * (columns - 1)) / columns, (size.y - gutter * (rows - 1)) / rows)
	if cards.size() == 1: box = Vector2(minf(size.x, 560.0),minf(size.y, 210.0))
	for index in cards.size():
		var card := cards[index]
		card.position = (size - box) * 0.5 if cards.size() == 1 else Vector2(index % columns,floori(float(index) / columns)) * (box + Vector2.ONE*gutter)
		card.size = box
		var pad := 8.0 if compact else 20.0
		var icon_side := minf(box.y-pad*2.0,minf(box.x*0.32,108.0))
		icon_side = maxf(24,icon_side)
		var icon := card.get_node("Objeto") as TextureRect
		icon.position = Vector2(pad,(box.y-icon_side)*0.5)
		icon.size = Vector2.ONE * icon_side
		var name_label := card.get_node("Nombre") as Label
		var state_label := card.get_node("Estado") as Label
		var start := icon_side+pad*2.0
		name_label.add_theme_font_size_override("font_size",15 if compact else 24)
		name_label.position = Vector2(start,pad)
		name_label.size = Vector2(maxf(28.0,box.x-start-pad),maxf(24,box.y*0.52-pad))
		state_label.add_theme_font_size_override("font_size",13 if compact else 18)
		state_label.position = Vector2(start,box.y*0.52)
		state_label.size = Vector2(maxf(28.0,box.x-start-pad),maxf(22,box.y*0.48-pad))
