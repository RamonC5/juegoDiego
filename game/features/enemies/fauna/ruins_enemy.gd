extends BiomeEnemy
## Fauna local de 3-1/2/3. Percepción, persecución y ataque son decisiones
## independientes; la criatura se lee por su cuerpo, nunca por un predictor.

const PLAN := preload("res://game/features/enemies/fauna/ruins_fauna_plan.gd")
const PATH := preload("res://game/features/enemies/fauna/ruins_attack_path.gd")
const PAINT := preload("res://game/core/components/painted_fx.gd")
const SCARAB_STRIKE := 0.84
const RECOVERY_GRACE := 0.48
const RETURN_PAUSE := 0.22
const RETURN_NOTICE := 1.28
const ROLL_DURATION := 0.80
const WAVE_DURATION := 0.72
const WAVE_HEIGHT := 17.0
const LEAP_LAUNCH := -390.0
const LEAP_GRAVITY := 1640.0
const PULSE_HEIGHT := 28.0
var _scarab := false
var _gallery_end := Vector2.ZERO
var _gallery_start := Vector2.ZERO
var _enter_grace := 0.0
var _tactic: StringName
var _leap_path := PackedVector2Array()
var _leap_tick := 0
var _pulse_origin := Vector2.ZERO
var _pulse_left := Vector2.ZERO
var _pulse_right := Vector2.ZERO
var _pulse_front_left := Vector2.ZERO
var _pulse_front_right := Vector2.ZERO
var _pulse_live := false
var _puff_origin := Vector2.ZERO
var _puff_launch := Vector2.ZERO
var _puff_gravity := 0.0
var _puff_lifetime := 0.0
var _puff_path := PackedVector2Array()
var _wave_start := Vector2.ZERO
var _wave_end := Vector2.ZERO
var _wave_front := Vector2.ZERO
var _wave_live := false
var _roll_start := Vector2.ZERO
var _roll_end := Vector2.ZERO
var _roll_origin := Vector2.ZERO
var _roll_spin := 0.0
var _roll_last_x := 0.0
var _roll_armed := false
var _roll_returning := false
var _roll_wait := 0.0
var _roll_pending := false
var _stable_landing := 0.0
const PERCEPTION_PERIOD := 0.10
const MEMORY_SECONDS := 0.95
const REACTION_SECONDS := 0.12
const SEARCH_REACH := 300.0
const PREP_RECHECK := 0.12
const LOCOMOTION_SETTLE := 0.20
const GROUND_ACCEL := 1650.0
const AIR_ACCEL := 1450.0
var ruins_seen := false
var ruins_last_seen := Vector2.ZERO # centro realmente observado, en mundo
var ruins_last_feet := Vector2.ZERO
var ruins_memory := 0.0
var ruins_perception_scans := 0
var _scan_left := 0.0
var _react_left := 0.0
var _turn_left := 0.0
var _ruins_homecoming := false
var _return_idle := 0.0
var _leap_vx := 0.0
var _scarab_blocked := false
var _roll_blocked := false
var _beam_direction := Vector2.ZERO
var _recovery_total := 0.0
var _plan_requires_view := true
var _physical_domain := Vector2(-1000000.0,1000000.0)
var _plan_valid := true
var _terminal_safe_x := INF
var _terminal_world_x := INF
var _protected_optical_spans: Array[Vector2] = []
var _tell_started_frame := -1
# Cota local física adquirida al avistar; Y aumenta hacia el suelo.
# Se conserva durante pérdida breve, preparación, golpe y recuperación.
var _ruins_air_ceiling_y := -INF



func _ready() -> void:
	_scarab = design.get("ruins_variant", &"") == &"scarab"
	_tactic = design.get("ruins_tactic", &"")
	super._ready()
	var live_stage := get_parent() as ForestStage
	if live_stage != null:
		_terminal_safe_x = live_stage.DEFINITION.goal.x - 200.0
		_terminal_world_x = live_stage.to_global(Vector2(_terminal_safe_x,0)).x
	_physical_domain = _resolve_physical_domain()
	_roll_last_x = position.x
	# Separar la práctica de la vasija anclada; mantener la plaza original.
	var stage := get_parent() as ForestStage
	if stage != null and stage.DEFINITION.level_number == 1 and spawn_index == 2 and kind == "arcilon":
		patrol.x = maxf(patrol.x, _home.x - 18.0)
	if _scarab:
		# La altura de las alas no convierte toda la silueta en daño.
		# El ojo/tórax quedan sobre el collider aunque el ala se extienda.
		_stomp.half_width = _half_width
		var stomp_shape := _stomp.get_child(0) as CollisionShape2D
		(stomp_shape.shape as RectangleShape2D).size.x = _half_width * 2.0
		_align_scarab_art()


func _visual_id() -> String:
	return "briznon" if _scarab else super._visual_id()


func _visual_spec() -> Dictionary:
	return EnemyMotionProfiles.get_profile("briznon") if _scarab else super._visual_spec()


func _align_scarab_art() -> void:
	var atlas := _visual.texture as AtlasTexture
	var torso_offset := atlas.region.size.x * _scale * 0.135
	_visual.position.x = torso_offset if _visual.flip_h else -torso_offset


func _point_visible(point: Vector2) -> bool:
	var viewport := get_viewport()
	return viewport.get_camera_2d() == null or viewport.get_visible_rect().has_point(get_canvas_transform() * point)


func _gallery_player() -> bool:
	# La entrada del nicho real se encuentra más allá de la marca. El
	# escarabajo nunca daña al resolver un reflector ni al recuperar altura.
	var x := player.global_position.x
	return x >= PLAN.GALLERY_LIMITS.x - 170.0 and x < PLAN.GALLERY_REFUGE_X


func _natural_tell() -> bool:
	return true


func _vision_reach() -> float:
	return clampf(float(design.reach) + SEARCH_REACH, 440.0, 575.0)


func _inside_sanctuary(at: Vector2) -> bool:
	if at.x >= _terminal_world_x or super._inside_sanctuary(at):
		return true
	for span in _protected_optical_spans:
		if at.x >= span.x and at.x <= span.y:
			return true
	return false


func _valid_target() -> bool:
	return is_instance_valid(player) and not player.dead and not player.celebrating \
		and not _inside_sanctuary(player.global_position) and (not _scarab or _gallery_player())


