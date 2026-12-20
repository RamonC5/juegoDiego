class_name CoralWreck
extends Node2D
## A broken cargo hold: an open main passage below the hull, a raised optional
## lane through the hatch, and quieter water where a rib breaks the current.
## Coordinates are in the fixed water world, never relative to the camera.

const TIMBER := preload("res://game/assets/textures/environments/costa_de_coral/barca_v002.webp")
const NET := preload("res://game/assets/textures/environments/costa_de_coral/red_v002.webp")
const ANCHOR := preload("res://game/assets/textures/environments/costa_de_coral/ancla_v002.webp")
const EFFECT_REACH := 355.0
const WHEEL := Vector2(-4.0, -104.0)
const WHEEL_REACH := 82.0
const CARGO_ANCHOR_RISE := 49.0
const BOARDS: Array[Rect2] = [
	Rect2(-248.0, -72.0, 175.0, 38.0),
	Rect2(73.0, -72.0, 175.0, 38.0),
	Rect2(-192.0, -302.0, 384.0, 32.0),
]
# The hull's outer silhouette is painted; these are the walkable wood edges.
const REWARD_POINTS: Array[Vector2] = [Vector2(7.0, -172.0), Vector2(141.0, -172.0)]
const RIBS: Array[float] = [-210.0, 171.0]

var direction := 1.0
var intensity := 0.6
var pulsed := false
var boarded := true
var stage_color := Color("a6c8be")
var controllable := false
var hatch_routed_low := false
var _crank := 0.0
var cargo_rigged := false
var _cargo: AnimatableBody2D
var _cargo_shape: RectangleShape2D
var _cargo_lift := 0.0
var _cargo_target := 0.0
var _cargo_departed := false
var _cargo_stage: CoralStage


func _ready() -> void:
	z_index = -3
	set_physics_process(false)
	if cargo_rigged:
		_install_cargo()
	if not boarded:
		return
	var frame := StaticBody2D.new()
	frame.name = "Deck"
	frame.collision_layer = 1
	frame.collision_mask = 0
	add_child(frame)
	for board in BOARDS:
		var shape := RectangleShape2D.new()
		shape.size = board.size
		var collider := CollisionShape2D.new()
		collider.shape = shape
		collider.position = board.get_center()
		frame.add_child(collider)
	if cargo_rigged:
		_install_anchor(frame)


func _install_anchor(frame: StaticBody2D) -> void:
	# La línea de amarre cede visualmente, pero solo el hierro de la
	# caña y sus uñas cuentan como obstáculo sólido. La salida baja
	# deja gálibo a la cápsula completa en la cota baja señalizada;
	# las uñas no obligan a bucear más hondo ni a accionar la rueda.
	var bits := [Rect2(209, -55, 20, 109), Rect2(192, 38, 56, 23)]
	for bit: Rect2 in bits:
		var shape := RectangleShape2D.new()
		shape.size = bit.size
		var collider := CollisionShape2D.new()
		collider.shape = shape
		collider.position = bit.get_center() * Vector2(direction, 1.0) - Vector2(0.0, CARGO_ANCHOR_RISE)
		frame.add_child(collider)


func _install_cargo() -> void:
	_cargo_stage = get_parent() as CoralStage
	_cargo = AnimatableBody2D.new()
	_cargo.name = "SuspendedCargoNet"
	_cargo.sync_to_physics = true
	_cargo.collision_layer = 1
	_cargo.collision_mask = 0
	_cargo.position = cargo_center()
	_cargo_shape = RectangleShape2D.new()
	_cargo_shape.size = Vector2(32.0, _cargo_height())
	var contact := CollisionShape2D.new()
	contact.shape = _cargo_shape
	_cargo.add_child(contact)
	add_child(_cargo)


func cargo_center() -> Vector2:
	# La red está colgada en la salida de la bodega, no en el centro
	# de su escotilla. La quilla nunca intercepta el carril inferior.
	return Vector2((188.0 + _cargo_lift * 19.0) * direction, -165.0 - _cargo_lift * 81.0)


