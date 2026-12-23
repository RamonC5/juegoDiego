extends BiomeEnemy
## Contrato de persecución V5 para los nuevos biomas 4–8.
## Opt-in mediante las clases locales de cada mundo; no cambia Bosque,
## Coral, Ruinas, entrenamiento, galería ni los guardianes.
const REACTIVE_SCAN := 0.10
const REACTIVE_MEMORY := 0.95
const REACTIVE_REACTION := 0.18
const REACTIVE_RECHECK := 0.14
var reactive_seen := false
var reactive_memory := 0.0
var reactive_last_seen := Vector2.ZERO # centro global
var reactive_last_feet := Vector2.ZERO # pies globales
var reactive_seen_velocity := Vector2.ZERO
var reactive_scans := 0
var reactive_domain := Vector2(-INF, INF) # x local al escenario
var _reactive_scan_left := 0.0
var _reactive_reaction_left := 0.0
var _reactive_turn_left := 0.0
var _reactive_returning := false
var _reactive_return_idle := 0.0
var _reactive_recovery_age := 0.0
var _reactive_tell_frame := -1
var _reactive_terminal_x := INF # zona del portón, mundo
var _reactive_terminal_local := INF
var _reactive_terminal_body := INF
var _reactive_earliest_local := -INF
var _reactive_earliest_world := -INF
# V7: cota local del primer avistamiento. No es el centro de Diego.
var reactive_air_ceiling_y := -INF
var _reactive_air_ceiling_enabled := false


func _ready() -> void:
	super._ready()
	var stage := get_parent() as ForestStage
	if stage != null:
		_reactive_air_ceiling_enabled = stage._authored_campaign and stage.DEFINITION.level_number in [1,2,3] \
			and stage.DEFINITION.world_id in ["world_04", "world_05", "world_06", "world_07", "world_08"] \
			and str(design.get("habitat", "ground")) == "air"
		_reactive_terminal_local = stage.DEFINITION.goal.x - 200.0
		_reactive_terminal_x = stage.to_global(Vector2(_reactive_terminal_local, 0.0)).x
		var budget := maxf(105.0, float(design.reach))
		match str(design.attack):
			"nut": budget = maxf(budget, 337.0)
			"banana": budget = maxf(budget, 435.75)
			"gust", "volley", "shards", "puff": budget = maxf(budget, 250.0)
		# La caza puede empezar lejos. No depender de qué plazas tenían
		# la reserva calculada con el leash histórico.
		_reactive_terminal_body = maxf(_home.x, _reactive_terminal_local - budget - 50.0)
		# La caza no adelanta el descubrimiento de la especie nueva de
		# segunda/tercera aventura. Conservar su 20% y no crear un ataque
		# o cuerpo invasivo en el tramo inicial seguro.
		var world := int(stage.DEFINITION.world_id.right(2))
		var order: Array = BiomeFauna.INTRODUCTIONS.get(world, [])
		var phase := stage.DEFINITION.level_number
		if phase > 1 and order.size() >= phase + 2 and kind == str(order[phase + 1]):
			_reactive_earliest_local = lerpf(stage.DEFINITION.spawn.x, stage.DEFINITION.goal.x, BiomeFauna.MIN_NEWCOMER_PROGRESS)
			_reactive_earliest_world = stage.to_global(Vector2(_reactive_earliest_local,0.0)).x
	reactive_domain = _reactive_body_span()


func _reactive_scripted() -> bool:
	# Los eventos con soporte/recorrido obligatoriamente fijo (eco,
	# vela) son una excepción declarada por su escena, no por especie.
	return false


func _natural_tell() -> bool:
	return true # movimiento corporal, nunca un aviso táctico heredado.


func _reactive_visible(at: Vector2, margin: float = 0.0) -> bool:
	if get_viewport().get_camera_2d() == null:
		return true
	return get_viewport().get_visible_rect().grow(margin).has_point(get_canvas_transform() * at)


