class_name BiomeEnemy
extends ForestEnemy
## Fauna local: al ver a Diego anuncia, fija una trayectoria y deja una apertura.
## Los lanzamientos son efectos de este enemigo y se limpian con el farol.
enum Action { ROAM, TELL, STRIKE, RECOVER }
const ENTRANCE_ART := preload("res://game/features/enemies/fauna/fauna_entrance_art.gd")
const ENTRANCE_LEAD := 440.0
const ENTRANCE_VERTICAL := 255.0
const ENTRANCE_TIME := 0.76
const ENTRANCE_FIRST_TIME := 0.92
const BODY_STRIKES := ["charge", "dive", "leap", "breach", "torpedo", "drop"]
const RANGED := ["banana", "nut", "volley", "shards", "gust", "puff"]
const HORIZONTAL := ["tongue", "beam", "claw"]
const PULSE := ["ink", "spikes", "stomp", "slam"]
const AMMO: Texture2D = preload("res://game/assets/textures/remaster/faunashots.webp")
const AMMO_CELLS := {
	"bananeco": 0, "avellanin": 1, "arcilon": 2, "patifilo": 3,
	"copalud": 4, "balumba": 5, "resonajo": 6, "nenuflig": 7,
	"cascarisco": 8, "trompaviento": 9, "forjillo": 10, "cenizal": 11,
}
const TERRAIN_MASK := 1
const WARNING := Color(1.0, 0.88, 0.50)
const ATTACK_DURATIONS := {
	"banana": 0.22, "tongue": 0.28, "nut": 0.24, "dive": 0.62, "charge": 0.58,
	"breach": 0.94, "claw": 0.29, "ink": 0.52, "torpedo": 0.7, "spikes": 0.42,
	"leap": 0.68, "beam": 0.32, "volley": 0.48, "stomp": 0.45, "shards": 0.30,
	"gust": 0.38, "drop": 0.63, "slam": 0.29, "puff": 0.27,
}

var design: Dictionary = {}
var action: Action = Action.ROAM
var clock := 0.0
var remaining := 0.0
var duration := 0.0
var aimed_at := Vector2.ZERO
var takeoff := Vector2.ZERO
var strike_count := 0
var _big_tactic: StringName
var encounter_role: StringName
var encounter_feature: StringName
var _locked_lateral_origin := Vector2.ZERO
var _locked_lateral_tip := Vector2.ZERO
var _locked_banana_arc := PackedVector2Array()
var _bridge_tell_path := PackedVector2Array()
var _struck := false
var _emitted := false
var _turn := -1.0
var _rest := 0.0
var _attacks: Array[Dictionary] = []
var _trace := PackedVector2Array()
var _visual_home := Vector2.ZERO
var _attack_drawing_live := false
var entrance_cue: StringName
var entrance_first := false
var entrance_progress := 1.0
var entrance_ready := true
var _entrance_running := false
var _entrance_side := 1.0
# Margen mayor que el cuerpo y su actuación local; los proyectiles y los
# avisos de ataque se dibujan independientemente, aunque el cuerpo no esté.
const POSE_OVERSCAN := 180.0


func _ready() -> void:
	add_to_group("biome_fauna")
	_big_tactic = design.get("tactical_size", &"")
	var plan: Dictionary = get_parent().get_meta(&"journey_encounters", {})
	var encounter: Dictionary = plan.get(spawn_index, {})
	encounter_role = encounter.get("role", &"")
	encounter_feature = encounter.get("feature", &"")
	super._ready()
	_rest = _initial_rest()
	var stage := get_parent() as ForestStage
	if stage != null:
		var entrances: Dictionary = stage.get_meta(&"fauna_entrances", {})
		var entrance: Dictionary = entrances.get(spawn_index, {})
		entrance_cue = entrance.get("cue", &"")
		entrance_first = entrance.get("first", false)
		if entrance_cue != &"":
			_rearm_entrance()
			stage.biome_respawned.connect(_rearm_after_checkpoint)


func _rearm_after_checkpoint(at: Vector2) -> void:
	if active and _home_global.x > at.x:
		_rearm_entrance()


func _rearm_entrance() -> void:
	entrance_progress = 0.0
	entrance_ready = false
	_entrance_running = false
	_entrance_side = 1.0
	set_collision_layer_value(3, false)
	_stomp.enabled = false
	_visual.rotation = 0.0
	_paint_entrance()
	queue_redraw()


func _entrance_depth_matches() -> bool:
	return absf(player.global_position.y - global_position.y) <= ENTRANCE_VERTICAL


func _tick_entrance(delta: float) -> void:
	if player.dead or player.celebrating:
		return
	if not _entrance_running:
		var offset := player.global_position.x - global_position.x
		if absf(offset) > ENTRANCE_LEAD or not _entrance_depth_matches() \
				or _inside_sanctuary(player.global_position):
			return
		_entrance_running = true
		_entrance_side = 1.0 if offset < 0.0 else -1.0
	if entrance_progress < 1.0:
		entrance_progress = minf(1.0, entrance_progress + delta / (ENTRANCE_FIRST_TIME if entrance_first else ENTRANCE_TIME))
		_paint_entrance(delta)
		queue_redraw()
		if entrance_progress < 1.0:
			return
	# Incluso si Diego esprinta, la figura nunca se vuelve sólida dentro
	# de su cuerpo. Terminar de salir andando mantiene visible la silueta.
	if _contact.overlaps_body(player) or global_position.distance_to(player.global_position) < _half_width + 25.0:
		_roam(delta)
		_animate(delta)
		return
	set_collision_layer_value(3, true)
	_stomp.enabled = true
	entrance_ready = true
	# La llegada sustituye al reposo inicial. La preparación del ataque
	# normal sigue completa; no retrasar además una ventana de nado.
	_rest = 0.0


