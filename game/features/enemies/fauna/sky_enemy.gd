extends "res://game/features/enemies/fauna/reactive_biome_enemy.gd"
## Enemigos de las tres aventuras de Cielo. Cazan en una isla o travesía
## real, sin invadir el aterrizaje ni fijar la maniobra antes de la salida.
## Los guardianes de vela conservan el evento ambiental de la estación.

const NIMBON_ART := preload("res://game/features/enemies/fauna/nimbon_art.gd")
const PATH_STEPS := 12
const MIN_LANDING_GRACE := 0.38
const DIVE_SECONDS := 0.76
const DROP_SECONDS := 0.72
# V8 no anima una curva de duración fija. El peso de la nueva variante
# sólo entra una vez comprometida; la persecución sigue siendo V5/V7.
const NIMBON_GRAVITY := 1020.0
const NIMBON_TERMINAL := 610.0
const NIMBON_MAX_DRIFT := 70.0
const NIMBON_REARM_TIME := 1.6
static var _nimbon_shadow_texture: GradientTexture2D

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
var _nimbon_landing_y := INF
var _nimbon_impacts := 0
var _nimbon_bounces := 0
var _nimbon_impact_speed := 0.0
var _nimbon_committed_velocity := Vector2.ZERO
var _nimbon_visible_tell := 0.0
var _nimbon_vulnerable_age := 0.0
var _nimbon_sprung := false
var _nimbon_bouncing := false
var _nimbon_fell := false
var _nimbon_shadow: Sprite2D
var _nimbon_hero_exception := false
var _nimbon_art_pose := 0


func is_nimbon() -> bool:
	return bool(design.get("sky_nimbon", false))


func _visual_id() -> String:
	return "nimbon" if is_nimbon() else super._visual_id()


func _sprite_texture() -> Texture2D:
	return NIMBON_ART.POSES[0] if is_nimbon() else super._sprite_texture()


func _visual_spec() -> Dictionary:
	return NIMBON_ART.profile() if is_nimbon() else super._visual_spec()


func _ready() -> void:
	super._ready()
	var stage := get_parent() as ForestStage
	if stage == null:
		return
	_sky_flight_course = stage.get_node_or_null("SkyFlightCourse")
	if is_nimbon():
		_sky_span = design.sky_nimbon_span
		_nimbon_landing_y = float(design.sky_nimbon_floor)
		# En el banco los pies son la cara de apoyo. La antigua holgura
		# de 4 px de los voladores no debe hundir este raster en roca.
		var physical_body := get_child(0) as CollisionShape2D
		var damage_body := _contact.get_child(0) as CollisionShape2D
		physical_body.position.y += 4.0
		damage_body.position.y += 4.0
		_attach_nimbon_shadow()
	# El límite real no es la pequeña patrulla A/B. Dejar las últimas
	# franjas del banco/travesía libres para preparar el próximo salto.
	if is_nimbon():
		pass # el banco de autoría certificado sustituye el carril de vuelo
	elif is_flyer() and is_instance_valid(_sky_flight_course):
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
	if is_nimbon():
		return 330.0 if design.sky_nimbon_rank == &"grande" else 350.0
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
	if is_nimbon():
		# Conserva la cota auténtica de origen: su cuerpo se desplaza
		# lateralmente sobre el apoyo y no a la altura de un salto de Diego.
		return _reactive_cap_air_goal(Vector2(position.x + target.x - global_position.x, _home.y))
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
	if is_nimbon():
		return _nimbon_body_visible() and _nimbon_point_playable(_player_center())
	# El gesto continúa cuando Diego salta y cambia el rumbo. Si está
	# en aire el compromiso espera a la recepción + gracia; no cancela
	# la caza ni congela al actor durante ese salto.
	return super._reactive_can_prepare()


