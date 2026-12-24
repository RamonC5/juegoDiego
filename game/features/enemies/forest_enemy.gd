class_name ForestEnemy
extends CharacterBody2D
## Patrulla y combate separados de la animación articulada del raster 2D.

signal defeated(enemy: ForestEnemy, by_throw: bool)

const SPRITES: Dictionary = {
	"terron": preload("res://game/assets/textures/characters/terron/idle_v001.png"),
	"moflete": preload("res://game/assets/textures/characters/moflete/idle_v001.png"),
	"goteron": preload("res://game/assets/textures/characters/goteron/idle_v001.png"),
	"noctilo": preload("res://game/assets/textures/characters/noctilo/idle_v001.png"),
	"vainete": preload("res://game/assets/textures/characters/vainete/idle_v001.png"),
	"plumin": preload("res://game/assets/textures/characters/plumin/idle_v001.png"),
	"remiendo": preload("res://game/assets/textures/characters/remiendo/idle_v001.png"),
	"pinzote": preload("res://game/assets/textures/characters/pinzote/idle_v002.webp"),
	"chispero": preload("res://game/assets/textures/characters/chispero/idle_v002.webp"),
	"briznon": preload("res://game/assets/textures/characters/briznon/idle_v002.webp"),
}

var spawn_index: int = -1
var kind: String = "terron"
var patrol: Vector2 = Vector2(0, 200)
var player: DiegoPlayer
var active: bool = true
var defeated_by_mount: bool = false
var _mount_mouth: Vector2 = Vector2.ZERO
var _direction: float = -1.0
var _visual: EnemyVisual
var _scale: float = 1.0
var _height: float = 58.0
var _stomp: StompTarget
var _contact: Area2D
enum Behaviour { PATROL, NOTICE, CHASE, RETURN }
var behaviour: Behaviour = Behaviour.PATROL
## El origen elevado limita la patrulla; la persecución permite descender.
var platform_guard: bool = false
var movement_bounds: Vector2 = Vector2(-1000000, 1000000)
var _home: Vector2
var _home_global: Vector2
var _notice_seconds: float = 0.0
var _lost_seconds: float = 0.0
var _last_seen_x: float = 0.0
var _half_width: float = 52.0
var pursuit_bounds: Vector2 = Vector2(-1000000, 1000000)
## Zonas neutras de inicio/faroles, en coordenadas mundiales del nivel.
var sanctuaries: Array[Vector2] = []
## V2: territorio de los pies del héroe y del cuerpo de la criatura.
## Las regiones no alteran las colisiones ni el movimiento de Diego.
var fork_route_id: StringName = &""
var fork_regions: Array[Rect2] = []
var fork_excluded_regions: Array[Rect2] = []

func fork_target_allowed(at: Vector2) -> bool:
	if not fork_regions.is_empty():
		return fork_regions.any(func(rect: Rect2): return rect.has_point(at))
	return not fork_excluded_regions.any(func(rect: Rect2): return rect.has_point(at))

const SANCTUARY_RADIUS: float = 112.0
const SANCTUARY_HEIGHT: float = 118.0
const SIMULATION_RANGE: float = 2200.0
const CHASE_LEASH: float = 570.0
const FLIGHT_EXCURSION: float = 108.0
const FLIGHT_MAX_RISE: float = 34.0
const FLIGHT_MAX_DIVE: float = 22.0
var _motion: Vector4
var _airborne: bool
var _stomp_height: float
var _has_pursued: bool = false
var _return_x: float = 0.0
var _roaming_patrol: Vector2
var _last_floor_y: float = 0.0
var _last_seen_y: float = 0.0
var _drop_direction: float = 0.0
var _support_span: Vector2
var _support_rid: RID
## El reloj de vuelo mantiene la vuelta suave a la trayectoria de patrulla.
var flight_seconds: float = 0.0
const FLIGHT_BOB: float = 12.0