func _paint_entrance(delta := 0.0) -> void:
	var visible_fraction := smoothstep(0.17, 0.94, entrance_progress)
	var ghost := Color(0.47, 0.57, 0.62, 0.19) if entrance_cue in [&"arrecife", &"nube"] \
		else Color(0.55, 0.58, 0.57, 0.14)
	_visual.modulate = ghost.lerp(Color.WHITE, visible_fraction)
	var offset := Vector2(-32 * _entrance_side, 4)
	match entrance_cue:
		&"hojas":
			offset = Vector2(-32 * _entrance_side, -18) if is_flyer() else Vector2(0, 29)
		&"arena", &"nieve", &"fango", &"grieta":
			offset = Vector2(3.0 * _entrance_side, 28.0)
		&"veta":
			offset = Vector2(-7 * _entrance_side, -22.0 if is_flyer() else 22.0)
		&"nube":
			offset = Vector2(-33 * _entrance_side, -28)
	_visual.position = _visual_home + offset * (1.0 - visible_fraction)
	var reach := lerpf(0.74, 1.0, visible_fraction)
	_visual.scale = Vector2(_scale, _scale * reach)
	if entrance_progress > 0.19 and delta > 0.0:
		_visual.face_left((_entrance_side > 0.0) != bool(design.get("faces_left", false)), true)
		_visual.advance(delta, 55.0, false, false, false, _pose_enters_view())


func receive_thrown_hit(object: ThrowableObject) -> void:
	if not entrance_ready:
		return
	if _big_tactic == &"rodar" and action == Action.STRIKE and object.can_cause_thrown_damage():
		var stage := get_parent() as ForestStage
		if stage != null:
			stage.hint_requested.emit("La coraza desvía el tiro mientras rueda. Lanza cuando se desenrolle.")
		return
	super.receive_thrown_hit(object)


func mount_target_point() -> Vector2:
	return super.mount_target_point() if entrance_ready else Vector2.INF


func defeat_by_mount(mouth: Vector2) -> bool:
	return super.defeat_by_mount(mouth) if entrance_ready else false


func _initial_rest() -> float:
	var normal := 0.30 + float(spawn_index % 5) * 0.17
	return maxf(normal, 0.74) if encounter_role == &"practica" else normal


func _body_spec() -> Vector4:
	var h := float(design.get("height", 55.0))
	return Vector4(float(design.get("half_width", 22.0)), h, h - 8.0, h - 7.0)


func _sprite_texture() -> Texture2D:
	return design.texture


func _visual_spec() -> Dictionary:
	var habitat: String = design.habitat
	var air := habitat != "ground"
	var joints: Array = []
	var assets: Array = design.get("joints", [])
	for i in mini(assets.size(), 8):
		var pivot: Variant = assets[i]
		if pivot is Dictionary:
			joints.append(pivot)
		elif pivot is Vector2:
			var mode := "wing" if habitat == "air" else ("soft" if habitat == "water" else "foot")
			joints.append(EnemyMotionProfiles.joint("miembro %d" % i, pivot,
				Vector4(pivot.x, pivot.y + 0.10, 0.18, 0.20), 0.18, float(i) * PI, mode))
	if joints.is_empty():
		var mode := "wing" if habitat == "air" else ("tail" if habitat == "water" else "foot")
		joints = [
			EnemyMotionProfiles.joint("apoyo delantero", Vector2(0.68, 0.70), Vector4(0.74, 0.82, 0.19, 0.20), 0.13, 0.0, mode),
			EnemyMotionProfiles.joint("apoyo trasero", Vector2(0.32, 0.68), Vector4(0.25, 0.82, 0.19, 0.20), 0.12, PI, mode),
		]
	return {"joints": joints, "region": Rect2(0, 0, 1, 1), "frequency": 1.7 if habitat == "perch" else 2.45,
		"flying": air, "gait": Vector4(52.0, 0.64, 0.066, 0.064), "natural": true}


func is_flyer() -> bool:
	return design.get("habitat", "ground") != "ground"


func flight_position(seconds: float) -> Vector2:
	var half := clampf((patrol.y - patrol.x) * 0.5, 0.0, 140.0)
	var t := seconds * 1.10 + float(spawn_index % 8) * 0.43
	match str(design.movement):
		"orbit": return _home + Vector2(sin(t) * half, cos(t) * 20.0)
		"hover": return _home + Vector2(sin(t * 0.64) * half * 0.41, sin(t * 2.0) * 17.0)
		"swing": return _home + Vector2(sin(t * 1.65) * half, (1.0 - cos(t * 1.65)) * 14.0)
		"glide": return _home + Vector2(sin(t * 0.75) * half, cos(t * 0.75) * 10.0)
		"swim": return _home + Vector2(sin(t * 1.15) * half * 0.68, sin(t * 1.45) * 12.0)
		"bob": return _home + Vector2(sin(t * 0.56) * half * 0.55, sin(t * 1.9) * 23.0)
	return _home


func can_see_player() -> bool:
	return entrance_ready and _eligible()


func reset_awareness() -> void:
	super.reset_awareness()
	action = Action.ROAM
	remaining = 0
	_rest = maxf(0.45, _initial_rest()) if encounter_role != &"" else 0.45
	clock = 0
	_attacks.clear()
	_trace.clear()
	_locked_banana_arc.clear()
	_visual.position = _visual_home
	_visual.scale = Vector2.ONE * _scale
	_visual.action_tell = 0.0
	_visual.action_strike = 0.0
	_visual.advance(0.0, 0.0, not is_flyer(), false, false, _pose_enters_view())
	if not entrance_ready:
		_paint_entrance()
	_update_attack_drawing()


func defeat(by_throw: bool) -> void:
	_attacks.clear()
	_trace.clear()
	action = Action.ROAM
	_update_attack_drawing()
	super.defeat(by_throw)