func _inside_sanctuary(at: Vector2) -> bool:
	return at.x >= _reactive_terminal_x or super._inside_sanctuary(at)


func _reactive_target_allowed(at: Vector2) -> bool:
	return at.x >= _reactive_earliest_world and not _inside_sanctuary(at)


func _reactive_line_of_sight(from: Vector2, to: Vector2) -> bool:
	return _clear(from, to)


func _reactive_vision_range() -> float:
	return clampf(float(design.reach) + 225.0, 330.0, 590.0)


func _reactive_observe() -> bool:
	if not is_instance_valid(player) or player.dead or player.celebrating or not entrance_ready \
			or not _reactive_target_allowed(player.global_position):
		return false
	var center := _player_center()
	var eye := _source()
	var gap := center - eye
	var tracked := reactive_seen or reactive_memory > 0.0
	# La cámara limita la adquisición inicial y la legibilidad del
	# golpe, no la visión física legítima ya adquirida.
	if not tracked and (not _reactive_visible(eye, 14.0) or not _reactive_visible(center)):
		return false
	var limit := _reactive_vision_range() + (240.0 if tracked else 0.0)
	var vertical := (460.0 if tracked else 310.0) if is_flyer() else (320.0 if tracked else 210.0)
	if absf(gap.x) > limit or absf(gap.y) > vertical:
		return false
	return _reactive_line_of_sight(eye, center)


func can_see_player() -> bool:
	if _reactive_scripted():
		return super.can_see_player()
	return _reactive_observe()


func _reactive_remember() -> void:
	if not reactive_seen and reactive_memory <= 0.0:
		_reactive_reaction_left = REACTIVE_REACTION
		if _reactive_air_ceiling_enabled and not _reactive_scripted() and (not _reactive_returning or not is_finite(reactive_air_ceiling_y)):
			reactive_air_ceiling_y = position.y
	reactive_seen = true
	reactive_last_seen = _player_center()
	reactive_last_feet = player.global_position
	reactive_seen_velocity = player.velocity
	reactive_memory = REACTIVE_MEMORY
	_reactive_returning = true
	_reactive_return_idle = 0.0


func _reactive_scan(delta: float) -> void:
	reactive_memory = maxf(0.0, reactive_memory - delta)
	_reactive_scan_left -= delta
	_reactive_reaction_left = maxf(0.0, _reactive_reaction_left - delta)
	_reactive_turn_left = maxf(0.0, _reactive_turn_left - delta)
	if player.dead or player.celebrating or not _reactive_target_allowed(player.global_position):
		reactive_seen = false
		reactive_memory = 0.0
		return
	if _reactive_scan_left > 0.00001:
		return
	_reactive_scan_left = maxf(0.0, _reactive_scan_left + REACTIVE_SCAN)
	reactive_scans += 1
	if _reactive_observe():
		_reactive_remember()
	else:
		reactive_seen = false


func _reactive_body_span() -> Vector2:
	# El paseo A/B no es un muro. Sobre una plataforma de autoría el
	# límite sí corresponde a apoyo; sobre suelo continuo manda el
	# sondeo real bajo patas, no el antiguo margen de 950 al hogar.
	var low := maxf(pursuit_bounds.x, minf(_home.x, _reactive_earliest_local + _half_width))
	var high := minf(pursuit_bounds.y, _reactive_terminal_body)
	if platform_guard and not is_flyer():
		low = maxf(low, movement_bounds.x)
		high = minf(high, movement_bounds.y)
	return Vector2(low, maxf(low, high))


func _ground_bounds() -> Vector2:
	if _reactive_scripted() or (action == Action.ROAM and behaviour == Behaviour.PATROL and reactive_memory <= 0.0):
		return super._ground_bounds()
	reactive_domain = _reactive_body_span()
	return reactive_domain


