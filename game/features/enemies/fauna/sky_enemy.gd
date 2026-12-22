extends BiomeEnemy
## Los voladores de campaña del Cielo no apuntan al aire que Diego ocupará
## en el futuro ni aparecen en su aterrizaje. El aviso y la barrida son la
## misma trayectoria geométrica; las velas anuncian el cruce al tensarse.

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


func _ready() -> void:
	super._ready()
	var stage := get_parent() as ForestStage
	if stage == null:
		return
	var birds: Dictionary = stage.get_meta(&"sky_relay_birds", {})
	if birds.has(spawn_index):
		var course := stage.get_node_or_null("SkyFlightCourse")
		if course != null:
			relay = course.relays.get(birds[spawn_index]) as ForestMovingPlatform
	if is_instance_valid(relay) and relay.has_signal(&"gust_warned"):
		relay.connect(&"gust_warned", _on_relay_warning)


func _point_visible(point: Vector2, margin: float = 0.0) -> bool:
	# Consultar el rectángulo real del viewport, incluido espejo y formatos
	# de móvil. Fuera de cámara no existe peligro que no pudo leerse.
	if get_viewport().get_camera_2d() == null:
		return true
	return get_viewport().get_visible_rect().grow(margin).has_point(get_canvas_transform() * point)


func _source_visible() -> bool:
	return _point_visible(_source())


func _eligible() -> bool:
	if not _source_visible() or not is_instance_valid(player) or not _point_visible(_player_center()):
		return false
	if is_instance_valid(relay):
		return false # su único ataque es el cruce anunciado de la vela
	if not is_flyer() and _landing_age < MIN_LANDING_GRACE:
		return false
	return super._eligible()


func _follow_between_attacks() -> bool:
	if not is_instance_valid(player) or not _source_visible() or is_instance_valid(relay):
		return false
	if not is_flyer() and _landing_age < MIN_LANDING_GRACE:
		return false
	return super._follow_between_attacks()


func _physics_process(delta: float) -> void:
	if is_instance_valid(player) and player.is_on_floor():
		_landing_age += delta
	else:
		_landing_age = 0.0
	if active and action == Action.TELL and not _source_visible():
		# Si sale por arriba o abajo de las islas, no repicar una carga
		# que solo avanzó su tiempo fuera de pantalla.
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
	if not is_flyer():
		return
	duration = maxf(0.94, duration)
	if is_instance_valid(relay) and crossing_warned:
		# El ave atraviesa la salida de barlovento fijada, nunca se vuelve
		# a orientar hacia la opción que tome el jugador sobre la cubierta.
		aimed_at = relay.global_position + Vector2(0, -75.0)
		_turn = signf(aimed_at.x - global_position.x)
		if is_zero_approx(_turn):
			_turn = -1.0
		_direction = _turn
	remaining = duration
	_lock_path()


func _lock_path() -> void:
	_locked_air_path.clear()
	_locked_air_path.append(global_position)
	var previous := global_position
	var reach := minf(220.0, float(design.reach))
	for n in range(1, PATH_STEPS + 1):
		var u := float(n) / PATH_STEPS
		var offset := Vector2.ZERO
		if design.attack == "drop":
			offset = Vector2(0, minf(reach, 174.0) * u)
		elif design.attack == "dive":
			if is_instance_valid(relay) and crossing_warned:
				# Un arco corto cruza por encima de la primera salida. No
				# barre toda la cubierta ni sigue al héroe hasta sotavento.
				offset = Vector2(_turn * 214.0 * u, 54.0 * sin(u * PI * 0.5))
			else:
				offset = Vector2(_turn * reach * u, minf(reach * 0.59, 106.0) * sin(PI * u * 0.5))
		else:
			return
		var at := takeoff + offset
		var from_transform := global_transform
		from_transform.origin = previous
		# Barrer el cuerpo rectangular completo, no un solo rayo por el
		# centro. Si hay una aguja, el aviso termina antes del impacto.
		if test_move(from_transform, at - previous):
			break
		_locked_air_path.append(at)
		previous = at


func _begin_strike() -> void:
	if is_flyer() and (_locked_air_path.size() < 3 or not _source_visible()):
		_recover()
		return
	super._begin_strike()
	if is_flyer():
		# El mismo número de segundos a 30 o 60; velocidad en px/s y no
		# muestras sincrónicas con la velocidad de render.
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
	if _source_visible() and (is_flyer() or _landing_age >= MIN_LANDING_GRACE):
		super._check_contact()


func _draw_warning(attack: String, progress: float) -> void:
	var warm := Color(WARNING, 0.66 + progress * 0.26)
	var dark := Color("352618c9")
	if is_flyer() and _locked_air_path.size() >= 2:
		# El carril aéreo se lee incluso en gris: trazo discontinuo con
		# dirección y extremo abierto. Su curva procede de la colisión.
		var line := PackedVector2Array()
		for at in _locked_air_path:
			line.append(to_local(at - Vector2(0, _height * 0.53)))
		for n in range(1, line.size()):
			if n % 2 == 0:
				continue
			draw_line(line[n - 1], line[n], dark, 6.0, true)
			draw_line(line[n - 1], line[n], warm, 2.7, true)
		var end := line[-1]
		var backward := end.direction_to(line[-2])
		var side := backward.orthogonal()
		var arrow := PackedVector2Array([end + backward * 16.0 + side * 9.0, end,
			end + backward * 16.0 - side * 9.0])
		draw_polyline(arrow, dark, 6.0, true)
		draw_polyline(arrow, warm, 2.7, true)
		return
	if attack == "gust":
		# Trompaviento apunta al carril horizontal del proyectil, y no a
		# una diana que pudiera estar sobre otra isla por la altura.
		var source := _source() + Vector2(_turn * 15.0, -4.0)
		var from := to_local(source)
		var end := to_local(_clip(source, source + Vector2(_turn * 204.0, 0)))
		draw_dashed_line(from, end, dark, 6.0, 12.0, true, true)
		draw_dashed_line(from, end, warm, 2.7, 12.0, true, true)
		return
	super._draw_warning(attack, progress)
