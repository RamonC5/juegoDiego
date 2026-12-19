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
	var power := reach * strength(time)
	var speed: float = [38.0, 76.0, 64.0][adventure - 1]
	return Vector2(direction * (speed * throat - 92.0 * companion), signf(rise) * direction * 13.0 * throat) * power


func draw_glints(canvas: Node2D, offset: Vector2, time: float) -> void:
	var pulse := strength(time)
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
			var alpha := feather * lerpf(0.16, 0.53, pulse)
			var sheen := Color(0.73, 0.97, 0.92, alpha)
			canvas.draw_line(at - Vector2(sign_x * 16.0, 0.0), at, Color(sheen, alpha * 0.65), 1.5, true)
			canvas.draw_circle(at, 2.1, sheen, true, -1.0, true)
