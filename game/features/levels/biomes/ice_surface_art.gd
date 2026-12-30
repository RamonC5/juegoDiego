extends RefCounted
## Superficies Cumbres: un solo perfil de luz e ilustración raster continua.
## No decide si se puede pisar: recibe las cotas del mecanismo físico.
const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const ICE_CHIP := preload("res://game/assets/textures/environments/cumbres_de_hielo/carambano_v002.webp")


const STRATA_PATH := "res://game/assets/textures/environments/cumbres_de_hielo/estratos_glaciares_v003.tres"
const PLATE_INK := &"w4_pintura_estratos_v3"
# El original tiene relación 3:2: un centímetro pintado cuesta lo mismo en ambos ejes.
# Las pendientes recortan la ilustración, no la estiran. El propio material refleja las
# teselas en sus extremos; no altera el filtrado/repetición de los otros dibujos del nodo.
const STRATA_SIZE := Vector2(246.0, 164.0)
const PLATE_ORIGIN := &"w4_origen_pintura_v3"
static var _live_ink: WeakRef


static func _ink(canvas: Node2D) -> CanvasTexture:
	if canvas.has_meta(PLATE_INK):
		return canvas.get_meta(PLATE_INK) as CanvasTexture
	var ink: CanvasTexture
	if _live_ink != null:
		ink = _live_ink.get_ref() as CanvasTexture
	if ink == null:
		ink = load(STRATA_PATH) as CanvasTexture
		if ink != null:
			_live_ink = weakref(ink)
	if ink != null:
		# Solo los soportes del mundo activo retienen el bitmap. Los scripts
		# comunes de otros biomas no lo cargan ni lo mantienen en memoria.
		canvas.set_meta(PLATE_INK, ink)
	return ink


static func _paint_origin(canvas: Node2D) -> Vector2:
	if canvas.has_meta(PLATE_ORIGIN):
		return canvas.get_meta(PLATE_ORIGIN)
	var host: Node = canvas
	var chapter := 4  # Cubeta propia de Ventisquín.
	while host != null:
		if host is ForestStage:
			chapter = clampi((host as ForestStage).DEFINITION.level_number, 1, 3)
			break
		host = host.get_parent()
	# Una vez sobre el soporte. Las bandejas móviles transportan sus vetas; las
	# contiguas del mismo bioma comparten el origen aun si son nodos distintos.
	var origin := canvas.global_position - Vector2(0, 600) + Vector2(73, 34) * float(chapter - 1)
	canvas.set_meta(PLATE_ORIGIN, origin)
	return origin


static func glacier(canvas: Node2D, edge: PackedVector2Array, depths: PackedFloat32Array, _variation: float,
		appearance: float = 1.0) -> void:
	if edge.size() < 2 or depths.is_empty():
		return
	var ink := _ink(canvas)
	if ink == null:
		return
	var points := PackedVector2Array()
	var uv := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var origin := _paint_origin(canvas)
	var lit := Color("b8c5e1").lerp(Color("f2f6ff"), appearance)
	var shade := Color("555778").lerp(Color("8397b3"), appearance)
	var lower := PackedVector2Array()
	var rim := PackedVector2Array()
	for i in edge.size():
		var top := edge[i]
		var thickness := clampf(depths[mini(i, depths.size() - 1)], 0.0, 96.0)
		var foot := top + Vector2(0, thickness)
		points.append(top)
		points.append(foot)
		uv.append((origin + top) / STRATA_SIZE)
		uv.append((origin + foot) / STRATA_SIZE)
		colors.append(lit)
		colors.append(shade)
		if i > 0:
			var a := (i - 1) * 2
			indices.append_array(PackedInt32Array([a, a + 2, a + 3, a, a + 3, a + 1]))
		rim.append(top + Vector2(0, 1.35))
		lower.append(top + Vector2(0, 3.25))
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), indices, points, colors, uv,
		PackedInt32Array(), PackedFloat32Array(), ink.get_rid())
	# Bisel contenido en la superficie. La nieve mate y la grieta de aviso se
	# pintan aparte; la ilustración nunca invade el aire ni tapa el aviso.
	canvas.draw_polyline(lower, Color("405676").lerp(Color("507f99"), appearance), 3.8, true)
	canvas.draw_polyline(rim, Color("adc8d5").lerp(Color("d4eff5"), appearance), 2.45, true)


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
