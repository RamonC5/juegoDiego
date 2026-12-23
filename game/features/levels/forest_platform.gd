class_name ForestPlatform
extends StaticBody2D
## Colisión independiente del recorte de terreno raster.

const LEDGE := preload("res://game/features/levels/painted_ledge.gd")
const SWAMP := preload("res://game/features/levels/biomes/swamp_ground_finish.gd")
const SKY_STONE := preload("res://game/features/levels/biomes/sky_stone_finish.gd")
const BIOME_ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const TERRAIN: Texture2D = preload("res://game/assets/textures/environments/bosque_esmeralda/forest_terrain_v001.png")
var dimensions: Vector2 = Vector2(240, 64)
var is_ground: bool = false
var sand_texture: Texture2D
var sand_subsoil_texture: Texture2D
var biome_terrain: Texture2D
var biome_cell: Rect2
var biome_underlayer := Color("242023")
var biome_edge_profile := 0

var _paint_world := 0
var _forest_profile := 0
var _sky_finish := false
var _swamp_phase := 0
var _ruins_site: StringName = &""
var _ruins_surface: GDScript

const _FOREST_MOSS := [Color.WHITE, Color("f6f1db"), Color("f5edbd"), Color("dce5d2")]
const _FOREST_SOIL := [Color.WHITE, Color("d5bea1"), Color("cbb08d"), Color("afbaaf")]


func _ready() -> void:
	var stage := get_parent() as ForestStage
	if is_instance_valid(stage) and stage._authored_campaign:
		_paint_world = int(stage.DEFINITION.world_id.right(2))
		_sky_finish = _paint_world == 7 and stage.DEFINITION.level_number in [1, 2, 3]
		_swamp_phase = stage.DEFINITION.level_number if _paint_world == 6 and stage.DEFINITION.level_number in [1, 2, 3] else 0
	# Acabado exclusivo para rectángulos añadidos por las seis
	# variantes de Ruinas. No cambia la textura del resto del bioma,
	# jefes o niveles de práctica; tampoco carga recursos ajenos.
	if _paint_world==3 and stage.DEFINITION.level_number in [1,2,3]:
		var rect:=Rect2(position,dimensions)
		for site: Dictionary in stage.get_meta(&"ruins_route_variation",[]):
			if rect in site.get("raised",[]) or rect in site.get("solid",[]) or rect in site.get("rescue",[]) \
				or (rect in site.get("ground",[]) and site.bounds.has_point(rect.get_center()-Vector2(0,rect.size.y*0.5))):
				_ruins_site=site.id
				break
		if _ruins_site!=&"":
			_ruins_surface=load("res://game/features/levels/biomes/solar_route_surface.gd") as GDScript
	if _paint_world == 1:
		_forest_profile = clampi(stage.DEFINITION.level_number, 1, 3)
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
	if _ruins_surface != null and dimensions.x>=32.0:
		if is_ground:
			_draw_body()
		_ruins_surface.paint(self,dimensions,_ruins_site,is_ground)
		return
	if _paint_world and not is_ground and dimensions.x >= 40:
		LEDGE.paint(self, _paint_world, Vector2.ZERO, dimensions.x, clampf(dimensions.y, 27, 46))
		if _sky_finish:
			SKY_STONE.paint(self, dimensions, false)
		if _swamp_phase > 0:
			SWAMP.ground_edge(self, dimensions, _swamp_phase, false)
		return
	_draw_body()
	# Las paredes y los tramos enterrados mantienen el material estratificado.
	if _paint_world and is_ground and dimensions.x >= 102 and dimensions.y >= 50:
		LEDGE.paint(self, _paint_world, Vector2.ZERO, dimensions.x, 38)
	if _sky_finish:
		SKY_STONE.paint(self, dimensions, is_ground)
	if _swamp_phase > 0:
		SWAMP.ground_edge(self, dimensions, _swamp_phase, is_ground)


func _draw_body() -> void:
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
		_draw_forest_subsoil(image_size, ratio, cap_height - surface_offset)
	var x: float = 0.0
	while x < dimensions.x:
		var width: float = minf(image_size.x * ratio, dimensions.x - x)
		var the_cap := Rect2(x, -surface_offset, width, cap_height)
		# Desplazar el recorte de las repisas cortas sin estirar la hierba.
		var spare := maxf(0.0, image_size.x - width / ratio)
		var offset := fposmod(position.x * 0.71 + position.y * 0.33, 1.0) * spare if _forest_profile > 0 else 0.0
		var sampled := Rect2(offset, source_y, width / ratio, cap_height / ratio)
		if _forest_profile == 0:
			draw_texture_rect_region(TERRAIN, the_cap, sampled)
		else:
			var bevel := minf(9.0, width * 0.38) if not is_ground else 0.0
			var a := the_cap.position
			var b := Vector2(the_cap.end.x, a.y)
			var c := the_cap.end - Vector2(bevel if the_cap.end.x >= dimensions.x else 0.0, 0)
			var d := Vector2(x + (bevel if is_zero_approx(x) else 0.0), c.y)
			var u := sampled.position / image_size
			var v := sampled.end / image_size
			var moss: Color = _FOREST_MOSS[_forest_profile]
			var earth: Color = _FOREST_SOIL[_forest_profile]
			draw_polygon(PackedVector2Array([a, b, c, d]), PackedColorArray([moss, moss, earth, earth]),
				PackedVector2Array([u, Vector2(v.x, u.y), v, Vector2(u.x, v.y)]), TERRAIN)
			if not is_ground:
				_forest_edge(x, the_cap.end.x, the_cap.end.y, bevel)
		x += width