func _observe_now() -> bool:
	# La adquisición puede ser próxima o frontal, pero no se pierde un
	# avistamiento legítimo al girar el sprite, ni por distancia a casa.
	# Mientras ambos cuerpos están en cuadro y no hay piedra, conservar
	# persecución aunque el héroe se aleje del alcance inicial.
	if not _valid_target() or not entrance_ready or _enter_grace > 0.0:
		return false
	var center := _player_center()
	var gap := center - _source()
	var framed := _point_visible(_source()) and _point_visible(center)
	if ruins_memory <= 0.0:
		if not framed or absf(gap.x) > _vision_reach() or absf(gap.y) > (290.0 if is_flyer() else 200.0):
			return false
	elif not framed and (absf(gap.x) > _vision_reach() + 180.0 or absf(gap.y) > 360.0):
		# La cámara puede anticipar la carrera y sacar al perseguidor
		# cercano de pantalla. Eso no es oclusión ni visión infinita:
		# conservar el avistamiento próximo mientras el rayo sea libre.
		return false
	ruins_perception_scans += 1
	return _clear(_source(), center)


func can_see_player() -> bool:
	return entrance_ready and _observe_now()


func _remember_player() -> void:
	if not ruins_seen and ruins_memory <= 0.0:
		_react_left = REACTION_SECONDS
		if str(design.habitat) == "air":
			_ruins_air_ceiling_y = position.y
	ruins_seen = true
	ruins_last_seen = _player_center()
	ruins_last_feet = player.global_position
	ruins_memory = MEMORY_SECONDS
	_ruins_homecoming = true
	_return_idle = 0.0


func _scan(delta: float) -> void:
	ruins_memory = maxf(0.0, ruins_memory - delta)
	_react_left = maxf(0.0, _react_left - delta)
	_turn_left = maxf(0.0, _turn_left - delta)
	_scan_left -= delta
	if not _valid_target():
		ruins_memory = 0.0
		ruins_seen = false
		return
	if _scan_left > 0.00001:
		return
	_scan_left = maxf(0.0, _scan_left + PERCEPTION_PERIOD)
	if _observe_now():
		_remember_player()
	else:
		ruins_seen = false


func _eligible() -> bool:
	# Alcance de ataque, distinto del alcance de visión y de movimiento.
	if not ruins_seen or not _valid_target() or _enter_grace > 0.0 or _react_left > 0.0:
		return false
	# Solo se puede preparar/emitir un golpe que el jugador puede leer.
	if not _point_visible(_source()) or not _point_visible(_player_center()):
		return false
	if not is_flyer() and not is_on_floor():
		return false
	if _tactic == &"landing_guard" and _stable_landing < 0.35:
		return false
	var gap := ruins_last_seen - _source()
	var vertical := 295.0 if kind == "tablizo" else 130.0 if _scarab else 92.0
	return absf(gap.x) <= float(design.reach) and absf(gap.y) <= vertical


func _resolve_physical_domain() -> Vector2:
	# El dominio procede del apoyo real; no de A/B ni de la distancia a casa.
	# ForestStage ya reserva pursuit_bounds del portón antes de _ready.
	if _scarab:
		return Vector2(maxf(pursuit_bounds.x, PLAN.GALLERY_LIMITS.x), minf(pursuit_bounds.y, PLAN.GALLERY_LIMITS.y))
	var bounds := pursuit_bounds
	# Reservar la meta para cualquier actor que se haya desplazado desde
	# lejos, no solo los que la versión anterior podía alcanzar con leash.
	var attack_budget := maxf(105.0, float(design.reach))
	if _is_puff():
		attack_budget = maxf(attack_budget, 250.0)
	bounds.y = minf(bounds.y, maxf(_home.x, _terminal_safe_x - attack_budget - 50.0))
	var stage := get_parent() as ForestStage
	if stage == null:
		return Vector2(maxf(bounds.x, movement_bounds.x), minf(bounds.y, movement_bounds.y))
	if not is_flyer():
		var supports := stage.DEFINITION.raised_platforms if platform_guard else stage.DEFINITION.ground_sections
		var margin := ground_edge_margin()
		var support := Vector2(INF,-INF)
		for surface: Rect2 in supports:
			if absf(surface.position.y - _home.y) < 2.0 and _home.x >= surface.position.x and _home.x <= surface.end.x:
				support = Vector2(surface.position.x,surface.end.x)
				break
		if support.x < support.y:
			# Unir rectángulos del mismo suelo físicamente contiguos;
			# atravesar costura no equivale a salir de una patrulla. Nunca
			# suplir un vano existente (sondeo de pies en cada paso).
			var expanded := true
			while expanded:
				expanded = false
				for surface: Rect2 in supports:
					if absf(surface.position.y - _home.y) >= 2.0 or surface.position.x > support.y + 0.1 or surface.end.x < support.x - 0.1:
						continue
					var union := Vector2(minf(surface.position.x,support.x),maxf(surface.end.x,support.y))
					if union != support:
						support = union
						expanded = true
			bounds.x = maxf(bounds.x, support.x + margin)
			bounds.y = minf(bounds.y, support.y - margin)
		else:
			bounds.x = maxf(bounds.x, movement_bounds.x)
			bounds.y = minf(bounds.y, movement_bounds.y)
	# La cámara óptica es una zona protegida de autoría. La fauna exterior
	# no entra en su mecanismo; sus guardias originales mantienen apoyo.
	for room: Node2D in stage.get_meta(&"pyramid_optical_rooms", []):
		if not is_instance_valid(room):
			continue
		var constants: Dictionary = room.get_script().get_script_constant_map()
		var left := stage.to_local(room.global_position).x - _half_width
		var right := stage.to_local(room.global_position).x + float(constants.get("WIDTH", 870.0)) + _half_width
		if _home.x < left:
			bounds.y = minf(bounds.y, left)
			_protected_optical_spans.append(Vector2(room.global_position.x, room.global_position.x + float(constants.get("WIDTH",870.0))))
		elif _home.x > right:
			bounds.x = maxf(bounds.x, right)
			_protected_optical_spans.append(Vector2(room.global_position.x, room.global_position.x + float(constants.get("WIDTH",870.0))))
	# El guardia aéreo del último vano de la expedición inferior
	# tiene un estribo real de desembarco, no un supuesto camino
	# hacia el vano anterior. Sigue persiguiendo dentro del vano.
	if design.has("ruins_ferry_landing_domain"):
		var landing: Vector2 = design.ruins_ferry_landing_domain
		bounds.x = maxf(bounds.x,landing.x)
		bounds.y = minf(bounds.y,landing.y)
	# Separación de la práctica inicial respecto de la vasija anclada.
	if kind == "arcilon" and stage.DEFINITION.level_number == 1 and spawn_index == 2:
		bounds.x = maxf(bounds.x, _home.x - 18.0)
	return bounds


