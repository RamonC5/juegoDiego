extends Node2D
## Terreno de estas dos arenas. Los perfiles pintados coinciden con la geometría
## real: no hay un suelo rectangular oculto en el vano de las islas.
const MATERIAL := preload("res://game/features/levels/biomes/mechanism_material.gd")
const ROOT_ART := preload("res://game/features/levels/biomes/swamp_water_art.gd")
const ISLAND := preload("res://game/features/levels/biomes/sky_cloud_bank.gd")
const FX := preload("res://game/core/components/painted_fx.gd")
const REFLECTION_RECT := Rect2(695, 988, 180, 16)
const REFLECTION_ART := "res://game/assets/textures/entrance/adventure_scenes_v001.png"
const CLOUD := preload("res://game/assets/textures/environments/islas_del_cielo/cloud_bank_1_v001.webp")
const SWAMP_BED_Y := 645.0
const SWAMP_WATER_Y := 614.0
const SWAMP_APPROACH := Rect2(630, 525, 104, 35)
const SWAMP_LATCH := Rect2(167, 404, 135, 32)
const SKY_DECKS := [
	Rect2(24, 600, 366, 180),
	Rect2(430, 600, 131, 118),
	Rect2(708, 600, 548, 199),
	Rect2(254, 530, 135, 52),
	Rect2(556, 478, 128, 58),
]
const SKY_GAPS := [Vector2(390, 430), Vector2(561, 708)]

var kind := ""
var boss: Node2D
var clock := 0.0
var rescue_active := false
var _water_art: Texture2D
var _slopes: Array[PackedVector2Array] = []
var _water: Node2D
var _clouds: Node2D


func _ready() -> void:
	z_index = -1
	if kind == "manglon":
		_water_art = load(REFLECTION_ART)
		# Perfil central de fango a +45 px. Las dos riberas se descienden
		# andando; también permiten salir del cauce y subir al balancín.
		_add_slope(PackedVector2Array([Vector2(315, 600), Vector2(360, 645),
			Vector2(360, 1120), Vector2(315, 1120)]))
		_add_slope(PackedVector2Array([Vector2(605, 645), Vector2(650, 600),
			Vector2(650, 1120), Vector2(605, 1120)]))
		_add_swamp_ledge(SWAMP_APPROACH)
		_add_swamp_ledge(SWAMP_LATCH)
		_water = Node2D.new()
		_water.name = &"VadoVisible"
		_water.z_index = 1
		_water.draw.connect(_draw_water)
		add_child(_water)
	else:
		_clouds = Node2D.new()
		_clouds.z_index = -2
		_clouds.draw.connect(_draw_clouds)
		add_child(_clouds)
		for index in SKY_DECKS.size():
			_add_island(SKY_DECKS[index], index)
	queue_redraw()


func _add_slope(profile: PackedVector2Array) -> void:
	_slopes.append(profile)
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var collision := CollisionPolygon2D.new()
	collision.polygon = profile
	body.add_child(collision)
	add_child(body)


func _add_swamp_ledge(area: Rect2) -> void:
	var support := StaticBody2D.new()
	support.position = area.get_center()
	support.collision_layer = 1
	support.collision_mask = 0
	var contact := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = area.size
	contact.shape = shape
	contact.one_way_collision = true
	contact.one_way_collision_margin = 8.0
	support.add_child(contact)
	add_child(support)


func _add_island(area: Rect2, index: int) -> void:
	var island := ISLAND.new()
	island.name = "RocaDeNube%d" % index
	island.position = area.position
	island.dimensions = area.size
	island.is_ground = index < 3
	if index == 3:
		island.tether_floor = 70.0
	island.chapter = 1 + index % 3
	add_child(island)


func advance(delta: float) -> void:
	if not boss.reduced_motion:
		clock = fmod(clock + delta, TAU * 8.0)
	if is_instance_valid(_water):
		_water.queue_redraw()
	if is_instance_valid(_clouds):
		_clouds.queue_redraw()


