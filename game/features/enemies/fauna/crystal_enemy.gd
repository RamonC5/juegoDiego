extends "res://game/features/enemies/fauna/reactive_biome_enemy.gd"
## Cristal v5: persecución por contacto visual y ataque comprometido al
## salir; la resonancia del puente sigue siendo un evento del escenario.
const PLAN := preload("res://game/features/enemies/fauna/crystal_fauna_plan.gd")
const PATH_STEPS := 16
const PULSE_STEPS := 20
const CHARGE_SECONDS := 0.72
const DIVE_SECONDS := 0.80
const ECHO_SECONDS := 0.86
const GRACE := 0.40
const SHADOW := Color("352535e6")
const INK := Color("fff0c7")
const VOLLEY_GRAVITY := 400.0
const VOLLEY_TTL := 1.06
const VOLLEY_DELAY := 0.32

var echo_bridge: RootBridge
var echo_crossings := 0
var echo_warnings := 0
var _echo_perch := Vector2.ZERO
var _echo_pending := 0.0
var _entry_grace := 0.0
var _body_path := PackedVector2Array() # posiciones globales de los pies
var _pulse_origin := Vector2.ZERO
var _pulse_contour := PackedVector2Array()
var _pulse_live := false
var _volley_origin := Vector2.ZERO
var _volley_launches: Array[Vector2] = []
var _volley_paths: Array[PackedVector2Array] = []
var _volley_emitted := 0
var _receiver_lanes: Array[Rect2] = []


func _ready() -> void:
	super._ready()
	_cache_receiver_lanes()
	if not bool(design.get("echo_crossing", false)):
		return
	_echo_perch = _home
	var stage := get_parent() as ForestStage
	if stage == null:
		return
	var index := int(stage.get_meta(PLAN.BIRD_BRIDGE, -1))
	if index >= 0 and index < stage.bridges.size():
		echo_bridge = stage.bridges[index]
		if echo_bridge.has_signal(&"resonance_pulsed"):
			echo_bridge.connect(&"resonance_pulsed", _on_resonance_pulsed)


func _echo_bird() -> bool:
	return bool(design.get("echo_crossing", false))


func flight_position(seconds: float) -> Vector2:
	if _echo_bird():
		# Una sola silueta visible antes de la placa. Espera la onda en
		# una cota estable, desplazando las alas y no todo el corredor.
		var perch := _home if _echo_perch == Vector2.ZERO else _echo_perch
		return perch + Vector2(18.0 * sin(seconds * 1.2), 8.0 * cos(seconds * 2.0))
	return super.flight_position(seconds)


func _point_visible(point: Vector2) -> bool:
	var view := get_viewport()
	return view.get_camera_2d() == null or view.get_visible_rect().has_point(get_canvas_transform() * point)


func _eligible() -> bool:
	if _echo_bird() or _entry_grace > 0.0 or not is_instance_valid(player) or not _point_visible(_source()) or not _point_visible(_player_center()):
		return false
	if not is_flyer() and not is_on_floor():
		return false
	return super._eligible()


func _follow_between_attacks() -> bool:
	# La patrulla antigua no añade un sesgo de 30px hacia Diego.
	# La persecución reactiva se ejecuta por separado.
	return false


func _reactive_scripted() -> bool:
	return _echo_bird()


func _reactive_speed() -> float:
	var speed := 0.0
	match kind:
		"geodin": speed = 305.0
		"pulsarra": speed = 248.0
		"prismaleta": speed = 320.0
		"resonajo": speed = 270.0
		"esquirlin": speed = 285.0
		_: speed = 250.0
	if design.get("crystal_size_rank") == &"mediano" or _big_tactic == &"faceta":
		speed *= 0.92
	return speed


func _reactive_can_prepare() -> bool:
	return _entry_grace <= 0.0 and not _echo_bird() and super._reactive_can_prepare()