func _pursuit_limits() -> Vector2:
	return _physical_domain


func _pursuit_speed() -> float:
	# Diferente de patrulla: los ágiles pueden mantener carrera; la
	# columna pesada conserva personalidad sin arrastrarse al detectar.
	if _scarab:
		return 335.0
	match kind:
		"arcilon": return 300.0
		"dunizco": return 355.0
		"tablizo": return 380.0
		"pilastron": return 265.0 if _height >= 110.0 else 285.0
		"solrueda": return 365.0
	return 300.0


func _ground_bounds() -> Vector2:
	return _pursuit_limits()


func _face_toward(at: Vector2, attacking := false) -> void:
	var gap := at.x - global_position.x
	if absf(gap) <= 6.0:
		return
	var face := signf(gap)
	if attacking and _turn != face:
		_turn_left = 0.12
	_turn = face
	_direction = face


func _pursuit_target() -> Vector2:
	var target := position + ruins_last_feet - global_position
	var gap := target.x - position.x
	# Conservar distancia propia de cada estilo. El zorro/rueda presionan
	# y la vasija busca espacio para soplar; nunca empujar dentro del héroe.
	var fraction := 0.55
	if _is_puff():
		fraction = 0.65
	elif kind == "pilastron":
		fraction = 0.64
	elif kind == "tablizo":
		fraction = 0.49
	elif _scarab:
		fraction = 0.52
	var spacing := maxf(_half_width + 24.0, float(design.reach) * fraction)
	var sign_to_target := signf(gap) if absf(gap) > 5.0 else _direction
	target.x -= sign_to_target * spacing
	if ((not is_flyer() and not _is_puff()) or kind == "tablizo") and absf(gap) <= spacing:
		# Cuerpo a cuerpo y tela emisora: dejan de acercarse al llegar
		# a alcance, no retroceden a más velocidad que Diego. Así se
		# puede cruzar y pisar la tela cuando se alcanza su altura.
		target.x = position.x
	var bounds := _pursuit_limits()
	target.x = clampf(target.x, bounds.x, bounds.y)
	if _scarab:
		target.y = clampf(target.y - 60.0, 509.0, 563.0)
	elif kind == "tablizo":
		# Exponer la cabeza a un doble salto en el banco inferior real.
		# El guardia no baja sobre una recepción en curso: aguarda 0,35s
		# de apoyo fijo. El movimiento real para descender conserva el
		# barrido y las colisiones de _air_steer, no cruza dinteles.
		var guard := _tactic == &"landing_guard"
		var lower_budget := 170.0 if guard else 150.0
		if guard and _stable_landing < 0.35:
			target.y = position.y
		else:
			target.y = clampf(target.y - 90.0, _home.y - 86.0, _home.y + lower_budget)
	elif is_flyer():
		target.y = clampf(target.y - 135.0, _home.y - 86.0, _home.y + 86.0)
	else:
		target.y = position.y
	return target


func _air_steer(goal: Vector2, speed: float, delta: float, pursuing := false) -> void:
	var ceiling := _ruins_air_ceiling_y
	if str(design.habitat) == "air" and is_finite(ceiling):
		# La recuperación de Briznón restaura altura para su próximo
		# picado, independientemente de dónde salte Diego. Al perseguir
		# o preparar, la cota solo se mantiene o baja.
		if pursuing and _scarab and action == Action.RECOVER:
			goal.y = ceiling
		elif pursuing:
			ceiling = maxf(ceiling, position.y)
		goal.y = maxf(goal.y, ceiling)
	var offset := goal - position
	var desired := offset.limit_length(speed * delta) / maxf(delta, 0.001)
	# Llegada amortiguada: frente al giro de Diego se frena antes de girar.
	var accel := AIR_ACCEL if pursuing else 390.0
	desired = desired.limit_length(sqrt(maxf(0.0, offset.length()) * 2.0 * accel))
	velocity = velocity.move_toward(desired, accel * delta)
	var movement := velocity * delta
	if is_finite(ceiling) and movement.y < minf(0.0, ceiling - position.y):
		# Frenar la componente ascendente en el límite físico, no
		# corregir position después de mover ni alterar velocidad X.
		movement.y = minf(0.0, ceiling - position.y)
		velocity.y = 0.0
	var bounds := _pursuit_limits()
	if position.x < bounds.x:
		movement.x = maxf(0.0, movement.x)
	elif position.x > bounds.y:
		movement.x = minf(0.0, movement.x)
	else:
		movement.x = clampf(position.x + movement.x, bounds.x, bounds.y) - position.x
	var at := global_position + movement
	if not _can_approach_sanctuary(at):
		velocity = Vector2.ZERO
		return
	var hit := move_and_collide(movement)
	if hit != null:
		velocity = velocity.slide(hit.get_normal())


func _ground_steer(goal_x: float, speed: float, delta: float, pursuing := false) -> void:
	if str(design.movement) == "anchor":
		_advance_ground_movement(delta, 0.0)
		return
	var gap := goal_x - position.x
	var requested := 0.0
	var acceleration := GROUND_ACCEL if pursuing else 520.0
	if absf(gap) > 9.0:
		var face := signf(gap)
		var step := face * (_half_width + 10.0 + minf(absf(gap), speed * delta + 5.0))
		# Independiente del estado CHASE: no caída a otro piso de puzle.
		var foot := global_position + Vector2(step, 0)
		if is_on_floor() and PATH.floor_at(self, foot) and _can_step(face, minf(absf(gap), speed * delta)):
			requested = face * minf(speed, sqrt(absf(gap) * acceleration * 1.7))
	# Una frenada no autoriza el siguiente paso de inercia al vacío.
	if is_on_floor() and absf(velocity.x) > 0.5:
		var foot := global_position + Vector2(signf(velocity.x) * (_half_width + 10.0 + absf(velocity.x) * delta), 0)
		if not PATH.floor_at(self, foot):
			velocity.x = 0.0
	velocity.x = move_toward(velocity.x, requested, acceleration * delta)
	if not _can_step(signf(velocity.x), absf(velocity.x) * delta):
		velocity.x = 0.0
	velocity.y = minf(velocity.y + 1640.0 * delta, 900.0)
	move_and_slide()


