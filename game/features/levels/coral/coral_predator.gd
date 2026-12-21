extends Node2D
## Encuentro de ruta. El reloj del pecio es común a las dos emboscadas.
const ART := preload("res://game/features/levels/coral/coral_predator_art.gd")
const ROCK := preload("res://game/assets/textures/environments/costa_de_coral/penasco_v002.webp")
const RANGE := {"sword": 440.0, "eel": 295.0, "jelly": 265.0, "shark": 480.0}
const TELL := {"sword": 0.88, "eel": 0.76, "jelly": 0.92, "shark": 0.64}
const STRIKE := {"sword": 0.78, "eel": 0.48, "jelly": 0.55, "shark": 3.8}
const DISCHARGE := 125.0
const CENTER := Vector2(0, 49)
var kind: String
var home: Vector2
var limits: Vector2
var reef: Vector2
var water: CoralWater
var state := "idle"
var elapsed := 0.0
var duration := 1.0
var clock := 0.0
var target: Vector2
var direction := Vector2.LEFT
var broken := false
var defeated := false
var _crash_time := 0.0
var _previous_center := Vector2.INF


func setup(spec: Dictionary) -> void:
	kind = spec.kind
	home = spec.home
	limits = spec.limits
	water = spec.water
	reef = spec.get("reef", Vector2.INF)
	global_position = home
	z_index = 1


func reset_route(at: Vector2) -> void:
	if home.x >= at.x:
		defeated = false
		broken = false
	_crash_time = 0.0
	_reset()


func _reset() -> void:
	global_position = home
	_previous_center = Vector2.INF
	_enter("idle", 1.0)


func _enter(next: String, seconds: float) -> void:
	state = next
	duration = seconds
	elapsed = 0.0
	queue_redraw()


func _visible_at(point: Vector2) -> bool:
	var screen := get_canvas_transform() * point
	return get_viewport_rect().grow(-26.0).has_point(screen)


func _clip(start: Vector2, end: Vector2) -> Vector2:
	if start.is_equal_approx(end):
		return end
	var ray := PhysicsRayQueryParameters2D.create(start, end, 1)
	ray.hit_from_inside = true
	var obstacle := get_world_2d().direct_space_state.intersect_ray(ray)
	if obstacle.is_empty():
		return end
	return Vector2(obstacle.position).move_toward(start, 12.0)


func _in_window() -> bool:
	# La ventana más tardía termina antes de abrir la siguiente.
	if kind in ["eel", "jelly"]:
		return fposmod(clock + (2.5 if kind == "jelly" else 0.0), 5.0) < 0.95
	return true


func _warn(center: Vector2) -> void:
	var aim := home.direction_to(center)
	if aim.is_zero_approx():
		aim = direction
	direction = aim
	var reach := 455.0 if kind == "sword" else 290.0
	# Recortar la distancia sobre el rumbo original evita desviar la estocada.
	if not is_zero_approx(aim.x):
		reach = minf(reach, ((limits.x if aim.x < 0 else limits.y) - home.x) / aim.x)
	if not is_zero_approx(aim.y):
		var bound := water.surface_y() + 38.0 if aim.y < 0 else water.floor_y() - 37.0
		reach = minf(reach, (bound - home.y) / aim.y)
	target = _clip(home, home + aim * maxf(0.0, reach))
	_enter("warn", TELL[kind])


func advance(delta: float, hero: DiegoPlayer, safe: bool, time: float) -> void:
	clock = time
	if _crash_time > 0.0:
		_crash_time = maxf(0.0, _crash_time - delta)
		queue_redraw()
	if defeated or broken:
		return
	var center := hero.global_position - CENTER
	var distance := center.distance_to(home)
	if distance > 1150.0:
		if state != "idle":
			_reset()
		return
	queue_redraw()
	var wet := hero.swim_water == water and center.y > water.play_surface_y(center.x) + 46.0
	if not wet or hero.dead or hero.celebrating or (safe and kind == "shark"):
		if state in ["warn", "attack"]:
			_enter("recover", 1.4)
		_previous_center = Vector2.INF
	elif not safe and _stomped(hero, center):
		defeated = true
		hero.velocity.y = -265.0
		_crash_time = 0.46
		return
	else:
		_previous_center = center
	elapsed += delta
	match state:
		"idle":
			if wet and not hero.dead and not hero.celebrating and distance <= float(RANGE[kind]) \
					and (kind != "shark" or not safe) and _in_window() and _visible_at(home) \
					and _clip(home, center).is_equal_approx(center):
				_warn(center)
		"warn":
			if kind == "shark" and center != home:
				direction = home.direction_to(center)
			if not _visible_at(home):
				_reset()
			elif elapsed >= duration:
				_enter("attack", STRIKE[kind])
		"attack":
			var before := global_position
			_move_attack(center, delta)
			if state != "attack":
				return
			var radius := DISCHARGE if kind == "jelly" else (51.0 if kind == "shark" else 40.0)
			var near := Geometry2D.get_closest_point_to_segment(center, before, global_position) if before != global_position else before
			if not safe and center.distance_to(near) < radius and _visible_at(global_position) \
					and _visible_at(center) and _clip(global_position, center).is_equal_approx(center):
				if hero.take_damage(global_position):
					_enter("recover", 2.1)
					return
			if elapsed >= duration:
				_enter("recover", 1.8)
		"recover":
			global_position = global_position.move_toward(home, delta * 305.0)
			if elapsed >= duration and global_position.is_equal_approx(home):
				_reset()