func _sky_attack_lane() -> bool:
	if is_nimbon():
		var gap := _player_center() - _source()
		# El blanco debe estar en el banco/corredor de escape y más bajo.
		# Adelantar el gesto durante la caza, pero no lanzar sin acercarse.
		return gap.y > 20.0 and gap.y < 295.0 and absf(gap.x) <= _half_width + 45.0 \
			and _nimbon_has_landing()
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
	if is_nimbon() and _nimbon_fell:
		# La retirada por vacío no concede derrota ni reaparece junto a
		# Diego. Sólo un reintento o el regreso lejano a la plaza la rearma.
		if is_instance_valid(player) and absf(player.global_position.x - _home_global.x) > SIMULATION_RANGE \
				and not _point_visible(_home_global):
			reset_awareness()
		return
	if is_instance_valid(player) and player.is_on_floor():
		_landing_age += delta
	else:
		_landing_age = 0.0
	if _reactive_scripted() and active and action == Action.TELL and not _source_visible():
		_visibility_cancels += 1
		_recover()
	super._physics_process(delta)
	if is_nimbon() and active:
		_update_nimbon_shadow()
		_nimbon_release_hero_exception_when_clear()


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
	if is_nimbon():
		# La duración de ficha se acorta exactamente una vez por V6.
		_nimbon_visible_tell = 0.0
		_nimbon_sprung = false
		_nimbon_bouncing = false
		return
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


## Las dos columnas de una plaza comparten turno incluso si la cámara
## tiene ambas siluetas en cuadro. Sólo se bloquea el compromiso, no la
## persecución; al perder un turno el cuerpo continúa hacia Diego.
func _nimbon_pair_competitor() -> BiomeEnemy:
	var pair := int(design.get("sky_nimbon_pair", -1))
	if pair < 0:
		return null
	var stage := get_parent() as ForestStage
	if stage == null:
		return null
	for node in stage.enemies:
		if not is_instance_valid(node) or node == self or not node is BiomeEnemy:
			continue
		var other := node as BiomeEnemy
		if other.active and int(other.design.get("sky_nimbon_pair", -2)) == pair:
			return other
	return null


func _local_turn_available() -> bool:
	var peer := _nimbon_pair_competitor()
	if peer != null and peer.action in [Action.TELL, Action.STRIKE]:
		return false
	return super._local_turn_available()


func _reactive_conflict() -> bool:
	var peer := _nimbon_pair_competitor()
	if peer != null:
		if peer.action == Action.STRIKE:
			return true
		if peer.action == Action.TELL:
			var time := int(peer.get("_reactive_tell_frame"))
			if time < _reactive_tell_frame or (time == _reactive_tell_frame and peer.spawn_index < spawn_index):
				return true
	return super._reactive_conflict()


func _reactive_commit_plan() -> bool:
	if not super._reactive_commit_plan() or not _reactive_can_prepare():
		return false
	if is_nimbon():
		return _nimbon_visible_tell >= duration - 0.035 and _nimbon_has_landing()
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
				# La diagonal se compromete hacia la posición leída en ese
				# instante. Antes avanzaba siempre todo el alcance, incluso
				# si Diego estaba más cerca: el ave pasaba sobre su cabeza
				# antes de adquirir la altura que había anunciado.
				var forward := maxf(0.0, target.x * _turn)
				var length := clampf(forward + 26.0, 62.0, reach)
				var contact_u := clampf(forward / length, 0.18, 1.0)
				var downward := clampf(target.y / sin(PI * 0.5 * contact_u), 36.0, minf(reach * 0.85, 155.0))
				offset = Vector2(_turn * length * u, downward * sin(PI * u * 0.5))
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
	if is_nimbon():
		# Alinearse sólo en el instante de compromiso; ninguna futura
		# posición del héroe modifica este vector inicial.
		if not _nimbon_has_landing() or not _reactive_can_prepare():
			_recover()
			return
		super._begin_strike()
		var aim := aimed_at.x - global_position.x
		_nimbon_committed_velocity = Vector2(clampf(aim * 0.60, -NIMBON_MAX_DRIFT, NIMBON_MAX_DRIFT), 40.0)
		velocity = _nimbon_committed_velocity
		# Dos cuerpos cinemáticos sin masa mutua no pueden resolver un
		# aplastamiento entre sí y el suelo: eso empotraba a Diego bajo
		# la isla. El descenso conserva colisión completa contra terreno,
		# sensor de pisotón y objetos; contra Diego usa el barrido exacto
		# del collider real y su impulso normal de daño, no el empuje del motor.
		player.add_collision_exception_with(self)
		_nimbon_hero_exception = true
		duration = 1.35 # techo de seguridad; el contacto físico acaba antes
		remaining = duration
		return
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
	if is_nimbon():
		_nimbon_fall(delta)
		return
	var before := global_position
	if not is_flyer():
		# Reutilizar la física auténtica del salto/embestida sin recurrir
		# al antiguo golpe circular calculado contra el centro de Diego.
		var max_run := minf(float(design.reach), 220.0)
		if attack == "leap" and u < 0.10 and is_on_floor():
			velocity.y = -390.0
		_advance_ground_movement(delta, _turn * minf(max_run / duration, 340.0))
	else:
		# La curva fijada en el compromiso no se vuelve teledirigida.
		# Barrer sólo el desplazamiento físico que ocurrió realmente.
		_flight_progress = smoothstep(0.0, 1.0, u)
		var goal := (get_parent() as Node2D).to_local(_path_point(_flight_progress))
		_travel_air(goal, 860.0, delta)
	_sky_body_hit(before)


