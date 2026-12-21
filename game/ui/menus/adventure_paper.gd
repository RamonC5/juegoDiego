extends Control
## Capa dibujada sin ratón ni texto. El pergamino se recompone solo al cambiar de tamaño.

const MARK := preload("res://game/ui/menus/phase_picker_icon.gd")
const INK := Color("39281f")
const MUTED_INK := Color("564336")
const PAPER := Color("f5e6bf")
const PAPER_SOFT := Color("ecdbaf")
const PAPER_BRIGHT := Color("fff3d4")
const EDGE := Color("765136")
const LEATHER := Color("513322")
const GOLD := Color("ba8246")
const FOCUS := Color("20365f")
const SHELL := Color("152928")
const PALE := Color("fff0cb")

var kind: StringName = &"page"


static func ink_plate(fill: Color, edge: Color, margin: int = 12, radius: int = 10) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_corner_radius_all(radius)
	box.set_border_width_all(2)
	box.border_width_bottom = 3
	box.set_content_margin_all(margin)
	if radius >= 8 and fill.a > 0.0:
		box.shadow_color = Color("261c3952")
		box.shadow_offset = Vector2(1, 2)
		box.shadow_size = 3
	return box


# Esmalte para fondos oscuros. El relieve no altera las cajas de interacción.
static func enamel(fill: Color, rim: Color, down: bool = false) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.set_corner_radius_all(15)
	box.set_border_width_all(2)
	box.border_width_bottom = 2 if down else 4
	box.border_color = rim
	box.set_content_margin_all(2)
	box.content_margin_left = 8
	box.content_margin_right = 8
	if not down:
		box.shadow_color = Color("0d142c98")
		box.shadow_offset = Vector2(1, 2)
		box.shadow_size = 3
	return box


static func style_enamel(palette: Theme) -> void:
	palette.set_stylebox("normal", "Button", enamel(Color("1d3950"), Color("629b9e")))
	palette.set_stylebox("hover", "Button", enamel(Color("215662"), Color("92f2d5")))
	palette.set_stylebox("pressed", "Button", enamel(Color("11213c"), Color("ffe6a3"), true))
	palette.set_stylebox("hover_pressed", "Button", palette.get_stylebox("pressed", "Button"))
	palette.set_stylebox("disabled", "Button", enamel(Color("263247"), Color("566576"), true))
	var ring := enamel(Color.TRANSPARENT, Color("fff3a8"), true)
	ring.set_border_width_all(4)
	ring.set_expand_margin_all(2)
	palette.set_stylebox("focus", "Button", ring)
	for state in ["font_color", "font_hover_color", "font_pressed_color",
			"font_hover_pressed_color", "font_focus_color"]:
		palette.set_color(state, "Button", Color("fff8df"))
	palette.set_color("font_disabled_color", "Button", Color("c2d2db"))


static func title_font() -> FontVariation:
	var bold := FontVariation.new()
	bold.base_font = ThemeDB.fallback_font
	bold.variation_embolden = 0.6
	return bold


static func decorate(parent: Control, design: StringName) -> void:
	var ornament := new()
	ornament.name = "MarcasDelCuaderno"
	ornament.kind = design
	ornament.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ornament.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(ornament)
	parent.move_child(ornament, 0)
	ornament.resized.connect(ornament.queue_redraw)