func _reactive_observe() -> bool:
	# La recepción no se convierte en arena. Una esquirla ya lanzada
	# conserva su física: esta restricción sólo decide nuevas cazas,
	# no vuelve invulnerable a Diego al entrar en una zona.
	if is_instance_valid(player) and _receiver_protected(player.global_position):
		return false
	return super._reactive_observe()


func _cache_receiver_lanes() -> void:
	# Las recepciones son puzles de equilibrio, no arenas: los enemigos
	# ordinarios pueden acechar desde la orilla, pero no interrumpir el
	# contacto requerido ni ocupar el espacio de salto de una placa.
	var stage := get_parent() as ForestStage
	if stage != null:
		for bridge in stage.bridges:
			var width := bridge.definition.bridge_rect.size.x
			var zone := Rect2(bridge.global_position - Vector2(_half_width + 16.0, 226.0),
				Vector2(width + 2.0 * (_half_width + 16.0), 270.0))
			_receiver_lanes.append(zone)
		# La estación elevada exige completar una secuencia sobre
		# peldaños. La fauna aérea no ocupa el volumen inmediatamente
		# encima de esas repisas; el pasillo inferior sigue jugable.
		# Se deduce de los apoyos y las losas de la escena, sin X fijas.
		for station in stage.throw_targets:
			if not station.has_method("_play_note"):
				continue
			if station.global_position.y >= 555.0:
				# Dos placas contiguas requieren detenerse entre ellas.
				# Reservar su área física y margen del cuerpo/ataque,
				# no la calle de combate que conduce hasta ellas.
				var margin := _half_width + 108.0
				_receiver_lanes.append(Rect2(station.global_position - Vector2(margin, 130.0),
					Vector2(76.0 + margin * 2.0, 156.0)))
				continue
			for slab in stage.DEFINITION.raised_platforms:
				var lip := stage.to_global(slab.position)
				var gap := station.global_position - lip
				if gap.x < -slab.size.x - 100.0 or gap.x > 690.0 or gap.y > 55.0:
					continue
				var lane := Rect2(lip - Vector2(_half_width + 16.0, 155.0),
					Vector2(slab.size.x + 2.0 * (_half_width + 16.0), 180.0))
				if not _receiver_lanes.has(lane):
					_receiver_lanes.append(lane)


func _receiver_protected(at: Vector2) -> bool:
	for lane in _receiver_lanes:
		if lane.has_point(at):
			return true
	return false


func _reactive_ground_step(face: float, advance: float) -> bool:
	var next := global_position + Vector2(face * advance, 0)
	return (not _receiver_protected(next) or _receiver_protected(global_position)) and super._reactive_ground_step(face, advance)


func _reactive_air_steer(goal: Vector2, speed: float, delta: float, accel: float = 1200.0) -> void:
	if not _receiver_protected(global_position):
		var next := global_position + (goal - position).limit_length(speed * delta + 2.0)
		var inertial := global_position + velocity * delta
		if _receiver_protected(next) or _receiver_protected(inertial):
			velocity = Vector2.ZERO
			return
	super._reactive_air_steer(goal, speed, delta, accel)


func _reactive_air_goal(target: Vector2) -> Vector2:
	# La copa de ambos cuerpos cabe dentro del salto desde el apoyo
	# real: sus pies planean 55/67 px por encima del terreno, no 105/122
	# por encima de los pies de Diego que están subiendo al saltar.
	var offset := 55.0 if kind == "pulsarra" else 67.0
	var desired := super._reactive_air_goal(target)
	if kind in ["prismaleta", "pulsarra"]:
		# La altura permite pasar por debajo y concede espacio al
		# picado / onda. No huir lateralmente de Diego durante el
		# gesto como si un radio invisible los uniera.
		var gap := target.x - global_position.x
		desired.x = position.x + gap - signf(gap) * (22.0 if kind == "prismaleta" else 25.0)
	var support := PhysicsRayQueryParameters2D.create(target + Vector2(0, -2.0), target + Vector2(0, 180.0), TERRAIN_MASK)
	support.exclude = [get_rid()]
	var hit := get_world_2d().direct_space_state.intersect_ray(support)
	var support_y := float(hit.position.y) if not hit.is_empty() else maxf(target.y, global_position.y + offset)
	desired.y = clampf(position.y + support_y - global_position.y - offset, _home.y - 95.0, _home.y + 105.0)
	# No subir para esquivar el salto de Diego. El techo común sigue
	# vigente incluso cuando una plataforma elevada entra en la vista.
	if action != Action.RECOVER:
		desired.y = maxf(desired.y, position.y)
	desired = _reactive_cap_air_goal(desired)
	var next := global_position + (desired - position).limit_length(18.0)
	if _receiver_protected(next) and not _receiver_protected(global_position):
		return position
	return desired