func _reactive_ground_step(face: float, advance: float) -> bool:
	if absf(face) <= 0.0001:
		return true
	reactive_domain = _reactive_body_span()
	var next_x := position.x + face * advance
	if next_x < reactive_domain.x - 0.01 or next_x > reactive_domain.y + 0.01:
		# Si una plataforma modificó el apoyo, admitir solo volver hacia
		# el interior, nunca corregir posición por teletransporte.
		var old_error := absf(position.x - clampf(position.x, reactive_domain.x, reactive_domain.y))
		var next_error := absf(next_x - clampf(next_x, reactive_domain.x, reactive_domain.y))
		if old_error <= 0.001 or next_error >= old_error:
			return false
	var target := global_position + Vector2(face * advance, 0.0)
	if not _can_approach_sanctuary(target):
		return false
	if not is_on_floor():
		return action == Action.STRIKE # impulso comprometido, gravedad real.
	var probe := target + Vector2(face * (_half_width + 8.0), -18.0)
	var query := PhysicsRayQueryParameters2D.create(probe, probe + Vector2(0, 48.0), TERRAIN_MASK)
	query.exclude = [get_rid()]
	var floor_hit := get_world_2d().direct_space_state.intersect_ray(query)
	return not floor_hit.is_empty() and Vector2(floor_hit.normal).y < -0.55


func _can_step(direction: float, advance: float) -> bool:
	if _reactive_scripted() or (action == Action.ROAM and behaviour == Behaviour.PATROL and reactive_memory <= 0.0):
		return super._can_step(direction, advance)
	return _reactive_ground_step(direction, advance)


func _reactive_speed() -> float:
	if is_flyer():
		return 360.0
	return 300.0


func _reactive_spacing() -> float:
	var reach := float(design.reach)
	return maxf(_half_width + 26.0, reach * (0.50 if str(design.attack) in RANGED else 0.46))


func _reactive_ground_goal(target: Vector2) -> float:
	var gap := target.x - global_position.x
	var side := signf(gap) if absf(gap) > 4.0 else _direction
	return position.x + gap - side * _reactive_spacing()


func _reactive_air_goal(target: Vector2) -> Vector2:
	var gap := target - global_position
	var side := signf(gap.x) if absf(gap.x) > 4.0 else _direction
	return position + gap - Vector2(side * maxf(52.0, _reactive_spacing()), maxf(76.0, float(design.reach) * 0.47))


func _reactive_ground_steer(goal_x: float, speed: float, delta: float, accel: float = 1100.0) -> void:
	reactive_domain = _reactive_body_span()
	var goal := clampf(goal_x, reactive_domain.x, reactive_domain.y)
	var gap := goal - position.x
	var target_speed := 0.0
	var side := signf(gap)
	if speed >= 24.0 and str(design.movement) != "anchor" and absf(gap) > 4.0:
		var feedback := reactive_seen_velocity.x * side if reactive_seen else 0.0
		var pace := clampf(absf(gap) * 4.0 + feedback, 24.0, speed)
		if _reactive_ground_step(side, pace * delta + 2.0):
			target_speed = side * pace
	velocity.x = move_toward(velocity.x, target_speed, maxf(130.0, accel) * delta)
	if not _reactive_ground_step(signf(velocity.x), absf(velocity.x) * delta + 1.0):
		velocity.x = 0.0
	velocity.y = minf(velocity.y + 1640.0 * delta, 900.0)
	move_and_slide()


## V7. Y aumenta hacia abajo: nunca perseguir el salto ascendiendo.
## El gesto/lanzamiento usa su orientación real y puede bajar. Tras un picado
## se permite recuperar únicamente la cota del despegue, no la del héroe.
## Perder momentáneamente la visión no crea un techo nuevo.
func _reactive_air_limit_y() -> float:
	if not _reactive_air_ceiling_enabled or _reactive_scripted() or not is_finite(reactive_air_ceiling_y):
		return -INF
	if reactive_memory <= 0.0 and action != Action.STRIKE:
		return -INF # regreso físico al corredor original tras perderlo
	if action == Action.RECOVER:
		return maxf(reactive_air_ceiling_y, position.y + takeoff.y - global_position.y)
	return maxf(reactive_air_ceiling_y, position.y)


