extends Node2D
## Un solo atlas del mundo activo. Cada fila es una profundidad distinta.
## La cámara desplaza listas de dibujo retenidas, nunca la geometría del nivel.

const RATES := [0.105, 0.255, 0.52]
const SPACING := [890.0, 960.0, 577.0]
const OFFSETS := [212.0, 840.0, 172.0]
# Altura del motivo lejano, intermedio y pie de escena en el encuadre de 720.
const HEIGHTS := [
	Vector3(425, 482, 150), Vector3(308, 292, 132), Vector3(375, 418, 141),
	Vector3(385, 375, 144), Vector3(362, 331, 152), Vector3(362, 416, 162),
	Vector3(270, 308, 165), Vector3(417, 436, 136),
]
const ROOTS := [
	Vector3(531, 647, 638), Vector3(405, 508, 642), Vector3(608, 632, 625),
	Vector3(510, 652, 641), Vector3(532, 624, 632), Vector3(496, 615, 637),
	Vector3(330, 511, 742), Vector3(539, 632, 634),
]
const MIST := preload("res://game/features/levels/landscape.gdshader")
const INKS := ["8cc6b3", "7cbac7", "edb579", "9fbde5", "887dce", "6fa09a", "abd4e7", "ab6464"]

var _sheet: Texture2D
var _bands: Array[Node2D] = []
var _first := [-999, -999, -999]
var _size := Vector2.ZERO
var _world: int
var _chapter: int
var _arena: bool


func setup(world: int, chapter: int, arena: bool) -> void:
	_world = world - 1
	_chapter = clampi(chapter - 1, 0, 2)
	_arena = arena
	_sheet = load("res://game/assets/textures/remaster/world%d.webp" % world)
	for depth in 3:
		var band := Node2D.new()
		band.name = ["Panorama", "Monumentos", "Orilla"][depth]
		var paint := ShaderMaterial.new()
		paint.shader = MIST
		paint.set_shader_parameter("tint", Color(INKS[_world]))
		paint.set_shader_parameter("depth", float(depth))
		paint.set_shader_parameter("floating", world == 7)
		band.material = paint
		band.modulate.a = (0.65 if arena else 1.0) * [0.81, 0.89, 0.88][depth]
		if world == 8 and depth == 1:
			band.modulate.a *= 0.69
		band.draw.connect(_compose.bind(depth))
		add_child(band)
		_bands.append(band)


func follow(view: Vector2, camera: Vector2, still: bool, clock: float) -> void:
	if view.y <= 0.0:
		return
	var unit := view.y / 720.0
	var offset := Vector2.ZERO if still else camera - Vector2(640, 360)
	for depth in 3:
		var band := _bands[depth]
		var step: float = SPACING[depth]
		var travel: float = offset.x * RATES[depth]
		var first := floori(travel / step)
		var drift := 0.0
		if not still and (_world == 6 or (_world == 5 and depth == 1)):
			drift = sin(clock * (0.42 + depth * 0.2) + depth) * (2.0 + depth)
		if view != _size:
			band.scale = Vector2.ONE * unit
		band.position = Vector2(-fposmod(travel, step) * unit,
			drift - clampf(offset.y, -450, 470) * [0.045, 0.16, 0.54][depth])
		if first != _first[depth] or view != _size:
			_first[depth] = first
			band.queue_redraw()
	_size = view


func _compose(depth: int) -> void:
	var band := _bands[depth]
	var step: float = SPACING[depth]
	var span := 720.0 * _size.x / maxf(_size.y, 1)
	for index in range(-2, ceili(span / step) + 2):
		var place: int = _first[depth] + index
		var variation := posmod(place * 73 + _world * 31 + depth * 41, 101) / 100.0
		var slot := _chapter
		if depth == 2 or place != 0:
			slot = posmod(_chapter + place + (2 if depth == 2 else 0), 3)
		var extent: float = HEIGHTS[_world][depth] * (0.89 + variation * 0.21)
		var anchor: float = ROOTS[_world][depth]
		if _world == 6:
			anchor += (variation - 0.5) * 112.0
		var x: float = OFFSETS[depth] + step * index + (variation - 0.5) * 143.0
		# Reservar la portada del templo. Los santuarios lejanos nacen sobre la duna exterior.
		if _world == 2 and depth == 0:
			x -= 300.0
		# La banda se desplaza entre -step y 0 hasta el siguiente redibujo.
		if x + extent * 0.5 < 0.0 or x - extent * 0.5 > span + step:
			continue
		var box := Rect2(x - extent * 0.5, anchor - extent, extent, extent)
		var source := Rect2(slot * 384, depth * 384, 384, 384).grow(-2.0)
		band.draw_texture_rect_region(_sheet, box, source, Color.WHITE, false, true)