func _tick_entrance(delta: float) -> void:
	if not _point_visible(_source()):
		return
	if entrance_progress >= 1.0 and not entrance_ready and is_instance_valid(player) and \
			(_contact.overlaps_body(player) or global_position.distance_to(player.global_position) < _half_width + 25.0):
		# Terminar de aparecer no empuja el cuerpo hacia el héroe.
		_animate(delta)
		return
	var before := entrance_ready
	super._tick_entrance(delta)
	if not before and entrance_ready:
		_entry_grace = GRACE
		_rest = maxf(_rest, GRACE)


func _on_resonance_pulsed(note: int) -> void:
	if note != 0 or not _echo_bird() or not active or not entrance_ready or not is_instance_valid(player) \
			or player.dead or player.celebrating or action != Action.ROAM:
		return
	# La onda puede volver a solicitarse: no crear vuelos acumulados
	# ni rehacer la dirección de un vuelo ya anunciado.
	_echo_pending = 0.85


func _physics_process(delta: float) -> void:
	if not active or not is_instance_valid(player):
		return
	_entry_grace = maxf(0.0, _entry_grace - delta)
	if _echo_pending > 0.0:
		_echo_pending = maxf(0.0, _echo_pending - delta)
		if action == Action.ROAM and _point_visible(_source()) and _point_visible(_player_center()) \
				and not player.dead and not player.celebrating and not _inside_sanctuary(player.global_position) \
				and _local_turn_available():
			_echo_pending = 0.0
			_begin_tell()
	if _echo_bird() and action == Action.TELL and (not _point_visible(_source()) or not _point_visible(_player_center())):
		_recover()
	super._physics_process(delta)


func _begin_tell() -> void:
	super._begin_tell()
	_body_path.clear()
	_volley_paths.clear()
	_pulse_contour.clear()
	# El eco es la única excepción de locomoción: cruce ambiental
	# de orilla a orilla. No se fabrica un carril antes de la salida.
	if _echo_bird():
		duration = maxf(_combat_windup_shortened(1.14), duration)
		remaining = duration
		echo_warnings += 1


func _reactive_commit_plan() -> bool:
	if not super._reactive_commit_plan():
		return false
	match kind:
		"geodin", "prismaleta":
			_lock_body_path()
			return _body_path.size() >= 3
		"pulsarra":
			_pulse_origin = _source()
		"resonajo":
			_plan_volley()
		"esquirlin":
			_locked_lateral_origin = _horizontal_origin()
			_locked_lateral_tip = _clip(_locked_lateral_origin,
				_locked_lateral_origin + _attack_ray(_locked_lateral_origin) * float(design.reach))
	return true


