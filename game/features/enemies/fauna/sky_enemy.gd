extends "res://game/features/enemies/fauna/reactive_biome_enemy.gd"
## Enemigos de las tres aventuras de Cielo. Cazan en una isla o travesía
## real, sin invadir el aterrizaje ni fijar la maniobra antes de la salida.
## Los guardianes de vela conservan el evento ambiental de la estación.

const PATH_STEPS := 12
const MIN_LANDING_GRACE := 0.38
const DIVE_SECONDS := 0.76
const DROP_SECONDS := 0.72

var relay: ForestMovingPlatform
var crossing_warned := false
var _landing_age := 0.0
var _locked_air_path := PackedVector2Array()
var _flight_progress := 0.0
var _relay_warned_count := 0
var _visibility_cancels := 0
var _sky_span := Vector2(-INF, INF)
var _sky_altitude := Vector2(158.0, 575.0)
var _sky_flight_course: Node


func _ready() -> void:
	super._ready()
	var stage := get_parent() as ForestStage
	if stage == null:
		return
	_sky_flight_course = stage.get_node_or_null("SkyFlightCourse")
	# El límite real no es la pequeña patrulla A/B. Dejar las últimas
	# franjas del banco/travesía libres para preparar el próximo salto.
	if is_flyer() and is_instance_valid(_sky_flight_course):
		for index in _sky_flight_course.crossings.size():
			var gap: Vector2 = _sky_flight_course.crossings[index]
			if _home.x < gap.x or _home.x > gap.y:
				continue
			_sky_span = Vector2(gap.x + 194.0, gap.y - 194.0)
			# Las zonas de recuperación no son una plaza de caza. Limitar
			# el carril contiguo a este lado del mecanismo, no cruzarlo.
			var forbidden: Array[Vector2] = []
			if _sky_flight_course.soaring_lanes.has(index):
				var pivot: float = _sky_flight_course.soaring_lanes[index]
				forbidden.append(Vector2(pivot - 290.0, pivot + 290.0))
			var front: Rect2 = _sky_flight_course.fronts.get(index, Rect2())
			if front.has_area():
				forbidden.append(Vector2(front.position.x - 180.0, front.end.x + 180.0))
			var rescue: Rect2 = _sky_flight_course.rescue_sails.get(index, Rect2())
			if rescue.has_area():
				forbidden.append(Vector2(rescue.position.x - 150.0, rescue.end.x + 150.0))
			for span in forbidden:
				if _home.x <= span.x:
					_sky_span.y = minf(_sky_span.y, span.x)
				elif _home.x >= span.y:
					_sky_span.x = maxf(_sky_span.x, span.y)
			break
	else:
		for bank in stage.DEFINITION.ground_sections:
			if absf(bank.position.y - _home.y) < 2.0 and bank.position.x <= _home.x and bank.end.x >= _home.x:
				var clear_edge := 116.0 if bank.size.x >= 360.0 else maxf(52.0, _half_width + 19.0)
				var low := minf(patrol.x, bank.position.x + clear_edge)
				var high := maxf(patrol.y, bank.end.x - clear_edge)
				_sky_span = Vector2(maxf(bank.position.x + _half_width + 10.0, low),
					minf(bank.end.x - _half_width - 10.0, high))
				break
	var birds: Dictionary = stage.get_meta(&"sky_relay_birds", {})
	if birds.has(spawn_index):
		var course := stage.get_node_or_null("SkyFlightCourse")
		if course != null:
			relay = course.relays.get(birds[spawn_index]) as ForestMovingPlatform
	if is_instance_valid(relay) and relay.has_signal(&"gust_warned"):
		relay.connect(&"gust_warned", _on_relay_warning)
	reactive_domain = _reactive_body_span()


func _point_visible(point: Vector2, margin: float = 0.0) -> bool:
	# Consultar el rectángulo real del viewport, incluido espejo y formatos
	# de móvil. Fuera de cámara no existe peligro que no pudo leerse.
	if get_viewport().get_camera_2d() == null:
		return true
	return get_viewport().get_visible_rect().grow(margin).has_point(get_canvas_transform() * point)


func _source_visible() -> bool:
	return _point_visible(_source())


func _reactive_scripted() -> bool:
	return is_instance_valid(relay)


func _reactive_speed() -> float:
	match kind:
		"cometin": return 370.0
		"nubalto": return 350.0
		"giravela": return 380.0
		"trompaviento": return 305.0
		"paracaidita": return 345.0
	return super._reactive_speed()


func _reactive_body_span() -> Vector2:
	var span := super._reactive_body_span()
	return Vector2(maxf(span.x, _sky_span.x), minf(span.y, _sky_span.y))


