extends RefCounted
## Láminas de fondo originales: mismo corte horizontal de cámara, sin nuevos
## colliders, luces de juego ni referencias de texturas en recursos globales.
const PATHS := [
	"res://game/assets/textures/environments/ruinas_del_sol/claustro_heliaco_v001.webp",
	"res://game/assets/textures/environments/ruinas_del_sol/cisterna_erosionada_v001.webp",
	"res://game/assets/textures/environments/ruinas_del_sol/boveda_del_observatorio_v001.webp",
]
const TOP := [Color("a69890"), Color("b8a69e"), Color("b5aab6")]
const FOOT := [Color("887f83"), Color("a19799"), Color("b1a6b0")]
const HEIGHT := 640.0


static func load_phase(phase: int) -> Texture2D:
	if phase < 1 or phase > PATHS.size():
		return null
	return load(PATHS[phase - 1]) as Texture2D


static func sample_region(size: Vector2, width: float, bay: float, spread: Vector2i) -> Rect2:
	# Una sala larga es UNA vista continua entre dos pilastras. Se recorta
	# la altura en fuente, nunca se estiran las dovelas en una sola dirección.
	var span := bay * float(spread.y)
	var ratio := minf(size.x / span, size.y / HEIGHT)
	var start := Vector2((size.x - span * ratio) * 0.5 + spread.x * bay * ratio,
		(size.y - HEIGHT * ratio) * 0.29)
	return Rect2(start, Vector2(width, HEIGHT) * ratio)


static func paint(canvas: Node2D, plate: Texture2D, width: float, phase: int,
		bay: float, spread: Vector2i) -> void:
	var size := plate.get_size()
	var crop := sample_region(size, width, bay, spread)
	var a := crop.position / size
	var b := crop.end / size
	var colours := PackedColorArray([TOP[phase - 1], TOP[phase - 1], FOOT[phase - 1], FOOT[phase - 1]])
	canvas.draw_polygon(PackedVector2Array([Vector2(0, -40), Vector2(width, -40),
		Vector2(width, 600), Vector2(0, 600)]), colours,
		PackedVector2Array([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)]), plate)