func _ready() -> void:
	_home = position
	_home_global = global_position
	_return_x = _home.x
	_last_floor_y = _home.y
	_roaming_patrol = patrol
	_motion = EnemyPursuitProfiles.motion(kind)
	_airborne = is_flyer()
	var anatomy := _body_spec()
	_half_width = anatomy.x
	_height = anatomy.y
	_stomp_height = anatomy.w
	collision_layer = 4
	collision_mask = 1
	if _airborne:
		motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	var body := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	# Las alas y partes flexibles no amplían la zona de daño.
	rectangle.size = Vector2(_half_width * 2.0, anatomy.z)
	body.shape = rectangle
	body.position.y = -anatomy.z / 2.0 - (4.0 if _airborne else 0.0)
	add_child(body)
	_visual = EnemyVisual.new()
	_visual.configure(_visual_id(), _sprite_texture(), _visual_spec())
	var atlas := _visual.texture as AtlasTexture
	_scale = (_height + 8.0) / atlas.region.size.y
	_visual.scale = Vector2.ONE * _scale
	_visual.phase = fposmod(position.x * 0.017, TAU)
	add_child(_visual)
	_stomp = StompTarget.new()
	_stomp.position.y = -_stomp_height
	_stomp.collision_layer = 64
	_stomp.collision_mask = 0
	_stomp.half_width = _half_width + (7.0 if _airborne else (6.0 if kind == "moflete" else 2.0))
	_stomp.top_tolerance = 16.0
	var sensor_shape := CollisionShape2D.new()
	var top := RectangleShape2D.new()
	top.size = Vector2(_stomp.half_width * 2.0 + (0.0 if _airborne else (-2.0 if kind == "moflete" else 2.0)), 18)
	sensor_shape.shape = top
	_stomp.add_child(sensor_shape)
	add_child(_stomp)
	_stomp.stomped.connect(func(_hero: Node2D): defeat(false))
	_contact = Area2D.new()
	_contact.collision_layer = 0
	_contact.collision_mask = 2
	var contact_shape := CollisionShape2D.new()
	contact_shape.shape = rectangle
	contact_shape.position = body.position
	_contact.add_child(contact_shape)
	add_child(_contact)
	if _airborne:
		position = flight_position(0.0)


func _body_spec() -> Vector4:
	return EnemyPursuitProfiles.body(kind)


func _sprite_texture() -> Texture2D:
	return SPRITES[kind]


## Las variantes locales pueden usar el aspecto de otro raster sin cambiar el ID lógico.
func _visual_id() -> String:
	return kind


func _visual_spec() -> Dictionary:
	return {}


func is_flyer() -> bool:
	return kind in EnemyPursuitProfiles.FLYERS


func ground_edge_margin() -> float:
	return _body_spec().x + 8.0


func has_visible_art() -> bool:
	if not is_instance_valid(_visual) or not _visual.is_visible_in_tree():
		return false
	var atlas := _visual.texture as AtlasTexture
	return atlas != null and atlas.atlas != null and atlas.region.has_area()


func _physics_process(delta: float) -> void:
	if not active:
		return
	if is_instance_valid(player):
		_visual.reduced_motion = player.reduced_actor_motion
	# Los enemigos lejanos suspenden rayos, sensores de control y animación.
	if is_instance_valid(player) and absf(player.global_position.x - global_position.x) > SIMULATION_RANGE:
		if behaviour == Behaviour.NOTICE or behaviour == Behaviour.CHASE:
			behaviour = Behaviour.RETURN
		return
	_update_awareness(delta)
	if _airborne:
		_advance_flight(delta)
	else:
		_advance_ground(delta)
	_check_contact()


func _update_awareness(delta: float) -> void:
	if not is_instance_valid(player) or player.dead or player.celebrating or _inside_sanctuary(player.global_position):
		if behaviour != Behaviour.PATROL:
			behaviour = Behaviour.RETURN
		return
	if can_see_player():
		_last_seen_x = player.global_position.x
		_last_seen_y = player.global_position.y
		_lost_seconds = 0.0
		if behaviour == Behaviour.PATROL or behaviour == Behaviour.RETURN:
			behaviour = Behaviour.NOTICE
			_notice_seconds = _motion.w
	elif behaviour == Behaviour.NOTICE:
		# Ocultarse al ver el aviso cancela el arranque.
		behaviour = Behaviour.RETURN
	elif behaviour == Behaviour.CHASE:
		_lost_seconds += delta
		# Si Diego bajó de una repisa, llegar al borde requiere algo más de tiempo.
		var search_seconds: float = 3.5 if not _airborne and _last_seen_y > global_position.y + 32.0 else 1.15
		if _lost_seconds > search_seconds:
			behaviour = Behaviour.RETURN
	if behaviour == Behaviour.NOTICE:
		_notice_seconds = maxf(0.0, _notice_seconds - delta)
		if _notice_seconds <= 0.0:
			behaviour = Behaviour.CHASE


