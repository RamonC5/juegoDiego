extends Node2D
## Sendero accesible a pie. El único perfil de puntos posiciona el dibujo,
## el suelo físico y los pies de Tuti. No se carga ForestStage ni sus servicios.
const TERRAIN := preload("res://game/assets/textures/environments/bosque_esmeralda/forest_terrain_v001.png")
const PROPS := preload("res://game/assets/textures/environments/bosque_esmeralda/forest_props_v001.png")
const TREE := preload("res://game/assets/textures/environments/bosque_esmeralda/canopy_tree_v001.png")
const ROOTS := preload("res://game/assets/textures/environments/bosque_esmeralda/mechanisms/root_bridge_v001.png")
const MARKER := preload("res://game/features/levels/mechanisms/biome_marker_art.gd")

const START_X := 264.0
const WIDTH := 14500.0
const BRIDGE := Vector2(5810, 6550)
const CLEARING_X := 13580.0
const FAROLES := [940.0, 6840.0, 12370.0]
const HORIZON := [
	Vector2(-128, 575), Vector2(1320, 575), Vector2(2120, 535), Vector2(2800, 535),
	Vector2(3490, 475), Vector2(4270, 475), Vector2(5630, 598), Vector2(5810, 598),
	Vector2(6550, 598), Vector2(7130, 598), Vector2(7810, 545), Vector2(8230, 545),
	Vector2(8820, 586), Vector2(9410, 586), Vector2(10230, 500), Vector2(11000, 500),
	Vector2(11870, 542), Vector2(12660, 542), Vector2(13220, 574), Vector2(14780, 574),
]
const TREE_FOCI := [
	Vector3(224, 469, 0), Vector3(1180, 630, 0), Vector3(2170, 730, 1),
	Vector3(3110, 520, 0), Vector3(3870, 790, 1), Vector3(4910, 540, 0),
	Vector3(5610, 480, 1), Vector3(6640, 550, 1), Vector3(7510, 690, 0),
	Vector3(8760, 620, 1), Vector3(9800, 640, 1), Vector3(10670, 770, 0),
	Vector3(11525, 590, 1), Vector3(12690, 590, 0), Vector3(13320, 800, 1),
	Vector3(14400, 690, 1),
]
# Cotas del arte original, ignorando píxeles transparentes y motas del atlas.
const TREE_ROOT_Y := 1120.0
const GRASS_OPAQUE_Y := 322.0
const BRIDGE_DECK_UV := 270.0 / 724.0
const OPTIONAL_LEDGES := [3180.0, 5210.0, 8080.0, 10810.0, 11790.0]
const GLOW := Color("ffcb73")
var _lamps: Array[Sprite2D] = []
var _glows: Array[Node2D] = []


func _ready() -> void:
	for i in HORIZON.size() - 1:
		var a: Vector2 = HORIZON[i]
		var b: Vector2 = HORIZON[i + 1]
		# La cubierta intacta sobre el arroyo es parte del suelo. No hay foso de muerte.
		_add_solid(PackedVector2Array([a, b, b + Vector2(0, 340), a + Vector2(0, 340)]))
		var tile := Node2D.new()
		tile.z_index = -2
		tile.position = a
		tile.draw.connect(_draw_span.bind(tile, b - a, is_equal_approx(a.x, BRIDGE.x)))
		add_child(tile)
	_add_solid(PackedVector2Array([Vector2(-58,-1200), Vector2(0,-1200), Vector2(0,920), Vector2(-58,920)]))
	_add_solid(PackedVector2Array([Vector2(WIDTH,-1200), Vector2(WIDTH+55,-1200),
		Vector2(WIDTH+55,920), Vector2(WIDTH,920)]))
	_build_scatter()
	for x: float in FAROLES:
		_place_lamp(x)


static func height_at(x: float) -> float:
	for i in HORIZON.size() - 1:
		var a: Vector2 = HORIZON[i]
		var b: Vector2 = HORIZON[i + 1]
		if x <= b.x:
			return lerpf(a.y, b.y, clampf(inverse_lerp(a.x, b.x, x), 0.0, 1.0))
	return HORIZON[-1].y


func _add_solid(points: PackedVector2Array) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var collider := CollisionPolygon2D.new()
	collider.polygon = points
	body.add_child(collider)
	add_child(body)