func _draw_forest_subsoil(size: Vector2, scale: float, surface_depth: float) -> void:
	draw_rect(Rect2(Vector2.ZERO, dimensions), Color("30291e"))
	if _forest_profile == 0 or dimensions.y - surface_depth < 1:
		return
	# Ground phase is in world x: two adjoining authoring sections use
	# the same strata. The familiar moss atlas stays the foreground cap.
	var tile := size.x * scale
	var x := 0.0
	var depth := dimensions.y - surface_depth
	var u := fposmod(position.x, tile)
	if tile - u < 0.001:
		u = 0.0
	while x < dimensions.x - 0.001:
		var span := minf(dimensions.x - x, tile - u)
		var start := Vector2(x, surface_depth - 0.8)
		var stop := Vector2(x + span, dimensions.y)
		var tint := Color("99806b").lerp(_FOREST_SOIL[_forest_profile], 0.21)
		var shadow := Color("493c36").lerp(tint, 0.16)
		var uv := Vector2(u / tile, 0.87)
		var end_uv := Vector2((u + span) / tile, lerpf(0.73, 0.54, clampf(depth / 400.0, 0.0, 1.0)))
		draw_polygon(PackedVector2Array([start, Vector2(stop.x, start.y), stop, Vector2(start.x, stop.y)]),
			PackedColorArray([tint, tint, shadow, shadow]), PackedVector2Array([
				uv, Vector2(end_uv.x, uv.y), end_uv, Vector2(uv.x, end_uv.y)]), TERRAIN)
		x += span
		u = 0.0


func _forest_edge(start: float, end: float, depth: float, bevel: float) -> void:
	if depth < 17.0:
		return
	var ridge := Color(0.15, 0.115, 0.075, 0.40)
	var inner := Color(ridge, 0.0)
	var a := Vector2(start + (bevel if is_zero_approx(start) else 0.0), depth)
	var b := Vector2(end - (bevel if end >= dimensions.x else 0.0), depth)
	var lift := Vector2(0, -minf(20.0, depth * 0.32))
	draw_polygon(PackedVector2Array([a + lift, b + lift, b, a]), PackedColorArray([inner, inner, ridge, ridge]))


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
			# Continuidad en los límites de tramos. Desfasar la veta de
			# los estratos profundos rompe columnas idénticas del atlas.
			# La caliza de una isla conserva la arista de la misma veta al
			# plegar la fila inferior. Evita la junta horizontal quebrada
			# al rozar el canto en vuelo, sin estirar otra textura.
			var drift := 0.0 if _sky_finish else smoothstep(0.0, 3.0, float(row)) * 0.41
			var first := (position.x + x) / tile_width + drift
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
			# La luz varía en coordenadas mundiales y coincide a ambos
			# lados de la junta, incluso si hay dos cuerpos adyacentes.
			var left_light := 0.94 + 0.06 * cos((position.x + x) * 0.013)
			var right_light := 0.94 + 0.06 * cos((position.x + right) * 0.013)
			var uv := PackedVector2Array()
			for coord: Vector2 in [Vector2(u, v), Vector2(other_u, v), Vector2(other_u, bottom_v), Vector2(u, bottom_v)]:
				uv.append((cell.position + coord * cell.size) / atlas_size)
			draw_polygon(PackedVector2Array([a, b, c, d]), PackedColorArray([
				shade.darkened(1.0 - left_light), shade.darkened(1.0 - right_light),
				lower_shade.darkened(1.0 - right_light), lower_shade.darkened(1.0 - left_light)]), uv, biome_terrain)
			x = right
		y = low
		row += 1
	# Bordes activos del manglar y del volcán: textura pintada, contorno
	# legible y la misma coordenada de apoyo que usa el terreno.
	match biome_edge_profile:
		6:
			BIOME_ART.physical_edge(self, Vector2.ZERO, Vector2(dimensions.x, 0), Color("322d22"), Color("ad9b6d"))
		8:
			BIOME_ART.physical_edge(self, Vector2.ZERO, Vector2(dimensions.x, 0), Color("302631"), Color("cab299"))


func _stratum_tint(depth: float) -> Color:
	var ambient := Color(0.32 + biome_underlayer.r * 0.26, 0.34 + biome_underlayer.g * 0.26,
		0.40 + biome_underlayer.b * 0.23)
	return Color.WHITE.lerp(ambient, smoothstep(56.0, 350.0, depth))