func _pursue(delta: float, preparing := false) -> void:
	behaviour = Behaviour.CHASE
	_face_toward(ruins_last_seen, preparing)
	if _tactic == &"landing_guard" and _player_on_moving_support():
		# La losa móvil es una recepción no castigable, no un punto A/B.
		_hold(delta)
		return
	var target := _pursuit_target()
	# Durante búsqueda del último punto el cuerpo afloja, pero no vuelve
	# a casa ni gira por reloj si Diego reaparece. Durante TELL conserva
	# exactamente la misma locomoción que al perseguir.
	var speed := _pursuit_speed() * (1.0 if ruins_seen else 0.82)
	if is_flyer():
		_air_steer(target, speed, delta, true)
	else:
		_ground_steer(target.x, speed, delta, true)


func _roam(delta: float) -> void:
	if ruins_memory > 0.0:
		_pursue(delta)
		return
	if _ruins_homecoming:
		behaviour = Behaviour.RETURN
		var goal := _home if is_flyer() else Vector2(clampf(position.x, patrol.x, patrol.y), position.y)
		if is_flyer() and is_finite(_ruins_air_ceiling_y):
			goal.y = maxf(goal.y, _ruins_air_ceiling_y)
		if position.distance_to(goal) <= 10.0:
			_ruins_homecoming = false
			_ruins_air_ceiling_y = -INF
			_return_idle = 0.0
			behaviour = Behaviour.PATROL
		else:
			var before := position
			if is_flyer():
				_air_steer(goal, float(design.speed) * 0.82, delta)
			else:
				_face_toward(global_position + goal - position)
				_ground_steer(goal.x, float(design.speed) * 0.82, delta)
			_return_idle = _return_idle + delta if before.distance_to(position) < delta * 4.0 else 0.0
			if _return_idle >= 0.85:
				# Una pared, santuario o apoyo desaparecido impide retornar.
				# Abandonar la orden, sin saltar al punto original.
				_ruins_homecoming = false
				_ruins_air_ceiling_y = -INF
				_return_idle = 0.0
				behaviour = Behaviour.PATROL
				velocity.x = 0.0
			return
	behaviour = Behaviour.PATROL
	if is_flyer():
		flight_seconds += delta
		_air_steer(flight_position(flight_seconds), float(design.speed), delta)
		if absf(velocity.x) > 5.0:
			_direction = signf(velocity.x)
		return
	# Patrulla solo sin objetivo/memoria; la aproximación anterior nunca
	# se reduce a sesgar un seno ni a invertir en los puntos A/B.
	if position.x <= patrol.x + 8.0 and _direction < 0.0:
		_direction = 1.0
	elif position.x >= patrol.y - 8.0 and _direction > 0.0:
		_direction = -1.0
	var dest := patrol.y if _direction > 0.0 else patrol.x
	_ground_steer(dest, float(design.speed), delta)
	if absf(velocity.x) < 2.0 and absf(dest - position.x) > 15.0 and is_on_floor():
		# Solo invertir si hay un impedimento físico; evita oscilar por
		# aceleración inicial o una frenada de persecución.
		var probe := global_position + Vector2(_direction * (_half_width + 16.0), 0)
		if not PATH.floor_at(self, probe) or is_on_wall():
			_direction *= -1.0


func _turn_conflict(foe: BiomeEnemy) -> bool:
	var reach := float(design.reach)
	var other_reach := float(foe.design.reach)
	var other_speed := float(foe.call("_pursuit_speed")) if foe.has_method("_pursuit_speed") else float(foe.design.speed)
	# Mirar el siguiente paso de ambos cuerpos: evita un único fotograma
	# con doble preparación al entrar en un corredor común a 30 Hz.
	var buffer := (_pursuit_speed() + other_speed) / float(Engine.physics_ticks_per_second) + 6.0
	return absf(foe.global_position.y-global_position.y) < 280.0 \
		and absf(foe.global_position.x-global_position.x) < reach+other_reach+65.0+buffer


func _local_turn_available() -> bool:
	if not super._local_turn_available():
		return false
	var stage := get_parent() as ForestStage
	if stage == null:
		return true
	for other in stage.enemies:
		if not is_instance_valid(other) or other == self or not other.active or not other is BiomeEnemy:
			continue
		var foe := other as BiomeEnemy
		if not _turn_conflict(foe):
			continue
		if foe.action in [Action.TELL, Action.STRIKE]:
			return false
		for shot in foe._attacks:
			if float(shot.ttl) > 0.18 and absf(Vector2(shot.point).x - player.global_position.x) < 190.0:
				return false
	return true


func _must_yield_preparation() -> bool:
	var stage := get_parent() as ForestStage
	if stage == null:
		return false
	for other in stage.enemies:
		if not is_instance_valid(other) or other == self or not other.active or not other is BiomeEnemy:
			continue
		var foe := other as BiomeEnemy
		if not _turn_conflict(foe):
			continue
		if foe.action == Action.STRIKE:
			return true
		if foe.action == Action.TELL:
			var earlier := int(foe.get("_tell_started_frame"))
			if earlier >= 0 and (earlier < _tell_started_frame or (earlier == _tell_started_frame and foe.spawn_index < spawn_index)):
				return true
		for shot in foe._attacks:
			if float(shot.ttl)>0.18 and absf(Vector2(shot.point).x-player.global_position.x)<190.0:
				return true
	return false


func _commit_turn_available() -> bool:
	# Los perseguidores pueden llegar al mismo carril mientras preparan.
	# La primera acción realmente viable gana; no dejar dos TELL que
	# bloqueen mutuamente por compartir el mismo tiempo restante.
	var stage := get_parent() as ForestStage
	if stage == null:
		return true
	var player_x := player.global_position.x
	var reach := float(design.reach)
	for other in stage.enemies:
		if not is_instance_valid(other) or other == self or not other.active or not other is BiomeEnemy:
			continue
		var foe := other as BiomeEnemy
		var foe_reach := float(foe.design.reach)
		if absf(foe.global_position.y-global_position.y) >= 280.0 or absf(foe.global_position.x-global_position.x) > reach+foe_reach+65.0:
			continue
		if absf(player_x-foe.global_position.x) > foe_reach+65.0:
			continue
		if foe.action == Action.STRIKE:
			return false
		if foe.action == Action.TELL and foe.remaining < 0.30 and absf(player_x-foe.global_position.x) <= foe_reach:
			var earlier := int(foe.get("_tell_started_frame"))
			if earlier >= 0 and bool(foe.get("_plan_valid")) and (earlier < _tell_started_frame or (earlier == _tell_started_frame and foe.spawn_index < spawn_index)):
				return false
		for shot in foe._attacks:
			if float(shot.ttl)>0.18 and absf(Vector2(shot.point).x-player_x)<190.0:
				return false
	return true