func _draw_span(tile: Node2D, extent: Vector2, bridge: bool) -> void:
	if bridge:
		var river := Rect2(0.0, 17.0, extent.x, 315.0)
		tile.draw_polyline(PackedVector2Array([Vector2(0, 95), Vector2(250, 145),
			Vector2(550, 135), Vector2(extent.x, 86)]), Color("397064"), 107.0, true)
		tile.draw_rect(river, Color("2a6559"))
		for i in 23:
			var ripx := fposmod(float(i) * 109.0, extent.x - 75.0)
			var ripy := 38.0 + fposmod(float(i) * 22.0, 118.0)
			tile.draw_line(Vector2(ripx, ripy), Vector2(ripx + 25.0 + float(i % 5) * 10.0, ripy - 1.2),
				Color(0.63, 0.89, 0.88, 0.20 + float(i % 4) * 0.065), 2.0, true)
		# El mismo puente de raíces del Bosque, anclado en ambas orillas.
		var bridge_height := 163.0
		var art_top := -BRIDGE_DECK_UV * bridge_height
		tile.draw_texture_rect(ROOTS, Rect2(-30, art_top, extent.x + 60.0, bridge_height), false)
		# La línea de tablones bajo el musgo une los extremos incluso donde
		# el PNG deja huecos en la cubierta. Su canto superior está en y=0.
		var deck := PackedVector2Array([Vector2(0, 4), Vector2(118, 3),
			Vector2(270, 3), Vector2(413, 4), Vector2(606, 3), Vector2(extent.x, 4)])
		tile.draw_polyline(deck, Color("51482a77"), 4.0, true)
		return
	var pixels := TERRAIN.get_size()
	var band_scale := 0.36
	var top := pixels.y * 0.345
	var vertical_scale := 0.60
	var band_limit := (GRASS_OPAQUE_Y - top) * vertical_scale
	var band_h := (pixels.y - top) * vertical_scale
	tile.draw_colored_polygon(PackedVector2Array([Vector2.ZERO, extent,
		extent + Vector2(0, 375), Vector2(0, 375)]), Color("2b261b"))
	# Columnas verticales: comparten los vértices del suelo incluso en una
	# pendiente, sin cuñas desnudas ni costuras al dar la vuelta en el atlas.
	var cursor := 0.0
	var source_x := fposmod(tile.position.x / band_scale, pixels.x)
	if source_x >= pixels.x - 0.001:
		source_x = 0.0
	var tint := PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE])
	while cursor < extent.x:
		var width := minf((pixels.x - source_x) * band_scale, extent.x - cursor)
		var right := cursor + width
		var tl := Vector2(cursor, extent.y * cursor / extent.x - band_limit)
		var tr := Vector2(right, extent.y * right / extent.x - band_limit)
		var uv_l := source_x / pixels.x
		var uv_r := (source_x + width / band_scale) / pixels.x
		var uv_top := top / pixels.y
		tile.draw_polygon(PackedVector2Array([tl, tr, tr + Vector2(0, band_h), tl + Vector2(0, band_h)]),
			tint, PackedVector2Array([Vector2(uv_l, uv_top), Vector2(uv_r, uv_top),
				Vector2(uv_r, 1.0), Vector2(uv_l, 1.0)]), TERRAIN)
		cursor = right
		source_x = 0.0


func _build_scatter() -> void:
	for spot: Vector3 in TREE_FOCI:
		var foot := Vector2(spot.x, height_at(spot.x) + 6.0)
		var tree := _place(TREE, foot, spot.y, -3, is_equal_approx(spot.z, 1.0))
		tree.offset.y = -TREE_ROOT_Y
		tree.set_meta("root_pixel_y", TREE_ROOT_Y)
		tree.modulate = Color("99b985") if spot.x <= 8600.0 else Color("84a999")
	for i in 35:
		var x := 80.0 + float(i) * 418.0 + float(i % 3) * 73.0
		if x < BRIDGE.x or x > BRIDGE.y:
			var fern := _place(_prop(1),
				Vector2(x, height_at(x) + 7.0), 51.0 + float(i % 4) * 17.0, -4, i % 2 == 1)
			fern.modulate = Color("b1c49b") if i % 3 == 0 else Color.WHITE
	for x: float in OPTIONAL_LEDGES:
		# Apoyos opcionales muy separados para probar Salto. El camino de abajo sigue continuo.
		_place_root_ledge(x)
	_place(_prop(2), Vector2(14050, height_at(14050) + 14.0), 332.0, -3)


func _place_root_ledge(x: float) -> void:
	var top := height_at(x) - 106.0
	var platform := StaticBody2D.new()
	platform.position = Vector2(x, top)
	platform.collision_layer = 1
	platform.collision_mask = 0
	platform.z_index = -1
	var step := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(185.0, 49.0)
	step.shape = shape
	step.position = shape.size * 0.5
	step.one_way_collision = true
	step.one_way_collision_margin = 8.0
	platform.add_child(step)
	platform.draw.connect(_draw_root_ledge.bind(platform))
	add_child(platform)