func _cargo_height() -> float:
	return lerpf(133.0, 48.0, _cargo_lift)


func _sync_cargo() -> void:
	_cargo.position = cargo_center()
	_cargo_shape.size.y = _cargo_height()


func _physics_process(delta: float) -> void:
	if not cargo_rigged:
		return
	if not is_equal_approx(_cargo_lift, _cargo_target):
		_cargo_lift = move_toward(_cargo_lift, _cargo_target, delta * 1.65)
		_sync_cargo()
		queue_redraw()
	var hero := _cargo_stage.player if is_instance_valid(_cargo_stage) else null
	if is_instance_valid(hero):
		var at: Vector2 = hero.global_position - global_position
		var forward := at.x * direction
		if (_cargo_target > 0.0 and not _cargo_departed and is_instance_valid(hero.swim_water)
				and forward > 240.0 and forward < 290.0 and at.y > -154.0 and at.y < -83.0):
			_cargo_departed = true
			var tracker := _cargo_stage.get_node_or_null("Dominio")
			if is_instance_valid(tracker):
				tracker.call("mark_segment", &"coral_bodega_red")
		if (_cargo_target == 0.0 or _cargo_departed or at.length_squared() > 730.0 * 730.0) and is_equal_approx(_cargo_lift, _cargo_target):
			set_physics_process(false)
	elif is_equal_approx(_cargo_lift, _cargo_target):
		set_physics_process(false)


func includes(world_x: float) -> bool:
	return absf(world_x - global_position.x) < EFFECT_REACH


func wheel_world() -> Vector2:
	return to_global(Vector2(WHEEL.x * direction, WHEEL.y))


func route_from(at: Vector2) -> bool:
	var wheel := wheel_world()
	if not controllable or at.distance_squared_to(wheel) > WHEEL_REACH * WHEEL_REACH:
		return false
	if not at.is_equal_approx(wheel):
		var ray := PhysicsRayQueryParameters2D.create(at, wheel, 1)
		ray.hit_from_inside = true
		if not get_world_2d().direct_space_state.intersect_ray(ray).is_empty():
			return false
	hatch_routed_low = not hatch_routed_low
	_crank = PI * 0.5 if hatch_routed_low else 0.0
	if cargo_rigged:
		# La desviación alimenta la polea: recoge la red hacia el techo
		# aunque el chorro principal salga ahora por debajo del casco.
		_cargo_target = 1.0 if hatch_routed_low else 0.0
		set_physics_process(true)
	queue_redraw()
	return true


func reset_route(after: Vector2) -> void:
	if controllable and global_position.x + 262.0 >= after.x and hatch_routed_low:
		hatch_routed_low = false
		_crank = 0.0
		if cargo_rigged:
			_cargo_target = 0.0
			_cargo_lift = 0.0
			_cargo_departed = false
			_sync_cargo()
			_cargo.reset_physics_interpolation()
			set_physics_process(false)
		queue_redraw()


func current_modifier(at: Vector2, time: float) -> Vector4:
	var local := at - global_position
	var longitudinal := local.x * direction
	# Flow bends up through the missing deck boards; it does not push an
	# entire vertical column or 'pull' Diego through the wood.
	var entrance := smoothstep(-320.0, -225.0, longitudinal)
	var falloff := 1.0 - smoothstep(143.0, EFFECT_REACH, longitudinal)
	var distance_y := absf(local.y - _stream_y(longitudinal))
	var edge := 1.0 - smoothstep(48.0, 151.0, distance_y)
	var jet := entrance * falloff * edge * intensity * _pulse(time)
	var climb := smoothstep(-165.0, -65.0, longitudinal) * (1.0 - smoothstep(32.0, 168.0, longitudinal))
	# Cuando se gira la escotilla, su tablón desvía el caudal a la salida
	# inferior. Ningún estado bloquea el casco ni impide volver a la rueda.
	if hatch_routed_low:
		climb = 0.0
	# Remanso: lees from the two slanted, broken ribs. Damp the background
	# tide and the local jet together, rather than layering conflicting force.
	var calm := 0.0
	for rib in RIBS:
		var wake := (local.x - rib) * direction - 62.0
		var lee := 1.0 - smoothstep(23.0, 65.0, absf(wake))
		calm = maxf(calm, lee * (1.0 - smoothstep(24.0, 82.0, absf(local.y - 78.0))))
	if cargo_rigged:
		# Ancla de proa visible en el mismo sitio que el remanso. El
		# agua calma se aprende y se puede usar incluso sin girar.
		var anchor_lee := Vector2(280.0 * direction, 65.0)
		var residual := local - anchor_lee
		calm = maxf(calm, (1.0 - smoothstep(25.0, 94.0, absf(residual.x))) *
			(1.0 - smoothstep(34.0, 78.0, absf(residual.y))))
	var damping := 1.0 - 0.82 * calm
	return Vector4(direction * 110.0, -54.0 * jet * climb, damping, jet)


