class_name CoralWater
extends Node2D
## Canal de superficie abierta: medio de nado, corriente y representación visual.
## Sin cronómetro de aire; una corriente jamás supera el empuje del jugador.

const SURFACE := 618.0
const FLOOR := 970.0
const WATER_LAYERS := 12
const ABYSS := preload("res://game/assets/textures/environments/costa_de_coral/abismo_v001.webp")
var width: float
var depth: float = FLOOR - SURFACE
## Una sección sellada mantiene a Diego dentro de la cámara submarina.
var sealed: bool = false
var allow_items: bool = false
## x inicial/final local, empuje horizontal y vertical (px/s).
var flow_bands: Array[Vector4] = []
var surface_current: float
var deep_current: float
var has_key: bool
var watcher: Node2D
var _time: float


func _ready() -> void:
	z_index = -7


func covers_x(x: float) -> bool:
	return x >= global_position.x and x <= global_position.x + width


func surface_y() -> float:
	return global_position.y


func floor_y() -> float:
	return surface_y() + depth


func current_at(world_y: float, world_x: float = INF) -> float:
	var layer := clampf((world_y - surface_y() - minf(68.0, depth * 0.21)) / minf(160.0, depth * 0.48), 0.0, 1.0)
	var base := lerpf(surface_current, deep_current, layer)
	return clampf(base + _band_flow(world_x).x, -112.0, 112.0)


func vertical_current_at(world_x: float) -> float:
	return clampf(_band_flow(world_x).y, -76.0, 76.0)


func _band_flow(world_x: float) -> Vector2:
	if not is_finite(world_x):
		return Vector2.ZERO
	var x := world_x - global_position.x
	var flow := Vector2.ZERO
	for band in flow_bands:
		if x > band.x and x < band.y:
			var strength := smoothstep(0.0, 70.0, minf(x - band.x, band.y - x))
			flow += Vector2(band.z, band.w) * strength
	return flow


func _visible_x() -> Vector2:
	# Los tramos largos comparten fondo y corriente, pero solo animan detalles cercanos.
	if not is_instance_valid(watcher):
		return Vector2(0, minf(width, 1200.0))
	var x := watcher.global_position.x - global_position.x
	return Vector2(maxf(0, x - 1350.0), minf(width, x + 1350.0))


func _process(delta: float) -> void:
	if not is_instance_valid(watcher) or absf(watcher.global_position.x - global_position.x - width * 0.5) > width * 0.5 + 1100.0:
		return
	_time += delta
	queue_redraw()


func _draw() -> void:
	var viewport := _visible_x()
	var top := Color("218aac")
	var bottom := Color("153e60")
	for layer in WATER_LAYERS:
		var ratio := float(layer) / WATER_LAYERS
		draw_rect(Rect2(0, ratio * depth, width, depth / WATER_LAYERS + 1.0), top.lerp(bottom, ratio))
	if sealed:
		_draw_abyss(viewport)
	for ray in range(floori(viewport.x / 125.0), ceili(viewport.y / 125.0)):
		var x := 76.0 + ray * 125.0 + sin(_time * 0.7 + ray) * 13.0
		draw_colored_polygon(PackedVector2Array([Vector2(x, 0), Vector2(x + 25, 0),
			Vector2(minf(x + 98, width), minf(depth * 0.55, 310.0)), Vector2(minf(x + 78, width), minf(depth * 0.55, 310.0))]),
			Color(0.61, 0.98, 0.93, 0.09))
	# Los hilos de espuma y las burbujas hacen visible la dirección del flujo.
	for layer in 3:
		var y := 52.0 + layer * maxf(78.0, (depth - 125.0) / 3.0)
		for index in range(floori(viewport.x / 120.0) - 1, ceili(viewport.y / 120.0) + 1):
			var x := index * 120.0 + fposmod(layer * 41.0 + _time * current_at(surface_y() + y, global_position.x + index * 120.0) * 0.56, 120.0)
			if x < 12.0 or x > width - 58.0:
				continue
			var a := Vector2(x, y + sin(_time * 0.9 + index) * 9.0)
			var direction := signf(current_at(surface_y() + y, global_position.x + x))
			draw_line(a, a + Vector2(17, 0), Color(0.72, 0.97, 0.96, 0.34), 2.0, true)
			draw_arc(a + Vector2(22 + direction * 5, -4), 4.0, -PI * 0.88, 0.3, 10, Color(0.72, 0.97, 0.96, 0.38), 1.6, true)
	for strand in range(floori(viewport.x / 91.0), ceili(viewport.y / 91.0)):
		var x := 38.0 + strand * 91.0
		if x > width - 9.0:
			continue
		var leaf_tip := Vector2(x + sin(_time * 1.3 + strand) * 14.0, depth - 39.0 - 20.0 * sin(strand * 2.1))
		draw_polyline(PackedVector2Array([Vector2(x, depth), Vector2(x - 9, depth - 18), leaf_tip]),
			Color("379b92"), 5.0, true)
		draw_line(Vector2(x - 5, depth - 21), leaf_tip + Vector2(9, 15), Color("65b394"), 3.0, true)
	if not sealed:
		var wave := PackedVector2Array()
		for step in range(floori(viewport.x / 16.0) * 16, mini(ceili(viewport.y) + 16, int(width)), 16):
			wave.append(Vector2(step, sin(step * 0.022 - _time * 2.1) * 4.0))
		if wave.size() > 1:
			draw_polyline(wave, Color("a8efdf"), 5.0, true)
	if has_key:
		# La silueta de una concha abierta se distingue bajo el agua incluso sin color.
		var center := Vector2(width * 0.5, depth - 22.0)
		draw_colored_polygon(PackedVector2Array([center + Vector2(-60, 6), center + Vector2(-35, -13),
			center + Vector2(0, -4), center + Vector2(34, -13), center + Vector2(60, 6),
			center + Vector2(41, 22), center + Vector2(-41, 22)]), Color("b97679"))
		draw_line(center + Vector2(-47, 7), center + Vector2(46, 7), Color("f5bd9e"), 3.0, true)


func _draw_abyss(viewport: Vector2) -> void:
	var tile := maxf(1130.0, depth * 2.0)
	var camera_offset := 0.0
	if is_instance_valid(watcher):
		camera_offset = clampf((watcher.global_position.x - global_position.x) * 0.23, 0.0, width * 0.23)
	var size := ABYSS.get_size()
	for index in range(floori((viewport.x + camera_offset) / tile), ceili((viewport.y + camera_offset) / tile)):
		var origin := index * tile - camera_offset
		var left := maxf(0.0, origin)
		var right := minf(width, origin + tile)
		if right <= left:
			continue
		var mirrored := posmod(index, 2) == 1
		var fraction := (right - left) / tile
		var u := (origin + tile - right) / tile if mirrored else (left - origin) / tile
		draw_set_transform(Vector2(right if mirrored else left, 0), 0.0, Vector2(-1.0 if mirrored else 1.0, 1.0))
		draw_texture_rect_region(ABYSS, Rect2(0, 0, right - left, depth),
			Rect2(u * size.x, 0, fraction * size.x, size.y), Color(0.88, 0.91, 1.0, 0.84))
	draw_set_transform(Vector2.ZERO)