func _tick_entrance(delta: float) -> void:
	# No iniciar el aviso tras una cornisa fuera de cámara ni insertar el
	# cuerpo sólido si el jugador acaba de cruzar la nube de polvo.
	if not _point_visible(global_position - Vector2(0, _height * 0.65)):
		return
	if entrance_progress >= 1.0 and not entrance_ready and is_instance_valid(player) 			and (_contact.overlaps_body(player) or global_position.distance_to(player.global_position) < _half_width + 25.0):
		_animate(delta)
		return
	var before := entrance_ready
	super._tick_entrance(delta)
	if not before and entrance_ready:
		_enter_grace = RECOVERY_GRACE
		_rest = maxf(_rest, RECOVERY_GRACE)


func _physics_process(delta: float) -> void:
	if not active or not is_instance_valid(player):
		return
	if absf(player.global_position.x - global_position.x) > SIMULATION_RANGE:
		if action != Action.ROAM or ruins_memory > 0.0 or not _attacks.is_empty():
			reset_awareness()
		return
	_enter_grace = maxf(0.0, _enter_grace - delta)
	if not entrance_ready:
		_tick_entrance(delta)
		return
	if _tactic == &"landing_guard":
		_stable_landing = _stable_landing + delta if player.is_on_floor() and not _player_on_moving_support() else 0.0
	clock += delta
	_rest = maxf(0.0, _rest - delta)
	remaining = maxf(0.0, remaining - delta)
	_scan(delta)
	var animated := false
	match action:
		Action.ROAM:
			_roam(delta)
			if _rest <= 0.0 and _eligible() and _local_turn_available():
				_begin_tell()
		Action.TELL:
			if not _valid_target() or (_tactic == &"landing_guard" and _player_on_moving_support()):
				_cancel_preparation()
			elif not _point_visible(_source()) or not _point_visible(_player_center()):
				# Se cancela únicamente la maniobra no legible. La caza
				# adquirida continúa fuera de encuadre si conserva LOS.
				_cancel_preparation()
				if ruins_memory > 0.0:
					_pursue(delta)
			elif _must_yield_preparation():
				# Al confluir dos perseguidores se cede el turno ofensivo,
				# NO se abandona visión ni se inmoviliza al ceder.
				_cancel_preparation()
				if ruins_memory > 0.0:
					_pursue(delta)
			elif not ruins_seen:
				# Perder visión impide un golpe nuevo. Seguir el último
				# punto por memoria, sin apuntar a través de la piedra.
				_cancel_preparation()
			else:
				aimed_at = ruins_last_seen
				if _roll_returning and signf(aimed_at.x - global_position.x) != _turn:
					# Diego ha cambiado de lado antes de que arranque:
					# abandonar el retorno fijo y preparar una nueva ida.
					_roll_returning = false
					_roll_armed = false
				_pursue(delta, true)
				if remaining <= 0.0:
					if _eligible() and _turn_left <= 0.0:
						_begin_strike()
					else:
						remaining = PREP_RECHECK
		Action.STRIKE:
			# Actualizar primero la pose del emisor (no modifica su cuerpo).
			# Los demás ataques animan después del movimiento físico.
			if kind == "tablizo":
				_animate(delta)
				animated = true
			# Una vez comprometida, la física no persigue un nuevo objetivo.
			# _hit_point exige fuente y jugador en cuadro en cada contacto.
			_run_strike(delta)
			if remaining <= 0.0:
				_recover()
		Action.RECOVER:
			_reposition(delta)
			if action == Action.RECOVER and remaining <= 0.0:
				action = Action.ROAM
				_rest = 0.24 + 0.10 * float(spawn_index % 4)
				if encounter_role != &"":
					_rest += 0.36
	_advance_projectiles(delta)
	if not animated:
		_animate(delta)
	if not _safe_from_passive_hit():
		_check_contact()
	_update_attack_drawing()


func _begin_tell() -> void:
	if _is_roll():
		_roll_returning = false
	super._begin_tell()
	_tell_started_frame = int(Engine.get_physics_frames())
	aimed_at = ruins_last_seen
	_face_toward(aimed_at)
	_turn_left = 0.0
	# Candidato privado de diagnóstico, nunca compromiso. Una recepción
	# temporalmente inviable no cancela la persecución durante el gesto.
	_plan_valid = true
	_prepare_plan()
	_plan_valid = true


func _invalidate_plan() -> void:
	_plan_valid = false


func _cancel_preparation() -> void:
	action = Action.ROAM
	remaining = 0.0
	_rest = 0.18
	_roll_pending = false
	_roll_armed = false
	_roll_returning = false
	_tell_started_frame = -1
	_trace.clear()
	_plan_valid = true
	queue_redraw()


func _prepare_plan() -> void:
	if _is_puff():
		_plan_puff()
	elif _is_wave():
		_plan_wave()
	elif _is_leap():
		_plan_leap()
	elif _is_ground_pulse():
		_plan_ground_pulse()
	elif _is_roll():
		if not _roll_returning:
			_plan_roll()
		else:
			var start := global_position
			var direction := signf(_roll_origin.x - start.x)
			var end := PATH.lane(self, start, direction, absf(_roll_origin.x - start.x), _half_width + 12.0)
			if direction != _turn or start.distance_to(end) < 42.0:
				# Cambió la posición mientras preparaba. Ataque ordinario
				# desde pies actuales, nunca un corte al punto antiguo.
				_roll_returning = false
				_plan_roll()
			else:
				_roll_start = start
				_roll_end = end
	elif _scarab:
		_gallery_start = global_position
		var x := clampf(aimed_at.x + 12.0 * _turn, PLAN.GALLERY_LIMITS.x, PLAN.GALLERY_LIMITS.y)
		var y := clampf(ruins_last_feet.y - 7.0, 509.0, 592.0)
		# Si Diego salta por encima, el escarabajo cruza rasante;
		# nunca convierte un picado en una subida teledirigida.
		_gallery_end = Vector2(x, maxf(y, _gallery_start.y))
		# Freno/abortado si para llegar habría que entrar en una pared.
		if not _clear(_source(), _gallery_end - Vector2(0, _height * 0.53)):
			_invalidate_plan()
	elif kind == "tablizo":
		_locked_lateral_origin = _horizontal_origin()
		_beam_direction = _attack_ray(_locked_lateral_origin)
		_locked_lateral_tip = _clip(_locked_lateral_origin, _locked_lateral_origin + _beam_direction * float(design.reach))