## Called only during the player's existing upward stroke. Swimmers can
## still take the hatch without it; the directional boost is a reward, not a lock.
func stroke_boost(at: Vector2, aim: Vector2, time: float) -> Vector2:
	if hatch_routed_low or aim.x * direction < 0.25 or aim.y > 0.25:
		return Vector2.ZERO
	var m := current_modifier(at, time)
	var local := at - global_position
	var alignment := smoothstep(0.25, 0.68, aim.x * direction)
	var near_opening := 1.0 - smoothstep(102.0, 208.0, absf(local.x))
	var aided := absf(m.x) * m.w * m.z * alignment * near_opening
	if not boarded:
		# En 2-1 el casco está abierto: ensayar cómo enganchar la
		# corriente antes de entrar a las bodegas estrechas de 2-2.
		return Vector2(direction * aided * 0.79, -aided * 0.15)
	return Vector2(direction * aided * 0.73, -aided * (0.42 if pulsed and _pulse(time) > 0.86 else 0.27))


func reward_points() -> Array[Vector2]:
	var result: Array[Vector2] = []
	if not boarded:
		# La primera concha prueba el remanso sin exigir una escotilla.
		return [position + Vector2(RIBS[0] + 62.0, 40.0)]
	else:
		for point in REWARD_POINTS:
			result.append(position + Vector2(point.x * direction, point.y))
	return result


func _stream_y(x: float) -> float:
	if hatch_routed_low:
		return lerpf(128.0, 88.0, smoothstep(-200.0, 135.0, x))
	return lerpf(128.0, -177.0, smoothstep(-199.0, 137.0, x))


func _pulse(time: float) -> float:
	if not pulsed:
		return 1.0
	var cycle := fposmod(time, 4.1)
	return 0.45 + 0.55 * smoothstep(0.6, 1.25, cycle) * (1.0 - smoothstep(2.4, 3.2, cycle))


## Drawn by CoralWater in its own existing viewport-cropped redraw.
func draw_flow(canvas: Node2D, offset: Vector2, time: float) -> void:
	var pulse := _pulse(time)
	for i in 12:
		var along := -313.0 + fposmod(i * 52.3 + time * (48.0 + 34.0 * intensity), 626.0)
		var separation := sin(i * 2.38) * 29.0
		var at := offset + Vector2(direction * along, _stream_y(along) + separation)
		var fade := smoothstep(-313.0, -216.0, along) * (1.0 - smoothstep(208.0, 313.0, along))
		var tail_x := along - lerpf(10.0, 22.0, intensity)
		var tail := offset + Vector2(direction * tail_x, _stream_y(tail_x) + separation)
		var color := Color(0.72, 0.98, 0.91, fade * (0.25 + 0.29 * pulse))
		canvas.draw_line(tail, at, Color(color, color.a * 0.61), 1.6, true)
		canvas.draw_arc(at, 2.0 + fposmod(i * 0.67, 2.0), -2.91, 1.2, 9, color, 1.35, true)
	if pulsed:
		var socket := offset + Vector2(60.0 * direction, -106.0)
		var amber := Color(0.98, 0.72, 0.43, 0.36 + pulse * 0.34)
		canvas.draw_circle(socket, 7.0 + 2.0 * pulse, amber, true, -1.0, true)
		canvas.draw_arc(socket, 14.0, 0.0, TAU, 17, Color(amber, amber.a * 0.58), 1.8, true)
	# Behind a rib, bubbles rise almost straight up and leave no long wake.
	for i in RIBS.size():
		var x := RIBS[i] + direction * 62.0
		for j in 3:
			var fall := fposmod(time * (12.0 + j * 2.0) + float(j * 31 + i * 19), 76.0)
			var point := offset + Vector2(x + j * 9.0 - 8.0 + sin(time * 1.0 + j) * 3.0, 112.0 - fall)
			canvas.draw_circle(point, 1.8 + j * 0.4, Color(0.74, 0.98, 0.84, 0.31 * sin(fall * PI / 76.0)), true, -1.0, true)