func _recover() -> void:
	super._recover()
	_locked_air_path.clear()
	crossing_warned = false
	if is_nimbon():
		remaining = float(design.recovery) + NIMBON_REARM_TIME
		_nimbon_vulnerable_age = 0.0
		_nimbon_visible_tell = 0.0
		return
	if is_flyer():
		remaining = maxf(remaining, 2.10)


func reset_awareness() -> void:
	if is_nimbon():
		_nimbon_release_hero_exception()
	super.reset_awareness()
	_locked_air_path.clear()
	_flight_progress = 0.0
	_landing_age = 0.0
	crossing_warned = false
	_relay_warned_count = 0
	_visibility_cancels = 0
	if is_nimbon():
		_nimbon_impacts = 0
		_nimbon_bounces = 0
		_nimbon_impact_speed = 0.0
		_nimbon_visible_tell = 0.0
		_nimbon_vulnerable_age = 0.0
		_nimbon_sprung = false
		_nimbon_bouncing = false
		_nimbon_committed_velocity = Vector2.ZERO
		if _nimbon_fell:
			_nimbon_fell = false
			show()
			_rearm_entrance()


func _hit_point(from: Vector2, to: Vector2, radius: float, source: Vector2) -> bool:
	if not _point_visible(source) or not _point_visible(_player_center()):
		return false
	# La cubierta central es descanso y la elección de esperar es real.
	# Aunque suba hasta la trayectoria del ave, no se penaliza al que
	# sigue físicamente apoyado sobre el centro; los bordes sí tienen cruce.
	if is_instance_valid(relay) and relay.carries(player) 			and absf(player.global_position.x - relay.global_position.x) < 48.0:
		return false
	if kind == "trompaviento":
		# El proyectil heredado pasa radius+14 para compensar al héroe
		# puntual. Aquí se usa el radio ilustrado del soplo y la cápsula
		# REAL de Diego (de pie o agachado), no esa compensación.
		return _sky_gust_hit(from, to, maxf(0.0, radius - 14.0), source)
	return super._hit_point(from, to, radius, source)


func _sky_capsule_spine() -> PackedVector2Array:
	var capsule := player.body_collision.shape as CapsuleShape2D
	if capsule == null:
		return PackedVector2Array([_player_center(), _player_center()])
	var spine := maxf(0.0, capsule.height * 0.5 - capsule.radius)
	var transform := player.body_collision.global_transform
	return PackedVector2Array([transform * Vector2(0, -spine), transform * Vector2(0, spine)])


func _sky_contact_allowed(source: Vector2, at: Vector2) -> bool:
	if not is_instance_valid(player) or not active or not entrance_ready or player.dead or player.celebrating:
		return false
	if not _reactive_target_allowed(player.global_position) or not _point_visible(source) \
			or not _point_visible(at) or not _point_visible(_player_center()):
		return false
	if is_instance_valid(relay) and relay.carries(player) \
			and absf(player.global_position.x - relay.global_position.x) < 48.0:
		return false # la cubierta central sigue siendo descanso legítimo.
	# Una recepción en curso no pierde la gracia de aterrizaje por el
	# cambio de hitbox. El golpe terrestre que se haya comprometido
	# antes de saltar sigue siendo esquivable por geometría física.
	if is_nimbon() and (not _nimbon_point_playable(at) or not _nimbon_point_playable(_player_center())):
		return false
	return _clear(source, at)


