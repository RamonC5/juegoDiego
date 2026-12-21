extends RefCounted
## Superficies Cumbres: un solo perfil de luz e ilustración raster continua.
## No decide si se puede pisar: recibe las cotas del mecanismo físico.
const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const ICE_CHIP := preload("res://game/assets/textures/environments/cumbres_de_hielo/carambano_v002.webp")


static func glacier(canvas: Node2D, edge: PackedVector2Array, depths: PackedFloat32Array, variation: float,
		appearance: float = 1.0) -> void:
	if edge.size() < 2:
		return
	var source := ART.cell(ART.GLACIER)
	var bitmap_size := ART.ATLAS.get_size()
	var first := edge[0].x
	var span := edge[-1].x - first
	var v := fposmod(variation, 8.0) / 8.0
	# Un recorte se extiende por toda la curva; en las uniones no reinicia
	# la textura. El dibujo del borde sigue el mismo perfil que los pies.
	var d := PackedFloat32Array()
	for i in edge.size():
		d.append(depths[mini(i, depths.size() - 1)])
	for i in range(edge.size() - 1):
		var a := edge[i]
		var b := edge[i + 1]
		var alpha := (a.x - first) / span
		var beta := (b.x - first) / span
		var h1 := minf(96.0, d[i])
		var h2 := minf(96.0, d[i + 1])
		var u1 := lerpf(0.05 + v * 0.20, 0.86 + v * 0.10, alpha)
		var u2 := lerpf(0.05 + v * 0.20, 0.86 + v * 0.10, beta)
		var light := Color("cebff5").lerp(Color("d0ecfa"), appearance)
		var dark := Color("333649").lerp(Color("4a6b8b"), appearance)
		var face := PackedVector2Array([a, b, b + Vector2(0, h2), a + Vector2(0, h1)])
		var uv := PackedVector2Array()
		for q: Vector2 in [Vector2(u1, 0.16), Vector2(u2, 0.16), Vector2(u2, 0.87), Vector2(u1, 0.87)]:
			uv.append((source.position + q * source.size) / bitmap_size)
		canvas.draw_polygon(face, PackedColorArray([light, light, dark, dark]), uv, ART.ATLAS)
	var lower := PackedVector2Array()
	var glint := PackedVector2Array()
	for pt in edge:
		lower.append(pt + Vector2(0, 3.5))
		glint.append(pt + Vector2(0, 0.45))
	canvas.draw_polyline(lower, Color("29334f").lerp(Color("2e4861"), appearance), 5.0, true)
	canvas.draw_polyline(glint, Color("a3becc").lerp(Color("d0edf4"), appearance), 2.8, true)


static func ledge(canvas: Node2D, at: Rect2, variation: float, appearance := 1.0) -> void:
	var a := at.position
	var b := Vector2(at.end.x, a.y)
	var depth := at.size.y
	glacier(canvas, PackedVector2Array([a, a.lerp(b, 0.14), a.lerp(b, 0.39), a.lerp(b, 0.61), a.lerp(b, 0.89), b]),
		PackedFloat32Array([3.5, depth * 0.72, depth * 0.83, depth, depth * 0.65, 5]), variation, appearance)


static func powder(canvas: Node2D, at: Rect2) -> void:
	var width := at.size.x
	var height := clampf(width * 0.30, 13.0, 37.0)
	var contour := PackedVector2Array([at.position, Vector2(at.end.x, at.position.y)])
	for i in range(1, 24):
		var k := 1.0 - float(i) / 24.0
		var depth := (0.66 + 0.11 * sin(k * TAU * 2.3) + 0.04 * sin(k * TAU * 3.1)) * sin(PI * k)
		contour.append(at.position + Vector2(width * k, 5.5 + depth * height))
	ART.facet(canvas, contour, Rect2(at.position, Vector2(width, height + 5.5)),
		ART.POWDER, Color("fff9e8"), Color("a5b1ca"))
	var contact := PackedVector2Array([at.position + Vector2(1.0, 1.0),
		at.position + Vector2(width * 0.19, 1.65), at.position + Vector2(width * 0.62, 1.05), at.position + Vector2(width - 1.0, 1.0)])
	canvas.draw_polyline(contact, Color("fff2e1"), 3.5, true)
	for i in floori(width / 18.0):
		var n := float(i)
		var pt := at.position + Vector2(8.0 + n * 18.0 + 2.2 * sin(n * 5.07), 6.6 + 4.1 * (sin(n * 5.07) + 1.0))
		canvas.draw_circle(pt, 1.3 + float(i % 3) * 0.38, Color("8494b570") if i % 4 != 0 else Color("fff8e9"), true, -1.0, true)


static func chip(canvas: Node2D, at: Vector2, height: float, angle: float, alpha: float) -> void:
	canvas.draw_set_transform(at, angle)
	canvas.draw_texture_rect(ICE_CHIP, Rect2(-height * 0.31, -height * 0.46, height * 0.62, height), false,
		Color(0.88, 0.98, 1.0, alpha))
	canvas.draw_set_transform(Vector2.ZERO)
