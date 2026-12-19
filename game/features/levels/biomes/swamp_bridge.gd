extends RootBridge
## Pasarela articulada sobre el agua. Conserva el rectángulo y señales de la ruta.

const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")


func _draw() -> void:
	var span := definition.bridge_rect.size.x
	var lift := (1.0 - smoothstep(0.0, 1.0, _progress)) * 0.56
	var hinge := Vector2.ZERO
	var tip := Vector2(span, 0.0).rotated(-lift)
	# La entreorilla tiene amarres, también antes de desplegar.
	for edge in [0.0, span]:
		var post := PackedVector2Array([Vector2(edge - 8, 54), Vector2(edge - 9, 3),
			Vector2(edge - 5, -6), Vector2(edge + 6, -6), Vector2(edge + 9, 3), Vector2(edge + 7, 54)])
		ART.facet(self, post, Rect2(edge - 9, -6, 18, 60), ART.MANGROVE, Color("e2be94"), Color("a28968"))
		draw_arc(Vector2(edge, 8), 11.0, -PI, PI * 0.45, 14, Color("cdb28b"), 3, true)
	var boards := maxi(2, ceili(span / 34.0))
	for index in boards:
		var a := hinge.lerp(tip, float(index) / float(boards))
		var b := hinge.lerp(tip, float(index + 1) / float(boards))
		var board := PackedVector2Array([a + Vector2(1, 2), b + Vector2(-1, 2),
			b + Vector2(-2, 19.0), a + Vector2(3, 21.0)])
		ART.facet(self, board, Rect2(Vector2(a.x, b.y), Vector2(maxf(2.0, b.x - a.x), a.y - b.y + 21.0)),
			ART.MANGROVE, Color("e8c996") if index % 2 == 0 else Color("dbc296"), Color("93775a"))
		draw_line(board[0] + Vector2(2, 1), board[1], Color("c8a980b9"), 1.65, true)
		ART.rivet(self, (a + b) * 0.5 + Vector2(0, 13), 2.0, Color("7e765c"))
	draw_line(Vector2(0, 25), tip + Vector2(0, 25), Color("4e4b31"), 6, true)
	draw_line(Vector2(0, 28), tip + Vector2(0, 28), Color("c6a674"), 3, true)