func _sky_body_hit(before: Vector2) -> void:
	if _struck or not is_instance_valid(player) or not _reactive_target_allowed(player.global_position) \
			or player.dead or player.celebrating:
		return
	# Si Diego llega desde arriba al borde pisable, el sensor de bota
	# conserva prioridad, como en la fauna normal. No se agranda el
	# cuerpo para convertir alas, orejas o estelas en zonas dañinas.
	var top := minf(before.y, global_position.y) - _stomp_height + _stomp.top_tolerance
	if player.global_position.y <= top:
		return
	var body := get_child(0) as CollisionShape2D
	if body == null:
		return
	var end := body.global_transform
	var start := end
	start.origin += before - global_position
	var spine := _sky_capsule_spine()
	var pair := Geometry2D.get_closest_points_between_segments(start.origin, end.origin, spine[0], spine[1])
	if not _sky_contact_allowed(_source(), pair[1]):
		return
	# Exacta forma física, no distancia al centro ni rectángulo
	# inflado por la diagonal. Primero contactos presentes, después
	# barrido entre las dos posiciones para no perder un paso 30Hz.
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = body.shape
	query.collision_mask = 2
	query.collide_with_bodies = true
	query.collide_with_areas = false
	query.transform = end
	var space := get_world_2d().direct_space_state
	var touched := space.intersect_shape(query, 4).any(func(hit: Dictionary): return hit.collider == player)
	if not touched:
		query.transform = start
		touched = space.intersect_shape(query, 4).any(func(hit: Dictionary): return hit.collider == player)
		if not touched and not start.origin.is_equal_approx(end.origin):
			query.motion = end.origin - start.origin
			var fractions := space.cast_motion(query)
			touched = fractions.size() == 2 and fractions[0] < 1.0
	if touched:
		_struck = player.take_damage(_source())


func _sky_gust_hit(from: Vector2, to: Vector2, radius: float, source: Vector2) -> bool:
	if not is_instance_valid(player) or not is_instance_valid(player.body_collision):
		return false
	var capsule := player.body_collision.shape as CapsuleShape2D
	if capsule == null:
		return false
	var spine := _sky_capsule_spine()
	var pair := Geometry2D.get_closest_points_between_segments(from, to, spine[0], spine[1])
	return pair[0].distance_to(pair[1]) <= radius + capsule.radius \
		and _sky_contact_allowed(source, pair[1]) and player.take_damage(source)


func _advance_projectiles(delta: float) -> void:
	if kind != "trompaviento":
		super._advance_projectiles(delta)
		return
	# La ráfaga puede rozar a Diego ANTES de chocar con una roca en
	# ese mismo paso físico. El flujo anterior eliminaba el proyectil
	# por la pared antes de consultar el tramo válido ya recorrido.
	# La línea sigue recortada por terreno: jamás llega al otro lado.
	for i in range(_attacks.size() - 1, -1, -1):
		var shot: Dictionary = _attacks[i]
		var start: Vector2 = shot.point
		shot.velocity.y += float(shot.gravity) * delta
		var target := start + Vector2(shot.velocity) * delta
		var end := _clip(start, target)
		shot.ttl -= delta
		if shot.ttl <= 0.0 or _sky_gust_hit(start, end, float(shot.radius), start) \
				or not end.is_equal_approx(target):
			_attacks.remove_at(i)
		else:
			shot.point = end


func _check_contact() -> void:
	if is_nimbon():
		# Su único daño es un contacto barrido de caída comprometida;
		# ni el rebote, ni la sombra, ni la recuperación son otro golpe.
		return
	if is_instance_valid(relay) and relay.carries(player) \
			and absf(player.global_position.x - relay.global_position.x) < 48.0:
		return
	if _source_visible() and (is_flyer() or _landing_age >= MIN_LANDING_GRACE):
		super._check_contact()


