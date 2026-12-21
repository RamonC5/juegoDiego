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

const PARTS: Texture2D = preload("res://game/assets/textures/remaster/parts.webp")
const COGS: Texture2D = preload("res://game/assets/textures/remaster/cogs.webp")
const FX := preload("res://game/core/components/painted_fx.gd")
enum { MIRROR, PEDAL, SCARAB, TORCH, FULL_BASKET, PULLEY, WEIGHT, GEAR,
	VALVE, DIAL, PISTON, LOCK, TRIANGLE, DIAMOND, HEXAGON, QUARTZ,
	FRUIT, WINCH, ROPE_KNOT, FROST, WING, SHELL, LEVER, BASKET, BELL }


static func part_region(slot: int) -> Rect2:
	var index := slot if slot < FRUIT else slot - FRUIT
	var columns := 4 if slot < FRUIT else 3
	var origin := Vector2(index % columns, floori(float(index) / columns)) * 160.0
	return Rect2(origin, Vector2(160, 160))


static func prop(canvas: CanvasItem, slot: int, center: Vector2, diameter: float, tint: Color = Color.WHITE) -> void:
	var size := Vector2.ONE * diameter
	canvas.draw_texture_rect_region(PARTS if slot < FRUIT else COGS, Rect2(center - size * 0.5, size),
		part_region(slot), tint, false, true)


# La maneta superior pivota independientemente del pie, siempre anclado al suelo.
static func lever(canvas: CanvasItem, foot: Vector2, angle: float, diameter: float, tint: Color) -> void:
	var source := part_region(LEVER)
	var ratio := diameter / 160.0
	var pivot := foot - Vector2(0, 49) * ratio
	canvas.draw_set_transform(pivot, angle)
	canvas.draw_texture_rect_region(COGS, Rect2(Vector2(-80, -103) * ratio, Vector2(160, 103) * ratio),
		Rect2(source.position, Vector2(160, 103)), tint)
	canvas.draw_set_transform(Vector2.ZERO)
	canvas.draw_texture_rect_region(COGS, Rect2(pivot - Vector2(80, 8) * ratio, Vector2(160, 65) * ratio),
		Rect2(source.position + Vector2(0, 95), Vector2(160, 65)), tint)


# La esfera de esmalte es fija, el recorrido de la aguja sigue la presión física.
static func gauge(canvas: CanvasItem, center: Vector2, pressure: float, diameter: float) -> void:
	prop(canvas, DIAL, center, diameter)
	var pin := center - Vector2(0, diameter * 0.065)
	var ray := Vector2.from_angle(lerpf(0.84 * PI, 2.16 * PI, clampf(pressure, 0.0, 1.0)))
	canvas.draw_line(pin, pin + ray * diameter * 0.227, Color("451a25"), 2.8, true)
	canvas.draw_circle(pin, diameter * 0.055, Color("481d26"), true, -1.0, true)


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


# Vapor ilustrado a escala uniforme, con el mismo límite de vida que la válvula.
static func steam(canvas: Node2D, at: Vector2, dimensions: Vector2, opacity: float) -> void:
	if opacity > 0.01:
		FX.stamp(canvas, FX.STEAM, at, maxf(dimensions.x, dimensions.y) * 1.24, Color(1, 1, 1, opacity))


static func physical_edge(canvas: Node2D, from: Vector2, to: Vector2, shade: Color, light: Color) -> void:
	# La línea de apoyo es la propia cota del collider, no su sombra.
	canvas.draw_line(from + Vector2(0.0, 3.8), to + Vector2(0.0, 3.8), shade, 8.0, true)
	canvas.draw_line(from, to, light, 3.4, true)
	canvas.draw_line(from + Vector2(3.0, 1.9), to + Vector2(-3.0, 1.9), Color(light, 0.56), 1.3, true)


# La silueta de la nota se comparte entre el grabado y el pedal.
# El engaste resalta al tocarlo, la incrustación se talla al validarlo.
static func resonance(canvas: Node2D, at: Vector2, symbol: int, color: Color, radius: float, lit: bool, confirmed: bool = false) -> void:
	var tint := Color.WHITE if lit else Color("cbc1d5").lerp(color, 0.18)
	# Mantener la lectura de la forma y el engaste a escala de teléfono.
	var size := radius * 2.78
	prop(canvas, TRIANGLE + symbol, at, size, tint)
	if lit:
		var ray := Vector2(radius * 0.64, radius * 1.10)
		canvas.draw_line(at + Vector2(-ray.x, ray.y), at + ray, color, 2.4, true)
	if confirmed:
		var check := PackedVector2Array([at + Vector2(-5, 0), at + Vector2(-1, 4), at + Vector2(6, -4)])
		canvas.draw_polyline(check, Color("261342"), 5.2, true)
		canvas.draw_polyline(check, Color("fff7dc"), 2.4, true)


static func fractured_note(canvas: Node2D, at: Vector2) -> void:
	# La muesca de fallo se distingue también al jugar sin audio ni color.
	var slash := Vector2(9, 9)
	for side: int in [-1, 1]:
		var arm := Vector2(slash.x * side, slash.y)
		canvas.draw_line(at - arm, at + arm, Color("38172a"), 6.0, true)
		canvas.draw_line(at - arm, at + arm, Color("fff0c5"), 2.8, true)