func _draw() -> void:
	if not boarded:
		# A broken, open training wreck with the cargo deck torn away.
		draw_texture_rect(TIMBER, Rect2(-238.0, -223.0, 476.0, 94.0), false, Color("729e99"))
		draw_texture_rect(ANCHOR, Rect2(161.0, -223.0, 78.0, 159.0), false, Color("91afa1"))
		_draw_rib(RIBS[0], -228.0, 19.0)
		_draw_rib(RIBS[1], -203.0, 56.0)
		return
	# Fragmented boat sides frame real negative space in the hatch. Reuse
	# the painted hull's complete curved edges, rope and grain, not a tint
	# rectangle masquerading as an obstacle.
	if not cargo_rigged:
		draw_texture_rect(NET, Rect2(120.0, -259.0, 76.0, 182.0), false, Color("72a29a"))
	var size := TIMBER.get_size()
	draw_texture_rect_region(TIMBER, Rect2(-251.0, -137.0, 178.0, 105.0),
		Rect2(0, 0, size.x * 0.41, size.y), Color("739e95"))
	draw_texture_rect_region(TIMBER, Rect2(73.0, -137.0, 178.0, 105.0),
		Rect2(size.x * 0.59, 0, size.x * 0.41, size.y), Color("739e95"))
	var anchor_x := 181.0 if not cargo_rigged or direction > 0.0 else -260.0
	var anchor_y := -123.0 - (CARGO_ANCHOR_RISE if cargo_rigged else 0.0)
	draw_texture_rect(ANCHOR, Rect2(anchor_x, anchor_y, 79.0, 194.0), false, Color("92ada3"))
	if cargo_rigged:
		_draw_cargo()
	for rib in RIBS:
		_draw_rib(rib, -266.0, -35.0)
	_draw_board(BOARDS[2], Color(stage_color, 0.97))
	if controllable:
		_draw_hatch_crank()
	for side in 2:
		var board := BOARDS[side]
		_draw_board(board, Color(stage_color, 0.91))
		var edge := board.end.x if side == 0 else board.position.x
		var inward := -1.0 if side == 0 else 1.0
		draw_line(Vector2(edge + inward * 2.0, -69.0), Vector2(edge + inward * 2.0, -43.0),
			Color("9aab93"), 2.8, true)
		# A small safety ring and frayed line frame the broken decking.
		var eye := Vector2(edge + inward * 13.0, -81.0)
		draw_arc(eye, 6.0, PI * 0.18, PI * 1.88, 13, Color("b0a380"), 2.5, true)
		draw_line(eye + Vector2(inward * 4.0, 4), eye + Vector2(inward * 19.0, 17.0),
			Color("677c6b"), 2.3, true)
		_wood_chip(Vector2(edge + inward * 43.0, -99.0), inward)
		_wood_chip(Vector2(edge + inward * 8.0, -59.0), inward)


