extends RootBridge
## Pasarela articulada sobre el agua. Conserva el rectángulo y señales de la ruta.


func _draw() -> void:
	var span := definition.bridge_rect.size.x
	var lift := (1.0 - smoothstep(0.0, 1.0, _progress)) * 0.56
	var hinge := Vector2.ZERO
	var tip := Vector2(span, 0.0).rotated(-lift)
	# La entreorilla tiene amarres, también antes de desplegar.
	for edge in [0.0, span]:
		draw_line(Vector2(edge, -5), Vector2(edge, 54), Color("4d4a36"), 17.0, true)
		draw_line(Vector2(edge - 4, 9), Vector2(edge - 4, 45), Color("92745d"), 4.0, true)
		draw_arc(Vector2(edge, 8), 11.0, -PI, PI * 0.45, 14, Color("e3cb99"), 3, true)
	var boards := maxi(2, ceili(span / 34.0))
	for index in boards:
		var a := hinge.lerp(tip, float(index) / float(boards))
		var b := hinge.lerp(tip, float(index + 1) / float(boards))
		draw_line(a + Vector2(1, 13), b + Vector2(-1, 12),
			Color("9a7958") if index % 2 == 0 else Color("7f654e"), 19, true)
		draw_line(a + Vector2(0, 3), b + Vector2(-1, 3), Color("c4a986"), 3, true)
		draw_circle((a + b) * 0.5 + Vector2(0, 13), 2.8, Color("4d4a36"))
	draw_line(Vector2(0, 25), tip + Vector2(0, 25), Color("4e4b31"), 6, true)
	draw_line(Vector2(0, 28), tip + Vector2(0, 28), Color("c6a674"), 3, true)