func _eligible() -> bool:
	if not is_instance_valid(player) or player.dead or player.celebrating or _inside_sanctuary(player.global_position):
		return false
	var attack: String = design.attack
	var difference: Vector2 = _player_center() - _source()
	var vertical := 295.0 if attack in ["banana", "drop", "breach", "dive", "beam"] else (130.0 if is_flyer() else 92.0)
	var reach := float(design.reach)
	if attack == "breach":
		# Se busca a Diego alrededor de la plataforma, no en la siguiente playa.
		if absf(difference.x) >= minf(190.0, reach) or difference.y >= 24.0 or difference.y <= -vertical:
			return false
		# La balsa unilateral permite salir del agua; una pared maciza no.
		var opening := _source() + Vector2(0, -minf(float(design.get("surface_offset", 55.0)), 60.0))
		return _clear(_source(), opening, true)
	if _big_tactic == &"pinza":
		var gap := _player_center() - _horizontal_origin()
		# La articulación grande puede defender el bajo del ancla, no
		# seguir a Diego hacia cualquier cota ni atacar detrás del casco.
		return absf(gap.x) <= reach and gap.y >= -110.0 and gap.y <= 60.0 			and _clear(_horizontal_origin(), _player_center())
	if absf(difference.x) > reach or absf(difference.y) > vertical:
		return false
	if attack in ["tongue", "claw"] and absf(_player_center().y - _horizontal_origin().y) > 52.0:
		return false
	return _clear(_source(), _player_center())


func _local_turn_available() -> bool:
	var stage := get_parent()
	# Las escenas reales ya tienen un índice de cuerpos; no recrear el
	# resultado del grupo para cada contacto. Los bancos aislados usan grupo.
	var neighbors: Array = stage.get("enemies") if stage is ForestStage else get_tree().get_nodes_in_group("biome_fauna")
	for node in neighbors:
		# El índice conserva el hueco de aparición tras liberar al enemigo.
		if not is_instance_valid(node):
			continue
		var other := node as BiomeEnemy
		if other == null or other == self or not other.active:
			continue
		var distance := absf(other.global_position.x - global_position.x)
		var queue_gap := 410.0 if encounter_role != &"" or other.encounter_role != &"" else 280.0
		if distance >= queue_gap or absf(other.global_position.y - global_position.y) >= 320.0:
			continue
		if other.action in [Action.TELL, Action.STRIKE]:
			return false
		if other.entrance_first and other._entrance_running and other.entrance_progress < 1.0:
			return false
		# Una banana sigue en el aire cuando el mono ya está recogiendo
		# el brazo. No iniciar otra orden sobre el mismo aterrizaje.
		for shot in other._attacks:
			if float(shot.ttl) > 0.18 and absf(Vector2(shot.point).x - player.global_position.x) < 225.0:
				return false
	return true


func _physics_process(delta: float) -> void:
	if not active or not is_instance_valid(player):
		return
	if absf(player.global_position.x - global_position.x) > SIMULATION_RANGE:
		if action != Action.ROAM or not _attacks.is_empty():
			reset_awareness()
		return
	if not entrance_ready:
		_tick_entrance(delta)
		return
	clock += delta
	_rest = maxf(0, _rest - delta)
	remaining = maxf(0, remaining - delta)
	match action:
		Action.ROAM:
			_roam(delta)
			if _rest <= 0.0 and _eligible() and _local_turn_available():
				_begin_tell()
		Action.TELL:
			_hold(delta)
			if _big_tactic == &"contrapeso":
				_bridge_tell_path = _bridge_quill_path(float(design.reach))
			# El aviso nunca gira para seguir al jugador. Solo un estado que
			# termine el encuentro (farol, muerte o victoria) lo cancela.
			if player.dead or player.celebrating or _inside_sanctuary(player.global_position):
				_recover()
			elif remaining <= 0.0:
				_begin_strike()
		Action.STRIKE:
			_run_strike(delta)
			if remaining <= 0.0:
				_recover()
		Action.RECOVER:
			_reposition(delta)
			if remaining <= 0.0:
				action = Action.ROAM
				_rest = 0.24 + 0.10 * float(spawn_index % 4)
				if encounter_role != &"":
					_rest += 0.36
	_advance_projectiles(delta)
	_animate(delta)
	if not _safe_from_passive_hit():
		_check_contact()
	_update_attack_drawing()


func _update_attack_drawing() -> void:
	var visible_effect := action == Action.TELL or (action == Action.STRIKE and (_trace.size() >= 2 or _big_tactic == &"rodar")) \
		or not _attacks.is_empty()
	# _draw solo se usa para estos avisos, trazas y objetos. En reposo,
	# no invalidar el CanvasItem cada paso; al terminar se limpia una vez.
	if visible_effect or _attack_drawing_live:
		queue_redraw()
	_attack_drawing_live = visible_effect


func _pose_enters_view() -> bool:
	var viewport := get_viewport()
	# Banco aislado/escena sin cámara: conservar el comportamiento directo.
	if viewport.get_camera_2d() == null:
		return true
	var bounds := viewport.get_visible_rect().grow(POSE_OVERSCAN)
	var screen := get_canvas_transform() * global_position
	return bounds.has_point(screen)

func _safe_from_passive_hit() -> bool:
	# La silueta queda pisable durante el descanso; el daño no duplica el ataque.
	var attack: String = design.attack
	return action != Action.STRIKE or attack in BODY_STRIKES