func _draw_cargo() -> void:
	var center := cargo_center()
	var top := center + Vector2(0, -_cargo_height() * 0.5)
	var rail := Vector2(180.0 * direction, -278.0)
	var tackle := rail + Vector2(0.0, 25.0)
	draw_line(tackle, top, Color("354d42"), 7.5, true)
	draw_line(tackle, top, Color("b9a987"), 3.2, true)
	draw_arc(tackle, 8.0, 0.0, TAU, 17, Color("b1a288"), 2.8, true)
	var extent := Rect2(top - Vector2(21.0, 0.0), Vector2(42.0, _cargo_height() + 3.0))
	# Los travesaños dejan visible el camino por encima o debajo del
	# aparejo. El único cuerpo sólido coincide con este bulto de carga.
	draw_texture_rect(NET, extent, false, Color("d2c2a0"))
	draw_line(Vector2(extent.position.x, extent.end.y - 5.0),
		Vector2(extent.end.x, extent.end.y - 5.0), Color("75583c"), 6.0, true)


func _wood_chip(at: Vector2, side: float) -> void:
	var vertices := PackedVector2Array([at, at + Vector2(17.0 * side, 4.0),
		at + Vector2(27.0 * side, 17.0), at + Vector2(2.0 * side, 18.0)])
	draw_polygon(vertices, PackedColorArray([Color("88a28b")]),
		PackedVector2Array([Vector2(0.35, 0.60), Vector2(0.54, 0.61),
			Vector2(0.66, 0.78), Vector2(0.38, 0.78)]), TIMBER)


func _draw_rib(x: float, top: float, bottom: float) -> void:
	var bend := lerpf(top, bottom, 0.7)
	var upper := Vector2(x * 0.72, top)
	var knee := Vector2(x, bend)
	var pier := Vector2(x * 0.86, bottom)
	_grained_beam(upper, knee, 18.0)
	_grained_beam(knee, pier, 19.0)
	for ratio: float in [0.24, 0.58, 0.92]:
		var bolt := upper.lerp(knee, ratio)
		draw_circle(bolt, 4.1, Color("596449"), true, -1.0, true)
		draw_circle(bolt + Vector2(-1, -1), 2.1, Color("a6a47b"), true, -1.0, true)


func _grained_beam(a: Vector2, b: Vector2, width: float) -> void:
	var n := (b - a).normalized().orthogonal() * width * 0.5
	draw_polygon(PackedVector2Array([a - n, b - n, b + n, a + n]),
		PackedColorArray([Color("96af9b")]),
		PackedVector2Array([Vector2(0.28, 0.58), Vector2(0.72, 0.58),
			Vector2(0.72, 0.92), Vector2(0.28, 0.92)]), TIMBER)
	draw_line(a - n, b - n, Color("81a08d"), 2.0, true)


func _draw_board(board: Rect2, tint: Color) -> void:
	var size := TIMBER.get_size()
	var grained := Rect2(size.x * 0.18, size.y * 0.58, size.x * 0.65, size.y * 0.33)
	draw_texture_rect_region(TIMBER, board, grained, tint)
	draw_line(board.position + Vector2(2, 1), Vector2(board.end.x - 2, board.position.y + 1.0),
		Color("9ba891"), 2.3, true)
	for x in [board.position.x + 14.0, board.end.x - 14.0]:
		draw_circle(Vector2(x, board.position.y + 10.0), 2.7, Color("a8a784"), true, -1.0, true)

func _draw_hatch_crank() -> void:
	var wheel := Vector2(WHEEL.x * direction, WHEEL.y)
	var pivot := Vector2(-63.0 * direction, -59.0)
	var flap := pivot + (Vector2(direction, 0.0) if hatch_routed_low else Vector2(0.25 * direction, -0.97)) * 55.0
	_grained_beam(pivot, flap, 11.0)
	draw_line(pivot, wheel, Color("8ba69f"), 3.5, true)
	draw_circle(wheel, 26.0, Color("314c50"), true, -1.0, true)
	draw_arc(wheel, 21.0, 0.0, TAU, 28, Color("d8b484"), 3.8, true)
	for i in 4:
		var tip := wheel + Vector2.from_angle(float(i) * PI * 0.5 + _crank + 0.24) * 23.0
		draw_line(wheel, tip, Color("b0a384"), 3.0, true)
		draw_circle(tip, 4.1, Color("d3c5a6"), true, -1.0, true)
	draw_circle(wheel, 6.0, Color("b9a477"), true, -1.0, true)
