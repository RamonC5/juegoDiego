extends Control
## Dos atlas compartidos. Las marcas no reciben foco ni capturan gestos.
enum Kind {
	LOCK, CLOCK, COMPLETE, CROWN, COMPASS, SCROLL, CHEST, FLAG,
	BOOT, WAVE, ACTION, FILM, ARROW, PLAY, PAUSE, VEST,
	CORNER, SET, EMPTY, ROSE, KNOT, BOOK, LANTERN, HEART, MEDAL
}
const MENU := preload("res://game/assets/textures/remaster/menu.webp")
const ORNAMENTS := preload("res://game/assets/textures/remaster/ornaments.webp")
const CELL := 160.0
var kind := Kind.LOCK


static func _cell(index: int) -> Rect2:
	var columns := 4 if index < Kind.CORNER else 3
	var local := index if index < Kind.CORNER else index - Kind.CORNER
	return Rect2(Vector2(local % columns, floorf(float(local) / columns)) * CELL, Vector2.ONE * CELL).grow(-1)


static func texture_for(index: int) -> AtlasTexture:
	var image := AtlasTexture.new()
	image.atlas = MENU if index < Kind.CORNER else ORNAMENTS
	image.region = _cell(index)
	image.filter_clip = true
	return image


static func on_button(button: Button, index: int, width: int = 30) -> void:
	button.icon = texture_for(index)
	button.expand_icon = true
	button.add_theme_constant_override("icon_max_width", width)
	button.add_theme_constant_override("h_separation", 8)
	button.add_theme_color_override("icon_pressed_color", Color("ffe4ab"))
	button.add_theme_color_override("icon_hover_pressed_color", Color("ffe4ab"))


static func paint(canvas: CanvasItem, index: int, center: Vector2, diameter: float,
		tint: Color = Color.WHITE) -> void:
	var box := Rect2(center - Vector2.ONE * diameter * 0.5, Vector2.ONE * diameter)
	canvas.draw_texture_rect_region(MENU if index < Kind.CORNER else ORNAMENTS, box, _cell(index), tint)


static func corners(canvas: CanvasItem, box: Rect2, diameter: float) -> void:
	var arm := box.size * 0.5 - Vector2.ONE * diameter * 0.5
	var index := 0
	for axis: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		canvas.draw_set_transform(box.get_center() + axis * arm, index * PI * 0.5)
		paint(canvas, Kind.CORNER, Vector2.ZERO, diameter)
		index += 1
	canvas.draw_set_transform(Vector2.ZERO)


func _draw() -> void:
	paint(self, kind, size * 0.5, minf(minf(size.x, size.y), 42.0))
