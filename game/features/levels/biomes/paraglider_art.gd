extends RefCounted
## Diez celdas de tela del mismo atlas de las velas del Cielo. El borde
## ancho y arqueado y los suspentes convergentes sustituyen la cometa rígida.
const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const RIBS := 10
const INK := Color("754b51")
const CORD := Color("805f60")
const IVORY := Color("fff3d4")
const CORAL := Color("dd765c")
const ROSE := Color("ae5252")


static func draw(canvas: Node2D, bank: float, age: float, grip_a: Vector2, grip_b: Vector2) -> void:
	var hands := Vector2(minf(grip_a.x, grip_b.x), maxf(grip_a.x, grip_b.x))
	var left_grip := grip_a if grip_a.x <= grip_b.x else grip_b
	var right_grip := grip_b if grip_a.x <= grip_b.x else grip_a
	var center := (grip_a + grip_b) * 0.5 + Vector2(18.0 * bank, -112.0)
	var leading := PackedVector2Array()
	var trailing := PackedVector2Array()
	for i in RIBS + 1:
		var u := 2.0 * float(i) / RIBS - 1.0
		var flex := u * u
		var tip := flex * sin(age * 3.2 + u * 2.1) * 2.25
		var x := u * 103.0
		var front := -16.0 + 34.0 * flex + x * 0.125 * bank + tip
		var chord := 5.0 + 29.0 * (1.0 - pow(absf(u), 1.75))
		leading.append(center + Vector2(x, front))
		trailing.append(center + Vector2(x * 0.985, front + chord))
	# Los suspentes quedan detrás del borde de ataque, en tensión hasta
	# las manos reales del rig, ordenadas por el lado visible de la vela.
	for side in 2:
		var grip := left_grip if side == 0 else right_grip
		var yoke := grip + Vector2(-9.0 if side == 0 else 9.0, -31.0)
		var anchors := [0, 2, 4] if side == 0 else [6, 8, 10]
		for index: int in anchors:
			canvas.draw_line(trailing[index], yoke, Color("f6ddbc"), 1.25, true)
			canvas.draw_line(trailing[index] + Vector2(0.65, 0.0), yoke, CORD, 0.75, true)
		canvas.draw_line(yoke, grip, CORD, 2.1 if hands.y - hands.x > 3.0 else 1.6, true)
		canvas.draw_circle(grip, 2.0, INK, true, -1.0, true)
	for i in RIBS:
		var front_a := leading[i]
		var front_b := leading[i + 1]
		var back_a := trailing[i]
		var back_b := trailing[i + 1]
		var band := PackedVector2Array([front_a, front_b, back_b, back_a])
		var box := Rect2(front_a.min(front_b), front_a.max(front_b).max(back_a).max(back_b) - front_a.min(front_b))
		var colored := i in [0, 1, 4, 5, 8, 9]
		ART.facet(canvas, band, box, ART.SAILCLOTH,
			CORAL if colored else IVORY, ROSE if colored else Color("d0a785"))
		canvas.draw_line(front_a, back_a, Color("825a5078"), 1.05, true)
		canvas.draw_line(front_a.lerp(back_a, 0.15), front_b.lerp(back_b, 0.17), Color("fff0d7b4"), 1.55, true)
	canvas.draw_polyline(leading, INK, 2.25, true)
	canvas.draw_polyline(trailing, INK, 2.35, true)
	canvas.draw_line(leading[0], trailing[0], INK, 2.25, true)
	canvas.draw_line(leading[-1], trailing[-1], INK, 2.25, true)
