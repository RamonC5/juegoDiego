extends MeshInstance2D
## Trepa con piernas alternas y tirón de codos. La capa se activa al subir.
## Las dos manos y el punto que comprueba la física quedan inmóviles en la malla.
const COLUMNS := 16
const ROWS := 30
const BEATS := 16
const STRIDE := 86.0
const SHEET := preload("res://game/assets/textures/characters/diego/vine_hang_v001.png")

static var _cache: Dictionary = {}


func fit(distance: float, outfit: Material) -> void:
	var beat := posmod(roundi(distance * BEATS / STRIDE), BEATS)
	if not _cache.has(beat):
		_cache[beat] = _build(TAU * beat / BEATS)
	mesh = _cache[beat]
	texture = SHEET
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	material = outfit


static func _build(phase: float) -> ArrayMesh:
	# Orden de articulación en la foto de agarre, esquina superior izquierda
	# como origen. Los pies se recogen con retraso respecto de las rodillas.
	var vertices := PackedVector2Array()
	var coords := PackedVector2Array()
	var indices := PackedInt32Array()
	var knees := sin(phase)
	var boots := sin(phase - 0.38)
	var pull := pow(sin(phase - 0.28), 2)
	for y in ROWS + 1:
		for x in COLUMNS + 1:
			var p := Vector2(326 + x * 36, 44 + y * 38)
			var bend := smoothstep(239, 442, p.y)
			var shoulder := smoothstep(624, 716, p.x) * bend * (1.0 - smoothstep(410, 517, p.y))
			var leg := smoothstep(690, 850, p.y)
			var foot := smoothstep(839, 1000, p.y)
			var side := 1.0 - 2.0 * smoothstep(634, 710, p.x)
			var stroke := lerpf(knees, boots, foot) * leg * side
			var shift := Vector2(shoulder * 14 + 5.0 * bend, -22 * bend) * pull
			shift += Vector2(stroke * (26 - 35 * foot), -stroke * 39)
			vertices.append(p + shift)
			coords.append(p / SHEET.get_size())
			if x < COLUMNS and y < ROWS:
				var a := y * (COLUMNS + 1) + x
				var b := a + COLUMNS + 1
				indices.append_array(PackedInt32Array([a, a + 1, b, b, a + 1, b + 1]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = coords
	arrays[Mesh.ARRAY_INDEX] = indices
	var shape := ArrayMesh.new()
	shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return shape