func _reactive_cap_air_goal(goal: Vector2) -> Vector2:
	return Vector2(goal.x, maxf(goal.y, _reactive_air_limit_y()))


func _reactive_cap_air_motion(motion: Vector2) -> Vector2:
	var cap := _reactive_air_limit_y()
	# No teletransportar ni empujar hacia abajo si un escenario cambió:
	# sólo recortar el ascenso real, incluida la inercia residual.
	return Vector2(motion.x, maxf(motion.y, minf(0.0, cap - position.y)))


func _travel_air(goal: Vector2, speed: float, delta: float) -> void:
	super._travel_air(_reactive_cap_air_goal(goal), speed, delta)


func _reactive_air_steer(goal: Vector2, speed: float, delta: float, accel: float = 1200.0) -> void:
	reactive_domain = _reactive_body_span()
	var capped := _reactive_cap_air_goal(goal)
	var target := Vector2(clampf(capped.x, reactive_domain.x, reactive_domain.y), capped.y)
	var offset := target - position
	var desired := offset.normalized() * minf(speed, sqrt(2.0 * maxf(100.0, accel) * offset.length()))
	velocity = velocity.move_toward(desired, accel * delta)
	var motion := velocity * delta
	if offset.dot(motion) > 0.0 and motion.length() > offset.length():
		motion = offset
	# Límite del bioma, incluida reserva del portón. No empujar desde
	# fuera de un recinto hasta su interior mediante clamp de posición.
	if position.x < reactive_domain.x:
		motion.x = maxf(0.0, motion.x)
	elif position.x > reactive_domain.y:
		motion.x = minf(0.0, motion.x)
	else:
		motion.x = clampf(position.x + motion.x, reactive_domain.x, reactive_domain.y) - position.x
	motion = _reactive_cap_air_motion(motion)
	var before := global_position
	if _can_approach_sanctuary(global_position + motion):
		move_and_collide(motion)
	velocity = (global_position - before) / maxf(delta, 0.001)


func _reactive_face(target: Vector2, preparing: bool = false) -> void:
	var dx := target.x - global_position.x
	if absf(dx) < 7.0:
		return
	var face := signf(dx)
	if preparing and face != _turn:
		_reactive_turn_left = 0.16
	_direction = face
	_turn = face


func _reactive_move(delta: float) -> void:
	behaviour = Behaviour.CHASE
	_reactive_face(reactive_last_seen, action == Action.TELL)
	var speed := _reactive_speed() * (1.0 if reactive_seen else 0.68)
	if is_flyer():
		_reactive_air_steer(_reactive_air_goal(reactive_last_feet), speed, delta)
	else:
		_reactive_ground_steer(_reactive_ground_goal(reactive_last_feet), speed, delta)


func _reactive_return(delta: float) -> void:
	if not _reactive_returning:
		behaviour = Behaviour.PATROL
		super._roam(delta)
		return
	behaviour = Behaviour.RETURN
	var before := position
	var goal := _home if is_flyer() else Vector2(clampf(position.x, patrol.x, patrol.y), position.y)
	if is_flyer():
		_reactive_air_steer(goal, maxf(80.0, float(design.speed)), delta, 520.0)
	else:
		_reactive_face(global_position + goal - position)
		_reactive_ground_steer(goal.x, maxf(65.0, float(design.speed)), delta, 520.0)
	_reactive_return_idle = _reactive_return_idle + delta if before.distance_to(position) < delta * 4.0 else 0.0
	if position.distance_to(goal) < 8.0 or _reactive_return_idle >= 0.85:
		_reactive_returning = false
		_reactive_return_idle = 0.0
		reactive_air_ceiling_y = -INF
		behaviour = Behaviour.PATROL


