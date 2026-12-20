extends RefCounted
## El apoyo corresponde a la mediana del primer píxel opaco en cada ilustración.
## Los extremos y el adorno central conservan la misma escala en ambos ejes.
const SHEET: Texture2D = preload("res://game/assets/textures/remaster/terrain.webp")
const SUPPORT := [25, 25, 19, 21, 24, 23, 19, 24]
const WIDTH := 500.0


static func paint(canvas: CanvasItem, world: int, origin: Vector2, span: float, depth: float = 43.0,
		tint: Color = Color.WHITE) -> void:
	if span <= 0.0 or world < 1 or world > SUPPORT.size():
		return
	var i := world - 1
	var cell := Vector2((i % 2) * 512.0 + 6.0, floori(i / 2.0) * 128.0)
	# En repisas largas se repiten secciones completas con un solape de piedra.
	var pieces := maxi(1, ceili(span / (depth * 6.7)))
	var stride := span / pieces
	var join := 0.0 if pieces == 1 else minf(6.0, stride * 0.04)
	var width := stride + join * (pieces - 1) / pieces
	var unit := clampf(width / WIDTH, depth / 122.0, depth / 71.0)
	var top := origin - Vector2(0, SUPPORT[i] * unit)
	for j in pieces:
		var at := top + Vector2(j * (width - join), 0)
		var visible_width := width / unit
		if visible_width >= WIDTH - 0.05:
			canvas.draw_texture_rect_region(SHEET, Rect2(at, Vector2(width, 127 * unit)), Rect2(cell, Vector2(WIDTH, 127)), tint)
			continue
		# En apoyos pequeños se retiran dos tiras interiores, sin aplastar el sol o los remaches.
		var cap := minf(74, visible_width * 0.24)
		var center := visible_width - 2.0 * cap
		for strip in [Vector2(0, cap), Vector2((WIDTH - center) * 0.5, center), Vector2(WIDTH - cap, cap)]:
			var size := Vector2(strip.y, 127)
			canvas.draw_texture_rect_region(SHEET, Rect2(at, size * unit), Rect2(cell + Vector2(strip.x, 0), size), tint)
			at.x += strip.y * unit