func _natural_tell() -> bool:
	return true


func _nimbon_body_rect() -> Rect2:
	var visible_half := _half_width + 10.0
	if is_instance_valid(_visual):
		var atlas := _visual.texture as AtlasTexture
		if atlas != null:
			visible_half = maxf(visible_half, atlas.region.size.x * _scale * 0.5 + 6.0)
	return Rect2(global_position - Vector2(visible_half, _height + 12.0),
		Vector2(2.0 * visible_half, _height + 12.0))


## Sólo la criatura cercana y ya en pantalla; el encuadre jamás persigue
## el origen de una caída futura ni muestra un detector visual.
func sky_falling_threat_rect() -> Rect2:
	if not is_nimbon() or not active or not entrance_ready or _nimbon_fell or not is_instance_valid(player):
		return Rect2()
	if absf(player.global_position.x - global_position.x) > 425.0 \
			or absf(player.global_position.y - global_position.y) > 315.0 or not _point_visible(_source(), 18.0):
		return Rect2()
	return _nimbon_body_rect() if action != Action.RECOVER else Rect2()


func _nimbon_hud_intersects(screen: Rect2) -> bool:
	var level := get_parent().get_parent()
	if level == null:
		return false
	if "_top_panel" in level:
		var panel: Control = level.get("_top_panel") as Control
		if is_instance_valid(panel) and panel.is_visible_in_tree() and panel.get_global_rect().grow(4.0).intersects(screen, true):
			return true
	# El aviso de recompensa también ocupa espacio real; no iniciar una
	# caída detrás de un panel temporal de vestuario/colección.
	if "touch" in level and is_instance_valid(level.get("touch")):
		for control: Control in level.touch.excluded_controls:
			if is_instance_valid(control) and control.is_visible_in_tree() and control.get_global_rect().grow(4.0).intersects(screen, true):
				return true
	return false


func _nimbon_point_playable(at: Vector2) -> bool:
	return _point_visible(at) and not _nimbon_hud_intersects(Rect2(get_canvas_transform() * at, Vector2.ONE))


func _nimbon_body_visible() -> bool:
	var box := _nimbon_body_rect()
	var screen := get_canvas_transform() * box
	return get_viewport().get_visible_rect().encloses(screen) and not _nimbon_hud_intersects(screen)


func _reactive_prepare_motion(delta: float) -> void:
	super._reactive_prepare_motion(delta)
	if is_nimbon():
		# Exigir que *todo* el gesto haya sido legible. Si la cámara se
		# desplaza de golpe, el motor normal cancela; no sumar tiempo oculto.
		_nimbon_visible_tell += delta if _nimbon_body_visible() and _nimbon_point_playable(_player_center()) else 0.0


func _nimbon_has_landing() -> bool:
	var span := _reactive_body_span()
	if position.x < span.x - 0.1 or position.x > span.y + 0.1:
		return false
	var down := _nimbon_landing_y - position.y
	if down < 112.0 or down > 244.0:
		return false
	# Cuerpo real, no un rayito central; zonas de llegada certificadas.
	# El desplazamiento lateral queda encerrado en el corredor físico.
	var hit := KinematicCollision2D.new()
	if not test_move(global_transform, Vector2(0, down + 16.0), hit):
		return false
	return hit.get_normal().y < -0.55 and absf(position.y + hit.get_travel().y - _nimbon_landing_y) < 14.0


func _nimbon_local_wind(delta: float) -> float:
	if not is_instance_valid(_sky_flight_course):
		return 0.0
	# En las plazas se han excluido los frentes y las velas. Si un
	# borde de tormenta cambia por autoría, no sumar viento ilimitado.
	for index: int in _sky_flight_course.fronts:
		var front: Rect2 = _sky_flight_course.fronts[index]
		if front.has_point(position) and not _sky_flight_course.wind_sheltered(index, position):
			return _sky_flight_course.front_direction(index) * _sky_flight_course.storm_strength(index) * 90.0 * delta
	return 0.0


