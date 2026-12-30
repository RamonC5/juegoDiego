extends RefCounted
## Atlas de siluetas originales. No modifica apoyos, tiempos ni anclajes.
const PATH := "res://game/assets/textures/environments/bosque_esmeralda/mechanisms/canopy_motion_v003.webp"
const CELLS := [Rect2(4,4,512,134), Rect2(4,146,512,118),
	Rect2(4,272,512,197), Rect2(4,477,512,123)]
# Altura en la región del borde pisable, medida en el área central del alfa.
const RIMS := [45.0,30.0,18.0,17.0]

static func atlas(body: CanvasItem) -> Texture2D:
	# Los tipos de Bosque también se conocen desde otros mundos. No retener
	# la pintura en un singleton ni hacer que se importe en la pantalla de título.
	if not body.has_meta(&"_canopy_motion_paint_v3"):
		body.set_meta(&"_canopy_motion_paint_v3", load(PATH))
	return body.get_meta(&"_canopy_motion_paint_v3") as Texture2D


static func deck(body: CanvasItem, index: int, width: float, tint: Color = Color.WHITE) -> void:
	var cell: Rect2 = CELLS[index]
	var scale_by := (width + 4.0) / cell.size.x
	var at := Rect2(-width * .5 - 2.0, -RIMS[index] * scale_by, cell.size.x * scale_by, cell.size.y * scale_by)
	body.draw_texture_rect_region(atlas(body), at, cell, tint, false, true)


static func spring(body: CanvasItem, dip: float, tint: Color) -> void:
	# El hombro queda injertado en la horquilla existente; la placa sobre
	# la que pisa Diego sigue su cuerpo. El muelle no se estira ni flota.
	const N := 8
	var tex := atlas(body)
	var cell: Rect2 = CELLS[0]
	var width := 174.0
	var scale_by := width / cell.size.x
	var left := -89.0
	var top := -RIMS[0] * scale_by
	var verts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var triangles := PackedInt32Array()
	for i in N + 1:
		var t := float(i) / N
		var y := top - dip * (1.0 - smoothstep(0.0, .28, t))
		for row in 2:
			verts.append(Vector2(left + width * t, y + row * cell.size.y * scale_by))
			uvs.append((cell.position + Vector2(t * cell.size.x, row * cell.size.y)) / tex.get_size())
			colors.append(tint)
		if i > 0:
			var k := 2 * (i - 1)
			triangles.append_array(PackedInt32Array([k,k+2,k+1,k+1,k+2,k+3]))
	RenderingServer.canvas_item_add_triangle_array(body.get_canvas_item(), triangles, verts, colors, uvs,
		PackedInt32Array(), PackedFloat32Array(), tex.get_rid())
