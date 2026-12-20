extends RefCounted
## Una sola textura de caída suave para todos los apoyos y halos.
static var _falloff: GradientTexture2D


static func glow(canvas: CanvasItem, at: Vector2, radii: Vector2, tint: Color) -> void:
	if _falloff == null:
		var ramp := Gradient.new()
		ramp.offsets = PackedFloat32Array([0.0, 0.30, 0.68, 1.0])
		ramp.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.81),
			Color(1, 1, 1, 0.23), Color(1, 1, 1, 0)])
		_falloff = GradientTexture2D.new()
		_falloff.width = 96
		_falloff.height = 96
		_falloff.gradient = ramp
		_falloff.fill = GradientTexture2D.FILL_RADIAL
		_falloff.fill_from = Vector2(0.5, 0.5)
		_falloff.fill_to = Vector2(1.0, 0.5)
	canvas.draw_texture_rect(_falloff, Rect2(at - radii, radii * 2.0), false, tint)


static func contact(canvas: CanvasItem, width: float) -> void:
	glow(canvas, Vector2(3, -1), Vector2(width * 1.45, 8), Color("17163585"))
	glow(canvas, Vector2(0, -2), Vector2(width, 4), Color("0d14249e"))


static func glint(canvas: CanvasItem, at: Vector2, radius: float, tint: Color) -> void:
	if radius < 0.5:
		return
	glow(canvas, at, Vector2.ONE * radius * 2.1, Color(tint, tint.a * 0.48))
	glow(canvas, at, Vector2(radius, radius * 0.23), tint)
	glow(canvas, at, Vector2(radius * 0.20, radius * 1.26), tint)
