class_name CoralWreck
extends Node2D
## A broken cargo hold: an open main passage below the hull, a raised optional
## lane through the hatch, and quieter water where a rib breaks the current.
## Coordinates are in the fixed water world, never relative to the camera.

const MATERIAL := preload("res://game/features/levels/biomes/mechanism_material.gd")
const TIMBER := preload("res://game/assets/textures/environments/costa_de_coral/barca_v002.webp")
const NET := preload("res://game/assets/textures/environments/costa_de_coral/red_v002.webp")
const ANCHOR := preload("res://game/assets/textures/environments/costa_de_coral/ancla_v002.webp")
const ROCK := preload("res://game/assets/textures/environments/costa_de_coral/penasco_v002.webp")
const REAR_RELIEF := preload("res://game/features/levels/coral/coral_relief_art.gd")
# La inclinación del casco de 2-2 no se aplica al agua, carga ni rueda.
# Perfil único (12,4°): extremo de salida alto; se reserva el gálibo de
# la red abierta, el canal inferior y el hueco de la escotilla original.
const DECK_SLOPE := 0.22
const DECK_LEVEL := -50.0
const ROOF_LEVEL := -275.0
const GRAIN_CROP := Rect2(100, 44, 528, 42)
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
## Los dos pecios planos de 2-3 V9 conservan el canto superior y su
## posición, pero sus extremos erosionados no aprisionan la cápsula
## al nadar diagonalmente bajo el tablón.
var v9_rounded_boards := false
var _cargo: AnimatableBody2D
var _cargo_shape: RectangleShape2D
var _cargo_lift := 0.0
var _cargo_target := 0.0
var _cargo_departed := false
var _cargo_stage: CoralStage
var _relief_profiles: Array[PackedVector2Array] = []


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
	if uses_inclined_deck():
		# Solo 2-2 de campaña (controllable), no pecios históricos ni arena.
		for index in BOARDS.size():
			_add_relief_polygon(frame, _inclined_board(index), "InclinedBoard%d" % index)
		var shoulder := _rock_shoulder()
		_add_relief_polygon(frame, shoulder, "RockShoulder")
		_install_rear_foundation(shoulder)
	elif v9_rounded_boards:
		for i in BOARDS.size():
			_add_relief_polygon(frame,_rounded_flat_board(BOARDS[i]),"RoundedBoard%d"%i)
	else:
		for board in BOARDS:
			var shape := RectangleShape2D.new()
			shape.size = board.size
			var collider := CollisionShape2D.new()
			collider.shape = shape
			collider.position = board.get_center()
			frame.add_child(collider)
	if cargo_rigged:
		_install_anchor(frame)


func uses_inclined_deck() -> bool:
	return boarded and controllable


func _rounded_flat_board(board:Rect2)->PackedVector2Array:
	# Los 22 px de la esquina inferior forman una normal oblicua
	# continua hacia la escotilla (en vez del rincón a 90 grados
	# que mantenía cuatro deslizamientos horizontales consecutivos).
	var a:=board.position
	var b:=board.end
	var cap:=minf(6.0,board.size.y*0.18)
	var bevel:=minf(24.0,board.size.y*0.64)
	return PackedVector2Array([a+Vector2(cap,0),Vector2(b.x-cap,a.y),
		Vector2(b.x,a.y+cap),Vector2(b.x,b.y-bevel),Vector2(b.x-bevel,b.y),
		Vector2(a.x+bevel,b.y),Vector2(a.x,b.y-bevel),Vector2(a.x,a.y+cap)])


func _profile_y(x: float, roof := false) -> float:
	return (ROOF_LEVEL if roof else DECK_LEVEL) - x * direction * DECK_SLOPE


func _inclined_board(index: int) -> PackedVector2Array:
	var board: Rect2 = BOARDS[index]
	var a := Vector2(board.position.x, _profile_y(board.position.x, index == 2))
	var b := Vector2(board.end.x, _profile_y(board.end.x, index == 2))
	var edge := b - a
	var normal := Vector2(-edge.y, edge.x).normalized() * board.size.y
	return PackedVector2Array([a, b, b + normal, a + normal])