func _follow_between_attacks() -> bool:
	return false # el paseo no sesga una sinusoide cuando ya hay objetivo.


func _reactive_can_prepare() -> bool:
	return _reactive_visible(_source()) and _reactive_visible(_player_center()) \
		and (is_flyer() or is_on_floor())


func _eligible() -> bool:
	if _reactive_scripted():
		return super._eligible()
	if not reactive_seen or _reactive_reaction_left > 0.0 or not _reactive_can_prepare():
		return false
	return super._eligible()


func _reactive_prepare_motion(delta: float) -> void:
	_reactive_move(delta)


func _reactive_commit_plan() -> bool:
	# Último origen anatómico/geometría en el instante real de soltar;
	# las extensiones locales recalculan aquí su ruta física.
	aimed_at = reactive_last_seen
	takeoff = global_position
	_reactive_face(aimed_at, true)
	if str(design.attack) in HORIZONTAL:
		_locked_lateral_origin = _horizontal_origin()
		_locked_lateral_tip = _clip(_locked_lateral_origin,
			_locked_lateral_origin + _attack_ray(_locked_lateral_origin) * float(design.reach))
	if _big_tactic == &"contrapeso":
		_bridge_tell_path = _bridge_quill_path(float(design.reach))
	return true


func _reactive_recovery_motion(delta: float) -> void:
	# Asentar o aterrizar físicamente, luego perseguir durante el rearme
	# sin adelantar el próximo golpe. El tiempo ofensivo sigue completo.
	if _reactive_recovery_age < 0.18 and not is_flyer():
		_hold(delta)
	elif reactive_memory > 0.0:
		_reactive_move(delta)
	else:
		_reactive_return(delta)


func _recover() -> void:
	super._recover()
	_reactive_recovery_age = 0.0
	_reactive_tell_frame = -1


func _reactive_cancel() -> void:
	# Ejecutar limpieza local sin simular que hubo una salida ofensiva.
	_recover()
	if not _reactive_scripted():
		action = Action.ROAM
		remaining = 0.0
		_rest = 0.18
		_reactive_tell_frame = -1
		_trace.clear()


func _reactive_conflict() -> bool:
	# Dos cuerpos que se acercan mientras preparan no deben encerrar
	# una recepción: el más antiguo conserva el gesto, el otro sigue
	# persiguiendo sin preparar hasta que vuelva a tener turno.
	var stage := get_parent() as ForestStage
	if stage == null:
		return false
	var reach := float(design.reach)
	var px := player.global_position.x
	for other in stage.enemies:
		if other == self or not is_instance_valid(other) or not other.active or not other is BiomeEnemy:
			continue
		var foe := other as BiomeEnemy
		var their := float(foe.design.reach)
		if absf(foe.global_position.y-global_position.y) > 295.0 \
				or absf(foe.global_position.x-global_position.x) > reach+their+65.0 \
				or absf(foe.global_position.x-px) > their+100.0 \
				or absf(global_position.x-px) > reach+100.0:
			continue
		if foe.action == Action.STRIKE:
			return true
		if foe.action == Action.TELL:
			if not "_reactive_tell_frame" in foe:
				return true
			var other_frame := int(foe.get("_reactive_tell_frame"))
			if other_frame >= 0 and (other_frame < _reactive_tell_frame or
					(other_frame == _reactive_tell_frame and foe.spawn_index < spawn_index)):
				return true
		for shot in foe._attacks:
			if float(shot.ttl) > 0.18 and absf(Vector2(shot.point).x-px) < 200.0:
				return true
	return false


func _begin_tell() -> void:
	super._begin_tell()
	_reactive_tell_frame = int(Engine.get_physics_frames())