func _stomped(hero: DiegoPlayer, center: Vector2) -> bool:
	# En nado no se procesa el sensor de salto terrestre. Hundirse sobre el
	# lomo durante el descanso reproduce la pisada sin añadir un botón.
	var crown := global_position.y - 44.0
	return state == "recover" and hero.velocity.y > 105.0 and absf(center.x - global_position.x) < 38.0 \
		and _previous_center.y < crown and center.y >= crown and _clip(center, global_position).is_equal_approx(global_position)


func _move_attack(center: Vector2, delta: float) -> void:
	var next := global_position
	match kind:
		"sword", "eel":
			next = home.lerp(target, minf(1.0, elapsed / duration))
		"shark":
			# Giro limitado para que una brazada tardía deje pasar al tiburón.
			var angle := rotate_toward(direction.angle(), (center - global_position).angle(), 1.65 * delta)
			direction = Vector2.from_angle(angle)
			next += direction * 288.0 * delta
			if next.x < limits.x or next.x > limits.y or next.y < water.surface_y() + 45.0 or next.y > water.floor_y() - 42.0:
				_enter("recover", 1.75)
				return
	if not _clip(global_position, next).is_equal_approx(next):
		_enter("recover", 1.75)
		return
	global_position = next
	if kind == "shark" and reef.is_finite() and next.distance_to(reef) < 73.0:
		broken = true
		_crash_time = 0.85
		_enter("recover", 1.75)


func _draw() -> void:
	if reef.is_finite() and not broken:
		var rock := to_local(reef)
		draw_texture_rect(ROCK, Rect2(rock - Vector2(45, 54), Vector2(90, 108)), false)
		var crack := PackedVector2Array([rock + Vector2(-14,-38), rock + Vector2(6,-6), rock + Vector2(-5,1), rock + Vector2(15,35)])
		draw_polyline(crack, Color("153449"), 7, true)
		draw_polyline(crack, Color("ffdfa3"), 2, true)
	if defeated or broken:
		if _crash_time > 0.0:
			for i in 12:
				var p := Vector2.from_angle(i * TAU / 12) * (1.0 - _crash_time) * 112.0
				draw_arc(p, 3.0 + i % 4, 0, TAU, 12, Color(0.9,1,1,_crash_time), 2, true)
		return
	var progress := minf(1.0, elapsed / duration)
	if kind == "jelly" and state in ["warn", "attack"]:
		var size := DISCHARGE if state == "attack" else lerpf(36.0, DISCHARGE, progress)
		draw_circle(Vector2.ZERO, size, Color(0.75,0.93,1,0.19))
		draw_arc(Vector2.ZERO, size, 0, TAU, 64, Color("deffff"), 3, true)
		if state == "attack":
			for i in 9:
				var ray := Vector2.from_angle(i * TAU / 9 + clock)
				draw_polyline(PackedVector2Array([ray*24, ray*67 + ray.orthogonal()*11, ray*72, ray*size]), Color.WHITE, 2, true)
	elif state == "warn" and kind != "shark":
		draw_dashed_line(Vector2.ZERO, to_local(target), Color("14364d"), 6, 12, true, true)
		draw_dashed_line(Vector2.ZERO, to_local(target), Color("ffefb0"), 2, 12, true, true)
	var face := -1.0 if direction.x < 0.0 else 1.0
	var pitch := atan2(direction.y, absf(direction.x)) * face if kind != "jelly" else 0.0
	if state == "recover":
		pitch *= 1.0 - smoothstep(0.0, 0.5, progress)
	elif state == "idle":
		pitch = 0.0
	draw_set_transform(Vector2.ZERO, pitch, Vector2(face, 1.0))
	ART.paint(self, kind, state, clock, progress)
