extends Node2D
## Siluetas de arrecife/roca y balizas de concha. La colisión vive en Stage.

var rocks: Array[Rect2] = []
var passage: Vector2
var adventure: int
var deep_passage := false
var habitat: StringName = &"reef"
var has_vent := false


func _ready() -> void:
	z_index = -2
	queue_redraw()


func _draw() -> void:
	var stone: Color = [Color("36716d"), Color("3b5880"), Color("262f57")][adventure - 1]
	var rim: Color = [Color("85cba4"), Color("80b2db"), Color("8f97bf")][adventure - 1]
	for rock in rocks:
		if habitat == &"anchor" and rock.position.y < passage.y:
			_draw_ship_mooring(rock)
			continue
		elif habitat == &"nets":
			_draw_tidal_nets(rock)
			continue
		elif habitat == &"sluice":
			_draw_lighthouse_sluice(rock)
			if rock.position.y < passage.y:
				var mouth := Vector2(rock.position.x - 3.0, rock.end.y - 28.0)
				draw_rect(Rect2(mouth - Vector2(10, 12), Vector2(19, 24)), Color("749ba1"))
				draw_rect(Rect2(mouth - Vector2(10, 7), Vector2(8, 14)), Color("1d3b49"))
				draw_line(mouth + Vector2(-10, -11), mouth + Vector2(-10, 12), Color("abd1ca"), 3)
			continue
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
		if has_vent and is_equal_approx(rock.end.y, 606.0):
			var mouth := Vector2(rock.get_center().x, rock.position.y + 4.0)
			draw_circle(mouth, 19.0, Color("669a82"))
			draw_circle(mouth, 13.0, Color("143f46"))
			draw_arc(mouth, 16.0, 0.0, PI, 16, Color("a8d1b3"), 3.0, true)
	# Conchas de luz a los dos lados de la abertura: se reconoce el hueco
	# por la silueta y brillo incluso sin distinguir el color del arrecife.
	for i in [-2, -1, 1, 2]:
		var bead := passage + Vector2(i * 42.0, absf(float(i)) * 8.0 - 17.0)
		var glow := Color("ffe8bd") if deep_passage else Color("daf5e0")
		draw_circle(bead, 16.0 if deep_passage else 10.0, Color(glow, 0.18))
		draw_circle(bead, 5.0, glow)
		draw_arc(bead + Vector2(0, 4), 9.0, 0, PI, 12, rim.lightened(0.24), 2.0, true)