func _physics_process(delta: float) -> void:
	if _reactive_scripted():
		super._physics_process(delta)
		return
	if not active or not is_instance_valid(player):
		return
	if absf(player.global_position.x-global_position.x) > SIMULATION_RANGE:
		if action != Action.ROAM or reactive_memory > 0.0 or not _attacks.is_empty():
			# Dormir fuera del área activa no transporta al enemigo a su
			# origen: podría reaparecer instantáneamente al lado de Diego.
			_reactive_cancel()
			reactive_seen = false
			reactive_memory = 0.0
			_reactive_scan_left = 0.0
			_reactive_reaction_left = 0.0
			_reactive_turn_left = 0.0
			_reactive_returning = true
			_reactive_return_idle = 0.0
			behaviour = Behaviour.RETURN
			velocity = Vector2.ZERO
			_attacks.clear()
			_update_attack_drawing()
		return
	if not entrance_ready:
		_tick_entrance(delta)
		return
	clock += delta
	_rest = maxf(0.0, _rest-delta)
	remaining = maxf(0.0, remaining-delta)
	_reactive_scan(delta)
	match action:
		Action.ROAM:
			if reactive_memory > 0.0:
				_reactive_move(delta)
			else:
				_reactive_return(delta)
			if _rest <= 0.0 and _eligible() and _local_turn_available():
				_begin_tell()
		Action.TELL:
			if not reactive_seen or not _reactive_can_prepare() or _reactive_conflict():
				_reactive_cancel()
				if reactive_memory > 0.0:
					_reactive_move(delta)
			else:
				aimed_at = reactive_last_seen
				_reactive_prepare_motion(delta)
				_reactive_face(aimed_at, true)
				if remaining <= 0.00001:
					if not _reactive_observe():
						_reactive_cancel()
					else:
						_reactive_remember()
						aimed_at = reactive_last_seen
						_reactive_face(aimed_at, true)
						if _reactive_turn_left <= 0.0 and _eligible() and not _reactive_conflict() and _reactive_commit_plan():
							velocity = Vector2.ZERO if is_flyer() else Vector2(0.0, velocity.y)
							_begin_strike()
						else:
							# Continúa caza; no congelar ni lanzar fuera
							# del alcance o durante un giro imposible.
							remaining = REACTIVE_RECHECK
		Action.STRIKE:
			_run_strike(delta)
			if remaining <= 0.0:
				_recover()
		Action.RECOVER:
			_reactive_recovery_age += delta
			_reactive_recovery_motion(delta)
			if action == Action.RECOVER and remaining <= 0.0:
				action = Action.ROAM
				_rest = 0.24 + 0.10 * float(spawn_index % 4)
				if encounter_role != &"":
					_rest += 0.36
	_advance_projectiles(delta)
	_animate(delta)
	if not _safe_from_passive_hit():
		_check_contact()
	_update_attack_drawing()


func _hit_point(from: Vector2, to: Vector2, radius: float, source: Vector2) -> bool:
	if not is_instance_valid(player) or not _reactive_target_allowed(player.global_position) \
			or not _reactive_visible(source, 8.0) or not _reactive_visible(_player_center()):
		return false
	return super._hit_point(from,to,radius,source)


func _check_contact() -> void:
	if is_instance_valid(player) and _reactive_target_allowed(player.global_position) \
			and _reactive_visible(_source()) and _reactive_visible(_player_center()):
		super._check_contact()


func reset_awareness() -> void:
	super.reset_awareness()
	reactive_seen = false
	reactive_memory = 0.0
	reactive_last_seen = Vector2.ZERO
	reactive_last_feet = Vector2.ZERO
	reactive_seen_velocity = Vector2.ZERO
	reactive_scans = 0
	reactive_air_ceiling_y = -INF
	_reactive_scan_left = 0.0
	_reactive_reaction_left = 0.0
	_reactive_turn_left = 0.0
	_reactive_returning = false
	_reactive_return_idle = 0.0
	_reactive_recovery_age = 0.0
	_reactive_tell_frame = -1