func _begin_tell() -> void:
	action = Action.TELL
	duration = maxf(0.58, float(design.windup))
	# Aprender con menos prisa, luego reconocer el mismo gesto en cruce.
	if encounter_role == &"practica":
		duration = maxf(0.90, duration + 0.16)
	elif encounter_role == &"cruce":
		duration = maxf(0.82, duration + 0.07)
	remaining = duration
	aimed_at = _player_center()
	takeoff = global_position
	_turn = -1.0 if aimed_at.x < global_position.x else 1.0
	_direction = _turn
	if str(design.attack) in HORIZONTAL:
		_locked_lateral_origin = _horizontal_origin()
		_locked_lateral_tip = _clip(_locked_lateral_origin,
			_locked_lateral_origin + _attack_ray(_locked_lateral_origin) * float(design.reach))
	if design.attack == "banana":
		_guide_banana_arc(_source() + Vector2(_turn * 15.0, -4.0))
	if _big_tactic == &"contrapeso":
		_bridge_tell_path = _bridge_quill_path(float(design.reach))
	_trace.clear()


func _begin_strike() -> void:
	action = Action.STRIKE
	duration = float(ATTACK_DURATIONS.get(design.attack, 0.4))
	if _big_tactic == &"rodar":
		duration = 0.84 # La rodadura ocupa el corredor, no telegira al héroe.
	remaining = duration
	takeoff = global_position
	_struck = false
	_emitted = false
	strike_count += 1


func _recover() -> void:
	action = Action.RECOVER
	remaining = maxf(1.28, float(design.recovery))
	if encounter_role != &"":
		remaining += 0.31
	_trace.clear()


func _source() -> Vector2:
	return global_position - Vector2(0, _height * 0.53)


func _player_center() -> Vector2:
	return player.global_position - Vector2(0, 23.0 if player.crouching else 44.0)


func _horizontal_origin() -> Vector2:
	if _big_tactic == &"pinza":
		return global_position - Vector2(0, _height * 0.72)
	if design.attack == "tongue":
		# Lengua baja: saltarla. El rayo alto sí permite pasar agachado.
		return global_position - Vector2(0, 33)
	if design.attack == "beam":
		return global_position - Vector2(0, 61)
	return global_position - Vector2(0, 43)


func _attack_ray(origin: Vector2) -> Vector2:
	if _big_tactic == &"pinza":
		var reach := float(design.reach)
		var y := clampf((aimed_at.y - origin.y) / reach, -0.65, 0.22)
		return Vector2(_turn, y).normalized()
	if design.attack == "beam" and is_flyer():
		var aim := aimed_at - origin
		if aim.length_squared() > 0.1:
			return aim.normalized()
	return Vector2(_turn, 0.0)


func _clip(from: Vector2, to: Vector2, pass_ferry_upward: bool = false) -> Vector2:
	if from.distance_squared_to(to) < 0.01:
		return to
	var query := PhysicsRayQueryParameters2D.create(from, to, TERRAIN_MASK)
	query.exclude = [get_rid()]
	var space := get_world_2d().direct_space_state
	var obstacle := space.intersect_ray(query)
	if pass_ferry_upward and to.y < from.y:
		# La consulta de rayos no aplica las reglas unilaterales del cuerpo.
		# Solo se ignora al subir desde debajo de una balsa con apoyo unilateral.
		for attempt in 4:
			var ferry := obstacle.get("collider") as ForestMovingPlatform
			if ferry == null or not ferry.is_ferry or from.y < ferry.global_position.y:
				break
			var excluded := query.exclude
			excluded.append(ferry.get_rid())
			query.exclude = excluded
			obstacle = space.intersect_ray(query)
	return to if obstacle.is_empty() else Vector2(obstacle.position)


func _clear(from: Vector2, to: Vector2, pass_ferry_upward: bool = false) -> bool:
	return _clip(from, to, pass_ferry_upward).distance_squared_to(to) < 1.0


func _hit_point(from: Vector2, to: Vector2, radius: float, source: Vector2) -> bool:
	if not is_instance_valid(player) or player.dead or player.celebrating or _inside_sanctuary(player.global_position):
		return false
	var center := _player_center()
	var near := Geometry2D.get_closest_point_to_segment(center, from, to) if not from.is_equal_approx(to) else from
	return center.distance_to(near) < radius and _clear(source, center) and player.take_damage(source)


func _advance_ground_movement(delta: float, target_speed: float) -> void:
	var direction := signf(target_speed)
	if not _can_step(direction, absf(target_speed) * delta):
		target_speed = 0.0
	velocity.x = move_toward(velocity.x, target_speed, delta * (1100.0 if action == Action.STRIKE else 520.0))
	if not _can_step(signf(velocity.x), absf(velocity.x) * delta):
		velocity.x = 0.0
	velocity.y = minf(velocity.y + 1640.0 * delta, 900.0)
	move_and_slide()


func _hold(delta: float) -> void:
	if not is_flyer():
		_advance_ground_movement(delta, 0.0)
	else:
		velocity = Vector2.ZERO


func _follow_between_attacks() -> bool:
	# Los cazadores se acercan dentro de su territorio. Emboscadas y centinelas
	# (mono, pez saltador, erizo...) esperan en su propio medio.
	if (design.attack not in ["charge", "leap", "dive", "claw"] or design.movement == "anchor"
			or player.dead or player.celebrating or _inside_sanctuary(player.global_position)):
		return false
	var difference := _player_center() - _source()
	return (absf(difference.x) > float(design.reach)
		and absf(difference.x) <= float(design.reach) + 115.0 and absf(difference.y) < 80.0
		and _clear(_source(), _player_center()))