func _nimbon_fall(delta: float) -> void:
	if player.dead or player.celebrating:
		velocity.x = 0.0
	var mass_factor := 1.05 if design.sky_nimbon_rank == &"grande" else 1.0
	velocity.y = minf(NIMBON_TERMINAL, velocity.y + NIMBON_GRAVITY * mass_factor * delta)
	velocity.x = clampf(velocity.x + _nimbon_local_wind(delta), -NIMBON_MAX_DRIFT, NIMBON_MAX_DRIFT)
	var span := _reactive_body_span()
	var dx := clampf(position.x + velocity.x * delta, span.x, span.y) - position.x
	if not is_equal_approx(dx, velocity.x * delta):
		velocity.x = 0.0
	var before := global_position
	var motion := Vector2(dx, velocity.y * delta)
	var impact := move_and_collide(motion)
	# Colisión de daño con la misma caja física que barre el terreno,
	# exclusivamente durante la caída y sin atravesar el apoyo.
	_nimbon_body_hit(before)
	if impact != null:
		if impact.get_normal().y < -0.55:
			_nimbon_impacts += 1
			_nimbon_impact_speed = velocity.y
			_nimbon_sprung = true
			_nimbon_bouncing = true
			velocity = Vector2(velocity.x * 0.23, -clampf(velocity.y * 0.27, 105.0, 170.0))
			_nimbon_bounces += 1
			_recover()
		else:
			velocity.x = 0.0
	if position.y > _nimbon_landing_y + 260.0:
		# Apoyo retirado por edición de escenario: caer fuera de la zona
		# jugable en vez de atrapar al jugador o volver por teletransporte.
		_nimbon_fell = true
		set_collision_layer_value(3, false)
		_stomp.enabled = false
		hide()
	elif action == Action.STRIKE and remaining <= 0.00001:
		# No fingir un impacto si faltó el apoyo. Continuar física hasta
		# colisionar o abandonar el límite del escenario.
		remaining = 0.12


func _nimbon_release_hero_exception() -> void:
	if _nimbon_hero_exception and is_instance_valid(player):
		player.remove_collision_exception_with(self)
	_nimbon_hero_exception = false


func _nimbon_release_hero_exception_when_clear() -> void:
	if not _nimbon_hero_exception or not is_instance_valid(player) or action == Action.STRIKE or _nimbon_bouncing:
		return
	var footprint := Rect2(player.global_position - Vector2(23.0, 98.0), Vector2(46.0, 98.0))
	if not _nimbon_body_rect().grow(8.0).intersects(footprint):
		_nimbon_release_hero_exception()


func defeat(by_throw: bool) -> void:
	if is_nimbon():
		# La derrota apaga capa 4 de forma diferida; conservar excepción
		# ese último paso evita empotrarse al pisar durante el rebote.
		_nimbon_shadow.hide()
	super.defeat(by_throw)


func _exit_tree() -> void:
	_nimbon_release_hero_exception()


func _nimbon_body_hit(before: Vector2) -> void:
	# La preparación exigió toda la silueta visible. En el contacto
	# importa lo que Diego tiene físicamente delante, aunque una punta
	# del cuerpo haya entrado en el HUD; nunca dañamos desde fuera del
	# cuadro ni si el punto de contacto está tapado por una interfaz.
	_sky_body_hit(before)


func _reactive_recovery_motion(delta: float) -> void:
	if not is_nimbon():
		super._reactive_recovery_motion(delta)
		return
	if not _nimbon_sprung:
		# Cancelación de un gesto no equivale a aterrizaje. Reposiciona
		# físicamente y nunca falsea el contador de rebotes.
		super._reactive_recovery_motion(delta)
		return
	if _nimbon_bouncing:
		velocity.y = minf(NIMBON_TERMINAL, velocity.y + NIMBON_GRAVITY * delta)
		velocity.x = move_toward(velocity.x, 0.0, 420.0 * delta)
		var motion := _reactive_cap_air_motion(velocity * delta)
		var collision := move_and_collide(motion)
		# Un solo rebote, amortiguado al contactar por segunda vez.
		if collision != null and velocity.y > 0.0 and collision.get_normal().y < -0.55:
			_nimbon_bouncing = false
			velocity = Vector2.ZERO
		return
	_nimbon_vulnerable_age += delta
	if _nimbon_vulnerable_age < float(design.recovery):
		# No cuerpo flotante ni daño duplicado: abierta a pisotón u objeto.
		velocity = Vector2.ZERO
		remaining = maxf(remaining, NIMBON_REARM_TIME)
		return
	var goal := _home if reactive_memory <= 0.0 else _reactive_air_goal(reactive_last_feet)
	# Recupera únicamente hacia la anterior cota de adquisición / salida.
	# No evadir al héroe ascendiendo sobre su salto.
	goal.y = maxf(_home.y, position.y + takeoff.y - global_position.y)
	_reactive_air_steer(goal, 225.0, delta, 900.0)
	if absf(position.y - goal.y) > 6.0 and remaining < 0.12:
		remaining = 0.12
	if absf(position.y - goal.y) <= 6.0:
		_nimbon_sprung = false