func _rock_shoulder() -> PackedVector2Array:
	# Labio real de la repisa del fondo, debajo de la parte hundida del
	# casco. El canal principal (y=166) pasa por debajo con 13 px
	# adicionales a la cápsula vertical completa de Diego (98 px).
	var outer_x := -251.0 * direction
	var inner_x := -195.0 * direction
	return PackedVector2Array([
		Vector2(outer_x, _profile_y(outer_x) + 34.0),
		Vector2(inner_x, _profile_y(inner_x) + 34.0),
		Vector2(-178.0 * direction, 42.0), Vector2(-190.0 * direction, 52.0),
		Vector2(-248.0 * direction, 55.0), Vector2(-264.0 * direction, 49.0)])


func _install_rear_foundation(shoulder: PackedVector2Array) -> void:
	# La roca sólida es el labio de un estrato que llega al lecho en
	# un plano posterior. No hay un pilar nuevo en el corredor físico.
	var stage := get_parent() as CoralStage
	if stage == null:
		return
	var water := stage.water_at(position.x)
	if water == null:
		return
	var left := INF
	var right := -INF
	for point in shoulder:
		left = minf(left, point.x)
		right = maxf(right, point.x)
	var left_x := to_global(Vector2(lerpf(left, right, 0.17), 0)).x
	var right_x := to_global(Vector2(lerpf(left, right, 0.83), 0)).x
	var floor_left := to_local(Vector2(left_x, water.floor_y_at(left_x))).y
	var floor_right := to_local(Vector2(right_x, water.floor_y_at(right_x))).y
	# La oclusión de contacto cae debajo del labio y los pies se
	# entierran en el suelo real. Color mate y apertura del arco hacen
	# legible que Diego puede cruzar por delante, sin colisión oculta.
	var support := REAR_RELIEF.make_support(shoulder, floor_left, floor_right, &"rear_arch", 2)
	support.name = "WreckRearFoundation"
	support.z_index = -2 # plano final −5, detrás del casco (−3), sobre mar (−7)
	support.set_meta(&"wreck_floor_contacts", Vector2(floor_left, floor_right))
	add_child(support)


func _add_relief_polygon(frame: StaticBody2D, points: PackedVector2Array, collider_name: String) -> void:
	var shape := ConvexPolygonShape2D.new()
	shape.points = points
	var collider := CollisionShape2D.new()
	collider.name = collider_name
	collider.shape = shape
	frame.add_child(collider)
	_relief_profiles.append(points)