func _roam(delta: float) -> void:
	var move: String = design.movement
	var speed := float(design.speed)
	if is_flyer():
		flight_seconds += delta
		var at := flight_position(flight_seconds)
		if _follow_between_attacks():
			at.x = clampf(at.x + signf(player.position.x - position.x) * 30.0, patrol.x, patrol.y)
		_travel_air(at, speed, delta)
		return
	if position.x <= patrol.x + 8.0 and _direction < 0:
		_direction = 1.0
	elif position.x >= patrol.y - 8.0 and _direction > 0:
		_direction = -1.0
	elif not _can_step(_direction, 10.0) and _can_step(-_direction, 10.0):
		_direction *= -1.0
	if _follow_between_attacks():
		var look := signf(player.position.x - position.x)
		if _can_step(look, 16.0) and position.x + look * 16.0 > patrol.x and position.x + look * 16.0 < patrol.y:
			_direction = look
	match move:
		"sidestep": speed *= 0.32 + 0.68 * pow(absf(sin(clock * 5.2)), 3.0)
		"creep": speed *= 0.46 + 0.54 * absf(sin(clock * 2.8))
		"anchor": speed = 0.0
		"burrow": speed *= smoothstep(0.05, 0.5, sin(clock * 2.6))
		"skate": speed *= 0.70 + 0.45 * sin(clock * 2.1)
		"hop":
			if is_on_floor() and fposmod(clock, 1.0) < delta * 1.2:
				velocity.y = -230.0
	_advance_ground_movement(delta, _direction * speed)


func _travel_air(goal: Vector2, speed: float, delta: float) -> void:
	var movement := position.move_toward(goal, speed * delta) - position
	velocity = movement / maxf(delta, 0.001)
	if _can_approach_sanctuary(global_position + movement):
		move_and_collide(movement)
	if absf(velocity.x) > 4.0 and action == Action.ROAM:
		_direction = signf(velocity.x)


func _reposition(delta: float) -> void:
	if is_flyer():
		_travel_air(_home, maxf(125.0, float(design.speed)), delta)
	else:
		var offset := _home.x - position.x
		var speed := minf(90.0, absf(offset) * 2.2)
		_advance_ground_movement(delta, signf(offset) * speed)


func _run_strike(delta: float) -> void:
	var attack: String = design.attack
	var u := clampf(1.0 - remaining / duration, 0, 1)
	if attack in BODY_STRIKES:
		_body_strike(attack, u, delta)
	else:
		_hold(delta)
		if attack in RANGED:
			if not _emitted:
				_emitted = true
				_throw(attack)
		elif attack in HORIZONTAL:
			var start := _locked_lateral_origin
			var fraction := smoothstep(0.0, 0.28, u) * (1.0 - smoothstep(0.67, 1.0, u)) if attack == "tongue" else 1.0
			var end := _clip(start, start.lerp(_locked_lateral_tip, fraction))
			_trace = PackedVector2Array([to_local(start), to_local(end)])
			if not _struck and u > 0.10:
				_struck = _hit_point(start, end, 24.0 if attack == "claw" else 20.0, start)
		elif attack in PULSE:
			_pulse(attack, u)


func _body_strike(attack: String, u: float, delta: float) -> void:
	var before := _source()
	var max_run := minf(float(design.reach), 220.0)
	if not is_flyer():
		if attack == "leap" and u < 0.10 and is_on_floor():
			velocity.y = -390.0
		_advance_ground_movement(delta, _turn * minf(max_run / duration, 340.0))
	else:
		var start := position + takeoff - global_position
		var goal := start
		match attack:
			"breach":
				var shift := clampf(aimed_at.x - takeoff.x, -125.0, 125.0)
				var rise := clampf(takeoff.y - aimed_at.y + 36.0, 105.0, 230.0)
				goal += Vector2(shift * u, -sin(PI * u) * rise)
			"drop": goal += Vector2(0.0, minf(max_run, 174.0) * u)
			"dive": goal += Vector2(_turn * max_run * u, minf(max_run * 0.55, 102.0) * sin(PI * u * 0.5))
			"torpedo": goal += Vector2(_turn * max_run * u, -sin(PI * u) * float(design.get("torpedo_rise", -28.0)))
			_: goal += Vector2(_turn * max_run * u, -sin(PI * u) * 65.0)
		_travel_air(goal, 670.0, delta)
	if not _struck:
		_struck = _hit_point(before, _source(), maxf(25.0, _half_width + 13.0), _source())


func _bridge_quill_path(reach: float) -> PackedVector2Array:
	var normal := get_floor_normal() if is_on_floor() else Vector2.UP
	var along := Vector2(-normal.y, normal.x)
	var rim := global_position + normal * 35.0
	return PackedVector2Array([_clip(rim, rim - along * reach), rim, _clip(rim, rim + along * reach)])


func _bridge_quills(u: float) -> void:
	# Los picos barren el canto que soporta al obsidionte, no el espacio
	# debajo. El dibujo nace del mismo segmento inclinado que causa daño.
	if not is_on_floor():
		_trace.clear()
		return
	var path := _bridge_quill_path(float(design.reach) * smoothstep(0.0, 0.70, u))
	_trace = PackedVector2Array([to_local(path[0]), to_local(path[1]), to_local(path[2])])
	if not _struck and u > 0.17:
		_struck = _hit_point(path[0], path[2], 23.0, path[1])


func _pulse(attack: String, u: float) -> void:
	if _big_tactic == &"contrapeso":
		_bridge_quills(u)
		return
	var origin := _source() if attack in ["ink", "spikes"] else global_position - Vector2(0, 28)
	var outer := float(design.reach)
	var radius := outer * smoothstep(0.0, 0.70, u)
	var ground_wave := attack in ["stomp", "slam"]
	var extent := _clip(origin, origin + Vector2(_turn * radius, 0))
	var extent2 := _clip(origin, origin - Vector2(_turn * radius, 0))
	_trace = PackedVector2Array([to_local(extent2), to_local(origin), to_local(extent)])
	if not _struck and u > 0.17:
		if ground_wave:
			_struck = _hit_point(extent2, extent, 25.0 if attack == "slam" else 19.0, origin)
		else:
			_struck = _hit_point(origin, origin, radius, origin)


