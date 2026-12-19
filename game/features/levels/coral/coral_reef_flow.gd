extends RefCounted
## Local tide following a reef aperture. The circulation never changes the
## shoreline, prevents backwards travel, or replaces the player's own steering.

const REACH := 475.0
const OUTER_DEPTH := 89.0
const HALF_DEPTH := 67.0

var center: Vector2
var adventure: int
var direction: float
var rise: float
var phase: float
var shelter_center := Vector2.INF
var warned := false


func _init(at: Vector2, level: int, stream_direction: float, gradient: float, offset: float) -> void:
	center = at
	adventure = level
	direction = stream_direction
	rise = gradient
	phase = offset


func depth_at(along: float) -> float:
	var line := center.y + rise * clampf(along / REACH, -1.0, 1.0)
	# Lighthouse outlets pulse on the upper edge of the opening. A diver
	# can dive below during an active pulse, instead of waiting for a timer.
	return line - (OUTER_DEPTH if adventure == 3 else 0.0)


func strength(time: float) -> float:
	if adventure != 3:
		return 1.0
	var cycle := fposmod(time + phase, 4.8)
	return 0.22 + 0.78 * smoothstep(0.65, 1.35, cycle) * (1.0 - smoothstep(2.9, 3.8, cycle))


## El refugio reduce solo el empuje del chorro, no la entrada de Diego.
func shelter(at: Vector2) -> float:
	if not shelter_center.is_finite():
		return 0.0
	var offset := at - shelter_center
	return (1.0 - smoothstep(52.0, 133.0, absf(offset.x))) * (1.0 - smoothstep(25.0, 53.0, absf(offset.y)))


func warning(time: float) -> float:
	if not warned:
		return 0.0
	var cycle := fposmod(time + phase, 4.8)
	return smoothstep(0.04, 0.27, cycle) * (1.0 - smoothstep(0.72, 1.15, cycle))


func current(at: Vector2, time: float) -> Vector2:
	var along := at.x - center.x
	var reach := 1.0 - smoothstep(REACH * 0.48, REACH, absf(along))
	if reach <= 0.0:
		return Vector2.ZERO
	var difference := at.y - depth_at(along)
	var throat := 1.0 - smoothstep(HALF_DEPTH * 0.45, HALF_DEPTH, absf(difference))
	var companion := 0.0
	if adventure == 2:
		# Across the harbor the water separates around the column. The
		# opposite layer is slower and bends back toward the shipyard.
		companion = 1.0 - smoothstep(24.0, 81.0, absf(difference - OUTER_DEPTH * 1.75))
	var power := reach * strength(time) * (1.0 - shelter(at) * 0.90)
	var speed: float = [70.0 if shelter_center.is_finite() else 38.0, 76.0, 72.0][adventure - 1]
	return Vector2(direction * (speed * throat - 92.0 * companion), signf(rise) * direction * 13.0 * throat) * power


func draw_glints(canvas: Node2D, offset: Vector2, time: float) -> void:
	var pulse := strength(time)
	if warned:
		var nozzle := offset + Vector2(-direction * 119.0, depth_at(0.0) - center.y - 44.0)
		var amber := warning(time)
		var pipe: PackedVector2Array = [nozzle, nozzle + Vector2(direction * 30.0, -21.0),
			offset + Vector2(-direction * 20.0, depth_at(0.0) - center.y - 65.0)]
		canvas.draw_polyline(pipe, Color("375b61"), 10.0, true)
		canvas.draw_polyline(pipe, Color("62888a"), 4.0, true)
		canvas.draw_circle(nozzle, 13.0, Color("26494d"), true, -1.0, true)
		canvas.draw_arc(nozzle, 11.0, 0.0, TAU, 18, Color("738e88"), 2.4, true)
		if amber > 0.01:
			canvas.draw_circle(nozzle, 7.0 + amber * 4.0, Color(0.98, 0.68, 0.33, amber * 0.95), true, -1.0, true)
	if shelter_center.is_finite():
		var ledge := offset + shelter_center - center - Vector2(0.0, 48.0)
		for i in 5:
			var drift := fposmod(time * (12.0 + i * 1.7) + i * 19.0, 73.0)
			var bubble := ledge + Vector2(float(i - 2) * 23.0 + sin(time * 1.3 + i) * 4.0, 25.0 - drift)
			canvas.draw_arc(bubble, 3.0 + float(i % 3), -1.35, 4.3, 10,
				Color(0.64, 0.91, 0.83, 0.55 * sin(drift * PI / 73.0)), 1.45, true)
	# Wrapped short strokes moving with the water rather than painted
	# arrows. Sparse compared with the ambient water particles.
	for lane in (2 if adventure == 2 else 1):
		var sign_x := direction if lane == 0 else -direction
		var deep := 0.0 if lane == 0 else OUTER_DEPTH * 1.75
		for i in 7:
			var along := -REACH + fposmod(i * (REACH * 2.0 / 7.0) + time * sign_x * 72.0, REACH * 2.0)
			var line := depth_at(along) - center.y + deep + sin(i * 2.39) * 17.0 - 39.0
			var at := offset + Vector2(along, line)
			var feather := 1.0 - smoothstep(REACH * 0.45, REACH, absf(along))
			var alpha := feather * lerpf(0.16, 0.53, pulse) * (1.0 - 0.88 * shelter(center + Vector2(along, line + 39.0)))
			var sheen := Color(0.73, 0.97, 0.92, alpha)
			canvas.draw_line(at - Vector2(sign_x * 16.0, 0.0), at, Color(sheen, alpha * 0.65), 1.5, true)
			canvas.draw_circle(at, 2.1, sheen, true, -1.0, true)