func _lock_body_path() -> void:
	_body_path = PackedVector2Array([global_position])
	var origin := global_position
	var end := origin
	if _echo_bird() and is_instance_valid(echo_bridge):
		var width := echo_bridge.definition.bridge_rect.size.x
		var towards_far := origin.x < echo_bridge.global_position.x + width * 0.5
		var x := echo_bridge.global_position.x + width * (0.78 if towards_far else 0.22)
		end = Vector2(x, maxf(origin.y, echo_bridge.global_position.y + PLAN.ANCHOR_Y))
		_turn = signf(end.x - origin.x)
		_direction = _turn
		aimed_at = end - Vector2(0, _height * 0.53)
	else:
		var reach := minf(240.0, float(design.reach))
		if is_flyer():
			var target_feet := aimed_at + Vector2(0, _height * 0.53)
			var shift := target_feet - origin
			end = origin + Vector2(clampf(shift.x + _turn * 36.0, -reach, reach),
				clampf(shift.y + 18.0, 0.0, 120.0))
		else:
			var bounds := _ground_bounds()
			var limit := minf(220.0, reach)
			var x := clampf(position.x + _turn * limit, bounds.x, bounds.y)
			end = origin + Vector2(x - position.x, 0.0)
	var previous := origin
	for i in range(1, PATH_STEPS + 1):
		var u := float(i) / PATH_STEPS
		var at := origin.lerp(end, u)
		if not _echo_bird() and is_flyer():
			at.y = origin.y + (end.y - origin.y) * sin(PI * 0.5 * u)
		elif not is_flyer():
			# Las dos patas deben poder recibir el peso; no avisar un
			# giro a través del foso o de una pared recién incorporada.
			if not _supported(at) or not _can_approach_sanctuary(at):
				break
		if not _echo_bird() and (not _reactive_target_allowed(at) or _receiver_protected(at)):
			break
		var tr := global_transform
		tr.origin = previous
		if test_move(tr, at - previous, null, 0.02, false):
			break
		_body_path.append(at)
		previous = at


func _supported(at: Vector2) -> bool:
	for side in [-1.0, 0.0, 1.0]:
		var probe := at + Vector2(side * (_half_width + 5.0), -6.0)
		var query := PhysicsRayQueryParameters2D.create(probe, probe + Vector2(0, 14), TERRAIN_MASK)
		query.exclude = [get_rid()]
		var hit := get_world_2d().direct_space_state.intersect_ray(query)
		if hit.is_empty() or Vector2(hit.normal).y > -0.75:
			return false
	return true


func _path_point(fraction: float) -> Vector2:
	if _body_path.size() < 2:
		return global_position
	var t := clampf(fraction, 0.0, 1.0) * (_body_path.size() - 1)
	var i := mini(floori(t), _body_path.size() - 2)
	return _body_path[i].lerp(_body_path[i + 1], t - i)


func _begin_strike() -> void:
	if _echo_bird():
		if not _point_visible(_source()) or not _point_visible(_player_center()) 				or _inside_sanctuary(player.global_position):
			_recover()
			return
		_lock_body_path()
	if kind in ["geodin", "prismaleta"] and _body_path.size() < 3:
		_recover()
		return
	super._begin_strike()
	# Al comprometerse, enraizar la postura del lanzador y de la pinza
	# en el punto físico desde el que salen el cristal y la articulación.
	if kind in ["resonajo", "esquirlin"]:
		velocity.x = 0.0
	if kind == "geodin":
		duration = CHARGE_SECONDS
	elif kind == "prismaleta":
		duration = ECHO_SECONDS if _echo_bird() else DIVE_SECONDS
		if _echo_bird():
			echo_crossings += 1
	elif kind == "resonajo":
		duration = 0.62
		_volley_emitted = 0
	elif kind == "pulsarra":
		_pulse_live = true
		_set_ring(0.0)
	remaining = duration


func _body_strike(attack: String, u: float, delta: float) -> void:
	if kind not in ["geodin", "prismaleta"]:
		super._body_strike(attack, u, delta)
		return
	var before := global_position
	var goal := _path_point(smoothstep(0.0, 1.0, u))
	if is_flyer():
		# La colisión vuelve a comprobarse si una losa se mueve durante
		# la maniobra. Sólo se barre el movimiento que se realizó.
		var local_goal := (get_parent() as Node2D).to_local(goal)
		if not _echo_bird():
			local_goal = _reactive_cap_air_goal(local_goal)
		_travel_air(local_goal, 650.0, delta)
	else:
		var offset := goal.x - global_position.x
		velocity.x = clampf(offset / maxf(delta, 0.001), -430.0, 430.0) if _can_step(signf(offset), absf(offset)) else 0.0
		velocity.y = minf(velocity.y + 1640.0 * delta, 900.0)
		move_and_slide()
	if not _struck:
		_struck = _swept_body_hit(before, global_position)


