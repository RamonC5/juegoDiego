class_name ForestPlatform
extends StaticBody2D
## Colisión independiente del recorte de terreno raster.

const TERRAIN: Texture2D = preload("res://game/assets/textures/environments/bosque_esmeralda/forest_terrain_v001.png")
var dimensions: Vector2 = Vector2(240, 64)
var is_ground: bool = false
var sand_texture: Texture2D
var sand_subsoil_texture: Texture2D
var biome_terrain: Texture2D
var biome_cell: Rect2
var biome_underlayer := Color("242023")


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	var body := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = dimensions
	body.shape = rectangle
	body.position = dimensions / 2.0
	body.one_way_collision = not is_ground
	body.one_way_collision_margin = 8.0
	add_child(body)
	queue_redraw()


func _draw() -> void:
	if sand_texture != null:
		_draw_sand()
		return
	if biome_terrain != null and biome_cell.has_area():
		_draw_biome_terrain()
		return
	var image_size: Vector2 = TERRAIN.get_size()
	# El musgo empieza al 35 % de la hoja. El recorte es un recurso, sin editar el PNG.
	var source_y: float = image_size.y * 0.345
	var ratio: float = 0.36
	# El borde opaco del musgo está 53 px por debajo del recorte; alinear con y=0.
	var surface_offset: float = 19.0
	var cap_height: float = minf(dimensions.y + surface_offset, (image_size.y - source_y) * ratio)
	if is_ground:
		draw_rect(Rect2(Vector2.ZERO, dimensions), Color("30291e"))
	var x: float = 0.0
	while x < dimensions.x:
		var width: float = minf(image_size.x * ratio, dimensions.x - x)
		draw_texture_rect_region(TERRAIN, Rect2(x, -surface_offset, width, cap_height),
			Rect2(0, source_y, width / ratio, cap_height / ratio))
		x += width


func _draw_sand() -> void:
	var image_size: Vector2 = sand_texture.get_size()
	var scale_factor: float = 0.6
	var height: float = minf(dimensions.y, image_size.y * scale_factor)
	if dimensions.y > height and sand_subsoil_texture == null:
		draw_rect(Rect2(0, height, dimensions.x, dimensions.y - height), Color("a47757"))
	var x: float = 0.0
	while x < dimensions.x:
		var width: float = minf(dimensions.x - x, image_size.x * scale_factor)
		if dimensions.y > height and sand_subsoil_texture != null:
			var subsoil_size := sand_subsoil_texture.get_size()
			var subsoil := Rect2(0.0, subsoil_size.y * 0.26,
				subsoil_size.x * (width / (image_size.x * scale_factor)), subsoil_size.y * 0.74)
			draw_texture_rect_region(sand_subsoil_texture, Rect2(x, height - 1.0, width, dimensions.y - height + 1.0),
				subsoil, Color("c49f83"), false, true)
		draw_texture_rect_region(sand_texture, Rect2(x, 0, width, height),
			Rect2(0, 0, width / scale_factor, height / scale_factor))
		x += width



func _draw_biome_terrain() -> void:
	# La cota pisable sigue en y=0. La veta de cada biome continúa en
	# profundidad y conserva su fase horizontal al unir dos tramos.
	const CAP_HEIGHT := 94.0
	const DEEP_HEIGHT := 76.0
	var cell := biome_cell.grow(-1.5)
	var scale_factor := CAP_HEIGHT / cell.size.y
	var tile_width := cell.size.x * scale_factor
	var atlas_size := biome_terrain.get_size()
	var corner := minf(9.0, dimensions.x * 0.1) if not is_ground else 0.0
	var y := 0.0
	var row := 0
	while y < dimensions.y:
		var low := minf(dimensions.y, y + (CAP_HEIGHT if row == 0 else DEEP_HEIGHT))
		var v := 0.0 if row == 0 else (1.0 if row % 2 == 1 else 0.32)
		var end_v := 1.0 if row == 0 else (0.32 if row % 2 == 1 else 1.0)
		var covered := (low - y) / (CAP_HEIGHT if row == 0 else DEEP_HEIGHT)
		var bottom_v := lerpf(v, end_v, covered)
		var shade := _stratum_tint(y)
		var lower_shade := _stratum_tint(low)
		var x := 0.0
		while x < dimensions.x:
			var first := (position.x + x) / tile_width
			var index := floori(first + 0.00001)
			var u := clampf(first - index, 0.0, 1.0)
			var right := minf(dimensions.x, x + maxf(0.01, (1.0 - u) * tile_width))
			var other_u := minf(1.0, u + (right - x) / tile_width)
			if posmod(index, 2) != 0:
				u = 1.0 - u
				other_u = 1.0 - other_u
			var bevel_start := maxf(6.0, dimensions.y - 23.0)
			var bevel_cap := minf(corner, (right - x) * 0.44)
			var top_bevel := smoothstep(bevel_start, dimensions.y + 1.0, y) * bevel_cap
			var lower_bevel := smoothstep(bevel_start, dimensions.y + 1.0, low) * bevel_cap
			var a := Vector2(x + (top_bevel if is_zero_approx(x) else 0.0), y)
			var b := Vector2(right - (top_bevel if right >= dimensions.x else 0.0), y)
			var c := Vector2(right - (lower_bevel if right >= dimensions.x else 0.0), low)
			var d := Vector2(x + (lower_bevel if is_zero_approx(x) else 0.0), low)
			var uv := PackedVector2Array()
			for coord: Vector2 in [Vector2(u, v), Vector2(other_u, v), Vector2(other_u, bottom_v), Vector2(u, bottom_v)]:
				uv.append((cell.position + coord * cell.size) / atlas_size)
			draw_polygon(PackedVector2Array([a, b, c, d]), PackedColorArray([shade, shade, lower_shade, lower_shade]), uv, biome_terrain)
			x = right
		y = low
		row += 1


func _stratum_tint(depth: float) -> Color:
	var ambient := Color(0.32 + biome_underlayer.r * 0.26, 0.34 + biome_underlayer.g * 0.26,
		0.40 + biome_underlayer.b * 0.23)
	return Color.WHITE.lerp(ambient, smoothstep(56.0, 350.0, depth))