func _inside_relief(at: Vector2) -> bool:
	for points in _relief_profiles:
		if Geometry2D.is_point_in_polygon(at, points):
			return true
	return false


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
		if not _relief_profiles.is_empty() and (_inside_relief(at - offset) or _inside_relief(tail - offset)):
			continue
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
		# Casco de ensayo: los palos rematan dentro de la madera. El
		# naufragio abierto queda en un plano mate, atravesable.
		_draw_rib(RIBS[0], -198.0, 19.0, Color("718f78"))
		_draw_rib(RIBS[1], -185.0, 56.0, Color("89987e"))
		draw_texture_rect(TIMBER, Rect2(-238.0, -207.0, 476.0, 94.0), false, Color("879f85"))
		draw_texture_rect(ANCHOR, Rect2(161.0, -205.0, 78.0, 159.0), false, Color("729a91"))
		return
	if uses_inclined_deck():
		_draw_inclined_wreck()
		return
	# Costillas del fondo. La silueta curva acaba en las dos tablas
	# sólidas; nunca tapa la abertura lateral ni la escotilla transitables.
	var beam_tint := Color("928f66") if not pulsed else Color("8295a1")
	for i in RIBS.size():
		var rib := RIBS[i]
		var side := -1.0 if i == 0 else 1.0
		_draw_rib(rib, -279.0, -46.0, beam_tint)
		var lower := Vector2(side * 230.0, -78.0)
		_grained_beam(lower, lower + Vector2(side * 21.0, -44.0), 22.0, beam_tint)
	if not cargo_rigged:
		draw_texture_rect(NET, Rect2(120.0, -261.0, 76.0, 182.0), false, Color("7a9389"))
	var size := TIMBER.get_size()
	var hull_tint := Color("bbb187") if not pulsed else Color("8ba3ab")
	if v9_rounded_boards:
		# Fragmento posterior proporcional, termina antes del nuevo
		# bisel de la cara sólida; no dibuja madera fantasma en el hueco.
		for side in 2:
			var points:=_relief_profiles[side]
			_draw_hull_fragment(points[0],points[1],side)
	else:
		draw_texture_rect_region(TIMBER, Rect2(-253.0, -147.0, 179.0, 114.0),
			Rect2(0, 0, size.x * 0.41, size.y), hull_tint)
		draw_texture_rect_region(TIMBER, Rect2(74.0, -147.0, 179.0, 114.0),
			Rect2(size.x * 0.59, 0, size.x * 0.41, size.y), hull_tint)
	_draw_board(BOARDS[2], stage_color)
	if cargo_rigged:
		_draw_rigged_anchor()
		_draw_cargo()
	else:
		draw_texture_rect(ANCHOR, Rect2(181.0, -123.0, 79.0, 194.0), false, Color("86988e"))
	if controllable:
		_draw_hatch_crank()
	for side in 2:
		var board := BOARDS[side]
		_draw_board(board, stage_color.darkened(0.08))
		var edge := board.end.x if side == 0 else board.position.x
		var inward := -1.0 if side == 0 else 1.0
		if v9_rounded_boards:
			var bevel:=minf(24.0,board.size.y*0.64)
			draw_polyline(PackedVector2Array([Vector2(edge+inward*2.0,board.position.y+7.0),
				Vector2(edge+inward*2.0,board.end.y-bevel-1.0),Vector2(edge+inward*(bevel+1.0),board.end.y-2.0)]),
				Color("9aab93"),2.8,true)
		else:
			draw_line(Vector2(edge + inward * 2.0, -69.0), Vector2(edge + inward * 2.0, -43.0),
				Color("9aab93"), 2.8, true)
		# A small safety ring and frayed line frame the broken decking.
		var eye := Vector2(edge + inward * 13.0, -81.0)
		draw_arc(eye, 6.0, PI * 0.18, PI * 1.88, 13, Color("b0a380"), 2.5, true)
		draw_line(eye + Vector2(inward * 4.0, 4), eye + Vector2(inward * 19.0, 17.0),
			Color("677c6b"), 2.3, true)
		_wood_chip(Vector2(edge + inward * 43.0, -99.0), inward)
		_wood_chip(Vector2(edge + inward * 8.0, -59.0), inward)


func _draw_inclined_wreck() -> void:
	if _relief_profiles.size() != 4:
		return
	# Casco partido sobre la repisa del fondo, con dos fragmentos
	# fotométricamente subordinados a los tablones sólidos y el borde
	# brillante de contacto. No escalar una barca entera sobre la rampa.
	_draw_rock_shoulder(_relief_profiles[3])
	for rib in RIBS:
		var upper_x: float = rib * 0.72
		var lower_x: float = rib * 0.86
		var upper := Vector2(upper_x, _profile_y(upper_x, true) + 19.0)
		var knee := Vector2(rib, lerpf(upper.y, _profile_y(lower_x) + 14.0, 0.68))
		var lower := Vector2(lower_x, _profile_y(lower_x) + 14.0)
		_draw_hollow_rib(upper, knee, lower)
	for side in 2:
		var points := _relief_profiles[side]
		_draw_hull_fragment(points[0], points[1], side)
	# Tablas, techo y roca son las cuatro mismas mallas de colisión.
	_draw_solid_board(_relief_profiles[2], stage_color.darkened(0.13))
	if cargo_rigged:
		_draw_rigged_anchor()
		_draw_cargo()
	else:
		# Ancla de aparejo de fondo, sujeta al techo y no presentada como
		# otra pared invisible. Tamaño isotrópico del raster original.
		var eye := Vector2(219.0 * direction, -98.0)
		var pin := Vector2(182.0 * direction, _profile_y(182.0 * direction, true) + 33.0)
		_draw_rope(PackedVector2Array([pin, Vector2(242.0 * direction, -172.0), eye]), Color("777762"), 4.8)
		var width := 62.0
		draw_texture_rect(ANCHOR, Rect2(eye - Vector2(width * 0.5, 6), Vector2(width, width * ANCHOR.get_height() / ANCHOR.get_width())), false, Color("879b8bac"))
	_draw_hatch_crank()
	for side in 2:
		var points := _relief_profiles[side]
		_draw_solid_board(points, stage_color)
		var inward := -1.0 if side == 0 else 1.0
		var edge := points[1] if side == 0 else points[0]
		var along := (points[1] - points[0]).normalized()
		var normal := Vector2(-along.y, along.x)
		# Borde real de la escotilla: el perno y su cuerda rota quedan
		# dentro del material, no se dibuja un puente sobre su hueco.
		var eye := edge + along * inward * 15.0 + normal * 10.0
		MATERIAL.rivet(self, eye, 5.2, Color("b9a875"))
		_draw_rope(PackedVector2Array([eye, eye + along * inward * 11.0 + normal * 7.0,
			eye + along * inward * 25.0 + normal * 14.0]), Color("ba9e72"), 3.2)