func _begin_strike() -> void:
	# Última observación legítima al soltar. Si Diego se aleja más allá
	# del alcance durante la preparación, NO volver a A/B ni lanzar
	# al vacío: conservar gesto y persecución, reintentar al alcanzarlo.
	if not _observe_now():
		ruins_seen = false
		_cancel_preparation()
		return
	_remember_player()
	aimed_at = ruins_last_seen
	_face_toward(aimed_at,true)
	if _turn_left > 0.00001 or not _eligible() or not _commit_turn_available():
		remaining = PREP_RECHECK
		return
	_plan_requires_view = true
	_plan_valid = true
	_prepare_plan()
	if not _plan_valid:
		remaining = 0.22
		return
	velocity.x = 0.0
	if is_flyer():
		velocity = Vector2.ZERO
	super._begin_strike()
	if _scarab:
		duration = SCARAB_STRIKE
		remaining = duration
		_scarab_blocked = false
	elif _is_wave():
		duration = WAVE_DURATION
		remaining = duration
		_wave_front = _wave_start
		_wave_live = true
	elif _is_leap():
		_leap_tick = 1
		velocity.y = LEAP_LAUNCH
		_leap_vx = (_leap_path[-1].x - global_position.x) * float(Engine.physics_ticks_per_second) / float(maxi(1, _leap_path.size() - 1))
	elif _is_ground_pulse():
		_pulse_front_left = _pulse_origin
		_pulse_front_right = _pulse_origin
		_pulse_live = true
	elif _is_roll():
		duration = ROLL_DURATION
		remaining = duration
		_roll_last_x = position.x
		_roll_blocked = false


func _horizontal_origin() -> Vector2:
	if kind == "tablizo" and is_instance_valid(_visual):
		var socket := _visual.throw_socket_world()
		if socket.is_finite():
			return socket
	return super._horizontal_origin()


func _run_strike(delta: float) -> void:
	if kind != "tablizo":
		super._run_strike(delta)
		return
	_hold(delta)
	var u := clampf(1.0 - remaining / duration, 0.0, 1.0)
	var from := _horizontal_origin()
	# Dirección comprometida al emitir; solo origen anatómico y corte
	# pueden variar. El haz físico pintado y la colisión son el mismo tramo.
	# El frente luminoso viaja físicamente antes de completar la longitud.
	# Así seguir la mirada hasta que dispara no vuelve inevitable el rayo.
	var extent := float(design.reach) * clampf((duration - remaining) / 0.20, 0.0, 1.0)
	var to := _clip(from, from + _beam_direction * extent)
	_trace = PackedVector2Array([to_local(from), to_local(to)])
	if not _struck and u > 0.10:
		_struck = _hit_point(from, to, 20.0, from)


func _gallery_path(u: float) -> Vector2:
	# Trayectoria curvada que nace del reposo, desciende hacia el suelo y
	# se estabiliza antes del regreso. Se compromete al despegar y no se modifica en vuelo.
	var point := _gallery_start.lerp(_gallery_end, smoothstep(0.0, 1.0, u))
	# Curva de picado: adelantar descenso con easing propio, sin el
	# antiguo seno ascendente ni una corrección sobre la trayectoria.
	point.y = lerpf(_gallery_start.y, _gallery_end.y, smoothstep(0.0, 0.82, u))
	return point


func _body_strike(attack: String, u: float, delta: float) -> void:
	if _is_leap() and attack == "leap":
		_strike_leap(delta)
		return
	if _is_roll() and attack == "charge":
		_strike_roll(u, delta)
		return
	if not _scarab:
		super._body_strike(attack, u, delta)
		return
	var before := _source()
	if not _scarab_blocked:
		var previous_u := maxf(0.0, u - delta / duration)
		var motion := _gallery_path(u) - _gallery_path(previous_u)
		if is_finite(_ruins_air_ceiling_y):
			motion.y = maxf(0.0, motion.y)
		velocity = motion / delta
		var hit := move_and_collide(motion)
		_scarab_blocked = hit != null
	else:
		velocity = Vector2.ZERO
	if not _struck:
		# La cápsula del héroe es separada por su colisión (19px).
		# La barrida debe reconocer el contacto antes de que la recuperación
		# del solape deje 50px entre centros sin daño alguno.
		var hero_shape := player.body_collision.shape as CapsuleShape2D
		var radius := _half_width + (hero_shape.radius if hero_shape != null else 19.0) + 3.0
		_struck = _hit_point(before, _source(), radius, _source())


func _hit_point(from: Vector2, to: Vector2, radius: float, source: Vector2) -> bool:
	if not _point_visible(source) or not _point_visible(_player_center()) or _enter_grace > 0.0:
		return false
	if _scarab and not _gallery_player():
		return false
	if _tactic == &"landing_guard" and _player_on_moving_support():
		return false
	return super._hit_point(from, to, radius, source)


func _check_contact() -> void:
	if _tactic == &"landing_guard" and _player_on_moving_support():
		return
	if _point_visible(_source()) and _point_visible(_player_center()) and _enter_grace <= 0.0 			and (not _scarab or _gallery_player()):
		super._check_contact()


func _animate(delta: float) -> void:
	super._animate(delta)
	if _scarab:
		_align_scarab_art()
	elif _is_roll():
		_animate_roll(delta)


func _is_puff() -> bool:
	return _tactic in [&"sand_loft", &"sand_skim"]


func _is_wave() -> bool:
	return _tactic == &"front_wave"


func _is_leap() -> bool:
	return _tactic == &"fixed_leap"


func _is_ground_pulse() -> bool:
	return _tactic == &"ground_pulse"


func _plan_leap() -> void:
	# El salto anterior se trasladaba ~116px con reach=141; conservar
	# esa distancia, no extender el cuerpo ni la embestida. El apoyo
	# final debe admitir ambos pies y la cabeza no puede tocar un techo.
	var gap := absf(aimed_at.x - global_position.x)
	var distance := clampf(gap + 22.0, 58.0, float(design.reach) * 0.88)
	_leap_path = PATH.leap(self, global_position, _turn, distance, LEAP_LAUNCH, LEAP_GRAVITY)
	if _leap_path.is_empty():
		_invalidate_plan()
		return
	for at in _leap_path:
		if _plan_requires_view and not _point_visible(at - Vector2(0,_height*.53)):
			_invalidate_plan()
			return


