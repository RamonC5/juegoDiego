extends Control
## Señales visuales sin texto: un candado y el acceso al contrarreloj.

enum Kind { LOCK, CLOCK }
var kind := Kind.LOCK


func _draw() -> void:
	var center := size * 0.5
	if kind == Kind.LOCK:
		draw_circle(center, 16, Color("172526e6"), true, -1.0, true)
		draw_arc(center - Vector2(0, 3), 5, PI, TAU, 20, Color("fff1ce"), 2, true)
		draw_style_box(_rounded_plate(), Rect2(center - Vector2(7, 3), Vector2(14, 11)))
		draw_circle(center + Vector2(0, 2), 1.7, Color("192b2d"), true, -1.0, true)
	else:
		var color := Color("593719")
		draw_arc(center + Vector2(0, 1), 9, 0, TAU, 32, color, 2.4, true)
		draw_line(center + Vector2(-4, -12), center + Vector2(4, -12), color, 2.4, true)
		draw_line(center + Vector2(0, -12), center + Vector2(0, -9), color, 2.4, true)
		draw_polyline(PackedVector2Array([center + Vector2(0, -5), center, center + Vector2(4, 3)]), color, 2, true)


func _rounded_plate() -> StyleBoxFlat:
	var visual := StyleBoxFlat.new()
	visual.bg_color = Color("fff1ce")
	visual.set_corner_radius_all(2)
	return visual