func _draw_grain_rect(length: float, thickness: float, tint: Color) -> void:
	# Recorte opaco de auténtica madera. Misma escala en X e Y: piezas
	# largas repiten recortes del tablón, nunca estiran el casco original.
	var factor := thickness / GRAIN_CROP.size.y
	var cursor := 0.0
	while cursor < length - 0.01:
		var width := minf(length - cursor, GRAIN_CROP.size.x * factor)
		var crop_width := width / factor
		var crop := Rect2(GRAIN_CROP.position + Vector2((GRAIN_CROP.size.x - crop_width) * 0.5, 0),
			Vector2(crop_width, GRAIN_CROP.size.y))
		draw_texture_rect_region(TIMBER, Rect2(cursor, 0, width, thickness), crop, tint)
		cursor += width


func _draw_solid_board(points: PackedVector2Array, tint: Color) -> void:
	var a := points[0]
	var along := points[1] - a
	var length := along.length()
	var thickness := (points[3] - a).length()
	draw_colored_polygon(points, Color("5d4c37"))
	draw_set_transform(a, along.angle())
	_draw_grain_rect(length, thickness, tint)
	draw_line(Vector2(1.5, 1.5), Vector2(length - 1.5, 1.5), Color("ddc18d"), 2.8, true)
	draw_line(Vector2(1.5, thickness - 1.4), Vector2(length - 1.5, thickness - 1.4), Color("443d32"), 2.6, true)
	for x in [14.0, length - 14.0]:
		MATERIAL.rivet(self, Vector2(x, 10.0), 3.7, Color("bfab80"))
	draw_set_transform(Vector2.ZERO)


func _draw_hull_fragment(a: Vector2, b: Vector2, side: int) -> void:
	var size := TIMBER.get_size()
	var crop := Rect2(size.x * 0.59 if side == 1 else 0.0, 0, size.x * 0.41, size.y)
	var span := (b - a).length()
	var raster_scale := span / crop.size.x
	var height := crop.size.y * raster_scale
	draw_set_transform(a, (b - a).angle())
	draw_texture_rect_region(TIMBER, Rect2(0, -height * 0.72, span, height), crop, Color("9d9882a9"))
	draw_set_transform(Vector2.ZERO)


func _draw_hollow_rib(upper: Vector2, knee: Vector2, lower: Vector2) -> void:
	for line in [[upper,knee],[knee,lower]]:
		var a: Vector2 = line[0]
		var span: Vector2 = line[1] - a
		var normal := Vector2(-span.y, span.x).normalized()
		draw_set_transform(a - normal * 9.0, span.angle())
		_draw_grain_rect(span.length(), 18.0, Color("8d9280b5"))
		draw_set_transform(Vector2.ZERO)


func _draw_rock_shoulder(points: PackedVector2Array) -> void:
	var bounds := Rect2(points[0], Vector2.ZERO)
	for point in points:
		bounds = bounds.expand(point)
	var source := Rect2(295, 89, 408, 155)
	var raster_scale := minf(source.size.x / bounds.size.x, source.size.y / bounds.size.y)
	var uv := PackedVector2Array()
	var colors := PackedColorArray()
	for point in points:
		uv.append((source.position + (point - bounds.position) * raster_scale) / ROCK.get_size())
		colors.append(Color("b5c5a5").lerp(Color("6a847d"), (point.y - bounds.position.y) / bounds.size.y))
	draw_colored_polygon(points, Color("52665b"))
	draw_polygon(points, colors, uv, ROCK)