func _strike_leap(delta: float) -> void:
	var before := _source()
	if _leap_tick < _leap_path.size():
		# Movimiento del CharacterBody2D, con impulso y gravedad reales,
		# no una interpolación de position ni un rumbo hacia Diego.
		velocity.x = _leap_vx
		velocity.y += LEAP_GRAVITY * delta
		move_and_slide()
		_leap_tick += 1
		if is_on_wall() or is_on_ceiling():
			_leap_vx = 0.0
			_leap_tick = _leap_path.size()
	else:
		velocity.x = 0.0
		velocity.y = minf(velocity.y + LEAP_GRAVITY*delta,900.0)
		move_and_slide()
	# Sólo cuando los cuerpos realmente se cruzan: una cápsula de Diego
	# separada por su colisión no debe convertir al zorro en fantasma.
	# El sensor de pisotón conserva precedencia en caídas limpias.
	if not _struck and _contact.overlaps_body(player) and player.global_position.y > global_position.y - _stomp_height + _stomp.top_tolerance:
		var hero_shape := player.body_collision.shape as CapsuleShape2D
		var radius := _half_width + (hero_shape.radius if hero_shape != null else 19.0) + 2.0
		_struck = _hit_point(before,_source(),radius,_source())


func _plan_ground_pulse() -> void:
	var foot := global_position
	var rise := Vector2(0,PULSE_HEIGHT)
	var reach := float(design.reach)
	_pulse_origin = foot-rise
	_pulse_left = PATH.lane(self,foot,-1.0,reach,0.0)-rise
	_pulse_right = PATH.lane(self,foot,1.0,reach,0.0)-rise
	_pulse_live = false
	if _pulse_left.distance_to(_pulse_right)<48.0 or (_plan_requires_view and (not _point_visible(_pulse_left) or not _point_visible(_pulse_right))):
		_invalidate_plan()


func _is_roll() -> bool:
	return _tactic in [&"fixed_roll", &"return_roll"]


func _plan_puff() -> void:
	var skim := _tactic == &"sand_skim"
	_puff_origin = _visual.throw_socket_world()
	if not _puff_origin.is_finite():
		_puff_origin = _source() + Vector2(_turn * 15.0, -4.0)
	var dt := 1.0 / float(Engine.physics_ticks_per_second)
	var seconds := 0.60 if skim else 0.94
	_puff_gravity = 180.0 if skim else 520.0
	# La vasija escoge la potencia con el dato visto al soplar. El
	# rasante atraviesa una altura baja aunque Diego salte posteriormente.
	var aim := aimed_at
	aim.x = clampf(aim.x, _puff_origin.x - float(design.reach), _puff_origin.x + float(design.reach))
	if skim:
		aim.y = global_position.y - 36.0
	var offset := aim - _puff_origin
	_puff_launch = Vector2(offset.x / seconds, (offset.y - 0.5 * _puff_gravity * seconds * (seconds + dt)) / seconds)
	_puff_lifetime = seconds + 0.10
	_puff_path = PATH.ballistic(self, _puff_origin, _puff_launch, _puff_gravity, _puff_lifetime)
	if _puff_path.size() < 3 or not _point_visible(_puff_path[-1]):
		_invalidate_plan()


func _throw(attack: String) -> void:
	if _is_puff() and attack == "puff":
		var socket := _visual.throw_socket_world()
		if socket.is_finite() and _clear(_puff_origin, socket):
			_puff_origin = socket
		_puff_path = PATH.ballistic(self, _puff_origin, _puff_launch, _puff_gravity, _puff_lifetime)
		_add_projectile(_puff_origin, _puff_launch, _puff_gravity, _puff_lifetime, 15.0)
		return
	super._throw(attack)


func _plan_wave() -> void:
	var foot := global_position
	var floor_end := PATH.lane(self, foot, _turn, float(design.reach), 0.0)
	_wave_start = foot - Vector2(0.0, WAVE_HEIGHT)
	_wave_end = floor_end - Vector2(0.0, WAVE_HEIGHT)
	_wave_front = _wave_start
	_wave_live = false
	if foot.distance_to(floor_end) < 40.0 or (_plan_requires_view and not _point_visible(_wave_end)):
		_invalidate_plan()


func _pulse(attack: String, u: float) -> void:
	if _is_ground_pulse() and attack == "stomp":
		# Igual duración/radio y daño histórico de la onda a ambos lados;
		# solamente puede ocupar el apoyo real previamente anunciado.
		var reach := float(design.reach) * smoothstep(0.0,0.70,u)
		_pulse_front_left = _clip(_pulse_origin,_pulse_origin.move_toward(_pulse_left,reach))
		_pulse_front_right = _clip(_pulse_origin,_pulse_origin.move_toward(_pulse_right,reach))
		if not _struck and u > 0.17:
			_struck = _hit_point(_pulse_front_left,_pulse_front_right,19.0,_pulse_origin)
		_pulse_live = true
		queue_redraw()
		return
	if not _is_wave() or attack != "stomp":
		super._pulse(attack, u)
		return
	# A diferencia de la onda que rellena todo el intervalo, este frente
	# deja suelo seguro DETRÁS. La misma posición mueve el polvo raster
	# y la barrida física contra la cápsula del héroe.
	var before := _wave_front
	var next := _wave_start.lerp(_wave_end, smoothstep(0.0, 0.95, u))
	_wave_front = _clip(before, next)
	if not _struck and u > 0.05:
		_struck = _hit_point(before, _wave_front, 34.0, _wave_front)
	_wave_live = true
	queue_redraw()


func _plan_roll() -> void:
	_roll_start = global_position
	_roll_origin = _roll_start
	var distance := clampf(absf(aimed_at.x - global_position.x) + 60.0, 90.0, float(design.reach))
	_roll_end = PATH.lane(self, _roll_start, _turn, distance, _half_width + 12.0)
	_roll_returning = false
	_roll_pending = false
	_roll_armed = _tactic == &"return_roll" and _roll_start.distance_to(_roll_end) >= 100.0
	if _roll_start.distance_to(_roll_end) < 42.0 or not _point_visible(_roll_end - Vector2(0, _height * 0.53)):
		_roll_armed = false
		_invalidate_plan()