func _advance_ground(delta: float) -> void:
	var speed: float = _motion.x
	match behaviour:
		Behaviour.NOTICE:
			_direction = signf(_last_seen_x - global_position.x)
			speed = 0.0
		Behaviour.CHASE:
			_has_pursued = true
			_direction = _chase_direction()
			speed = _motion.y
		Behaviour.RETURN:
			_direction = signf(_return_x - position.x)
			if absf(position.x - _return_x) < 12.0:
				behaviour = Behaviour.PATROL
				_direction = 1.0 if is_zero_approx(_direction) else _direction
		Behaviour.PATROL:
			if position.x <= _roaming_patrol.x:
				_direction = 1.0
			elif position.x >= _roaming_patrol.y:
				_direction = -1.0
	if not _can_step(_direction, speed * delta):
		if behaviour == Behaviour.PATROL:
			_direction *= -1.0
		else:
			speed = 0.0
	# Acelerar y frenar antes de correr evita cambios instantáneos de velocidad.
	var acceleration: float = 600.0 if behaviour == Behaviour.CHASE else 380.0
	velocity.x = move_toward(velocity.x, _direction * speed, acceleration * delta)
	if not _can_step(signf(velocity.x), absf(velocity.x) * delta):
		velocity.x = 0.0
	velocity.y = minf(velocity.y + 1700.0 * delta, 900.0)
	move_and_slide()
	_update_support()
	var bounds: Vector2 = _ground_bounds()
	position.x = clampf(position.x, bounds.x, bounds.y)
	if is_on_floor() and position.y > _last_floor_y + 32.0:
		# Tras bajar, regresar y patrullar desde el nuevo suelo, sin intentar subir ni teletransportarse.
		_return_x = position.x
		_roaming_patrol = Vector2(position.x - 120.0, position.x + 120.0)
		_drop_direction = 0.0
	if is_on_floor():
		_last_floor_y = position.y
	if is_on_wall() and behaviour == Behaviour.PATROL:
		_direction *= -1.0
	_update_visual(delta, get_real_velocity().x, is_on_floor())


func _update_visual(delta: float, horizontal_speed: float, grounded: bool) -> void:
	_visual.face_left(horizontal_speed < 0.0 if absf(horizontal_speed) > 5.0 else _direction < 0.0, true)
	_visual.advance(delta, horizontal_speed, grounded, behaviour in [Behaviour.NOTICE, Behaviour.CHASE], behaviour == Behaviour.NOTICE)


func _check_contact() -> void:
	if not is_instance_valid(player) or player.dead or player.celebrating or _inside_sanctuary(player.global_position):
		return
	# El sensor de pies tiene precedencia en las caídas limpias.
	if _contact.overlaps_body(player) and player.global_position.y > global_position.y - _stomp_height + _stomp.top_tolerance:
		player.take_damage(global_position)


func can_see_player() -> bool:
	if not is_instance_valid(player) or player.dead or player.celebrating:
		return false
	var target: Vector2 = player.global_position
	if _inside_sanctuary(target):
		return false
	var difference: Vector2 = target - global_position
	if absf(difference.x) > _motion.z or difference.y < (-185.0 if _airborne else -160.0) or difference.y > (230.0 if _airborne else 440.0):
		return false
	if absf(target.x - _home_global.x) > CHASE_LEASH:
		return false
	var chest_height: float = 30.0 if player.crouching else 52.0
	var from: Vector2 = global_position - Vector2(0, _stomp_height * 0.65)
	var to: Vector2 = target - Vector2(0, chest_height)
	var query := PhysicsRayQueryParameters2D.create(from, to, 1)
	query.exclude = [get_rid()]
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()


func _inside_sanctuary(at: Vector2) -> bool:
	if not fork_target_allowed(at):
		return true
	for safe: Vector2 in sanctuaries:
		if absf(at.x - safe.x) <= SANCTUARY_RADIUS and absf(at.y - safe.y) <= SANCTUARY_HEIGHT:
			return true
	return false


func _can_approach_sanctuary(at: Vector2) -> bool:
	# La criatura no cruza el separador. Si la geometría móvil la sacó de
	# su región, puede regresar por sus propios medios, sin teletransporte.
	if not fork_target_allowed(at) and fork_target_allowed(global_position):
		return false
	for safe: Vector2 in sanctuaries:
		if absf(at.y - safe.y) > SANCTUARY_HEIGHT:
			continue
		var distance: float = absf(at.x - safe.x)
		if distance < SANCTUARY_RADIUS + _half_width and distance < absf(global_position.x - safe.x):
			return false
	return true


func _ground_bounds() -> Vector2:
	if not _has_pursued:
		return movement_bounds
	return Vector2(maxf(pursuit_bounds.x, _home.x - CHASE_LEASH), minf(pursuit_bounds.y, _home.x + CHASE_LEASH))