func _draw_rigged_anchor() -> void:
	# La parte mate del extremo es óxido y barro. Los travesaños
	# visibles ocupan las cotas reales de la caña y las uñas.
	var eye := Vector2(direction * 219.0, -51.0 - CARGO_ANCHOR_RISE)
	var pin := Vector2(direction * 195.0, -271.0)
	if uses_inclined_deck():
		pin.y = _profile_y(pin.x, true) + 33.0
	_draw_rope(PackedVector2Array([pin, Vector2(direction * 243.0, -180.0),
		Vector2(direction * 248.0, -135.0), eye]), Color("716954"), 6.4)
	var bounds := Rect2(direction * 219.0 - 31.0, eye.y - 7.0, 62.0, 123.0)
	var crop := Rect2(Vector2(0.0, ANCHOR.get_height() * 0.303), Vector2(ANCHOR.get_width(), ANCHOR.get_height() * 0.696))
	draw_texture_rect_region(ANCHOR, bounds, crop, Color("bec3a7"))
	draw_arc(eye, 6.2, 0, TAU, 15, Color("9ea894"), 2.4, true)


func _draw_cargo() -> void:
	var center := cargo_center()
	var bottom := center.y + _cargo_height() * 0.5
	var top := center + Vector2(0, -_cargo_height() * 0.5)
	var rail := Vector2(180.0 * direction, -278.0)
	if uses_inclined_deck():
		rail.y = _profile_y(rail.x, true) + 33.0
	var tackle := rail + Vector2(0.0, 12.0)
	_draw_rope(PackedVector2Array([rail + Vector2(-26 * direction, -13), rail, tackle,
		top + Vector2(-9.0, 1.0)]), Color("b69a73"), 6.2)
	_draw_rope(PackedVector2Array([tackle, top + Vector2(9.0, 1.0)]), Color("b69a73"), 5.5)
	MATERIAL.rivet(self, tackle, 11.0, Color("6b5b40"))
	MATERIAL.prop(self, MATERIAL.WINCH, tackle, 35, Color("e4cdaf"))
	# Las redes cerradas cargan bultos. Permite distinguir el volumen
	# sólido de los aparejos del fondo; no agranda la caja física.
	var width := 32.0
	var extent := Rect2(top - Vector2(width * 0.5, 0), Vector2(width, _cargo_height()))
	var cloth := Color("a89a74").lerp(Color("877e5c"), _cargo_lift)
	var sack := PackedVector2Array([Vector2(extent.position.x + 2.0, extent.position.y + 8.0),
		Vector2(extent.end.x - 3.0, extent.position.y + 5.0), Vector2(extent.end.x - 2.0, bottom - 13.0),
		Vector2(extent.end.x - 9.0, bottom - 5.0), Vector2(extent.position.x + 3.0, bottom - 9.0)])
	MATERIAL.facet(self, sack, extent, MATERIAL.SAILCLOTH, cloth, Color("67614e"))
	draw_texture_rect(NET, extent, false, Color("e2be86"))
	var hem_y := bottom - 4.0
	draw_line(Vector2(extent.position.x, hem_y), Vector2(extent.end.x, hem_y), Color("544b36"), 6.0, true)
	draw_line(Vector2(extent.position.x + 3.0, hem_y - 1.5), Vector2(extent.end.x - 3.0, hem_y - 1.5),
		Color("c1a175"), 1.7, true)


func _draw_rope(points: PackedVector2Array, tint: Color, width: float) -> void:
	draw_polyline(points, Color("494534"), width + 1.4, true)
	draw_polyline(points, tint, width * 0.54, true)
	for i in range(1, points.size()):
		var from := points[i - 1]
		var to := points[i]
		var step := to - from
		if step.length_squared() < 8.0 * 8.0:
			continue
		var cross := step.normalized().orthogonal() * width * 0.32
		var count := mini(12, floori(step.length() / 9.0))
		for j in count:
			var at := from.lerp(to, (float(j) + 0.4) / count)
			draw_line(at - cross, at + cross + step.normalized() * 2.0, Color(tint.darkened(0.36), 0.65), 1.4, true)


func _wood_chip(at: Vector2, side: float) -> void:
	var vertices := PackedVector2Array([at, at + Vector2(17.0 * side, 4.0),
		at + Vector2(27.0 * side, 17.0), at + Vector2(2.0 * side, 18.0)])
	draw_polygon(vertices, PackedColorArray([Color("88a28b")]),
		PackedVector2Array([Vector2(0.35, 0.60), Vector2(0.54, 0.61),
			Vector2(0.66, 0.78), Vector2(0.38, 0.78)]), TIMBER)


