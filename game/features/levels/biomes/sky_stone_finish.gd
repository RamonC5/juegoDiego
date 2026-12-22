extends RefCounted
## Acabado de caliza y bronce sobre el raster original de Islas del Cielo.
## Sin geometría adicional. Ningún dibujo se extiende más allá del collider.

const INK := Color("505e7b")
const LUMEN := Color("f6e8c1")

static func paint(surface: Node2D, size: Vector2, solid: bool) -> void:
	if size.x < 40.0 or size.y < 12.0:
		return
	# Un solo dibujo retenido por plataforma. Los filetes son horizontales o
	# verticales, y las máscaras de degradado comparten el material sólido.
	# Es especialmente importante en móviles con muchas islas en la vista.
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	# El filete claro marca la cota exacta, no el borde ornamental del atlas.
	# Oscuro debajo, para que se lea sobre nube clara y nubes de tormenta.
	_rect(points, colors, indices, Rect2(0, 1.55, size.x, 5.3), Color(INK, 0.79))
	_rect(points, colors, indices, Rect2(0, 0, size.x, 1.9), LUMEN)
	if solid:
		# Luz lateral en el canto que recibe el sol, oclusión violeta en el otro.
		# En vez de cubrir el material con otra roca de adorno, cada máscara de
		# sombra trabaja dentro del rectángulo que existe en el juego.
		var bevel := clampf(size.x * 0.045, 5.0, 19.0)
		var floor_shade := minf(26.0, size.y * 0.27)
		var from := Vector2(0, 9.0)
		var to := Vector2(size.x, size.y)
		_quad(points, colors, indices,
			PackedVector2Array([from, from + Vector2(bevel, 0), Vector2(bevel * 0.48, to.y), Vector2(0, to.y)]),
			PackedColorArray([Color(LUMEN, 0.44), Color(LUMEN, 0), Color(LUMEN, 0), Color(LUMEN, 0.16)]))
		_quad(points, colors, indices,
			PackedVector2Array([Vector2(to.x - bevel, from.y), Vector2(to.x, from.y), to, to - Vector2(bevel * 0.65, 0)]),
			PackedColorArray([Color(INK, 0), Color(INK, 0.45), Color(INK, 0.56), Color(INK, 0)]))
		_quad(points, colors, indices,
			PackedVector2Array([Vector2(0, to.y - floor_shade), Vector2(to.x, to.y - floor_shade), to, Vector2(0, to.y)]),
			PackedColorArray([Color(INK, 0), Color(INK, 0), Color(INK, 0.42), Color(INK, 0.39)]))
		# Los límites verticales no desaparecen a contraluz. No añadir una
		# segunda banda pisable ni una plataforma aparente bajo el precipicio.
		_rect(points, colors, indices, Rect2(0, 7.5, 1.8, size.y - 7.5), Color(INK, 0.72))
		_rect(points, colors, indices, Rect2(size.x - 1.8, 7.5, 1.8, size.y - 7.5), Color(INK, 0.82))
		_rect(points, colors, indices, Rect2(0, size.y - 1.8, size.x, 1.8), Color(INK, 0.78))
	RenderingServer.canvas_item_add_triangle_array(surface.get_canvas_item(), indices, points, colors)


static func _rect(points: PackedVector2Array, colors: PackedColorArray, indices: PackedInt32Array,
		area: Rect2, tint: Color) -> void:
	_quad(points, colors, indices,
		PackedVector2Array([area.position, Vector2(area.end.x, area.position.y),
			area.end, Vector2(area.position.x, area.end.y)]),
		PackedColorArray([tint, tint, tint, tint]))


static func _quad(points: PackedVector2Array, colors: PackedColorArray, indices: PackedInt32Array,
		face: PackedVector2Array, tint: PackedColorArray) -> void:
	var start := points.size()
	points.append_array(face)
	colors.append_array(tint)
	indices.append_array(PackedInt32Array([start, start + 1, start + 2, start, start + 2, start + 3]))