func _reactive_air_goal(target: Vector2) -> Vector2:
	# En vuelo mantener una separación lateral/vertical real para dejar
	# dos vías de paso. Paracaidita ajusta su columna al héroe observado,
	# Cometín busca una diagonal. El origen se adapta hasta la suelta.
	var goal := position + target - global_position
	var gap := goal.x - position.x
	var spacing := 84.0 if kind == "cometin" else 14.0
	goal.x -= clampf(gap, -spacing, spacing)
	goal.y -= 74.0 if kind == "cometin" else 104.0
	var span := _reactive_body_span()
	goal.x = clampf(goal.x, span.x, span.y)
	goal.y = clampf(goal.y, _sky_altitude.x, _sky_altitude.y - 85.0)
	# No convertir la ventaja vertical de Diego en una nueva cota del
	# enemigo. La altura de adquisición limita toda la caza; aún puede
	# bajar y cruzar de lado, con una remontada limitada sólo en rearme.
	return _reactive_cap_air_goal(goal)


func _reactive_ground_goal(target: Vector2) -> float:
	var gap := target.x - global_position.x
	if kind != "trompaviento" and absf(gap) <= _reactive_spacing():
		# Saltador y vela no se retiran indefinidamente ante quien se
		# aproxima. Pueden cruzarse y rectificar tras pasar al otro lado.
		return position.x
	return super._reactive_ground_goal(target)


func _reactive_move(delta: float) -> void:
	if kind != "giravela" and kind != "nubalto" and kind != "trompaviento":
		super._reactive_move(delta)
		return
	behaviour = Behaviour.CHASE
	_reactive_face(reactive_last_seen, action == Action.TELL)
	var speed := _reactive_speed() * (1.0 if reactive_seen else 0.68)
	var accel := 980.0 if kind == "giravela" else (1480.0 if kind == "nubalto" else 1150.0)
	_reactive_ground_steer(_reactive_ground_goal(reactive_last_feet), speed, delta, accel)


func _reactive_can_prepare() -> bool:
	# El gesto continúa cuando Diego salta y cambia el rumbo. Si está
	# en aire el compromiso espera a la recepción + gracia; no cancela
	# la caza ni congela al actor durante ese salto.
	return super._reactive_can_prepare()


func _sky_attack_lane() -> bool:
	# Esta geometría se exige al iniciar y al comprometer, no durante
	# cada paso de preparación: Diego puede subir/bajar y el cuerpo
	# sigue recolocándose hasta tener un carril físicamente viable.
	if not is_flyer():
		if _landing_age < MIN_LANDING_GRACE:
			return false
		if kind == "trompaviento" and absf(_player_center().y - _source().y + 4.0) > 40.0:
			return false
	else:
		var gap := _player_center() - _source()
		if gap.y < -15.0 or gap.y > float(design.reach) + 32.0:
			return false
		if kind == "paracaidita" and absf(gap.x) > _half_width + 45.0:
			return false
	return true


func _eligible() -> bool:
	if _reactive_scripted():
		return false # único ataque: el cruce anunciado de la vela
	return _sky_attack_lane() and super._eligible()


func _follow_between_attacks() -> bool:
	return false # El seguimiento nuevo se guía por el dato percibido.


func _physics_process(delta: float) -> void:
	if is_instance_valid(player) and player.is_on_floor():
		_landing_age += delta
	else:
		_landing_age = 0.0
	if _reactive_scripted() and active and action == Action.TELL and not _source_visible():
		_visibility_cancels += 1
		_recover()
	super._physics_process(delta)


func _tick_entrance(delta: float) -> void:
	# Una nube que termina de despejarse encima de Diego sigue siendo
	# una llegada espectral hasta que el jugador salga de su silueta.
	# No patrullar para acortar esa gracia con dos pasos físicos por
	# fotograma de móvil. Mantener el aviso al atravesarla o esperar.
	if entrance_progress >= 1.0 and not entrance_ready and is_instance_valid(player) 			and (_contact.overlaps_body(player) or global_position.distance_to(player.global_position) < _half_width + 25.0):
		_animate(delta)
		return
	super._tick_entrance(delta)


func _on_relay_warning() -> void:
	if not active or not entrance_ready or not is_instance_valid(player) or not is_instance_valid(relay) \
			or player.dead or player.celebrating or action != Action.ROAM or not _source_visible() \
			or not _point_visible(_player_center()) or not _local_turn_available():
		return
	# Se dispara al comenzar a tensar la vela, no al abandonar su borde.
	# Una pasada dura menos que la espera completa: se puede dejar pasar
	# el ave, perder la primera ráfaga y probar el siguiente ciclo.
	crossing_warned = true
	_relay_warned_count += 1
	_begin_tell()


func _begin_tell() -> void:
	super._begin_tell()
	if is_flyer():
		# La cota histórica del vuelo (0,94 s) también se acorta por la
		# escala del bioma, incluida la silueta mediana. En una vela
		# empezar a cruzar antes deja más margen al despegue de 1,15 s;
		# no alterar el tiempo de tensión ni su apoyo protegido.
		duration = maxf(_combat_windup_shortened(0.94), duration)
		remaining = duration
	if _reactive_scripted() and crossing_warned:
		aimed_at = relay.global_position + Vector2(0, -75.0)
		_turn = -1.0 if aimed_at.x < global_position.x else 1.0
		_direction = _turn
	_locked_air_path.clear()


