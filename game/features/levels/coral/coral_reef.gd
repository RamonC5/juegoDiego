extends Node2D
## Siluetas de arrecife/roca y balizas de concha. La colisión vive en Stage.

var rocks: Array[Rect2] = []
var passage: Vector2
var adventure: int
var deep_passage := false


func _ready() -> void:
	z_index = -2
	queue_redraw()


func _draw() -> void:
	var stone: Color = [Color("36716d"), Color("3b5880"), Color("262f57")][adventure - 1]
	var rim: Color = [Color("85cba4"), Color("80b2db"), Color("8f97bf")][adventure - 1]
	for rock in rocks:
		var a := rock.position
		var b := rock.end
		var bevel := minf(18.0, rock.size.x * 0.18)
		var rise := minf(22.0, rock.size.y * 0.3)
		var verts := PackedVector2Array([a + Vector2(bevel, 0), Vector2(b.x - bevel, a.y),
			Vector2(b.x, a.y + rise), b - Vector2(0.0, rise), b - Vector2(bevel, 0),
			Vector2(a.x + bevel, b.y), Vector2(a.x, b.y - rise), a + Vector2(0, rise)])
		draw_colored_polygon(verts, stone)
		draw_polyline(verts, rim, 3.0, true)
		for i in range(1, int(rock.size.y / 50.0)):
			var y := a.y + float(i) * 47.0
			var x := a.x + rock.size.x * (0.32 if i % 2 == 0 else 0.64)
			draw_polyline(PackedVector2Array([Vector2(x - 15.0, y - 6.0), Vector2(x, y),
				Vector2(x + 14.0, y + 13.0)]), stone.lightened(0.12), 3.0, true)
	# Conchas de luz a los dos lados de la abertura: se reconoce el hueco
	# por la silueta y brillo incluso sin distinguir el color del arrecife.
	for i in [-2, -1, 1, 2]:
		var bead := passage + Vector2(i * 42.0, absf(float(i)) * 8.0 - 17.0)
		var glow := Color("ffe8bd") if deep_passage else Color("daf5e0")
		draw_circle(bead, 16.0 if deep_passage else 10.0, Color(glow, 0.18))
		draw_circle(bead, 5.0, glow)
		draw_arc(bead + Vector2(0, 4), 9.0, 0, PI, 12, rim.lightened(0.24), 2.0, true)
