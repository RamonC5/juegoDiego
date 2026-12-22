extends RefCounted
## Acabado de borde de Pantano, liviano: solo malla de color sin
## texturas ni referencia a los mecanismos o atlas del mundo 6.


static func ground_edge(canvas: Node2D, size: Vector2, phase: int, solid: bool) -> void:
	if size.x < 14.0 or size.y < 7.0:
		return
	# La luz sobre madera y musgo cae en la propia cota de apoyo. Separa
	# terreno de raíces tapadas por bruma, incluso sin color.
	var moss: Color = [Color("c0be83"), Color("d0c493"), Color("c6ae76")][clampi(phase - 1, 0, 2)]
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	_mesh_quad(points, colors, indices, PackedVector2Array([Vector2(0, 1.2), Vector2(size.x, 1.2),
		Vector2(size.x, 4.5), Vector2(0, 4.5)]), PackedColorArray([Color("423a2b9a"), Color("423a2b9a"),
		Color("423a2b00"), Color("423a2b00")]))
	_mesh_quad(points, colors, indices, PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0),
		Vector2(size.x, 1.4), Vector2(0, 1.4)]), PackedColorArray([moss, moss, moss, moss]))
	if solid:
		# Sombra en los cantos verticales de tierra, contenida en el cuerpo.
		var border := minf(12.0, size.x * 0.18)
		_mesh_quad(points, colors, indices, PackedVector2Array([Vector2(0, 6), Vector2(border, 6),
			Vector2(border, size.y), Vector2(0, size.y)]),
			PackedColorArray([Color("433b3290"), Color("433b3200"), Color("40372b00"), Color("40372bc5")]))
		_mesh_quad(points, colors, indices, PackedVector2Array([Vector2(size.x - border, 6), Vector2(size.x, 6),
			size, Vector2(size.x - border, size.y)]),
			PackedColorArray([Color("433b3200"), Color("433b3290"), Color("40372bc5"), Color("40372b00")]))
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), indices, points, colors)


static func _mesh_quad(points: PackedVector2Array, colors: PackedColorArray, indices: PackedInt32Array,
	face: PackedVector2Array, tints: PackedColorArray) -> void:
	var base := points.size()
	points.append_array(face)
	colors.append_array(tints)
	indices.append_array(PackedInt32Array([base, base+1, base+2, base, base+2, base+3]))