func _draw() -> void:
	for face in _slopes:
		var min_x := minf(face[0].x, face[1].x)
		var max_x := maxf(face[0].x, face[1].x)
		var bounds := Rect2(min_x, 600, max_x - min_x, 520)
		MATERIAL.facet(self, face, bounds, MATERIAL.MANGROVE, Color("c3bd91"), Color("605841"))
		MATERIAL.physical_edge(self, face[0], face[1], Color("4a503d"), Color("c6ba7b"))
	if kind == "manglon":
		# La raíz original del manglar une el apoyo con la tierra. Su
		# contorno se abre y funde a los pies, sin una columna cuadrada.
		ROOT_ART.root_arch(self, SWAMP_LATCH, 600.0, 0)
		ROOT_ART.root_arch(self, SWAMP_APPROACH, 600.0, 1)


func _draw_water() -> void:
	# La profundidad dibujada termina exactamente en el lecho. El reflejo
	# del raster del manglar conserva sus vetas; no hay una pared de agua.
	var face := PackedVector2Array([Vector2(329, SWAMP_WATER_Y), Vector2(636, SWAMP_WATER_Y),
		Vector2(605, SWAMP_BED_Y), Vector2(360, SWAMP_BED_Y)])
	var uv: PackedVector2Array = PackedVector2Array()
	var texsize: Vector2 = _water_art.get_size()
	for p in face:
		var fraction := Vector2((p.x - 329) / 307.0, (p.y - SWAMP_WATER_Y) / (SWAMP_BED_Y - SWAMP_WATER_Y))
		uv.append((REFLECTION_RECT.position + REFLECTION_RECT.size * fraction) / texsize)
	_water.draw_polygon(face, PackedColorArray([Color("b8dfc7a6"), Color("b8dfc7a6"),
		Color("426353c0"), Color("426353c0")]), uv, _water_art)
	for i in 8:
		var p := fmod(float(i) / 8.0 + clock * 0.09, 1.0)
		var x := lerpf(348, 616, p)
		var depth := 3.2 + sin(float(i) * 2.2 + clock) * 1.5
		_water.draw_line(Vector2(x - 9.0, SWAMP_WATER_Y + depth), Vector2(x + 9.0, SWAMP_WATER_Y + depth + 1.1),
			Color("d2eeddb0"), 1.7, true)
	if is_instance_valid(boss.hero) and not boss.reduced_motion and boss.hero.is_on_floor():
		var at: Vector2 = boss.hero.position
		if at.x > 340 and at.x < 625 and at.y > SWAMP_WATER_Y + 4 and absf(boss.hero.velocity.x) > 46:
			FX.stamp(_water, FX.SPLASH, Vector2(at.x - signf(boss.hero.velocity.x) * 9.0, SWAMP_WATER_Y), 48, Color("c7efcbce"))


func _draw_clouds() -> void:
	for gap in SKY_GAPS:
		var width: float = gap.y - gap.x + 85.0
		var dimensions := CLOUD.get_size() * width / CLOUD.get_width()
		var center := Vector2((gap.x + gap.y) * 0.5, 687)
		_clouds.draw_texture_rect(CLOUD, Rect2(center - dimensions * 0.5, dimensions), false, Color("ffffffa0"))
		if rescue_active:
			for n in 3:
				var p := fposmod(clock * 0.55 + n / 3.0, 1.0)
				FX.stamp(_clouds, FX.DASH, center + Vector2((n - 1) * 18, -p * 85.0), 35, Color("d2f3ffdc"))


static func swamp_floor_at(x: float) -> float:
	if x < 315.0 or x > 650.0:
		return 600.0
	if x < 360.0:
		return 600.0 + x - 315.0
	if x > 605.0:
		return 645.0 - (x - 605.0)
	return SWAMP_BED_Y


static func in_sky_gap(x: float) -> bool:
	for gap in SKY_GAPS:
		if x > gap.x - 8.0 and x < gap.y + 8.0:
			return true
	return false
