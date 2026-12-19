extends RefCounted
## Señales del propio lugar. Cada silueta se lee en monocromo y el polvo,
## las burbujas o los fragmentos se disipan al terminar la entrada.

static func draw(canvas: Node2D, cue: StringName, p: float, height: float, flying: bool) -> void:
	var tremor := sin(p * TAU * 3.0) * sin(p * PI) * 7.0
	var pulse := sin(p * PI)
	var alpha := 1.0 - smoothstep(0.69, 1.0, p)
	match cue:
		&"hojas":
			var bark := Color("754b32")
			var moss := Color("768742")
			var side := 1.0 if flying else -1.0
			var base := Vector2(-32, -height * (0.68 if flying else 0.12))
			var tip := base + Vector2(62, -16.0 * side + tremor)
			canvas.draw_line(base, tip, Color(bark.darkened(0.30), alpha), 10, true)
			canvas.draw_line(base + Vector2(0, -2), tip + Vector2(0, -2), Color(bark.lightened(0.24), alpha), 3, true)
			for i in 5:
				var u := float(i) * 0.21 + 0.12
				var at := base.lerp(tip, u)
				var dy := (-1.0 if i % 2 == 0 else 0.80) * (15.0 + tremor * u)
				var end := at + Vector2(8 + u * 7, dy)
				var middle := (at + end) / 2.0
				var breadth := at.direction_to(end).orthogonal() * 5.0
				_facet(canvas, [at, middle - breadth, end, middle + breadth],
					Color(moss.lightened(u * 0.26), alpha))
		&"arrecife":
			var at := Vector2(-28, -height * 0.40)
			_facet(canvas, [at + Vector2(-10, 13), at + Vector2(-7, -13),
				at + Vector2(3, -21), at + Vector2(21, -1), at + Vector2(33, 14)],
				Color(0.15, 0.34, 0.39, alpha * 0.9))
			for i in 3:
				var root := at + Vector2(i * 7.0, 7)
				canvas.draw_polyline(PackedVector2Array([root, root + Vector2(1 + tremor * 0.42, -10),
					root + Vector2(-5 + tremor, -23.0 - i * 4)]), Color(0.51, 0.79, 0.68, alpha), 3.0, true)
			_ripples(canvas, Vector2(-10, -height * 0.60), p, 4, Color("a6e5da"))
		&"arena":
			var h := 10.0 + pulse * 17.0
			_facet(canvas, [Vector2(-39, 3), Vector2(-24, -h * 0.52), Vector2(1, -h),
				Vector2(27, -h * 0.45), Vector2(39, 3)], Color(0.69, 0.45, 0.25, alpha))
			canvas.draw_polyline(PackedVector2Array([Vector2(-29, 0), Vector2(-11, -h * 0.76),
				Vector2(1, -h), Vector2(13, -h * 0.72)]), Color(0.99, 0.80, 0.49, alpha), 2.7, true)
			_chips(canvas, Vector2(0, -h), p, Color("dfb577"))
		&"nieve":
			_facet(canvas, [Vector2(-36, 0), Vector2(-20, -8), Vector2(-2, -13 - tremor),
				Vector2(24, -7), Vector2(37, 0), Vector2(7, 5)], Color(0.58, 0.76, 0.88, alpha))
			canvas.draw_polyline(PackedVector2Array([Vector2(-25, -5), Vector2(-7, -3),
				Vector2(2, -9 - tremor * 0.45), Vector2(15, -3), Vector2(28, -4)]),
				Color(0.92, 0.98, 1.0, alpha), 3.0, true)
			_chips(canvas, Vector2(1, -13), p, Color("ddf6ff"))
		&"veta":
			var y := -height - 13.0 if flying else -8.0
			for i in 3:
				var u := Vector2(-18 + i * 18, y + tremor * (0.2 + i * 0.13))
				var spike := Vector2(2, (12.0 if flying else -12.0) - 6.0 * i)
				_facet(canvas, [u - Vector2(8, 0), u + spike, u + Vector2(8, 0)], Color(0.59, 0.41, 0.82, alpha))
				canvas.draw_line(u - Vector2(6, 0), u + spike, Color(0.9, 0.79, 1.0, alpha), 2.0, true)
			_chips(canvas, Vector2(0, y), p, Color("f6ccff"))
		&"fango":
			canvas.draw_set_transform(Vector2(0, -1), 0.0, Vector2(1, 0.31))
			canvas.draw_circle(Vector2.ZERO, 32.0 + pulse * 15.0, Color(0.26, 0.39, 0.27, alpha * 0.85), true, -1.0, true)
			canvas.draw_arc(Vector2.ZERO, 35.0 + pulse * 15.0, 0, PI, 20, Color(0.72, 0.78, 0.39, alpha), 4, true)
			canvas.draw_set_transform(Vector2.ZERO)
			_ripples(canvas, Vector2(0, -7), p, 5, Color("c3d28b"))
		&"nube":
			var at := Vector2(2 + tremor * 2.0, -height * 0.42)
			for i in 3:
				var offset := Vector2(-22.0 + i * 22, -5.0 - 4.0 * (i % 2))
				canvas.draw_circle(at + offset, 21.0 + float(i % 2) * 6.0,
					Color(0.67, 0.76, 0.85, alpha * 0.82), true, -1.0, true)
				canvas.draw_arc(at + offset, 21.0 + float(i % 2) * 6.0, PI * 1.12, PI * 1.63,
					10, Color(0.94, 0.98, 1.0, alpha * 0.90), 3.0, true)
			canvas.draw_line(at + Vector2(-31, 14), at + Vector2(27, 14), Color(0.31, 0.42, 0.55, alpha * 0.55), 2, true)
		&"grieta":
			var y := -6.0 if not flying else -height * 0.18
			var line := PackedVector2Array([Vector2(-36, y + 3), Vector2(-18, y - 1),
				Vector2(-4, y + 4), Vector2(12, y - 6 - tremor), Vector2(30, y - 2)])
			canvas.draw_polyline(line, Color(0.27, 0.10, 0.09, alpha), 8, true)
			canvas.draw_polyline(line, Color(1.0, 0.52 + pulse * 0.30, 0.24, alpha), 3.0 + 1.8 * pulse, true)
			_chips(canvas, Vector2(4, y - 4), p, Color("ffac60"))


static func _facet(canvas: Node2D, points: Array[Vector2], paint: Color) -> void:
	canvas.draw_colored_polygon(PackedVector2Array(points), paint)


static func _ripples(canvas: Node2D, origin: Vector2, p: float, count: int, tint: Color) -> void:
	if p <= 0.0 or p >= 0.99:
		return
	for i in count:
		var u := clampf(p * 1.65 - float(i) * 0.17, 0.0, 1.0)
		var circle := origin + Vector2(sin(u * 3.5 + i) * 15.0 + (i % 2) * 13.0, -u * 47.0)
		canvas.draw_arc(circle, 2.5 + 6.0 * u, 0, TAU, 13, Color(tint, sin(PI * u) * 0.93), 2.2, true)


static func _chips(canvas: Node2D, origin: Vector2, p: float, tint: Color) -> void:
	if p <= 0.0 or p >= 0.99:
		return
	for i in 5:
		var height := sin(PI * p) * (11.0 + i * 3.0)
		var at := origin + Vector2((i - 2.0) * (7.0 + p * 19.0), -height)
		canvas.draw_line(at, at + Vector2(2.4, -4.5), Color(tint, sin(PI * p)), 2.4, true)