func _throw(attack: String) -> void:
	var origin := _source() + Vector2(_turn * 15.0, -4.0)
	var aim := aimed_at - origin
	match attack:
		"banana":
			var toss := _banana_arc(origin)
			_add_projectile(origin, Vector2(toss.x, toss.y), 580.0, 1.55, 10.0)
		"nut":
			_add_projectile(origin, Vector2(_turn * 195.0, -80.0), 550.0, 1.6, 12.0)
		"gust":
			_add_projectile(origin, Vector2(_turn * 200.0, 0.0), 0.0, 1.02, 16.0)
		"volley":
			var vector := Vector2(_turn, clampf(aim.y / (absf(aim.x) + 35.0), -0.5, 0.5)).normalized()
			for angle in [-0.15, 0.15]:
				_add_projectile(origin, vector.rotated(angle) * 243.0, 100.0, 0.92, 9.0)
		"shards":
			for slope in [-0.39, 0.0, 0.39]:
				_add_projectile(origin, Vector2(_turn * 225.0, slope * 225.0), 0.0, 0.80, 8.0)
		"puff":
			_add_projectile(origin, Vector2(_turn * 172.0, -210.0), 460.0, 1.07, 15.0)


func _banana_arc(origin: Vector2) -> Vector3:
	var aim := aimed_at - origin
	var trip := clampf(0.67 + absf(aim.x) / 650.0, 0.68, 1.16)
	return Vector3(clampf(aim.x / trip, -265.0, 265.0), aim.y / trip - 290.0 * trip, trip)


func _guide_banana_arc(origin: Vector2) -> void:
	# La trayectoria que se ve al levantar el brazo procede de la
	# misma velocidad/peso del plátano y se corta en la primera rama.
	_locked_banana_arc.clear()
	var toss := _banana_arc(origin)
	var previous := origin
	for i in range(1, 8):
		var time := toss.z * float(i) / 8.0
		var at := origin + Vector2(toss.x * time, toss.y * time + 290.0 * time * time)
		if not _clear(previous, at):
			break
		_locked_banana_arc.append(at)
		previous = at


func _add_projectile(origin: Vector2, launch: Vector2, gravity: float, lifetime: float, radius: float) -> void:
	_attacks.append({"point": origin, "velocity": launch, "gravity": gravity, "ttl": lifetime, "radius": radius, "blocked": false})


func _advance_projectiles(delta: float) -> void:
	for i in range(_attacks.size() - 1, -1, -1):
		var shot: Dictionary = _attacks[i]
		var start: Vector2 = shot.point
		shot.velocity.y += float(shot.gravity) * delta
		var target := start + Vector2(shot.velocity) * delta
		var end := _clip(start, target)
		shot.ttl -= delta
		if not end.is_equal_approx(target) and design.attack == "nut" and shot.velocity.y > 0.0:
			var roll := end - Vector2(0, 10)
			if _clear(start, roll) and _clear(roll, roll + Vector2(signf(shot.velocity.x) * 17.0, 0.0)):
				shot.point = roll
				shot.velocity.y = 0
				shot.blocked = false
				continue
		if shot.ttl <= 0.0 or not end.is_equal_approx(target) \
				or _hit_point(start, end, float(shot.radius) + 14.0, start):
			_attacks.remove_at(i)
		else:
			shot.point = end


func _animate(delta: float) -> void:
	if is_instance_valid(player):
		_visual.reduced_motion = player.reduced_actor_motion
	var face := _direction
	if action in [Action.TELL, Action.STRIKE]:
		face = _turn
	var hint := action == Action.TELL
	var strike := action == Action.STRIKE
	var windup_pose := smoothstep(0.0, duration, duration - remaining) if hint else 0.0
	var strike_pose := 1.0 - smoothstep(0.0, duration, duration - remaining) if strike else 0.0
	_visual.action_tag = design.attack
	_visual.action_tell = move_toward(_visual.action_tell, windup_pose, delta * 8.0)
	_visual.action_strike = move_toward(_visual.action_strike, strike_pose, delta * 15.0)
	_visual.face_left((face < 0.0) != bool(design.get("faces_left", false)), true)
	_visual.advance(delta, velocity.x, not is_flyer() and is_on_floor(), hint or strike,
		hint, _pose_enters_view())
	var pitch := 0.0
	if hint:
		pitch = -0.10 * face * smoothstep(0, duration, duration - remaining)
	elif strike and str(design.attack) in BODY_STRIKES:
		pitch = clampf(velocity.y / 1150.0, -0.29, 0.29) * face
	_visual.rotation = lerpf(_visual.rotation, pitch, 1.0 - exp(-delta * 12.0))
	var squeeze := 0.88 if hint and design.attack in ["leap", "spikes", "breach", "slam"] else 1.0
	if hint and _big_tactic in [&"rodar", &"embestida", &"columna", &"raices"]:
		squeeze = lerpf(1.0, 0.86, windup_pose)
	if strike and _big_tactic == &"rodar":
		_visual.rotation = sin(clock * 21.0) * 0.21
		squeeze = 0.87
	if hint and design.attack == "tongue":
		# La papada se prepara antes del ataque, sin alterar la colisión
		# ni sustituir la animación articulada de mandíbula y patas.
		squeeze = 1.0 + 0.14 * windup_pose
	if action == Action.RECOVER:
		squeeze = lerpf(1.0, 0.91, clampf(remaining * 0.75, 0.0, 1.0))
	_visual.scale.y = lerpf(_visual.scale.y, _scale * squeeze, 1.0 - exp(-delta * 12.0))