func _draw_root_ledge(node: StaticBody2D) -> void:
	# La raíz de apoyo desciende hasta el sendero; no son losas de césped
	# suspendidas. Solo la parte superior se puede pisar.
	var uv := TREE.get_size()
	node.draw_texture_rect_region(TREE, Rect2(12.0, 7.0, 153.0, 121.0),
		Rect2(uv * Vector2(0.32, 0.68), uv * Vector2(0.36, 0.218)), Color("a6ad85"), false, true)
	node.draw_texture_rect(ROOTS, Rect2(-7.0, -31.0, 202.0, 83.0), false)


func _prop(index: int) -> AtlasTexture:
	var item := AtlasTexture.new()
	item.atlas = PROPS
	var bounds := PROPS.get_size()
	item.region = Rect2(bounds * Vector2(0.55 if index % 2 else 0.0, 0.515 if index >= 2 else 0.0),
		bounds * Vector2(0.45 if index % 2 else 0.55, 0.485 if index >= 2 else 0.515))
	item.filter_clip = true
	return item


func _place(texture: Texture2D, at: Vector2, height: float, z: int, flip := false) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = texture
	# Reflejar alrededor del anclaje, no alrededor del centro del raster.
	sprite.centered = false
	sprite.offset = Vector2(-texture.get_width() * 0.5, -texture.get_height())
	sprite.scale = Vector2.ONE * (height / texture.get_height())
	sprite.position = at
	sprite.z_index = z
	if flip:
		sprite.scale.x *= -1.0
	add_child(sprite)
	return sprite


func update_contact(shadow: Sprite2D, foot: Vector2, ledges: bool = false) -> void:
	var surface := height_at(foot.x)
	var slope := height_at(foot.x + 12.0) - height_at(foot.x - 12.0)
	if ledges:
		for x: float in OPTIONAL_LEDGES:
			var top := height_at(x) - 106.0
			if foot.x >= x and foot.x <= x + 185.0 and foot.y <= top + 2.0:
				surface = top
				slope = 0.0
				break
	shadow.position = Vector2(foot.x, surface + 2.0)
	shadow.rotation = atan2(slope, 24.0)
	var altitude := maxf(0.0, surface - foot.y)
	shadow.modulate.a = lerpf(0.48, 0.0, clampf(altitude / 150.0, 0.0, 1.0))


func make_contact(node_name: String, half_width: float) -> Sprite2D:
	var mask := Gradient.new()
	mask.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	mask.colors = PackedColorArray([Color("272319"), Color("332819a0"), Color("33281900")])
	var raster := GradientTexture2D.new()
	raster.gradient = mask
	raster.width = 64
	raster.height = 32
	raster.fill = GradientTexture2D.FILL_RADIAL
	raster.fill_from = Vector2(0.5, 0.5)
	raster.fill_to = Vector2(1.0, 0.5)
	var shadow := Sprite2D.new()
	shadow.name = node_name
	shadow.texture = raster
	shadow.scale = Vector2(half_width / 32.0, 0.29)
	shadow.z_index = -1
	add_child(shadow)
	return shadow


func _place_lamp(x: float) -> void:
	var lamp := _place(MARKER.texture_for("world_01", false),
		Vector2(x, height_at(x) + 5.0), 133.0, 1)
	lamp.modulate = Color("7a8178")
	_lamps.append(lamp)
	var glow := Node2D.new()
	glow.position = lamp.position + Vector2(0, -97.0)
	glow.z_index = 2
	glow.draw.connect(_draw_glow.bind(glow))
	glow.hide()
	add_child(glow)
	_glows.append(glow)


func _draw_glow(glow: Node2D) -> void:
	for i in range(10, 0, -1):
		var radius := 5.8 * float(i)
		var color := GLOW
		color.a = 0.020 if i > 5 else 0.035
		glow.draw_circle(Vector2.ZERO, radius, color, true, -1.0, true)
	glow.draw_line(Vector2(-4.5, 0), Vector2(4.5, 0), Color("fff7bc"), 2.0, true)
	glow.draw_line(Vector2(0, -5.0), Vector2(0, 5.0), Color("fff7bc"), 2.0, true)


func light(index: int) -> void:
	_lamps[index].modulate = Color(1.25, 1.09, 0.77)
	_glows[index].show()