static func style_buttons(theme: Theme, margin: int = 9) -> void:
	theme.set_stylebox("normal", "Button", ink_plate(PAPER, Color("b18a57"), margin, 9))
	theme.set_stylebox("hover", "Button", ink_plate(PAPER_BRIGHT, EDGE, margin, 9))
	var pressed := ink_plate(Color("e6c993"), EDGE, margin, 9)
	pressed.shadow_size = 0
	pressed.border_width_bottom = 2
	theme.set_stylebox("pressed", "Button", pressed)
	theme.set_stylebox("hover_pressed", "Button", pressed)
	theme.set_stylebox("disabled", "Button", ink_plate(Color("e5d7b6"), Color("bcaa88"), margin, 9))
	var focus := ink_plate(Color.TRANSPARENT, FOCUS, 0, 9)
	focus.set_border_width_all(4)
	theme.set_stylebox("focus", "Button", focus)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		theme.set_color(state, "Button", INK)
	theme.set_color("font_disabled_color", "Button", Color("594d3d"))
	var track := ink_plate(Color("d3be96"), Color("d3be96"), 0, 3)
	track.set_border_width_all(0)
	track.content_margin_left = 4
	track.content_margin_right = 4
	var thumb := ink_plate(EDGE, EDGE, 0, 3)
	thumb.set_border_width_all(0)
	thumb.content_margin_left = 4
	thumb.content_margin_right = 4
	thumb.content_margin_top = 8
	thumb.content_margin_bottom = 8
	for state in ["grabber", "grabber_highlight", "grabber_pressed"]:
		theme.set_stylebox(state, "VScrollBar", thumb)
	theme.set_stylebox("scroll", "VScrollBar", track)


func _draw() -> void:
	if size.x < 32 or size.y < 32:
		return
	if kind == &"pause":
		MARK.corners(self, Rect2(Vector2.ZERO, size).grow(4), 29)
		return
	if kind == &"map_edge":
		_draw_frame()
		return
	if kind == &"cover":
		_draw_cover()
		return
	var edge := Color("836345")
	edge.a = 0.35 if kind == &"page" else 0.30
	draw_rect(Rect2(Vector2(8, 8), size - Vector2(16, 16)), edge, false, 1.0, true)
	var pen := Color("a48352")
	pen.a = 0.45
	for point in [Vector2(12, 12), Vector2(size.x - 12, 12), Vector2(12, size.y - 12), size - Vector2(12, 12)]:
		var dot: Vector2 = point
		_diamond(dot, 2.4, pen)
	if kind == &"spread":
		MARK.corners(self, Rect2(Vector2.ZERO, size).grow(3), 29)
		var fold := maxf(148.0, minf(288.0, size.x * 0.255)) + 23.0
		draw_line(Vector2(fold, 146), Vector2(fold, size.y - 47), edge, 2.0, true)
		draw_line(Vector2(fold + 2.0, 146), Vector2(fold + 2.0, size.y - 47), Color("fff4d1"), 2.0, true)


func _draw_frame() -> void:
	var center := size * 0.5
	var ink := Color(0.78, 0.61, 0.39, 0.23)
	var amber := Color(0.78, 0.61, 0.39, 0.66)
	draw_rect(Rect2(Vector2(12, 12), size - Vector2(24, 24)), ink, false, 1.0, true)
	for x in [24.0, size.x - 24.0]:
		var north := Vector2(x, center.y)
		MARK.paint(self, MARK.Kind.KNOT, north, 32, amber)
		draw_line(north - Vector2(0, 68), north - Vector2(0, 12), ink, 1.0, true)
		draw_line(north + Vector2(0, 12), north + Vector2(0, 68), ink, 1.0, true)


func _draw_cover() -> void:
	var corner := Color("a57946")
	MARK.corners(self, Rect2(Vector2.ZERO, size).grow(-2), 34)
	for idx in 4:
		var sx := -1.0 if idx % 2 == 0 else 1.0
		var sy := -1.0 if idx < 2 else 1.0
		var at := size * 0.5 + (size * 0.5 - Vector2(12, 12)) * Vector2(sx, sy)
		# La huella del retrato no atraviesa el nombre ni la ficha.
		at.y += minf(48.0, size.y * 0.12) if idx < 2 else -minf(24.0, size.y * 0.06)
		draw_line(at, at - Vector2(20 * sx, 0), corner, 2.0, true)
		draw_line(at, at - Vector2(0, 20 * sy), corner, 2.0, true)
		_diamond(at, 3.5, corner)


func _diamond(origin: Vector2, width: float, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([origin - Vector2(0, width), origin + Vector2(width, 0),
		origin + Vector2(0, width), origin - Vector2(width, 0)]), color)
