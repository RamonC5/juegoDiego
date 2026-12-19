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
		tile.draw_texture_rect(ROOTS, Rect2(-20, -14, extent.x + 40.0, 110.0), false)
		return
	var pixels := TERRAIN.get_size()
	var band_scale := 0.36
	var band_limit := 19.0
	var top := pixels.y * 0.345
	var band_h := (pixels.y - top) * band_scale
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
		var foot := Vector2(spot.x, height_at(spot.x) + 32.0)
		var tree := _place(TREE, foot, spot.y, -7, is_equal_approx(spot.z, 1.0))
		tree.modulate = Color("99b985") if spot.x <= 8600.0 else Color("84a999")
	for i in 35:
		var x := 80.0 + float(i) * 418.0 + float(i % 3) * 73.0
		if x < BRIDGE.x or x > BRIDGE.y:
			var fern := _place(_prop(1),
				Vector2(x, height_at(x) + 7.0), 51.0 + float(i % 4) * 17.0, -4, i % 2 == 1)
			fern.modulate = Color("b1c49b") if i % 3 == 0 else Color.WHITE
	for x: float in [3180.0, 5210.0, 8080.0, 10810.0, 11790.0]:
		# Apoyos opcionales muy separados para probar Salto. El camino de abajo sigue continuo.
		var ground := height_at(x)
		var platform := ForestPlatform.new()
		platform.position = Vector2(x, ground - 106.0)
		platform.dimensions = Vector2(185.0, 49.0)
		platform.z_index = -1
		add_child(platform)
	_place(_prop(2), Vector2(14050, height_at(14050) + 14.0), 332.0, -5)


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
	sprite.centered = false
	sprite.offset = Vector2(-texture.get_width() * 0.5, -texture.get_height())
	sprite.scale = Vector2.ONE * (height / texture.get_height())
	sprite.position = at
	sprite.z_index = z
	sprite.flip_h = flip
	add_child(sprite)
	return sprite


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
