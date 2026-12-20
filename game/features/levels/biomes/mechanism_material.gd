extends RefCounted
## Superficies pintadas para los mecanismos de campaña. Mapeo visual: no posee
## colisiones, relojes ni estados de lógica.

const ATLAS: Texture2D = preload("res://game/assets/textures/environments/campaign/mechanism_material_v001.webp")
const TERRAIN: Texture2D = preload("res://game/assets/textures/environments/campaign/biome_terrain_v001.webp")
const GLACIER := 0
const POWDER := 1
const BRONZE := 2
const AMETHYST := 3
const MANGROVE := 4
const SAILCLOTH := 5
const OBSIDIAN := 6
const IRON := 7

static var _steam_texture: GradientTexture2D


static func cell(slot: int) -> Rect2:
	var size := ATLAS.get_size() / Vector2(4, 2)
	# Dejar margen de filtrado y de los límites entre materiales.
	return Rect2(Vector2(slot % 4, floori(float(slot) / 4.0)) * size, size).grow(-7.0)


static func slab(canvas: Node2D, area: Rect2, slot: int, tint: Color = Color.WHITE) -> void:
	if area.has_area():
		canvas.draw_texture_rect_region(ATLAS, area, cell(slot), tint, false, true)
		if slot != BRONZE and slot != IRON:
			return
		# Luz rasante sobre el canto del metal. El barniz nunca sale del perfil.
		var a := area.position + Vector2.ONE
		var b := area.end - Vector2.ONE
		if b.x <= a.x + 2.0 or b.y <= a.y + 2.0:
			return
		var glint := Color("fff3cf") if slot == BRONZE else Color("def4ff")
		canvas.draw_polyline(PackedVector2Array([Vector2(a.x, b.y), a, Vector2(b.x, a.y)]),
			Color(glint, tint.a * 0.62), 1.65, true)
		canvas.draw_polyline(PackedVector2Array([Vector2(a.x, b.y), b, Vector2(b.x, a.y)]),
			Color(Color("271930"), tint.a * 0.74), 2.0, true)


static func facet(canvas: Node2D, face: PackedVector2Array, area: Rect2, slot: int,
		light: Color = Color.WHITE, shade: Color = Color.WHITE) -> void:
	_textured(canvas, face, area, ATLAS, cell(slot), light, shade)


static func sandstone(canvas: Node2D, face: PackedVector2Array, area: Rect2, offset: float,
		light: Color = Color.WHITE, shade: Color = Color.WHITE) -> void:
	# La arenisca del propio paisaje: solo el bloque tallado, sin el borde del atlas.
	var source := TERRAIN.get_size() / Vector2(2, 3)
	var crop := Rect2(source.x * offset, source.y * 0.22, source.x * 0.22, source.y * 0.70)
	_textured(canvas, face, area, TERRAIN, crop, light, shade)


static func _textured(canvas: Node2D, face: PackedVector2Array, area: Rect2, sheet: Texture2D,
		source: Rect2, light: Color, shade: Color) -> void:
	if face.size() < 3 or not area.has_area():
		return
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var size := sheet.get_size()
	for p in face:
		var ratio := ((p - area.position) / area.size).clamp(Vector2.ZERO, Vector2.ONE)
		uvs.append((source.position + ratio * source.size) / size)
		var paint := light.lerp(shade, ratio.y)
		# Modelado transversal, conservando el alfa del material original.
		var side := lerpf(1.12, 0.83, ratio.x)
		colors.append(Color(paint.r * side, paint.g * side, paint.b * side, paint.a))
	canvas.draw_polygon(face, colors, uvs, sheet)


static func rivet(canvas: Node2D, center: Vector2, radius: float, base: Color) -> void:
	canvas.draw_circle(center + Vector2(0, 0.75), radius + 1.1, base.darkened(0.52), true, -1.0, true)
	canvas.draw_circle(center, radius, base, true, -1.0, true)
	if radius >= 5.0:
		canvas.draw_arc(center, radius * 0.77, 0.05, 1.90, 10, base.darkened(0.33), 2.1, true)
		canvas.draw_circle(center, radius * 0.49, base.darkened(0.59), true, -1.0, true)
		canvas.draw_circle(center - Vector2(0.4, 0.9), radius * 0.40, base.lightened(0.31), true, -1.0, true)
	canvas.draw_arc(center, radius * 0.76, 3.4, 5.2, 8, base.lightened(0.52), 1.4, true)


