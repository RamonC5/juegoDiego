extends RootBridge
## La anatomía se desenrolla desde la raíz; solo la silueta horizontal final pisa.

const UV := Rect2(0.007, 0.26, 0.987, 0.52)
const CORD := Color("755337")
const SAP := Color("ffdd94")


func _ready() -> void:
	super._ready()
	_shape.one_way_collision = true
	_shape.one_way_collision_margin = 8.0


func _draw() -> void:
	var width := definition.bridge_rect.size.x
	var loosen := smoothstep(0.0, 1.0, _progress)
	var mid := Vector2(width * 0.60, lerpf(-60.0, 0.0, loosen))
	# Los dos nudos traen la tensión hasta el fruto. El cable desaparece
	# al soltarlo; el color nunca es la única señal.
	if state == State.CLOSED:
		var tether := PackedVector2Array([Vector2(22, -13), Vector2(70, -26), mid])
		draw_polyline(tether, CORD.darkened(0.34), 6.0, true)
		draw_polyline(tether, SAP, 2.3, true)
	for i in 12:
		var a := float(i) / 12.0
		var b := float(i + 1) / 12.0
		var p := _edge(a, width, loosen)
		var q := _edge(b, width, loosen)
		var u := lerpf(UV.position.x, UV.end.x, a)
		var v := lerpf(UV.position.x, UV.end.x, b)
		var shade := Color(0.87, 0.95, 0.76).lerp(Color.WHITE, loosen)
		var tint := PackedColorArray([shade, shade, shade, shade])
		draw_polygon(PackedVector2Array([p, q, q + Vector2(0, lerpf(41, 22, b)),
			p + Vector2(0, lerpf(41, 22, a))]), tint, PackedVector2Array([
			Vector2(u, UV.position.y), Vector2(v, UV.position.y),
			Vector2(v, UV.end.y), Vector2(u, UV.end.y)]), TEXTURE)
	if state == State.OPEN:
		ROOT_ART.physical_edge(self, Vector2(3, 0), Vector2(width - 3, 0),
			Color("414129"), Color("d2c68c"))
	elif state == State.OPENING:
		for i in 5:
			var arc := 0.33 + float(i) * 0.12
			var point := _edge(arc, width, loosen) + Vector2(4 + i * 2, -15.0 - 20.0 * loosen)
			draw_line(point, point + Vector2(4, -2 - i % 2), Color(SAP, (1.0 - loosen) * 0.68), 2.5, true)


func _edge(t: float, width: float, loosen: float) -> Vector2:
	# La raíz no se abstrae de su anclaje aunque la punta cambie de arco.
	return Vector2(t * width, -(1.0 - loosen) * (92.0 * sin(t * PI * 0.66) + t * 9.0))