func _animate(delta: float) -> void:
	if is_nimbon():
		var pose := 0
		if action == Action.TELL:
			pose = 1 if duration - remaining >= 0.10 else 0
		elif action == Action.STRIKE:
			pose = 2
		elif action == Action.RECOVER and _nimbon_sprung:
			pose = 3 if _nimbon_bouncing or _nimbon_vulnerable_age < 0.18 else 4
			if _nimbon_vulnerable_age >= float(design.recovery):
				pose = 0
		if pose != _nimbon_art_pose:
			_nimbon_art_pose = pose
			_visual.set_authored_pose(NIMBON_ART.POSES[pose], NIMBON_ART.joints(pose))
	super._animate(delta)
	if is_nimbon() and action == Action.RECOVER and _nimbon_sprung and not _nimbon_bouncing \
			and _nimbon_vulnerable_age < float(design.recovery):
		# Feet remain on the physical bank instead of floating with the idle cycle.
		_visual.position.y = _visual_home.y
		_visual.rotation = 0.0


func _attach_nimbon_shadow() -> void:
	if _nimbon_shadow_texture == null:
		var fade := Gradient.new()
		fade.offsets = PackedFloat32Array([0.0, 0.35, 0.72, 1.0])
		fade.colors = PackedColorArray([Color(0.10, 0.14, 0.22, 0.55), Color(0.10, 0.14, 0.22, 0.38), Color(0.10, 0.14, 0.22, 0.12), Color.TRANSPARENT])
		_nimbon_shadow_texture = GradientTexture2D.new()
		_nimbon_shadow_texture.gradient = fade
		_nimbon_shadow_texture.width = 96
		_nimbon_shadow_texture.height = 24
		_nimbon_shadow_texture.fill = GradientTexture2D.FILL_RADIAL
		_nimbon_shadow_texture.fill_from = Vector2(0.5, 0.5)
		_nimbon_shadow_texture.fill_to = Vector2(1.0, 0.5)
	_nimbon_shadow = Sprite2D.new()
	_nimbon_shadow.texture = _nimbon_shadow_texture
	_nimbon_shadow.z_index = -1
	_nimbon_shadow.hide()
	add_child(_nimbon_shadow)


func _update_nimbon_shadow() -> void:
	if not is_instance_valid(_nimbon_shadow):
		return
	if not active or not entrance_ready or _nimbon_fell or not _source_visible() \
			or absf(player.global_position.x - global_position.x) > 850.0:
		_nimbon_shadow.hide()
		return
	var query := PhysicsRayQueryParameters2D.create(global_position - Vector2(0.0, 1.0), global_position + Vector2(0.0, 260.0), TERRAIN_MASK)
	query.exclude = [get_rid()]
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	if hit.is_empty() or Vector2(hit.normal).y > -0.55:
		_nimbon_shadow.hide()
		return
	var gap := maxf(0.0, Vector2(hit.position).y - global_position.y)
	_nimbon_shadow.position = to_local(Vector2(hit.position) + Vector2(0.0, 1.0))
	_nimbon_shadow.modulate.a = lerpf(0.84, 0.18, clampf(gap / 220.0, 0.0, 1.0))
	_nimbon_shadow.scale = Vector2(_half_width * 1.9 / 96.0, (11.0 + gap * 0.024) / 24.0)
	_nimbon_shadow.show()