func _reactive_commit_plan() -> bool:
	if not super._reactive_commit_plan() or not _reactive_can_prepare():
		return false
	if not is_flyer():
		return true
	takeoff = global_position
	_lock_path()
	return _locked_air_path.size() >= 3


func _lock_path() -> void:
	_locked_air_path.clear()
	_locked_air_path.append(global_position)
	var previous := global_position
	var reach := minf(220.0, float(design.reach))
	var target := aimed_at - _source()
	for n in range(1, PATH_STEPS + 1):
		var u := float(n) / PATH_STEPS
		var offset := Vector2.ZERO
		if design.attack == "drop":
			offset = Vector2(0, minf(reach, 174.0) * u)
		elif design.attack == "dive":
			if is_instance_valid(relay) and crossing_warned:
				offset = Vector2(_turn * 214.0 * u, 54.0 * sin(u * PI * 0.5))
			else:
				var downward := clampf(target.y + 24.0, 36.0, minf(reach * 0.75, 130.0))
				offset = Vector2(_turn * reach * u, downward * sin(PI * u * 0.5))
		else:
			return
		var at := takeoff + offset
		if not _reactive_scripted():
			var span := _reactive_body_span()
			if at.x < span.x or at.x > span.y or at.y > _sky_altitude.y \
					or not _can_approach_sanctuary(at):
				break
		var from_transform := global_transform
		from_transform.origin = previous
		# Barrer el volumen real de alas/cuerpo contra piedras y repisas.
		if test_move(from_transform, at - previous):
			break
		_locked_air_path.append(at)
		previous = at


func _begin_strike() -> void:
	if is_flyer():
		# Guardia de vela: su objetivo es el cruce local de barlovento,
		# no la posición del jugador; fijarlo sólo al salir.
		if _reactive_scripted():
			aimed_at = relay.global_position + Vector2(0, -75.0)
			_turn = -1.0 if aimed_at.x < global_position.x else 1.0
			_direction = _turn
			takeoff = global_position
			_lock_path()
		if _locked_air_path.size() < 3 or not _source_visible() or not _point_visible(_player_center()):
			_visibility_cancels += 1
			_recover()
			return
	super._begin_strike()
	if is_flyer():
		duration = DIVE_SECONDS if design.attack == "dive" else DROP_SECONDS
		remaining = duration
		_flight_progress = 0.0


func _path_point(u: float) -> Vector2:
	if _locked_air_path.size() < 2:
		return global_position
	var t := clampf(u, 0.0, 1.0) * (_locked_air_path.size() - 1)
	var start := mini(floori(t), _locked_air_path.size() - 2)
	return _locked_air_path[start].lerp(_locked_air_path[start + 1], t - start)


func _body_strike(attack: String, u: float, delta: float) -> void:
	if not is_flyer():
		super._body_strike(attack, u, delta)
		return
	# Acelerar en vez de animar una caída de velocidad fija; sin cambiar
	# el destino ni el momento total anunciado. La barrida usa los puntos
	# realmente recorridos, aunque cambie una plataforma durante el cruce.
	var before := _source()
	_flight_progress = smoothstep(0.0, 1.0, u)
	var goal := (get_parent() as Node2D).to_local(_path_point(_flight_progress))
	_travel_air(goal, 860.0, delta)
	if not _struck and _source_visible():
		_struck = _hit_point(before, _source(), maxf(25.0, _half_width + 13.0), _source())


func _recover() -> void:
	super._recover()
	_locked_air_path.clear()
	crossing_warned = false
	if is_flyer():
		remaining = maxf(remaining, 2.10)


func reset_awareness() -> void:
	super.reset_awareness()
	_locked_air_path.clear()
	_flight_progress = 0.0
	_landing_age = 0.0
	crossing_warned = false
	_relay_warned_count = 0
	_visibility_cancels = 0


func _hit_point(from: Vector2, to: Vector2, radius: float, source: Vector2) -> bool:
	if not _point_visible(source) or not _point_visible(_player_center()):
		return false
	# La cubierta central es descanso y la elección de esperar es real.
	# Aunque suba hasta la trayectoria del ave, no se penaliza al que
	# sigue físicamente apoyado sobre el centro; los bordes sí tienen cruce.
	if is_instance_valid(relay) and relay.carries(player) 			and absf(player.global_position.x - relay.global_position.x) < 48.0:
		return false
	return super._hit_point(from, to, radius, source)


func _check_contact() -> void:
	if is_instance_valid(relay) and relay.carries(player) \
			and absf(player.global_position.x - relay.global_position.x) < 48.0:
		return
	if _source_visible() and (is_flyer() or _landing_age >= MIN_LANDING_GRACE):
		super._check_contact()


func _natural_tell() -> bool:
	return true