func _can_step(direction: float, advance: float) -> bool:
	if is_zero_approx(direction):
		return true
	var next_x: float = position.x + direction * advance
	var bounds: Vector2 = _ground_bounds()
	if next_x < bounds.x or next_x > bounds.y or not _can_approach_sanctuary(global_position + Vector2(direction * advance, 0.0)):
		return false
	if not is_on_floor():
		return true
	var probe := global_position + Vector2(direction * (_half_width + advance + 10.0), -12.0)
	var query := PhysicsRayQueryParameters2D.create(probe, probe + Vector2(0, 55), 1)
	query.exclude = [get_rid()]
	if not get_world_2d().direct_space_state.intersect_ray(query).is_empty():
		return true
	if behaviour != Behaviour.CHASE or _last_seen_y < position.y - 24.0:
		return false
	return _has_lower_landing(direction, advance)


func _has_lower_landing(direction: float, advance: float) -> bool:
	if not _support_rid.is_valid():
		return false
	# El centro debe superar todo el borde antes de caer. El apoyo actual no cuenta
	# como aterrizaje; así se admiten terrazas estrechas sin confundirlas con un vacío.
	var landing_x: float = _support_span.y + _half_width + advance + 2.0 if direction > 0.0 else _support_span.x - _half_width - advance - 2.0
	var landing_local: float = position.x + landing_x - global_position.x
	var bounds := _ground_bounds()
	if landing_local < bounds.x or landing_local > bounds.y:
		return false
	var from := Vector2(landing_x, global_position.y - 12.0)
	var query := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, 440), 1)
	query.exclude = [get_rid(), _support_rid]
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
	return not hit.is_empty() and _can_approach_sanctuary(hit.position)


func _update_support() -> void:
	if not is_on_floor():
		return
	for index in get_slide_collision_count():
		var collision: KinematicCollision2D = get_slide_collision(index)
		if collision.get_normal().y > -0.7:
			continue
		var collider := collision.get_collider() as CollisionObject2D
		if collider == null:
			continue
		var shape_owner: int = collider.shape_find_owner(collision.get_collider_shape_index())
		var shape_node := collider.shape_owner_get_owner(shape_owner) as CollisionShape2D
		if shape_node == null or not shape_node.shape is RectangleShape2D:
			continue
		var rectangle := shape_node.shape as RectangleShape2D
		var rect: Rect2 = shape_node.global_transform * Rect2(-rectangle.size / 2.0, rectangle.size)
		if _support_rid != collider.get_rid():
			_drop_direction = 0.0
		_support_rid = collider.get_rid()
		_support_span = Vector2(rect.position.x, rect.end.x)
		return


func _chase_direction() -> float:
	if not is_on_floor() and not is_zero_approx(_drop_direction):
		return _drop_direction
	if _last_seen_y > position.y + 32.0 and _support_rid.is_valid():
		if is_zero_approx(_drop_direction):
			if _last_seen_x < _support_span.x:
				_drop_direction = -1.0
			elif _last_seen_x > _support_span.y:
				_drop_direction = 1.0
			else:
				_drop_direction = -1.0 if position.x - _support_span.x < _support_span.y - position.x else 1.0
			if not _has_lower_landing(_drop_direction, 3.0) and _has_lower_landing(-_drop_direction, 3.0):
				_drop_direction *= -1.0
		return _drop_direction
	return signf(_last_seen_x - global_position.x)


func reset_awareness() -> void:
	behaviour = Behaviour.PATROL
	position = _home
	velocity = Vector2.ZERO
	_has_pursued = false
	_support_rid = RID()
	_support_span = Vector2.ZERO
	_return_x = _home.x
	_last_floor_y = _home.y
	_roaming_patrol = patrol
	_drop_direction = 0.0
	_notice_seconds = 0.0
	_lost_seconds = 0.0
	if _airborne:
		flight_seconds = 0.0
		position = flight_position(0.0)
	reset_physics_interpolation()


func flight_position(seconds: float) -> Vector2:
	var phase: float = float(maxi(spawn_index, 0)) * 1.41
	var period: float = 12.0 + float(maxi(spawn_index, 0) % 3)
	var cycle: float = seconds * TAU / period + phase
	var center: float = (patrol.x + patrol.y) * 0.5
	var radius: float = (patrol.y - patrol.x) * 0.5
	return Vector2(center + sin(cycle) * radius, _home.y + sin(cycle * 2.0 + phase) * FLIGHT_BOB)


