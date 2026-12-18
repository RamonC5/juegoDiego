class_name CoralWater
extends Node2D
## Canal de superficie abierta: medio de nado, corriente y representación visual.
## Sin cronómetro de aire; una corriente jamás supera el empuje del jugador.

const SURFACE := 618.0
const FLOOR := 970.0
const WATER_LAYERS := 12
var width: float
var surface_current: float
var deep_current: float
var has_key: bool
var watcher: Node2D
var _time: float


func _ready() -> void:
	z_index = -7


func covers_x(x: float) -> bool:
	return x >= global_position.x and x <= global_position.x + width


func current_at(world_y: float) -> float:
	var depth := clampf((world_y - SURFACE - 68.0) / 160.0, 0.0, 1.0)
	return lerpf(surface_current, deep_current, depth)


func _process(delta: float) -> void:
	if not is_instance_valid(watcher) or absf(watcher.global_position.x - global_position.x - width * 0.5) > width * 0.5 + 1100.0:
		return
	_time += delta
	queue_redraw()


func _draw() -> void:
	var depth := FLOOR - SURFACE
	var top := Color("218aac")
	var bottom := Color("153e60")
	for layer in WATER_LAYERS:
		var ratio := float(layer) / WATER_LAYERS
		draw_rect(Rect2(0, ratio * depth, width, depth / WATER_LAYERS + 1.0), top.lerp(bottom, ratio))
	for ray in int(width / 125.0):
		var x := 76.0 + ray * 125.0 + sin(_time * 0.7 + ray) * 13.0
		draw_colored_polygon(PackedVector2Array([Vector2(x, 0), Vector2(x + 25, 0),
			Vector2(minf(x + 98, width), 190), Vector2(minf(x + 78, width), 190)]),
			Color(0.61, 0.98, 0.93, 0.09))
	# Los hilos de espuma y las burbujas hacen visible la dirección del flujo.
	for layer in 3:
		var y := 52.0 + layer * 91.0
		var flow := current_at(SURFACE + y)
		for index in int(width / 120.0):
			var x := fposmod(index * 127.0 + layer * 41.0 + _time * flow * 0.56, width - 58.0)
			var a := Vector2(x + 14.0, y + sin(_time * 0.9 + index) * 9.0)
			draw_line(a, a + Vector2(17, 0), Color(0.72, 0.97, 0.96, 0.34), 2.0, true)
			draw_arc(a + Vector2(27, -4), 4.0, -PI * 0.88, 0.3, 10, Color(0.72, 0.97, 0.96, 0.38), 1.6, true)
	for strand in int(width / 91.0):
		var x := 38.0 + strand * 91.0
		var leaf_tip := Vector2(x + sin(_time * 1.3 + strand) * 14.0, depth - 39.0 - 20.0 * sin(strand * 2.1))
		draw_polyline(PackedVector2Array([Vector2(x, depth), Vector2(x - 9, depth - 18), leaf_tip]),
			Color("379b92"), 5.0, true)
		draw_line(Vector2(x - 5, depth - 21), leaf_tip + Vector2(9, 15), Color("65b394"), 3.0, true)
	var wave := PackedVector2Array()
	for step in range(0, int(width), 16):
		wave.append(Vector2(step, sin(step * 0.022 - _time * 2.1) * 4.0))
	wave.append(Vector2(width, 0))
	draw_polyline(wave, Color("a8efdf"), 5.0, true)
	if has_key:
		# La silueta de una concha abierta se distingue bajo el agua incluso sin color.
		var center := Vector2(width * 0.5, depth - 22.0)
		draw_colored_polygon(PackedVector2Array([center + Vector2(-60, 6), center + Vector2(-35, -13),
			center + Vector2(0, -4), center + Vector2(34, -13), center + Vector2(60, 6),
			center + Vector2(41, 22), center + Vector2(-41, 22)]), Color("b97679"))
		draw_line(center + Vector2(-47, 7), center + Vector2(46, 7), Color("f5bd9e"), 3.0, true)
