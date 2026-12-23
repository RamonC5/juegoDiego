extends RefCounted
## Malla local en el CanvasItem del depredador. La física gobierna el reloj
## y el espejo. Compartimos topología, nunca fase ni vértices deformados.

const SKINS := {
	"sword": preload("res://game/assets/textures/characters/coral_sword/idle_v001.png"),
	"eel": preload("res://game/assets/textures/characters/coral_eel/idle_v001.png"),
	"jelly": preload("res://game/assets/textures/characters/coral_jelly/idle_v001.png"),
	"shark": preload("res://game/assets/textures/characters/coral_shark/idle_v001.png"),
}
const SIZES := {
	"sword": Vector2(106, 57), "eel": Vector2(101, 51),
	"jelly": Vector2(80, 90), "shark": Vector2(150, 83),
}
const CELLS := 14
static var _uv := PackedVector2Array()
static var _indices := PackedInt32Array()


static func _build_grid() -> void:
	var stride := CELLS + 1
	for y in range(stride):
		for x in range(stride):
			var i := _uv.size()
			_uv.append(Vector2(x, y) / CELLS)
			if x < CELLS and y < CELLS:
				_indices.append_array(PackedInt32Array([
					i, i + 1, i + stride, i + stride, i + 1, i + stride + 1,
				]))


static func paint(c: Node2D, kind: String, state: String, t: float, progress: float) -> void:
	if _uv.is_empty():
		_build_grid()
	var size: Vector2 = SIZES[kind]
	var skin: Texture2D = SKINS[kind]
	var pose := 0.0
	match state:
		"warn": pose = smoothstep(0.0, 0.85, progress)
		"attack": pose = 1.0
		"recover": pose = 1.0 - smoothstep(0.0, 0.6, progress)
	var snap := 0.0
	if state == "attack":
		snap = smoothstep(0.0, 0.16, progress)
	elif state == "recover":
		snap = pose
	var points := PackedVector2Array()
	points.resize(_uv.size())
	for i in _uv.size():
		var uv := _uv[i]
		var point := (uv - Vector2(0.5, 0.5)) * size
		var x := uv.x
		var y := uv.y
		var wave := sin(t * 7.0 + x * 5.0)
		var tail := (1.0 - smoothstep(0.0, 0.48, x)) * wave
		match kind:
			"sword":
				# La vela se abate hacia la cola sin desviar el estoque.
				var sail := smoothstep(0.08, 0.36, x) * maxf(0.0, (0.44 - y) / 0.44)
				var fin := maxf(0.0, (y - 0.65) / 0.35) * smoothstep(0.2, 0.38, x)
				point += Vector2(-12, 14) * sail * pose
				point += Vector2(-7, -9) * fin * pose
				point.y += tail * 6.0 + fin * sin(t * 5.0) * 2.0
			"eel":
				# La cabeza se adelanta, la mandíbula inferior se cierra al morder.
				var jaw := smoothstep(0.72, 0.96, x) * smoothstep(0.43, 0.77, y)
				# Cola plegada y cabeza retraída por la locomoción del actor;
				# no comprimir la longitud de todo el raster.
				point.y += (1.0-pose) * sin(x*PI) * 6.0
				point.y += sin(t * 5.5 + x * 9.0) * (1.0 - smoothstep(0.32, 0.78, x)) * 6.0
				point.y -= jaw * 10.0 * (1.0 - pose + snap)
			"jelly":
				var rim := smoothstep(0.04, 0.38, y) * (1.0 - smoothstep(0.4, 0.71, y))
				var tendril := smoothstep(0.45, 0.96, y)
				# Contraer el borde de la campana sin un círculo de puntería.
				point.x *= 1.0 - rim * (0.14 * pose - 0.035 * sin(t * 4.0))
				point.x += sin(t * 5.0 + x * 8.0 - y * 4.0) * tendril * 6.0
				point.y += rim * 5.0 * pose + tendril * cos(t * 5.0 + x * 9.0) * 3.0
			"shark":
				var flipper := smoothstep(0.62, 0.97, y) * smoothstep(0.22, 0.4, x)
				var snout := smoothstep(0.65, 1.0, x)
				point.y += tail * (9.0 + pose * 4.0) + flipper * sin(t * 6.0) * 5.0
				point.y += snout * pose * (1.0 - snap) * 8.0
				point.y -= snout * smoothstep(0.55, 0.8, y) * snap * 7.0
		points[i] = point
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(), _indices, points,
		PackedColorArray([Color.WHITE]), _uv, PackedInt32Array(), PackedFloat32Array(), skin.get_rid())