func _draw_ship_mooring(rock: Rect2) -> void:
	var x := rock.get_center().x
	var a := rock.position.y
	var b := rock.end.y
	# Un mismo cabo pasa por el cáncamo de la cubierta del pecio y acaba
	# en la argolla del ancla. La silueta se lee a escala de juego.
	var neck := minf(a + 128.0, b - 125.0)
	var hull := PackedVector2Array([Vector2(x - 151, neck - 59), Vector2(x + 158, neck - 64),
		Vector2(x + 118, neck - 10), Vector2(x + 72, neck + 8), Vector2(x - 89, neck + 8),
		Vector2(x - 123, neck - 17)])
	draw_colored_polygon(hull, Color("795748"))
	draw_polyline(hull, Color("5b4341"), 5.0, true)
	for i in 4:
		draw_line(Vector2(x - 118 + i * 6, neck - 46 + i * 11),
			Vector2(x + 133 - i * 13, neck - 49 + i * 11), Color("b88962"), 3.0, true)
	draw_line(Vector2(x - 113, neck - 59), Vector2(x - 101, neck - 119), Color("865e4e"), 11.0, true)
	draw_circle(Vector2(x + 14, neck - 24), 14, Color("3b3f42"))
	draw_arc(Vector2(x + 14, neck - 24), 10, 0, TAU, 22, Color("afa79a"), 4, true)
	var rope_end := b - 87.0
	for knot in [-1, 0, 1]:
		var cable := PackedVector2Array()
		for i in 13:
			var t := float(i) / 12.0
			cable.append(Vector2(x + lerpf(14.0, 0.0, t) + float(knot) * 7.0 + sin(t * TAU) * 5.0,
				lerpf(neck - 25.0, rope_end + 2.0, t)))
		draw_polyline(cable, Color("513e34"), 10.0, true)
		draw_polyline(cable, Color("c29b70"), 4.0, true)
		for point in cable:
			draw_line(point + Vector2(-4, 2), point + Vector2(4, -2), Color("edc599"), 2.3, true)
	draw_arc(Vector2(x, rope_end + 10), 13, 0, TAU, 22, Color("989e97"), 7, true)
	draw_line(Vector2(x, rope_end + 23), Vector2(x, b - 10), Color("3b4a4b"), 18, true)
	draw_line(Vector2(x - 3, rope_end + 23), Vector2(x - 3, b - 9), Color("9ba5a0"), 5, true)
	draw_line(Vector2(x - 29, rope_end + 28), Vector2(x + 29, rope_end + 28), Color("727f78"), 9, true)
	draw_polyline(PackedVector2Array([Vector2(x - 36, b - 39), Vector2(x - 29, b - 19),
		Vector2(x - 14, b - 8), Vector2(x, b - 4), Vector2(x + 14, b - 8),
		Vector2(x + 29, b - 19), Vector2(x + 36, b - 39)]), Color("7d8983"), 12, true)
	for direction in [-1.0, 1.0]:
		draw_colored_polygon(PackedVector2Array([Vector2(x + 38 * direction, b - 53),
			Vector2(x + 38 * direction, b - 22), Vector2(x + 15 * direction, b - 39)]), Color("a5aba0"))


func _draw_tidal_nets(rock: Rect2) -> void:
	var a := rock.position
	var b := rock.end
	draw_rect(rock, Color(0.24, 0.35, 0.31, 0.60))
	for x in [a.x + 5.0, b.x - 5.0]:
		draw_line(Vector2(x, a.y), Vector2(x, b.y), Color("63503c"), 11, true)
		draw_line(Vector2(x - 2.0, a.y), Vector2(x - 2.0, b.y), Color("bb9364"), 3, true)
	var row := a.y + 12.0
	while row < b.y - 20.0:
		for side in [0, 1, 2, 3]:
			var x: float = a.x + side * rock.size.x / 4.0
			var tooth := Vector2(rock.size.x / 8.0, 10.0)
			var pos := Vector2(x, row)
			draw_polyline(PackedVector2Array([pos, pos + tooth, pos + Vector2(2.0 * tooth.x, 0.0),
				pos + Vector2(tooth.x, -tooth.y), pos]), Color("c5ab7d"), 2, true)
		row += 20.0
	for y in [a.y + 8.0, b.y - 8.0]:
		draw_line(Vector2(a.x - 9.0, y), Vector2(b.x + 9.0, y), Color("805f47"), 10.0, true)
		for i in 3:
			draw_circle(Vector2(a.x + 12 + i * 27, y), 5, Color("e6ad73"))


func _draw_lighthouse_sluice(rock: Rect2) -> void:
	var a := rock.position
	var b := rock.end
	draw_rect(rock, Color("4a5d69"))
	for x in [a.x + 8, a.x + 24, b.x - 25, b.x - 8]:
		draw_line(Vector2(x, a.y), Vector2(x, b.y), Color("90a5aa"), 4, true)
	for i in range(maxi(1, floori(rock.size.y / 50.0))):
		var y: float = a.y + 22 + i * 50
		draw_line(Vector2(a.x, y), Vector2(b.x, y), Color("253c4a"), 4, true)
		draw_circle(Vector2(a.x + 10, y + 9), 3.3, Color("c7a077"))
		draw_circle(Vector2(b.x - 10, y + 9), 3.3, Color("c7a077"))
	draw_colored_polygon(PackedVector2Array([a + Vector2(-9, 0), Vector2(b.x + 9, a.y),
		Vector2(b.x - 1, a.y + 15), a + Vector2(1, 15)]), Color("c1946d"))