func _draw_rib(x: float, top: float, bottom: float, tint: Color) -> void:
	var bend := lerpf(top, bottom, 0.7)
	var upper := Vector2(x * 0.72, top)
	var knee := Vector2(x, bend)
	var pier := Vector2(x * 0.86, bottom)
	_grained_beam(upper, knee, 21.0, tint)
	_grained_beam(knee, pier, 22.0, tint)
	for ratio: float in [0.24, 0.58, 0.92]:
		var bolt := upper.lerp(knee, ratio)
		draw_circle(bolt, 4.1, Color("596449"), true, -1.0, true)
		draw_circle(bolt + Vector2(-1, -1), 2.1, Color("a6a47b"), true, -1.0, true)


func _grained_beam(a: Vector2, b: Vector2, width: float, tint := Color("b4a57e")) -> void:
	var n := (b - a).normalized().orthogonal() * width * 0.5
	draw_polygon(PackedVector2Array([a - n, b - n, b + n, a + n]),
		PackedColorArray([tint, tint, tint.darkened(0.26), tint.darkened(0.32)]),
		PackedVector2Array([Vector2(0.28, 0.58), Vector2(0.72, 0.58),
			Vector2(0.72, 0.92), Vector2(0.28, 0.92)]), TIMBER)
	draw_line(a - n, b - n, Color(tint.lightened(0.25), 0.88), 2.4, true)


func _draw_board(board: Rect2, tint: Color) -> void:
	var a := board.position
	var b := Vector2(board.end.x, a.y)
	var c := board.end - Vector2(5.0, 0.0)
	var d := Vector2(a.x + 5.0, board.end.y)
	var outline := PackedVector2Array([a, b, b + Vector2(0, board.size.y * 0.59), c, d,
		a + Vector2(0, board.size.y * 0.67)])
	if v9_rounded_boards:
		outline=_rounded_flat_board(board)
	if pulsed:
		MATERIAL.facet(self, outline, board, MATERIAL.IRON, tint, Color("5e7588"))
		var margin:=9.0 if v9_rounded_boards else 4.0
		MATERIAL.slab(self, Rect2(a + Vector2(margin, 2), Vector2(board.size.x - 2*margin, 4.5)), MATERIAL.BRONZE, Color("ac9b89"))
	else:
		var uv := PackedVector2Array([Vector2(0.18, 0.57), Vector2(0.84, 0.57), Vector2(0.84, 0.8),
			Vector2(0.82, 0.93), Vector2(0.20, 0.93), Vector2(0.18, 0.8)])
		var shade := tint.darkened(0.36)
		var tones:=PackedColorArray([tint,tint,tint.darkened(0.24),shade,shade,shade])
		if v9_rounded_boards:
			uv.clear()
			tones.clear()
			for p in outline:
				var factor:Vector2=(p-board.position)/board.size
				uv.append(Vector2(lerpf(0.18,0.84,factor.x),lerpf(0.57,0.93,factor.y)))
				tones.append(tint.lerp(shade,factor.y))
		draw_polygon(outline, tones, uv, TIMBER)
		draw_line(a + Vector2(3.0, 2.0), b - Vector2(3.0, -2.0), Color("c6b182"), 2.5, true)
		draw_line(a + Vector2(6.0, 13.0), b + Vector2(-6.0, 13.0), Color(0.18, 0.19, 0.13, 0.46), 2, true)
	for x in [a.x + 14.0, b.x - 14.0]:
		MATERIAL.rivet(self, Vector2(x, a.y + 9.0), 3.8, Color("a99d70"))


func _draw_hatch_crank() -> void:
	var wheel := Vector2(WHEEL.x * direction, WHEEL.y)
	var pivot := Vector2(-63.0 * direction, -59.0)
	if uses_inclined_deck():
		pivot = Vector2(-73.0 * direction, _profile_y(-73.0 * direction) + 8.0)
	var flap := pivot + (Vector2(direction, 0.0) if hatch_routed_low else Vector2(0.25 * direction, -0.97)) * 55.0
	_grained_beam(pivot, flap, 11.0)
	draw_line(pivot, wheel, Color("8ba69f"), 3.5, true)
	draw_set_transform(wheel, _crank)
	MATERIAL.prop(self, MATERIAL.WINCH, Vector2.ZERO, 59, Color("e6e5bb"))
	draw_set_transform(Vector2.ZERO)
	MATERIAL.prop(self, MATERIAL.SHELL, wheel, 31)
