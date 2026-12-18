extends RootBridge
## Discos de amatista vibran y forman una pasarela, sin textura de ramas.

func _draw() -> void:
	var width := definition.bridge_rect.size.x
	var steps := ceili(width / 42.0)
	var expanded := width * smoothstep(0.0, 1.0, _progress)
	for i in steps:
		var x := float(i) * width / steps
		var end := float(i + 1) * width / steps
		var lit := state != State.CLOSED and x < expanded
		if not lit and i not in [0, steps - 1]:
			continue
		var inset := 4.0
		var tip := Vector2((x + end) / 2.0, 32.0 if lit else 16.0)
		var rim := PackedVector2Array([Vector2(x + inset, 2), Vector2(end - inset, 2),
			Vector2(end - 8, 17), tip, Vector2(x + 8, 17)])
		draw_colored_polygon(rim, Color("8263b5") if lit else Color("54416d"))
		draw_line(rim[0], rim[1], Color("cbe9ef") if lit else Color("9c88b9"), 4.0, true)
		draw_line(rim[0], tip, Color("b595df"), 2.0, true)
