extends Control
## Cierres de latón y cronómetro de bolsillo del cuaderno de aventuras.

enum Kind { LOCK, CLOCK }
var kind := Kind.LOCK


func _draw() -> void:
	var center := size * 0.5
	if kind == Kind.LOCK:
		var shell := StyleBoxFlat.new()
		shell.bg_color = Color("ffc660")
		shell.set_corner_radius_all(3)
		shell.set_border_width_all(1)
		shell.border_width_bottom = 3
		shell.border_color = Color("996036")
		draw_lock(self, center, shell)
		return
	var dark := Color("402a35")
	var pivot := center + Vector2(0, 2)
	draw_line(center + Vector2(0, -14), center + Vector2(0, -9), dark, 4, true)
	draw_line(center + Vector2(-4, -14), center + Vector2(4, -14), dark, 3.5, true)
	draw_line(center + Vector2(7, -6), center + Vector2(10, -9), dark, 4, true)
	draw_circle(pivot + Vector2(0, 1), 12, dark, true, -1.0, true)
	draw_circle(pivot, 11, Color("d79d49"), true, -1.0, true)
	draw_circle(pivot, 9.5, Color("fff7db"), true, -1.0, true)
	draw_arc(pivot, 11, PI, TAU, 22, Color("fff2a3"), 1.4, true)
	for i in 12:
		var axis := Vector2.RIGHT.rotated(TAU * i / 12.0)
		draw_line(pivot + axis * 7.0, pivot + axis * 8.5, dark, 1.2, true)
	draw_polyline(PackedVector2Array([pivot + Vector2(0, -6), pivot, pivot + Vector2(5, 2)]), dark, 2.2, true)
	draw_circle(pivot, 1.8, Color("ba332c"), true, -1.0, true)


static func draw_lock(canvas: CanvasItem, at: Vector2, shell: StyleBoxFlat) -> void:
	var deep := Color("15223b")
	canvas.draw_circle(at, 16.5, deep, true, -1.0, true)
	canvas.draw_arc(at, 15.5, 0, TAU, 36, Color("cda25f"), 1.4, true)
	canvas.draw_arc(at, 15.5, PI, PI * 1.6, 14, Color("fff6c1"), 1.5, true)
	var pivot := at - Vector2(0, 3)
	canvas.draw_arc(pivot, 5.5, PI, TAU, 18, Color("b0cfe4"), 3, true)
	canvas.draw_arc(pivot, 6, PI, 1.6 * PI, 10, Color.WHITE, 1.4, true)
	canvas.draw_style_box(shell, Rect2(at - Vector2(8, 4), Vector2(16, 14)))
	canvas.draw_line(at + Vector2(-6, -2), at + Vector2(5, -2), Color("fff8be"), 1.5, true)
	canvas.draw_circle(at + Vector2(0, 1.5), 2.1, deep, true, -1.0, true)
	canvas.draw_line(at + Vector2(0, 2), at + Vector2(0, 6), deep, 2.4, true)