func _advance_flight(delta: float) -> void:
	var previous: Vector2 = position
	flight_seconds += delta
	var route_point := flight_position(flight_seconds)
	var target: Vector2 = route_point
	var speed: float = _motion.x
	match behaviour:
		Behaviour.PATROL:
			# Seguir el reloj de autoría con cuerpo real; nunca atravesar un obstáculo.
			var route_speed: float = absf(patrol.y - patrol.x) * PI / 12.0 + 14.0
			speed = maxf(_motion.x, route_speed)
		Behaviour.NOTICE:
			_direction = signf(_last_seen_x - global_position.x)
			target = position
		Behaviour.CHASE:
			var local_target := position + Vector2(_last_seen_x, _last_seen_y - 32.0) - global_position
			var lower: float = maxf(pursuit_bounds.x, minf(patrol.x, patrol.y) - FLIGHT_EXCURSION)
			var upper: float = minf(pursuit_bounds.y, maxf(patrol.x, patrol.y) + FLIGHT_EXCURSION)
			target.x = clampf(local_target.x, lower, upper)
			target.y = clampf(local_target.y, _home.y - FLIGHT_MAX_RISE, _home.y + FLIGHT_MAX_DIVE)
			speed = _motion.y
		Behaviour.RETURN:
			speed = _motion.y * 0.88
	var next: Vector2 = position.move_toward(target, speed * delta)
	if _can_approach_sanctuary(global_position + (next - position)):
		if not next.is_equal_approx(position):
			move_and_collide(next - position)
	if behaviour == Behaviour.RETURN and position.distance_to(route_point) < 2.0:
		behaviour = Behaviour.PATROL
	velocity = (position - previous) / delta if delta > 0.0 else Vector2.ZERO
	if absf(velocity.x) > 2.0:
		_direction = signf(velocity.x)
	_update_visual(delta, velocity.x, false)


func receive_thrown_hit(object: ThrowableObject) -> void:
	if active and object.can_cause_thrown_damage():
		defeat(true)


## Centro del contacto real, no el extremo de un ala o apéndice visual.
func mount_target_point() -> Vector2:
	return _contact.get_child(0).global_position


func defeat_by_mount(mouth: Vector2) -> bool:
	if not active or is_queued_for_deletion():
		return false
	defeated_by_mount = true
	_mount_mouth = mouth
	defeat(false)
	return not active


func defeat(by_throw: bool) -> void:
	if not active:
		return
	active = false
	_stomp.enabled = false
	set_deferred("collision_layer", 0)
	_contact.set_deferred("monitoring", false)
	defeated.emit(self, by_throw)
	var tween := create_tween()
	if defeated_by_mount:
		# Solo se recoge la silueta. No trasladar el cuerpo ni sus sensores.
		var where := _visual.position + to_local(_mount_mouth) - to_local(mount_target_point())
		tween.set_parallel()
		tween.tween_property(_visual, "position", where, 0.12).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		tween.tween_property(_visual, "scale", Vector2.ONE * (_scale * 0.18), 0.12)
		tween.tween_property(_visual, "modulate:a", 0.0, 0.12)
		tween.chain().tween_callback(queue_free)
		return
	# El reloj de las articulaciones ya está detenido. El centro de masa
	# se eleva con el lanzamiento y baja en el pisotón, sin mover sensores.
	var rest := _visual.position
	var direction := 1.0 if _visual.flip_h else -1.0
	if _visual.reduced_motion:
		tween.tween_property(_visual, "scale", Vector2(1.04, 0.27) * _scale, 0.14)
		tween.tween_interval(0.22)
	elif by_throw:
		var shove := Vector2(direction * 13.0, -minf(24, _height * .38))
		tween.tween_property(_visual, "position", rest + shove, .14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(_visual, "rotation", direction * .39, .14)
		tween.parallel().tween_property(_visual, "scale", Vector2(.88, 1.06) * _scale, .14)
		tween.tween_property(_visual, "position", rest + Vector2(shove.x * 1.4, 0), .22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tween.parallel().tween_property(_visual, "rotation", direction * .75, .22)
		tween.parallel().tween_property(_visual, "scale", Vector2.ONE * _scale * .62, .22)
	else:
		var breadth := 1.19 if _half_width > 28.0 else 1.35
		tween.tween_property(_visual, "scale", Vector2(breadth, .18) * _scale, .14).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tween.tween_property(_visual, "scale", Vector2(1.14, .26) * _scale, .09)
		tween.tween_property(_visual, "scale", Vector2(1.24, .20) * _scale, .13)
	tween.tween_property(_visual, "modulate:a", 0.0, 0.25)
	tween.tween_callback(queue_free)