func _swept_body_hit(from: Vector2, to: Vector2) -> bool:
	# El cuerpo de Diego es una cápsula de 98px y el de cada adversario
	# un rectángulo. Usar sus dimensiones reales: un radio basado sólo
	# en la anchura del enemigo fallaba ante cuerpos que se separan
	# físicamente justo antes de superponerse. Tampoco agranda el golpe
	# al saltar sobre una cabeza; el sensor de pisotón conserva prioridad.
	if not is_instance_valid(player) or player.dead or player.celebrating or _entry_grace > 0.0 \
			or not _point_visible(_source()) or not _point_visible(_player_center()) \
			or not _reactive_target_allowed(player.global_position):
		return false
	var body := get_child(0) as CollisionShape2D
	var rectangle := body.shape as RectangleShape2D
	var capsule := player.body_collision.shape as CapsuleShape2D
	if rectangle == null or capsule == null:
		return false
	var size := rectangle.size
	var center := player.body_collision.global_position
	var half_segment := maxf(0.0, capsule.height * 0.5 - capsule.radius)
	var top := center.y - half_segment
	var bottom := center.y + half_segment
	var radius := capsule.radius + 1.6 # tolerancia de separación del servidor físico, no una zona nueva
	for i in 4:
		var feet := from.lerp(to, float(i) / 3.0)
		var rect := Rect2(feet + body.position - size * 0.5, size)
		if player.global_position.y <= rect.position.y + _stomp.top_tolerance and player.velocity.y >= 0.0:
			continue
		var dx := maxf(0.0, maxf(rect.position.x - center.x, center.x - rect.end.x))
		var dy := maxf(0.0, maxf(rect.position.y - bottom, top - rect.end.y))
		if dx * dx + dy * dy <= radius * radius and _clear(rect.get_center(), center):
			return player.take_damage(rect.get_center())
	return false


func _hit_point(from: Vector2, to: Vector2, radius: float, source: Vector2) -> bool:
	if not is_instance_valid(player) or _entry_grace > 0.0 or not _point_visible(source) or not _point_visible(_player_center()):
		return false
	return super._hit_point(from, to, radius, source)


func _check_contact() -> void:
	if is_instance_valid(player) and _entry_grace <= 0.0 and _point_visible(_source()) and _point_visible(_player_center()):
		super._check_contact()


func _recover() -> void:
	if _echo_bird() and action == Action.STRIKE:
		# Tras cruzar no vuelve a atravesar la recepción mientras Diego
		# intenta pisarla. Descansa en la nueva gema/lado hasta otro eco;
		# el siguiente cruce puede orientarse a la orilla contraria.
		_echo_perch = position
	super._recover()
	_body_path.clear()
	_pulse_live = false
	_pulse_contour.clear()
	_volley_paths.clear()
	_echo_pending = 0.0
	if _echo_bird():
		remaining = maxf(2.40, remaining)


func _reposition(delta: float) -> void:
	if _echo_bird():
		_travel_air(_echo_perch, 128.0, delta)
		return
	super._reposition(delta)


func reset_awareness() -> void:
	_echo_perch = _home
	super.reset_awareness()
	_body_path.clear()
	_pulse_contour.clear()
	_pulse_live = false
	_volley_paths.clear()
	_volley_launches.clear()
	_volley_emitted = 0
	_echo_pending = 0.0
	_entry_grace = 0.0
	echo_crossings = 0
	echo_warnings = 0


func _set_ring(radius: float) -> void:
	# Las crestas del anillo se detienen en la piedra real; el contorno
	# usa muestras del mismo radio que golpea por segmento despejado.
	_pulse_contour.clear()
	for i in PULSE_STEPS + 1:
		var tip := _pulse_origin + Vector2.from_angle(float(i) / PULSE_STEPS * TAU) * radius
		_pulse_contour.append(_clip(_pulse_origin, tip))