func _draw() -> void:
	if design.is_empty() or not active:
		return
	if not entrance_ready and entrance_progress < 1.0:
		ENTRANCE_ART.draw(self, entrance_cue, entrance_progress, _height, is_flyer())
	var color: Color = design.color
	var attack: String = design.attack
	if action == Action.TELL:
		var progress := 1.0 - remaining / maxf(duration, 0.001)
		var glyph := Vector2(0, -_height - 20)
		# La silueta y geometría (no el color por sí solo) anuncian la acción.
		# La forma y el tiempo del aviso no cambian. Sombra suave detrás
		# del núcleo y un contorno cálido en lugar de un disco negro plano.
		if attack not in ["banana", "tongue", "breach"] and encounter_role == &"":
			_painted_orb(glyph, 12.0, Color("4a312a"), 0.90)
			draw_arc(glyph, 13, -PI / 2.0, -PI / 2.0 + TAU * progress, 20, Color("ffc982"), 3.0, true)
			draw_line(glyph - Vector2(0, 6), glyph + Vector2(0, 1), Color("fff3d4"), 2.8, true)
			draw_circle(glyph + Vector2(0, 6), 1.7, Color("fff3d4"), true)
		_draw_warning(attack, progress)
		if _big_tactic != &"":
			_draw_large_tell(attack, progress)
	elif action == Action.STRIKE and _trace.size() >= 2:
		if attack in HORIZONTAL:
			var thick := 12.0 if attack == "tongue" else 8.0
			var from := _trace[0]
			var to := _trace[1]
			var normal := from.direction_to(to).orthogonal()
			draw_line(from, to, Color(color.darkened(0.69), 0.78), thick + 3.0, true)
			draw_line(from, to, color.darkened(0.16), thick, true)
			draw_line(from + normal * 1.5, to + normal * 1.5, Color(color.lightened(0.22), 0.82), thick * 0.28, true)
			_painted_orb(to, thick * 0.5, color, 0.95)
		if attack in PULSE:
			var radius := _trace[1].distance_to(_trace[2])
			if _big_tactic == &"contrapeso":
				draw_line(_trace[0], _trace[2], Color("342939de"), 10.0, true)
				draw_line(_trace[0], _trace[2], color.lightened(0.28), 4.0, true)
				if radius > 21.0:
					for side in [0, 2]:
						for fraction in [0.48, 0.88]:
							_draw_ammo(14, _trace[1].lerp(_trace[side], fraction), 24.0)
			elif attack in ["stomp", "slam"]:
				draw_line(_trace[0], _trace[2], color.lightened(0.35), 8, true)
				if radius > 21.0:
					var spray := 15 if kind == "carbonujo" else (4 if kind == "venton" else 13)
					for end in [_trace[0], _trace[2]]:
						_draw_ammo(spray, end, 16.0)
			else:
				draw_arc(_trace[1], radius, 0, TAU, 28, color.lightened(0.26), 5, true)
				if radius > 21.0:
					# Acentos sobre el radio real. El límite se mantiene visible.
					var cell := 12 if kind == "tintapop" else 14
					for i in 6:
						var ray := Vector2.from_angle(i * TAU / 6.0)
						_draw_ammo(cell, _trace[1] + ray * (radius - 6.0), 15.0, ray.angle())
	if action == Action.STRIKE and _big_tactic == &"rodar":
		var radius := _height * 0.44
		draw_arc(Vector2(0, -radius), radius, clock * 12.0, clock * 12.0 + PI * 0.72,
			16, Color("f7c188ae"), 2.8, true)
		draw_arc(Vector2(0, -radius), radius + 4.0, clock * 12.0 + PI,
			clock * 12.0 + PI * 1.53, 12, Color("f4ad6773"), 1.8, true)
	for shot: Dictionary in _attacks:
		var point := to_local(Vector2(shot.point))
		var radius := float(shot.radius)
		if AMMO_CELLS.has(kind):
			var speed: Vector2 = shot.velocity
			var turn := 0.0
			var mirror := Vector2.ONE
			if attack == "gust":
				mirror.x = -1.0 if speed.x > 0 else 1.0
			elif attack == "shards" or kind == "resonajo":
				turn = speed.angle()
			elif not _visual.reduced_motion:
				turn = (clock * 6.0 if attack == "nut" else .55 * sin(clock * 5.0)) * signf(speed.x)
			_draw_ammo(AMMO_CELLS[kind], point, radius * 2.48, turn, mirror)
		else:
			_painted_orb(point, radius, color, 0.94)


func _draw_ammo(index: int, point: Vector2, width: float, turn: float = 0.0, mirror: Vector2 = Vector2.ONE) -> void:
	var source := Rect2((index % 4) * 80, floori(index / 4.0) * 80, 80, 80).grow(-1.0)
	draw_set_transform(point, turn, mirror)
	draw_texture_rect_region(AMMO, Rect2(Vector2.ONE * (-width * .5), Vector2.ONE * width), source)
	draw_set_transform(Vector2.ZERO, 0.0)


