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


static func cell(slot: int) -> Rect2:
	var size := ATLAS.get_size() / Vector2(4, 2)
	# Dejar margen de filtrado y de los límites entre materiales.
	return Rect2(Vector2(slot % 4, floori(float(slot) / 4.0)) * size, size).grow(-7.0)


static func slab(canvas: Node2D, area: Rect2, slot: int, tint: Color = Color.WHITE) -> void:
	if area.has_area():
		canvas.draw_texture_rect_region(ATLAS, area, cell(slot), tint, false, true)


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
		colors.append(light.lerp(shade, ratio.y))
	canvas.draw_polygon(face, colors, uvs, sheet)


static func rivet(canvas: Node2D, center: Vector2, radius: float, base: Color) -> void:
	canvas.draw_circle(center + Vector2(0, 0.75), radius + 1.1, base.darkened(0.52), true, -1.0, true)
	canvas.draw_circle(center, radius, base, true, -1.0, true)
	canvas.draw_arc(center, radius * 0.76, 3.4, 5.2, 8, base.lightened(0.52), 1.4, true)