func _pulse(attack: String, u: float) -> void:
	if kind != "pulsarra":
		super._pulse(attack, u)
		return
	var radius := float(design.reach) * smoothstep(0.0, 0.76, u)
	# El reloj de la onda física sigue su curso. Si la cámara abandona
	# la fuente, se limpia la presentación una vez y no hay 21 rayos
	# ornamentales por tick para un contorno imposible de ver.
	if _point_visible(_pulse_origin):
		_set_ring(radius)
	else:
		_pulse_contour.clear()
	if not _struck and u > 0.17:
		_struck = _hit_point(_pulse_origin, _pulse_origin, radius, _pulse_origin)


func _plan_volley() -> void:
	_volley_origin = _source() + Vector2(_turn * 15.0, -4.0)
	# Ajustar desde el cuerpo y observación más reciente; no predecir
	# botones ni rectificar un objeto que ya está en el aire.
	var dx := aimed_at.x - _volley_origin.x
	var dy := aimed_at.y - _volley_origin.y
	var flat_time := clampf(absf(dx) / 265.0, 0.24, 0.68)
	var high_time := minf(0.94, flat_time + 0.26)
	_volley_launches.assign([Vector2(_turn * clampf(absf(dx) / flat_time, 105.0, 325.0),
		clampf(dy / flat_time - 0.5 * VOLLEY_GRAVITY * flat_time, -155.0, 44.0)),
		Vector2(_turn * clampf(absf(dx) / high_time, 100.0, 295.0),
		clampf(dy / high_time - 0.5 * VOLLEY_GRAVITY * high_time, -265.0, -195.0))])
	_volley_paths.clear()
	for launch in _volley_launches:
		var path := PackedVector2Array([_volley_origin])
		var previous := _volley_origin
		var next_velocity := launch
		var dt := 1.0 / float(Engine.physics_ticks_per_second)
		for tick in ceili(VOLLEY_TTL / dt):
			next_velocity.y += VOLLEY_GRAVITY * dt
			var target := previous + next_velocity * dt
			var at := _clip(previous, target)
			path.append(at)
			if not at.is_equal_approx(target):
				break
			previous = at
		_volley_paths.append(path)


func _run_strike(delta: float) -> void:
	if kind != "resonajo":
		super._run_strike(delta)
		return
	_hold(delta)
	# Dos emisiones espaciadas y desde el mismo engaste de cristal;
	# no reorientar el segundo fragmento ni calcularlo sobre Diego otra vez.
	var age := duration - remaining
	if _volley_emitted < _volley_launches.size() and (age >= VOLLEY_DELAY or _volley_emitted == 0):
		_add_projectile(_volley_origin, _volley_launches[_volley_emitted], VOLLEY_GRAVITY, VOLLEY_TTL, 9.0)
		_volley_emitted += 1


func _update_attack_drawing() -> void:
	if _pulse_live:
		var visible := _pulse_contour.size() > 2 and _point_visible(_pulse_origin)
		if visible or _attack_drawing_live:
			queue_redraw()
		_attack_drawing_live = visible
		return
	super._update_attack_drawing()


func _draw() -> void:
	super._draw()
	if active and _pulse_live and _pulse_contour.size() > 2:
		_draw_ring(_pulse_contour)


func _natural_tell() -> bool:
	# Tanto la criatura independiente como el murciélago del puente
	# anticipan con anatomía y movimiento, no con interfaz táctica.
	return true


func _draw_ring(points: PackedVector2Array) -> void:
	# Únicamente la onda ya emitida: contorno visible del daño real,
	# recortado por geometría. No simula la onda de una placa.
	if points.size() < 2:
		return
	var line := PackedVector2Array()
	for at in points:
		line.append(to_local(at))
	draw_polyline(line, SHADOW, 6.0, true)
	draw_polyline(line, INK, 3.2, true)