func _strike_roll(u: float, delta: float) -> void:
	var before := _source()
	var previous_u := maxf(0.0, u - delta / duration)
	var horizontal := (_roll_end.x - _roll_start.x) * (smoothstep(0.0, 1.0, u) - smoothstep(0.0, 1.0, previous_u))
	if not _roll_blocked and not is_zero_approx(horizontal) and _can_step(signf(horizontal), absf(horizontal)):
		velocity.x = clampf(horizontal / delta, -430.0, 430.0)
	else:
		velocity.x = 0.0
	velocity.y = minf(velocity.y + 1640.0 * delta, 900.0)
	move_and_slide()
	if is_on_wall():
		_roll_blocked = true
	# La cápsula se separa por contacto: reconocer sus dos radios y no
	# sólo un intervalo entre centros que ya quedaron despenetrados.
	if not _struck:
		var shape := player.body_collision.shape as CapsuleShape2D
		var radius := _half_width + (shape.radius if shape != null else 19.0) + 5.0
		_struck = _hit_point(before, _source(), radius, _source())
	var travel := position.x - _roll_last_x
	_roll_last_x = position.x
	_roll_spin += travel / maxf(_height * 0.50, 16.0)


func _recover() -> void:
	if _is_roll():
		# El retorno no nace en caso de cancelar el aviso, ni encadena
		# otro golpe sin volver a anunciarlo desde una posición parada.
		var natural_end := action == Action.STRIKE and remaining <= 0.001
		_roll_pending = natural_end and _roll_armed and not _roll_returning
		_roll_wait = RETURN_PAUSE
		if not _roll_pending:
			_roll_armed = false
			_roll_returning = false
	_wave_live = false
	_pulse_live = false
	super._recover()
	_recovery_total = remaining
	queue_redraw()


func _reposition(delta: float) -> void:
	if _is_roll() and _roll_pending:
		_hold(delta)
		_roll_wait -= delta
		if _roll_wait > 0.0:
			return
		_roll_pending = false
		var readable := ruins_seen and _valid_target() and _point_visible(_source()) and _point_visible(_player_center())
		readable = readable 			and absf(player.global_position.x - global_position.x) < float(design.reach) + 100.0 			and absf(player.global_position.y - global_position.y) < 115.0 and _local_turn_available()
		if readable and is_on_floor():
			var start := global_position
			var direction := signf(_roll_origin.x - start.x)
			var end := PATH.lane(self, start, direction, absf(_roll_origin.x - start.x), _half_width + 12.0)
			if start.distance_to(end) >= 70.0 and signf(ruins_last_seen.x - start.x) == direction and _point_visible(end - Vector2(0, _height * 0.53)):
				_roll_start = start
				_roll_end = end
				_turn = direction
				_direction = direction
				_turn_left = 0.0
				action = Action.TELL
				_tell_started_frame = int(Engine.get_physics_frames())
				duration = _combat_windup_shortened(RETURN_NOTICE)
				remaining = duration
				_roll_returning = true
				_roll_armed = false
				queue_redraw()
				return
		_roll_armed = false
	# La recuperación ofrece apertura real. Después de la pausa mínima,
	# recolocar ante Diego aún visible en vez de volver siempre a A.
	var rested := _recovery_total - remaining
	if rested < LOCOMOTION_SETTLE or (not is_flyer() and not is_on_floor()):
		_hold(delta)
	else:
		_roam(delta)


func _animate_roll(delta: float) -> void:
	# La rotación sigue la distancia recorrida, no un reloj. Girar sobre
	# el centro de la rueda mantiene el contacto inferior de la imagen
	# y nunca rota la caja de colisión ni aumenta el alcance.
	if action != Action.STRIKE:
		var travel := position.x - _roll_last_x
		_roll_last_x = position.x
		if action in [Action.ROAM, Action.TELL, Action.RECOVER] and absf(velocity.x) > 5.0 and absf(travel) < 60.0:
			_roll_spin += travel / maxf(_height * 0.50, 16.0)
		else:
			_roll_spin = lerp_angle(_roll_spin, 0.0, 1.0 - exp(-delta * 9.0))
	var angle := 0.0 if _visual.reduced_motion else _roll_spin
	var pivot := Vector2(0.0, -(_height + 5.0) * 0.5)
	_visual.rotation = angle
	_visual.position = _visual_home + pivot - pivot.rotated(angle)
	_visual.scale = Vector2.ONE * _scale


func reset_awareness() -> void:
	super.reset_awareness()
	ruins_seen = false
	ruins_memory = 0.0
	_ruins_air_ceiling_y = -INF
	ruins_last_seen = Vector2.ZERO
	ruins_last_feet = Vector2.ZERO
	ruins_perception_scans = 0
	_scan_left = 0.0
	_react_left = 0.0
	_turn_left = 0.0
	_ruins_homecoming = false
	_return_idle = 0.0
	behaviour = Behaviour.PATROL
	_puff_path.clear()
	_leap_path.clear()
	_pulse_live = false
	_wave_live = false
	_roll_armed = false
	_roll_pending = false
	_roll_returning = false
	_roll_spin = 0.0
	_roll_last_x = position.x
	_stable_landing = 0.0
	_visual.rotation = 0.0
	queue_redraw()


func _draw() -> void:
	super._draw()
	if _is_ground_pulse() and _pulse_live and action == Action.STRIKE:
		# Su ancho histórico se lee como tierra levantada, no como polen
		# coleccionable. El tramo entre ambos frentes sigue activo.
		var a := to_local(_pulse_front_left)
		var b := to_local(_pulse_front_right)
		if a.distance_to(b)>8.0:
			draw_line(a,b,Color("c8aa8866"),10.0,true)
			var count := maxi(2,ceili(a.distance_to(b)/54.0))
			for i in range(count+1):
				var at := a.lerp(b,float(i)/float(count))
				var outside := i==0 or i==count
				PAINT.stamp(self,PAINT.DUST,at,58.0 if outside else 42.0,Color.WHITE if outside else Color(0.85,0.76,0.65,0.82))
	if _is_wave() and _wave_live and action == Action.STRIKE:
		var point := to_local(_wave_front)
		# Polvo terroso del atlas de impactos, no el polen dorado (parecía
		# recompensa). El frente se centra en el alcance físico; sombra
		# de tierra inmediatamente detrás, nunca una barra de daño.
		PAINT.stamp(self, PAINT.DUST, point + Vector2(-_turn * 13.0, 7.0), 40.0, Color(0.82, 0.74, 0.63, 0.78))
		PAINT.stamp(self, PAINT.DUST, point, 66.0)



func _player_on_moving_support() -> bool:
	if not is_instance_valid(player) or not player.is_on_floor():
		return false
	for i in player.get_slide_collision_count():
		var hit := player.get_slide_collision(i)
		if hit.get_normal().y < -0.65 and hit.get_collider() is ForestMovingPlatform:
			return true
	return false