# Un atlas radial compartido, sin nodos ni partículas persistentes.
static func steam(canvas: Node2D, at: Vector2, dimensions: Vector2, opacity: float) -> void:
	if opacity <= 0.01:
		return
	if _steam_texture == null:
		var ramp := Gradient.new()
		ramp.offsets = PackedFloat32Array([0.0, 0.18, 0.62, 1.0])
		ramp.colors = PackedColorArray([Color(1.0, 1.0, 1.0, 0.96), Color(0.99, 0.98, 0.95, 0.87),
			Color(0.93, 0.93, 0.98, 0.45), Color(0.92, 0.94, 1.0, 0.0)])
		_steam_texture = GradientTexture2D.new()
		_steam_texture.width = 64
		_steam_texture.height = 64
		_steam_texture.fill = GradientTexture2D.FILL_RADIAL
		_steam_texture.fill_from = Vector2(0.5, 0.5)
		_steam_texture.fill_to = Vector2(1.0, 0.5)
		_steam_texture.gradient = ramp
	canvas.draw_texture_rect(_steam_texture, Rect2(at - dimensions * 0.5, dimensions), false, Color(1.0, 1.0, 1.0, opacity))


static func physical_edge(canvas: Node2D, from: Vector2, to: Vector2, shade: Color, light: Color) -> void:
	# La línea de apoyo es la propia cota del collider, no su sombra.
	canvas.draw_line(from + Vector2(0.0, 3.8), to + Vector2(0.0, 3.8), shade, 8.0, true)
	canvas.draw_line(from, to, light, 3.4, true)
	canvas.draw_line(from + Vector2(3.0, 1.9), to + Vector2(-3.0, 1.9), Color(light, 0.56), 1.3, true)


# La silueta de la nota se comparte entre el grabado y el pedal.
# El engaste resalta al tocarlo, la incrustación se talla al validarlo.
static func resonance(canvas: Node2D, at: Vector2, symbol: int, color: Color, radius: float, lit: bool, confirmed: bool = false) -> void:
	var sides: int = [3, 4, 6][symbol]
	var rim := PackedVector2Array()
	var facets := PackedColorArray()
	for i in sides:
		var ray := Vector2.from_angle(float(i) * TAU / sides - PI * 0.5)
		rim.append(at + ray * radius)
		var sheen := clampf(0.48 - 0.37 * ray.y - 0.24 * ray.x, 0.0, 1.0)
		facets.append(color.darkened(0.73).lerp(color, sheen * (1.0 if lit else 0.44)))
	facets.append(facets[0])
	rim.append(rim[0])
	canvas.draw_polyline(rim, Color("1e1234"), 7.0, true)
	# El centro descentrado refleja la luz del borde superior izquierdo.
	var peak := at - Vector2(0.14, 0.12) * radius
	for i in sides:
		var gleam := color.lightened(0.74) if lit else color.darkened(0.38)
		if i % 2 == 0:
			gleam = gleam.darkened(0.46)
		canvas.draw_polygon(PackedVector2Array([rim[i], rim[i + 1], peak]),
			PackedColorArray([facets[i], facets[i + 1], gleam]))
	canvas.draw_polyline(rim, color, 2.6, true)
	canvas.draw_line(rim[sides - 1], rim[0], color.lightened(0.68), 1.7, true)
	if confirmed:
		var cut := at + Vector2(0.0, 0.12 * radius)
		canvas.draw_polyline(PackedVector2Array([cut + Vector2(-4, -1), cut + Vector2(-1, 2),
			cut + Vector2(4, -3)]), Color("261342"), 3.2, true)


static func fractured_note(canvas: Node2D, at: Vector2) -> void:
	# La muesca de fallo se distingue también al jugar sin audio ni color.
	var slash := Vector2(9, 9)
	for side: int in [-1, 1]:
		var arm := Vector2(slash.x * side, slash.y)
		canvas.draw_line(at - arm, at + arm, Color("38172a"), 6.0, true)
		canvas.draw_line(at - arm, at + arm, Color("fff0c5"), 2.8, true)