func _draw_large_tell(attack: String, progress: float) -> void:
	# La forma indica la maniobra: ni depender de color, ni añadir iconos.
	var warm := Color("ffe1a9")
	var dark := Color("423233c8")
	if _big_tactic == &"contrapeso":
		# El aviso sigue la superficie. La consulta de terreno se hace en
		# el paso físico, nunca desde este callback de dibujo.
		if _bridge_tell_path.size() != 3:
			return
		var from := to_local(_bridge_tell_path[0])
		var to := to_local(_bridge_tell_path[2])
		draw_dashed_line(from, to, dark, 6.0, 15.0, true, true)
		draw_dashed_line(from, to, warm, 2.6, 15.0, true, true)
	elif _big_tactic == &"pinza":
		var from := to_local(_locked_lateral_origin)
		var end := to_local(_locked_lateral_tip)
		var along := from.direction_to(end)
		var at := end - along * 22.0
		draw_arc(at, 17.0, along.angle() - 0.87, along.angle() + 0.87, 17, dark, 6.0, true)
		draw_arc(at, 17.0, along.angle() - 0.87, along.angle() + 0.87, 17, warm, 2.8, true)
	elif attack in ["charge"]:
		var x := _turn * (_half_width + 13.0 + progress * 19.0)
		for index in 3:
			var at := Vector2(x + _turn * index * 20.0, -18.0)
			var mark := PackedVector2Array([at + Vector2(-_turn * 10, -6), at, at + Vector2(-_turn * 10, 6)])
			draw_polyline(mark, dark, 6.0, true)
			draw_polyline(mark, warm, 2.7, true)
	else:
		var y := -10.0 - progress * 4.0
		draw_dashed_line(Vector2(-_half_width - 26, y), Vector2(_half_width + 26, y),
			dark, 6, 12, true, true)
		draw_dashed_line(Vector2(-_half_width - 26, y), Vector2(_half_width + 26, y),
			warm, 2.6, 12, true, true)



const ORB_TRIANGLES := [0, 1, 2, 0, 2, 3, 0, 3, 4, 0, 4, 5, 0, 5, 6, 0, 6, 7, 0, 7, 8, 0, 8, 9, 0, 9, 10, 0, 10, 11, 0, 11, 12, 0, 12, 13, 0, 13, 14, 0, 14, 15, 0, 15, 16, 0, 16, 1]

func _painted_orb(at: Vector2, radius: float, color: Color, strength: float) -> void:
	var mesh := PackedVector2Array([at - Vector2.ONE * radius * 0.22])
	var paint := PackedColorArray([Color(color.lightened(0.35), strength)])
	# Un abanico único y textura implícita de luz, sin círculos concéntricos.
	for i in 16:
		var normal := Vector2.from_angle(float(i) / 16.0 * TAU)
		mesh.append(at + normal * radius)
		var shade := (normal.dot(Vector2(-0.74, -0.67)) + 1.0) * 0.5
		paint.append(Color(color.darkened(0.48).lerp(color, shade * 0.54), strength * 0.83))
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), ORB_TRIANGLES, mesh, paint)


func _draw_warning(attack: String, progress: float) -> void:
	var ghost := Color(WARNING, 0.5 + 0.38 * progress)
	var reach := float(design.reach)
	if attack == "breach":
		_draw_surface_bubbles(progress, ghost)
	elif attack == "banana":
		_draw_banana_warning(progress, ghost)
	elif attack in HORIZONTAL:
		var from := to_local(_locked_lateral_origin)
		var to := to_local(_locked_lateral_tip)
		draw_dashed_line(from, to, Color("352618cf"), 7.0, 12.0, true, true)
		draw_dashed_line(from, to, ghost, 3.0, 12.0, true, true)
		if attack == "tongue":
			var throat := from + Vector2(-10 * _turn, 5)
			draw_arc(throat, 11.0 + progress * 7.0, 0, TAU, 22, Color(design.color, 0.80), 2.0, true)
	elif attack in ["charge", "drop", "dive", "torpedo"]:
		var origin := Vector2(0, -_height * 0.55)
		var aim := _attack_ray(to_global(origin)) * minf(reach, 220.0)
		if attack == "drop": aim = Vector2(0, minf(reach, 174.0))
		if attack == "dive": aim = Vector2(_turn * minf(reach, 220.0), minf(reach * 0.55, 102.0))
		var end := origin + aim
		draw_dashed_line(origin, end, Color("352618cf"), 6, 11, true, true)
		draw_dashed_line(origin, end, ghost, 3, 11, true, true)
	elif attack in PULSE and _big_tactic != &"contrapeso":
		draw_arc(Vector2(0, -20), reach, PI if attack in ["slam", "stomp"] else 0.0,
			TAU, 25, ghost, 2.5, true)
	elif attack == "shards":
		for slope in [-0.39, 0.0, 0.39]:
			var origin := Vector2(0, -_height * 0.55)
			draw_dashed_line(origin, origin + Vector2(_turn, slope) * reach, ghost, 2, 12, true, true)
	elif attack in RANGED:
		var target := to_local(aimed_at)
		draw_arc(target, 20.0 - progress * 7.0, 0, TAU, 19, ghost, 2.5, true)
	else:
		draw_arc(Vector2(0, -20), 29.0, PI, TAU, 17, ghost, 2.5, true)



func _draw_banana_warning(progress: float, ghost: Color) -> void:
	for at in _locked_banana_arc:
		_painted_orb(to_local(at), 3.3 + progress * 0.9, ghost, 0.85)
	# Bananeco ya levanta la fruta en sus dos poses. Solo se traza
	# la trayectoria fijada y el objeto sale en el instante de disparo.


func _draw_surface_bubbles(progress: float, ghost: Color) -> void:
	var y := float(design.get("surface_offset", 55.0)) + global_position.y - _home_global.y
	var x := clampf((aimed_at.x - takeoff.x) * 0.38, -40, 40)
	for n in 3:
		var ripple := 13.0 + n * 10.0 + progress * 9.0
		var center := Vector2(x, -y)
		draw_arc(center, ripple, PI, TAU, 22, Color("173a47da"), 5.2, true)
		draw_arc(center, ripple, PI, TAU, 22, ghost, 2.0, true)
	for n in 5:
		var rise := fposmod(progress + float(n) * 0.20, 1.0)
		var bubble := Vector2(x + sin(n * 2.4 + rise * TAU) * (7.0 + n), -y + 38.0 * (1.0 - rise))
		var radius := 3.5 + rise * 4.0
		draw_arc(bubble, radius, 0, TAU, 13, Color("173a47d0"), 4.0, true)
		draw_arc(bubble, radius, 0, TAU, 13, Color("d7fff1"), 1.8, true)
