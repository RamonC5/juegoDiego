extends RefCounted
## Volcán · Texturas y uniones de la fundición. No define apoyos ni colisiones.

const RASTER := preload("res://game/features/levels/biomes/volcan_foundry_regions.gd")
const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const FOUNDRY := Color("514350")
const LANDING := Color("ddd0a9")
const SAFE_STONE := Color("b0caca")


static func girder(canvas: Node2D, a: Vector2, b: Vector2, width: float, light: Color = FOUNDRY) -> void:
	var normal := (b - a).normalized().orthogonal()
	var near := normal * width * 0.50
	var web := normal * width * 0.17
	var face := PackedVector2Array([a - near, b - near, b + near, a + near])
	ART.facet(canvas, face, _bounds(face), ART.IRON, light, light.darkened(0.35))
	canvas.draw_line(a - near, b - near, Color("796563"), 2.0, true)
	canvas.draw_line(a + near, b + near, Color("2c2532"), 3.0, true)
	canvas.draw_line(a - web, b - web, Color("302631"), width * 0.16, true)
	# El baño del magma recorta la arista inferior, no es un carril de salto.
	canvas.draw_line(a + web * 1.6, b + web * 1.6, Color("ab544c98"), 1.5, true)


static func base(canvas: Node2D, origin: Vector2, bottom_y: float, width: float, heat: float, stone := false) -> void:
	var depth := bottom_y - origin.y
	if depth < 8.0:
		return
	var bevel := width * 0.62
	var a := origin + Vector2(-width * 0.29, 0)
	var b := origin + Vector2(width * 0.30, 0)
	var low := Vector2(origin.x, bottom_y)
	var shoulder := minf(26, depth * 0.30)
	var solid := PackedVector2Array([a, b, b + Vector2(6, shoulder), low + Vector2(bevel * 0.73, -12),
		low + Vector2(bevel, 0), low - Vector2(bevel, 0), low + Vector2(-bevel * 0.80, -12), a + Vector2(-8, shoulder)])
	var area := _bounds(solid)
	if stone:
		# La propia roca del Volcán forma la repisa, sin postes gemelos.
		# Las distintas capas del corte se ensanchan de manera irregular
		# hacia donde el lecho las sostiene.
		var source_x: float = canvas.get_meta(&"volcan_raster_x", canvas.global_position.x)
		var bedding := sin((source_x + origin.x) * 0.037)
		var lower := low + Vector2(bevel * 0.16 * bedding, 0)
		var neck := origin + Vector2(width * (0.25 + 0.08 * bedding), depth * 0.26)
		solid = PackedVector2Array([a, b, neck,
			origin + Vector2(width * 0.44, depth * 0.42), origin + Vector2(width * 0.44, depth * 0.67),
			lower + Vector2(bevel * 0.86, -13), low + Vector2(bevel, 0), low - Vector2(bevel, 0),
			lower + Vector2(-bevel * 0.94, -4), origin + Vector2(-width * 0.46, depth * 0.72),
			origin + Vector2(-width * 0.46, depth * 0.45), origin + Vector2(-width * (0.36 - 0.12 * bedding), depth * 0.24)])
		area = _bounds(solid)
		# Usar la celda volcánica original, sin su labio horizontal. El
		# recorte varía por cimiento y mantiene la veta sin estirarla.
		var sheet_size := ART.TERRAIN.get_size()
		var crop_w := clampf(width / depth * 0.16, 0.10, 0.32)
		var crop_x := lerpf(0.52, 0.984 - crop_w, (bedding + 1.0) * 0.5)
		var source := Rect2(sheet_size * Vector2(crop_x, 0.737), sheet_size * Vector2(crop_w, 0.259))
		ART._textured(canvas, solid, area, ART.TERRAIN, source, Color("c3bdc4"), Color("d7a191"))
	else:
		var glow := Color("928288").lerp(Color("b97151"), heat * 0.66)
		ART.facet(canvas, solid, area, ART.IRON, Color("a99a92"), glow)
		var rib := PackedVector2Array([a + Vector2(3, 5), origin + Vector2(-width * 0.20, depth * 0.48),
			low + Vector2(-bevel * 0.61, -9)])
		canvas.draw_polyline(rib, glow.lightened(0.18), 1.8, true)
		if depth > 49:
			var y := origin.y + minf(38.0, depth * 0.65)
			girder(canvas, Vector2(origin.x - width * 0.37, y), Vector2(origin.x + width * 0.36, y), 14.0, FOUNDRY)
	# Dejar la última franja en semisombra para fundir la junta con el cauce.
	var toe := PackedVector2Array([low - Vector2(bevel, 0), low + Vector2(-bevel * 0.87, -7),
		low + Vector2(bevel * 0.82, -5), low + Vector2(bevel, 0)])
	canvas.draw_colored_polygon(toe, Color("261d28a3"))


static func platform_edge(canvas: Node2D, left: float, right: float, y: float, cool: bool) -> void:
	var from := Vector2(left, y)
	var to := Vector2(right, y)
	canvas.draw_line(from + Vector2(0, 3.0), to + Vector2(0, 3.0), Color("302830"), 5.2, true)
	canvas.draw_line(from, to, SAFE_STONE if cool else LANDING, 2.0, true)
	for edge in [left + 5.0, right - 5.0]:
		canvas.draw_line(Vector2(edge, y + 1.2), Vector2(edge, y + 7.0), Color("a58776"), 1.7, true)


static func landing_mark(canvas: Node2D, center: Vector2, facing: float) -> void:
	# La muesca está clavada en el apoyo, no flota como parte de la interfaz.
	var plate := PackedVector2Array([center + Vector2(-15, -3), center + Vector2(15, -3),
		center + Vector2(12, 7), center + Vector2(-11, 7)])
	ART.facet(canvas, plate, _bounds(plate), ART.BRONZE, Color("9b7967"), Color("55404b"))
	for offset in [-5.0, 4.0]:
		var at := center + Vector2(offset, 1)
		var pattern := PackedVector2Array([at + Vector2(-2.0 * facing, -2.3), at + Vector2(3.0 * facing, 1),
			at + Vector2(-2.0 * facing, 4.3)])
		canvas.draw_polyline(pattern, Color("d7caa8"), 1.6, true)


static func _bounds(points: PackedVector2Array) -> Rect2:
	var bounds := Rect2(points[0], Vector2.ZERO)
	for point in points:
		bounds = bounds.expand(point)
	return bounds.grow(0.1)

# La aventura activa es la única que referencia su atlas precocido.
const ATLAS := "res://game/assets/textures/environments/volcan_de_obsidiana/fundicion_bake_%d.webp"


static func shelf_key(phase: int, center_x: float, y: float, width: float) -> String:
	return "S:%d:%d:%d:%d" % [phase, roundi(center_x * 2.0), int(y), int(width)]


static func bridge_key(phase: int, center_x: float, depth: float) -> String:
	return "B:%d:%d:%d" % [phase, roundi(center_x * 2.0), roundi(depth)]


static func stamp(canvas: Node2D, image: Texture2D, key: String) -> bool:
	if image == null or not RASTER.FRAMES.has(key):
		return false
	var region: Rect2i = RASTER.FRAMES[key][0]
	var origin: Vector2i = RASTER.FRAMES[key][1]
	canvas.draw_texture_rect_region(image, Rect2(origin, region.size), region, Color.WHITE, false, true)
	return true
