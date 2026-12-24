class_name DiegoPlayer
extends CharacterBody2D

signal health_changed(health: int)
signal defeated
signal jumped
signal bounced
signal object_released
signal state_changed(state: StringName)
signal swimming_changed(underwater: bool)

@export var tuning: PlayerTuning = preload("res://game/features/player/default_tuning.tres")
@export var maximum_health: int = 3
@export var fall_limit_y: float = 1100.0

@onready var controls: PlayerInputSource = $InputSource
@onready var swim_rig = $Facing/SwimRig
@onready var sprite: AnimatedSprite2D = $Facing/Sprite
@onready var facing_node: Node2D = $Facing
@onready var hand: Marker2D = $Facing/Hand
@onready var pickup_sensor: Area2D = $PickupSensor
@onready var foot_sensor: Area2D = $FootSensor
@onready var body_collision: CollisionShape2D = $CollisionShape2D

const PAINT := preload("res://game/features/player/painted_light.gd")
const VINE_RIG := preload("res://game/features/player/vine_rig.gd")
var _vine_rig: VINE_RIG
const GESTURES := preload("res://game/assets/textures/remaster/diego.webp")
const GESTURE_CELL := Vector2(320, 384)
const GESTURE_PIVOTS := [Vector2(160, 375), Vector2(160, 375), Vector2(146, 375), Vector2(151, 375)]

var reduced_actor_motion := false
var _art_lean := 0.0
var _travel := preload("res://game/features/player/travel_effects.gd").new()

var health: int = 3
var facing: float = 1.0
var held_object: ThrowableObject
## Solo la aventura de Bosque con montura asigna este campo.
var forest_ride_mount: ForestRideMount
## Referencia exclusiva de aventuras; no sustituye Acción en entrenamientos.
var exit_gate: KeyExitDoor
var exit_key_insertion_active := false
var exit_key_slot := -1
var _exit_key_sprite: Sprite2D
var _exit_key_tip_local := Vector2.ZERO
var _exit_key_progress := 0.0
var _exit_key_target := Vector2.ZERO
const EXIT_SHOULDER := Vector2(6.144, -66.432)
# La pose sentada aprobada apoya la cadera detrás del eje de Ramón.
const EXIT_MOUNT_RIG_OFFSET := Vector2(-5.0, 0.0)
const EXIT_ARM_REACH := 28.0
const EXIT_KEY_LENGTH := 16.0
# Puntos medidos visualmente sobre los iconos recortados de cada
# material, en el cuello de la empuñadura y el extremo del paletón.
# Las tres llaves de ramas tienen inclinaciones diferentes.
const EXIT_KEY_ANCHORS := {
	&"arenisca": [Vector2(0.43, 0.40), Vector2(0.91, 0.90)],
	&"coral": [Vector2(0.44, 0.38), Vector2(0.93, 0.94)],
	&"cristal": [Vector2(0.43, 0.40), Vector2(0.94, 0.91)],
	&"hielo": [Vector2(0.43, 0.40), Vector2(0.94, 0.90)],
	&"obsidiana": [Vector2(0.43, 0.40), Vector2(0.92, 0.91)],
	&"plumas": [Vector2(0.43, 0.40), Vector2(0.93, 0.94)],
	&"raices": [Vector2(0.43, 0.40), Vector2(0.94, 0.92)],
}
const EXIT_BRANCH_ANCHORS := [
	[Vector2(0.45, 0.43), Vector2(0.82, 0.95)],
	[Vector2(0.44, 0.42), Vector2(0.79, 0.95)],
	[Vector2(0.45, 0.43), Vector2(0.76, 0.95)],
]
var invulnerability: float = 0.0
var dead: bool = false
var celebrating: bool = false
var crouching: bool = false
var motion_state: StringName = &"idle"
var _coyote: float = 0.0
var _buffer: float = 0.0
var _jump_cut_allowed: bool = false
## El impulso inicial y una única corrección aérea se renuevan al apoyar o agarrar.
var jumps_used: int = 0
var _buffered_tap_jump: bool = false
var _air_jump_pose: float = 0.0
var _bounce_airborne: bool = false
var _action: StringName = &""
var _action_time: float = 0.0
var _pending_object: ThrowableObject
var _release_done: bool = false
var _defeat_notified: bool = false
var _landing: float = 0.0
var _visual_scales: Dictionary = {}
var _standing_shape: CapsuleShape2D
var _crouching_shape: CapsuleShape2D
var _standing_body_position: Vector2
var _standing_hand_position: Vector2
var _standing_pickup_position: Vector2
## Agarre aéreo y salto entre lianas móviles, sin botones añadidos.
var swinging_vines: Array[ForestSwingingVine] = []
var attached_vine: ForestSwingingVine
var _recent_vine: ForestSwingingVine
var _vine_regrab_seconds: float = 0.0
var _vine_jump_lock: float = 0.0
var _vine_attach_offset: Vector2 = Vector2.ZERO
var _vine_momentum_seconds: float = 0.0
var vine_climb_distance: float = 0.0
## Solo Costa de Coral proporciona canales. El resto de escenas jamás entra
## en esta rama de física y conserva sus acciones y fuerzas de tierra.
var swim_waters: Array[CoralWater] = []
var _wade_depth: float
var _direct_motion := false
var _stride_seconds := 0.0
var _stride_sign := 0.0
var ice_rink_active := false
const ICE_MIN_SPEED := 128.0
var swim_water: CoralWater
var _swim_ferry: ForestMovingPlatform
var _swim_kick_seconds: float
var _swim_angle: float
var _swim_visible_angle: float
var _swim_stroke: float
var _swim_effort: float
var _swim_aim := Vector2.RIGHT
var _swim_throw_aim := Vector2.RIGHT
## Solo CoralStage de las tres aventuras normales activa el impulso.
## El actor no conoce las especies; el nivel resuelve la cápsula ofensiva
## barrida en su propio medio, sin modificar los sensores del jugador.
enum SwimCombatPhase { IDLE, PREPARE, ACTIVE, RECOVER }
var coral_combat_enabled := false
var swim_combat_resolver: Callable
var swim_combat_phase: SwimCombatPhase = SwimCombatPhase.IDLE
var swim_combat_aim := Vector2.RIGHT
var swim_combat_serial := 0
var swim_combat_outcome: StringName = &""
var swim_combat_elapsed := 0.0
var swim_combat_cooldown := 0.0
var _swim_combat_hold_blocked := false
var _swim_combat_entry_grace := 0.0
var _swim_combat_feedback := 0.0
var _swim_combat_contact := Vector2.ZERO
var _swim_combat_candidate := Vector2.ZERO
var _swim_combat_effects: Array[Dictionary] = []
var _swim_combat_bubble_clock := 0.0
const SWIM_COMBAT_PREP := 0.12
const SWIM_COMBAT_ACTIVE := 0.22
const SWIM_COMBAT_RECOVER := 0.40
const SWIM_COMBAT_REARM := 0.82
const SWIM_COMBAT_SPEED := 415.0
const SWIM_COMBAT_RADIUS := 14.0
const SWIM_COMBAT_DEAD_ZONE := 0.24
var paraglider_pose_active := false
var _paraglider_pitch := 0.0
var _paraglider_cycle := 0.0
const FLIGHT_RIG := preload("res://game/features/player/paraglider_rig.gd")
const FLIGHT_ART := preload("res://game/features/levels/biomes/paraglider_art.gd")
var flight_rig: FLIGHT_RIG
var paraglider_realistic := false
var paraglider_deploy := 0.0
var paraglider_bank := 0.0
var _paraglider_direction := 1.0
var _paraglider_brake := 0.0
var _paraglider_lift := 0.0
const SWIM_HORIZONTAL := 232.0
const SWIM_DESCEND := 218.0
const SWIM_RISE := 272.0
const SWIM_TURN_SPEED := 14.0
const SWIM_HEADING_DEAD_ZONE := 0.10
# Punto del pecho de la pose aprobada de caída, en píxeles de escena.
# Está por encima del origen de los pies; también ancla la mano que lleva objetos.
const SWIM_PIVOT := Vector2(0, -60)
# Calado de los pies a flote: el pecho gira en -60 y el centro de la
# cápsula está en -49. La cabeza puede respirar, pero el torso y las
# extremidades no pueden avanzar horizontalmente sobre el plano del mar.
const SWIM_SURFACE_DRAFT := 84.0
const SWIM_SHALLOW_DRAFT := 12.0
const SWIM_BEACH_BLEND := 340.0
const SWIM_CHANNEL_BLEND := 260.0
const VINE_TOP_MARGIN: float = 48.0
const VINE_HAND_OFFSET: Vector2 = Vector2(0, -118.56)
const VINE_SPRITE_GRIP: Vector2 = Vector2(697, 149)
const VINE_SPRITE_PIVOT: Vector2 = Vector2(697, 1137)


func _ready() -> void:
	health = maximum_health
	controls.gate_action_context = _exit_gate_action_available
	# Cada instancia conserva sus propias formas; el recurso de la escena no se modifica.
	_standing_shape = body_collision.shape.duplicate() as CapsuleShape2D
	_crouching_shape = _standing_shape.duplicate() as CapsuleShape2D
	_crouching_shape.height = clampf(tuning.crouch_height, _standing_shape.radius * 2.0, _standing_shape.height)
	body_collision.shape = _standing_shape
	_standing_body_position = body_collision.position
	_standing_hand_position = hand.position
	_standing_pickup_position = pickup_sensor.position
	_visual_scales = JSON.parse_string(FileAccess.get_file_as_string(
		"res://game/features/player/animation_scales.json"))
	_add_gestures()
	sprite.frame_changed.connect(_fit_gesture)
	sprite.frame_changed.connect(_animation_marker)
	_play(&"idle")


func _add_gestures() -> void:
	# Solo se amplía la copia del jugador. La portada, las miniaturas y los
	# marcadores de recogida y suelta conservan la secuencia de autoría.
	var frames := sprite.sprite_frames.duplicate() as SpriteFrames
	var drawings: Array[AtlasTexture] = []
	for i in 4:
		var drawing := AtlasTexture.new()
		drawing.atlas = GESTURES
		drawing.region = Rect2(Vector2(i % 2, i >> 1) * GESTURE_CELL, GESTURE_CELL)
		drawing.filter_clip = true
		drawings.append(drawing)
	# Tras dos respiraciones levanta la mano y ajusta las gafas al parpadear.
	var idle := &"idle"
	frames.set_frame(idle, 0, frames.get_frame_texture(idle, 0), 4.0)
	frames.set_frame(idle, 3, frames.get_frame_texture(idle, 3), 2.5)
	for index in [0, 1, 3, 0]:
		frames.add_frame(idle, frames.get_frame_texture(idle, index), 1.8)
	frames.add_frame(idle, drawings[0], 0.9)
	frames.add_frame(idle, drawings[1], 0.95)
	frames.add_frame(idle, drawings[0], 1.35)
	# Tras el puño y los brazos alzados, saluda sin repetir el salto.
	for index in [2, 3, 2, 3, 2]:
		frames.add_frame(&"victory", drawings[index], 1.65)
	sprite.sprite_frames = frames


func _fit_gesture() -> void:
	var action := sprite.animation
	if action != &"idle" and action != &"victory":
		return
	var frame := sprite.sprite_frames.get_frame_texture(action, sprite.frame) as AtlasTexture
	if frame != null and frame.atlas == GESTURES:
		var index := int(frame.region.position.x / GESTURE_CELL.x) + 2 * int(frame.region.position.y / GESTURE_CELL.y)
		sprite.scale = Vector2.ONE * (112.0 / 363.0)
		sprite.offset = -GESTURE_PIVOTS[index]
	else:
		sprite.scale = Vector2.ONE * float(_visual_scales[String(action)])
		sprite.offset = Vector2(-512, -900)


func _physics_process(delta: float) -> void:
	invulnerability = maxf(0.0, invulnerability - delta)
	_landing = maxf(0.0, _landing - delta)
	_air_jump_pose = maxf(0.0, _air_jump_pose - delta)
	# El giro gráfico no mueve el pivote del cuerpo, mano ni cápsula.
	# Solo inclinamos la hoja de dibujo y nunca mientras lleva un objeto.
	_tick_art_pose(delta)
	if reduced_actor_motion:
		_travel.clear()
	else:
		var running := is_on_floor() and not controls.swimming and not _riding() and not dead and not celebrating
		_travel.advance(delta, global_position, velocity.x if running else 0.0, _wade_depth > 0.0, ice_rink_active)
	queue_redraw()
	if celebrating:
		if crouching and can_stand():
			_set_crouching(false)
		velocity.x = 0.0
		_apply_gravity(delta)
		move_and_slide()
		return
	if dead:
		_apply_gravity(delta)
		move_and_slide()
		_action_time += delta
		if _action_time >= 0.9 and not _defeat_notified:
			_defeat_notified = true
			defeated.emit()
		return

	_vine_regrab_seconds = maxf(0.0, _vine_regrab_seconds - delta)
	_vine_jump_lock = maxf(0.0, _vine_jump_lock - delta)
	_vine_momentum_seconds = maxf(0.0, _vine_momentum_seconds - delta)
	if is_instance_valid(attached_vine):
		_swing_on_vine(delta)
		return
	if (not swim_waters.is_empty() or is_instance_valid(swim_water)) and _try_swim(delta):
		return

	var was_grounded: bool = is_on_floor() and not _bounce_airborne
	_bounce_airborne = false
	var previous_feet: Vector2 = global_position
	_update_crouch(was_grounded)
	if was_grounded:
		jumps_used = 0
		_coyote = tuning.coyote_seconds
	else:
		_coyote = maxf(0.0, _coyote - delta)
		if _coyote <= 0.0:
			jumps_used = maxi(jumps_used, 1)
	_buffer = maxf(0.0, _buffer - delta)
	if controls.consume(&"jump"):
		_buffer = tuning.jump_buffer_seconds
		_buffered_tap_jump = controls.consumed_tap_jump
	if crouching:
		# Mantener abajo no acumula saltos para cuando se suelte el gesto.
		_buffer = 0.0
		controls.discard_jumps()
	var before_ground_input := velocity.x
	var axis: float = controls.horizontal()
	_update_stride(axis, was_grounded, delta)
	var action_was_running: bool = not _action.is_empty()
	# Lanzar en vuelo conserva dirección, aceleración y el segundo salto.
	var airborne_throw: bool = _action == &"throw" and not was_grounded
	if _action.is_empty() or airborne_throw:
		if not is_zero_approx(axis):
			facing = signf(axis)
		facing_node.scale.x = facing
		var speed: float = tuning.run_speed if controls.automatic_run or controls.held(&"run") else tuning.walk_speed
		if _direct_motion and controls.automatic_run and not controls.held(&"run") and not ice_rink_active:
			# La carrera larga conserva el alcance de las fases existentes. Cerca
			# de un borde se puede andar unos pasos sin un botón adicional.
			speed = lerpf(tuning.walk_speed, tuning.run_speed, smoothstep(0.06, 0.32, _stride_seconds))
		if is_instance_valid(held_object):
			speed *= 0.82
		if crouching:
			speed = tuning.crouch_speed
		var acceleration: float = tuning.acceleration if was_grounded else tuning.air_acceleration
		if is_zero_approx(axis):
			acceleration = tuning.braking if was_grounded else tuning.air_acceleration
		if _direct_motion and not ice_rink_active:
			if was_grounded and (is_zero_approx(axis) or axis * velocity.x < 0.0):
				acceleration = tuning.braking * 1.28
			elif not was_grounded:
				acceleration = tuning.air_acceleration * (0.50 if is_zero_approx(axis) else 1.25)
		# Conservar el impulso de la cuerda durante el salto sin quitar control aéreo.
		var target_speed: float = axis * speed * lerpf(1.0, 0.64, _wade_depth)
		if _vine_momentum_seconds > 0.0 and not was_grounded:
			if is_zero_approx(axis) or signf(axis) == signf(velocity.x):
				target_speed = velocity.x if absf(velocity.x) > absf(target_speed) else target_speed
		if ice_rink_active and was_grounded and controls.enabled:
			velocity.x = _rink_speed(axis, speed, delta)
			if not is_zero_approx(velocity.x):
				facing = signf(velocity.x)
				facing_node.scale.x = facing
		else:
			velocity.x = move_toward(velocity.x, target_speed, acceleration * delta)
		if _buffer > 0.0 and (_coyote > 0.0 or jumps_used < 2):
			_start_jump(_coyote <= 0.0)
		if controls.consume(&"grab_throw"):
			if not _route_exit_gate_action() and _action.is_empty():
				var mount_used := is_instance_valid(forest_ride_mount) and forest_ride_mount.handle_action(self)
				if not mount_used and not crouching:
					_interact()
	else:
		# Un golpe o una acción no deja un salto esperando para ejecutarse después.
		_buffer = 0.0
		controls.discard_jumps()
		controls.consume(&"grab_throw")
		if _action != &"hurt":
			if ice_rink_active and was_grounded and controls.enabled:
				velocity.x = _rink_speed(0.0, tuning.run_speed, delta)
			else:
				velocity.x = move_toward(velocity.x, 0.0, tuning.braking * delta)
	if action_was_running:
		_action_time += delta
		if _action_time >= _action_duration():
			_action = &""
			_pending_object = null

	if _jump_cut_allowed and velocity.y < 0.0 and not controls.held(&"jump") and not controls.full_jump:
		velocity.y *= tuning.short_jump_factor
		_jump_cut_allowed = false
	if was_grounded and velocity.y >= 0.0 and controls.enabled and _action != &"hurt":
		for index in get_slide_collision_count():
			var contact := get_slide_collision(index)
			var floor_collider := contact.get_collider()
			if (contact.get_normal().dot(Vector2.UP) > 0.6 and is_instance_valid(floor_collider)
					and floor_collider.has_meta(&"volcan_tilt_surface")):
				var slope: Node = floor_collider.get_meta(&"volcan_tilt_surface")
				if is_instance_valid(slope):
					velocity.x = slope.slope_target(before_ground_input, velocity.x, axis, delta)
					break
	_apply_gravity(delta)
	if is_instance_valid(forest_ride_mount) and forest_ride_mount.rider == self:
		velocity.y = forest_ride_mount.support_fall(self, velocity.y, delta, was_grounded)
		# La silla eleva el dibujo de Diego, no la cápsula que usa el
		# resto del juego. En el portón, comprobar ese volumen visible
		# contra las hojas y dintel reales antes de avanzar.
		if is_instance_valid(exit_gate):
			velocity = exit_gate.clip_mounted_motion(self, velocity * delta) / delta
	var falling_speed: float = velocity.y
	move_and_slide()
	for area in foot_sensor.get_overlapping_areas():
		if area is StompTarget and area.receive_stomp(self, previous_feet, falling_speed):
			velocity.y = -tuning.stomp_bounce
			jumps_used = 1
			_bounce_airborne = true
			_air_jump_pose = 0.0
			_jump_cut_allowed = false
			_coyote = 0.0
			bounced.emit()
			break
	# Rebote físico al aterrizar sobre una diana suspendida.
	if falling_speed > 100.0:
		for index in get_slide_collision_count():
			var contact: KinematicCollision2D = get_slide_collision(index)
			if contact.get_normal().y < -0.7 and contact.get_collider() is ForestVineTarget:
				if (contact.get_collider() as ForestVineTarget).bounce(self):
					jumps_used = 1
					_bounce_airborne = true
					_air_jump_pose = 0.0
					_coyote = 0.0
					_jump_cut_allowed = false
					break
	if not is_on_floor() and not dead and not celebrating:
		_try_grab_swinging_vine(previous_feet + VINE_HAND_OFFSET)
	if is_on_floor() and not _bounce_airborne and not was_grounded and falling_speed > 160.0:
		_landing = 0.10
		if not reduced_actor_motion and not _riding():
			_travel.landing(global_position, _wade_depth > 0.0, ice_rink_active)
	if is_on_floor() and not _bounce_airborne:
		jumps_used = 0
		_air_jump_pose = 0.0
	if is_on_ceiling():
		_jump_cut_allowed = false
		_air_jump_pose = 0.0
	if paraglider_pose_active:
		if is_on_floor() or is_instance_valid(attached_vine) or not _action.is_empty():
			set_paraglider_pose(false)
		else:
			_paraglider_orientation()
	_update_animation()
	if exit_key_insertion_active:
		update_exit_key_insertion(_exit_key_progress, _exit_key_target)
	if global_position.y > fall_limit_y:
		_die()


## Sobre hielo solo la nieve agarra; soltar o invertir el gesto conserva
## marcha. Un choque físico sí puede pararla y permite salir hacia el otro lado.
func _rink_speed(axis: float, limit: float, delta: float) -> float:
	var direction := signf(velocity.x)
	if is_zero_approx(velocity.x) or (is_on_wall() and direction != signf(axis)):
		if absf(axis) < 0.1:
			return 0.0
		direction = signf(axis)
	var thrust := maxf(0.0, axis * direction)
	var target := lerpf(ICE_MIN_SPEED, maxf(limit * 1.08, ICE_MIN_SPEED), thrust)
	var actual := move_toward(absf(velocity.x), target, (440.0 if thrust >= 0.1 else 108.0) * delta)
	return direction * maxf(ICE_MIN_SPEED, actual)


func _try_swim(delta: float) -> bool:
	var water: CoralWater
	_wade_depth = 0.0
	var deck: ForestMovingPlatform
	for channel in swim_waters:
		if not channel.covers_x(global_position.x) or global_position.y > channel.floor_y() + 4.0:
			continue
		var top := channel.play_surface_y(global_position.x)
		# Una recepción emergida requiere un apoyo físico. No mantener
		# a Diego nadando por estar dentro de la X del océano sobre roca.
		if _on_emerged_coral_support(channel):
			continue
		var local_bed := channel.floor_y_at(global_position.x)
		var relief_shoal := not channel.relief_profiles.is_empty() and is_on_floor() \
			and local_bed <= top + 72.0 and absf(local_bed - global_position.y) <= 8.0
		var shoreline := channel.physical_shore_at(global_position.x) or top > channel.surface_y() + 2.0 or relief_shoal
		var depth := global_position.y - top
		if shoreline and depth > 0.0:
			_wade_depth = maxf(_wade_depth, smoothstep(0.0, 72.0, depth))
		var threshold := 54.0 if shoreline else (4.0 if channel.sealed else 16.0)
		var is_deep := depth >= threshold
		# La brazada puede sacar al jugador de un canal abierto. Desde que
		# los pies salen del agua no hay retención del estado de natación.
		var ferry_dive := swim_water == channel and is_instance_valid(_swim_ferry)
		var already_wet := swim_water == channel and (depth >= (25.0 if shoreline else 0.0) or ferry_dive)
		if not is_deep and not already_wet and controls.held(&"crouch") and is_on_floor():
			for index in get_slide_collision_count():
				var contact := get_slide_collision(index)
				var platform := contact.get_collider() as ForestMovingPlatform
				if platform != null and platform.is_ferry and contact.get_normal().y < -0.7:
					deck = platform
					break
		if is_deep or already_wet or deck != null:
			water = channel
			break
	if water == null:
		_leave_water()
		return false
	if swim_water != water:
		if coral_combat_enabled:
			# Una pulsación de impulso que sigue sostenida no se convierte
			# en un ascenso por cruzar la unión de dos volúmenes del mar.
			_reset_swim_combat(_swim_combat_hold_blocked)
			_swim_combat_entry_grace = 0.06
		if not reduced_actor_motion and velocity.y > 105.0 and not water.sealed:
			var surface := water.play_surface_y(global_position.x)
			if absf(global_position.y - surface) < 80.0:
				_travel.landing(Vector2(global_position.x, surface), true, false)
		swim_water = water
		controls.aquatic_items = water.allow_items
		controls.swimming = true
		_swim_aim = Vector2(facing, 0)
		_swim_kick_seconds = 0.0
		_buffer = 0.0
		_coyote = 0.0
		_jump_cut_allowed = false
		_air_jump_pose = 0.0
		_set_crouching(false)
		# La caída no atraviesa la llave antes de que Diego pueda orientarse.
		velocity.y = clampf(velocity.y, -120.0, 100.0)
		if deck != null:
			_swim_ferry = deck
			add_collision_exception_with(deck)
		swimming_changed.emit(true)

	if is_instance_valid(_swim_ferry) and global_position.y > _swim_ferry.global_position.y + 46.0:
		remove_collision_exception_with(_swim_ferry)
		_swim_ferry = null

	_swim_step(delta)
	return true


func _on_emerged_coral_support(water: CoralWater) -> bool:
	if water.surface_landings.is_empty() or not water.surface_walkable(global_position.x, 2.0) \
			or global_position.y > water.play_surface_y(global_position.x) + 0.7 or not is_on_floor():
		return false
	for i in get_slide_collision_count():
		var contact := get_slide_collision(i)
		if contact.get_normal().y < -0.55 and contact.get_collider() is PhysicsBody2D \
				and contact.get_position().y <= water.surface_y() + 0.7:
			return true
	return false


func _swim_step(delta: float) -> void:
	var direction := controls.swim_direction()
	_reset_stride()
	_swim_kick_seconds = maxf(0.0, _swim_kick_seconds - delta)
	var jump_edge := controls.consume(&"jump")
	var kick := false
	if coral_combat_enabled:
		# Acción tiene prioridad si una interacción válida empieza en el
		# mismo paso, incluso si ambos pulgares ya están sobre la pantalla.
		var action_used := _swim_action(direction)
		_swim_combat_input(direction, jump_edge, action_used, delta)
		kick = (not _swim_combat_hold_blocked and controls.jump_hold()) or _swim_kick_seconds > 0.0
	else:
		if jump_edge:
			_normal_swim_kick()
		kick = controls.held(&"jump") or _swim_kick_seconds > 0.0
		_swim_action(direction)
	# Nunca guardar el flanco consumido para un salto al salir del canal.
	controls.discard_jumps()
	var top := swim_water.play_surface_y(global_position.x)
	var float_line := _swim_float_line(swim_water, global_position.x)
	var floor_y := swim_water.floor_y()
	var drift := swim_water.current_at(global_position.y, global_position.x)
	var x := global_position.x - swim_water.global_position.x
	var approaching_bank := (direction.x < -0.25 and x < 82.0
		or direction.x > 0.25 and swim_water.width - x < 82.0)
	var shore := swim_water.physical_shore_at(global_position.x) or top > swim_water.surface_y() + 2.0
	var into_beach_water := (direction.x > 0.25 and swim_water.shore_banks.x > 0.0 and x < 420.0) \
		or (direction.x < -0.25 and swim_water.shore_banks.y > 0.0 and swim_water.width - x < 420.0)
	var returning_to_beach := (direction.x < -0.25 and swim_water.shore_banks.x > 0.0 and x < 505.0) \
		or (direction.x > 0.25 and swim_water.shore_banks.y > 0.0 and swim_water.width - x < 505.0)
	var exit_bank := not swim_water.sealed and approaching_bank and global_position.y <= top + 105.0
	var target_y := 0.0
	var heading := direction
	if kick:
		target_y = -SWIM_RISE
		heading.y = -1.0
	elif direction.y > 0.0:
		target_y = direction.y * SWIM_DESCEND
	elif exit_bank:
		target_y = -225.0
		if direction.y < -SWIM_HEADING_DEAD_ZONE:
			heading.y = minf(direction.y, -0.5)
	elif direction.y < 0.0:
		# Arriba llega a la línea del agua sin encadenar saltos involuntarios.
		# El toque de salto y la ayuda de orilla sí permiten salir del agua.
		# La cámara de Corazán ya tenía un límite sumergido correcto.
		# Conserva allí la misma curva de empuje de la versión anterior.
		var rise_line := top + 12.0 if swim_water.sealed and swim_water.shore_banks.is_zero_approx() else float_line
		var brake_at_surface := minf(0.0, (rise_line - global_position.y) * 7.0)
		target_y = maxf(direction.y * SWIM_RISE, brake_at_surface)
	elif returning_to_beach and not shore:
		# Acercarse de lado a playa permite recuperar el fondo sin saltar.
		# Una orden vertical sigue teniendo prioridad sobre esta ayuda.
		target_y = clampf((top + 46.0 - global_position.y) * 2.8, -SWIM_RISE, 118.0)
	elif into_beach_water:
		# Continúa la pendiente del bajío hasta que se sumerge el cuerpo;
		# desde ahí la profundidad responde al gesto, no al avance del fondo.
		target_y = clampf((top + 130.0 - global_position.y) * 2.1, 0.0, 96.0)
		heading.y = target_y / 240.0
	elif is_zero_approx(direction.x) and not swim_water.sealed:
		# En aguas abiertas se flota al soltar. Una cámara cerrada permite
		# quedarse quieto a media profundidad para preparar un lanzamiento.
		target_y = clampf((top + SWIM_SURFACE_DRAFT - global_position.y) * 4.4, -140.0, 95.0)
	var vertical_drift := swim_water.vertical_current_at(global_position.x, global_position.y)
	target_y += vertical_drift
	var attack_motion := coral_combat_enabled and swim_combat_phase in [SwimCombatPhase.PREPARE, SwimCombatPhase.ACTIVE]
	var attack_active := attack_motion and swim_combat_phase == SwimCombatPhase.ACTIVE
	var attack_origin := Vector2.ZERO
	var attack_water := swim_water
	if kick or attack_motion:
		# La propulsión del pecio sigue siendo fuerza real del agua.
		var from_current := swim_water.wreck_stroke_at(global_position, swim_combat_aim if attack_motion else direction)
		drift += from_current.x
		target_y += from_current.y
		vertical_drift += from_current.y
	# Cuerpo aún en el bajío o entrando desde la balsa: recuperar el
	# calado con velocidad, sin trasladar el jugador ni el plano de agua.
	# Una brazada en un canal abierto es una salida voluntaria al aire.
	# En un océano sellado sólo se habilita el salto voluntario desde
	# agua somera junto al labio de un apoyo emergido registrado. No
	# modificar la superficie ni franquear colliders; en el resto del
	# mar y en Corazán permanece la prohibición de salir espontáneamente.
	var landing_breach := swim_water.surface_walkable(global_position.x, 106.0) \
		and global_position.y <= top + 130.0
	var breach := kick and (not swim_water.sealed or landing_breach) and not is_instance_valid(_swim_ferry)
	if not breach and global_position.y < float_line:
		target_y = maxf(target_y, clampf((float_line - global_position.y) * 7.0, 0.0, 120.0))
	if is_instance_valid(_swim_ferry):
		target_y = maxf(150.0, target_y)
	if attack_motion:
		# Preparar una brazada corta y comprometer una sola dirección. La
		# fase de recuperación vuelve al mando real desde su primer paso.
		var speed := SWIM_COMBAT_SPEED if attack_active else 185.0
		var acceleration := 2800.0 if attack_active else 1800.0
		var target := swim_combat_aim * speed + Vector2(drift, vertical_drift)
		velocity = velocity.move_toward(target, acceleration * delta)
		heading = swim_combat_aim
		attack_origin = _swim_combat_shoulder()
		if velocity.y < 0.0:
			var projected_x := global_position.x + velocity.x * delta
			var limit := _swim_combat_depth_limit(swim_water, projected_x, false)
			velocity.y = maxf(velocity.y, minf(0.0, limit - global_position.y) / delta)
	else:
		# La recuperación acepta contramando desde el primer paso, sin
		# arrastrar durante medio segundo toda la velocidad de ataque.
		var recovering := coral_combat_enabled and swim_combat_phase == SwimCombatPhase.RECOVER
		velocity.x = move_toward(velocity.x, direction.x * SWIM_HORIZONTAL + drift, (2720.0 if recovering else 940.0) * delta)
		velocity.y = move_toward(velocity.y, target_y, (2850.0 if recovering else 1160.0) * delta)
	if not breach:
		# Limitar únicamente el impulso hacia arriba; no hay pared sólida
		# nueva, ni salto de posición cuando aún falta profundidad.
		velocity.y = maxf(velocity.y, minf(0.0, float_line - global_position.y) / delta)
	if swim_water.sealed:
		velocity.y = minf(velocity.y, maxf(0, floor_y - 4.0 - global_position.y) / delta)
	move_and_slide()
	# El mismo fotograma en que emerge recupera cápsula/pose y acciones
	# terrestres. La gravedad del siguiente paso resuelve el salto real.
	if not swim_water.covers_x(global_position.x) or (not is_instance_valid(_swim_ferry) \
			and (global_position.y < swim_water.play_surface_y(global_position.x) \
			or _on_emerged_coral_support(swim_water))):
		_leave_water()
		_update_animation()
		if exit_key_insertion_active:
			update_exit_key_insertion(_exit_key_progress, _exit_key_target)
		return
	if attack_motion and (not _swim_combat_depth_ok(swim_water, false) or
			(swim_combat_aim.y < -0.3 and global_position.y <= _swim_combat_depth_limit(swim_water, global_position.x, false) + 0.6)):
		# Llegó a la superficie/bajío: terminar el golpe antes de que
		# ningún sensor pueda alcanzar algo fuera del agua.
		_swim_combat_surface_finish()
		attack_active = false
		attack_motion = false
		heading = direction
	if direction.length() >= SWIM_HEADING_DEAD_ZONE:
		_swim_aim = direction.normalized()
	if _action == &"throw":
		heading = _swim_throw_aim

	if not _action.is_empty():
		_action_time += delta
		if _action_time >= _action_duration():
			_action = &""
			_pending_object = null
	var pose: StringName = &"carry_idle" if is_instance_valid(held_object) else &"fall"
	_play(pose if _action.is_empty() else _action)
	_update_swim_pose(heading, delta)
	if attack_active and swim_combat_phase == SwimCombatPhase.ACTIVE and swim_water == attack_water:
		_swim_combat_sweep(attack_origin)
	# La consulta de golpe no hace invulnerable a Diego. Si se hirió en
	# ese instante, take_damage ya limpió el estado y conserva su reacción.
	if coral_combat_enabled:
		_advance_swim_combat(delta)
	if not swim_rig.visible and _action.is_empty():
		# La transición por poca profundidad sigue siendo un paso sobre la
		# arena (o salto/caída); no congelar una pose aérea sobre el apoyo.
		_update_animation()
	else:
		sprite.speed_scale = 0.65 if _action.is_empty() else 1.0
	if exit_key_insertion_active:
		update_exit_key_insertion(_exit_key_progress, _exit_key_target)


func _normal_swim_kick() -> void:
	_swim_kick_seconds = 0.65
	velocity.y = minf(velocity.y, -132.0)


func _swim_action(direction: Vector2) -> bool:
	if not controls.consume(&"grab_throw"):
		return false
	if _route_exit_gate_action():
		return true
	if not controls.aquatic_items or not _action.is_empty():
		return not _action.is_empty()
	_swim_throw_aim = direction.normalized() if direction.length() >= SWIM_HEADING_DEAD_ZONE else _swim_aim
	if not is_instance_valid(held_object) and swim_water.route_wreck_current(global_position - Vector2(0, 49)):
		return true
	_interact()
	return not _action.is_empty()


func _swim_combat_depth_limit(water: CoralWater, world_x: float, entering: bool) -> float:
	var shape := body_collision.shape as CapsuleShape2D
	# La cápsula permanece erguida. Su punta superior (no solo el
	# origen de los pies) ha de estar bajo la superficie en esta X.
	var body_top := -body_collision.position.y + shape.height * 0.5
	var margin := 18.0 if entering else 6.0
	return maxf(water.play_surface_y(world_x) + body_top + margin,
		_swim_float_line(water, world_x) + (26.0 if entering else 12.0))


func _swim_combat_depth_ok(water: CoralWater, entering: bool) -> bool:
	if not is_instance_valid(water) or not water.covers_x(global_position.x) or is_instance_valid(_swim_ferry):
		return false
	# No usar allow_items como permiso de combate: los canales y salas
	# con objetos deshabilitados siguen siendo agua navegable.
	var limit := _swim_combat_depth_limit(water, global_position.x, entering)
	# Sólo el lecho base limita la validez del barrido. No clampa Y por
	# X: move_and_slide resuelve la normal del talud a alta velocidad.
	return global_position.y >= limit - 0.2 and global_position.y <= water.floor_y_at(global_position.x) + 1.0


func _swim_combat_input(direction: Vector2, edge: bool, action_used: bool, delta: float) -> void:
	swim_combat_cooldown = maxf(0.0, swim_combat_cooldown - delta)
	_swim_combat_entry_grace = maxf(0.0, _swim_combat_entry_grace - delta)
	if not controls.jump_hold():
		_swim_combat_hold_blocked = false
	if swim_combat_phase in [SwimCombatPhase.PREPARE, SwimCombatPhase.ACTIVE]:
		if action_used or not _action.is_empty() or exit_key_insertion_active or not controls.enabled:
			_finish_swim_combat(&"cancelled")
		elif not _swim_combat_depth_ok(swim_water, false):
			_swim_combat_surface_finish()
	if not edge:
		return
	var directional := direction.length() >= SWIM_COMBAT_DEAD_ZONE
	if directional and (swim_combat_phase in [SwimCombatPhase.PREPARE, SwimCombatPhase.ACTIVE] or
			_swim_combat_depth_ok(swim_water, true)):
		# Aun en rearme, una pulsación de ataque no se transforma en una
		# brazada vertical. La pulsación sostenida no vuelve a disparar.
		_swim_combat_hold_blocked = true
		_swim_kick_seconds = 0.0
		if swim_combat_phase != SwimCombatPhase.IDLE or swim_combat_cooldown > 0.0 or _swim_combat_entry_grace > 0.0 \
				or action_used or not _action.is_empty() or exit_key_insertion_active or not controls.enabled \
				or not _swim_combat_depth_ok(swim_water, true):
			return
		swim_combat_serial += 1
		swim_combat_aim = direction.normalized()
		swim_combat_phase = SwimCombatPhase.PREPARE
		swim_combat_outcome = &""
		swim_combat_elapsed = 0.0
		swim_combat_cooldown = SWIM_COMBAT_REARM
		_swim_combat_feedback = 0.0
		_swim_combat_bubble_clock = 0.0
	elif swim_combat_phase in [SwimCombatPhase.PREPARE, SwimCombatPhase.ACTIVE]:
		# Una segunda pulsación sin dirección tampoco añade un impulso
		# vertical a la trayectoria ya comprometida.
		_swim_combat_hold_blocked = true
	else:
		# Neutra y superficie: exactamente la brazada anterior, incluso
		# si la recuperación de un golpe anterior aún está vigente.
		_swim_combat_hold_blocked = false
		_normal_swim_kick()


func _swim_combat_shoulder() -> Vector2:
	# Los dos hombros medidos de la misma malla que se dibuja.
	if swim_rig.visible:
		return swim_rig.to_global((swim_rig.shoulder_positions[0] + swim_rig.shoulder_positions[1]) * 0.5)
	return global_position + SWIM_PIVOT


func _swim_combat_tip() -> Vector2:
	var shoulder := _swim_combat_shoulder()
	var palm: Vector2 = swim_rig.to_global(swim_rig.palm_positions[1])
	if not is_instance_valid(held_object):
		var other: Vector2 = swim_rig.to_global(swim_rig.palm_positions[0])
		palm = palm if (palm - shoulder).dot(swim_combat_aim) >= (other - shoulder).dot(swim_combat_aim) else other
	# El cuerpo físico no gira con el arte. Si Diego cabecea hacia abajo,
	# su zona de impacto no queda encerrada detrás del extremo físico
	# de su propia cápsula; el frente corresponde a cabeza y brazos.
	var shape := body_collision.shape as CapsuleShape2D
	var support := shape.radius + absf(swim_combat_aim.y) * (shape.height * 0.5 - shape.radius)
	var body_front := body_collision.global_position + swim_combat_aim * (support - SWIM_COMBAT_RADIUS * 0.45)
	var reach := maxf((palm - shoulder).dot(swim_combat_aim), (body_front - shoulder).dot(swim_combat_aim))
	return shoulder + swim_combat_aim * maxf(12.0, reach)


## El resolver del canal puede aportar el punto físico del primer
## contacto. La presentación no decide el daño ni crea otro impacto.
func note_swim_combat_contact(at: Vector2) -> void:
	if swim_combat_phase == SwimCombatPhase.ACTIVE and at.is_finite():
		_swim_combat_candidate = at


func _swim_combat_sweep(origin: Vector2) -> void:
	if swim_combat_phase != SwimCombatPhase.ACTIVE:
		return
	var tip := _swim_combat_tip()
	var result: StringName = &""
	var serial := swim_combat_serial
	_swim_combat_candidate = tip # respaldo para sondas sin punto de contacto
	if swim_combat_resolver.is_valid():
		result = swim_combat_resolver.call(self, origin, tip, SWIM_COMBAT_RADIUS, swim_combat_aim)
	if swim_combat_phase != SwimCombatPhase.ACTIVE or serial != swim_combat_serial:
		return # la consulta pudo aplicar daño normal al protagonista.
	if result in [&"hit", &"defeated", &"repelled", &"blocked"]:
		_swim_combat_contact = _swim_combat_candidate
		_finish_swim_combat(result)
		return
	# move_and_slide ha hecho el barrido del cuerpo real. Una pared
	# frontal termina la maniobra, sin trasladar a Diego ni su forma.
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		var collider := hit.get_collider() as CollisionObject2D
		if is_instance_valid(collider) and collider.get_collision_layer_value(1) \
				and hit.get_normal().dot(swim_combat_aim) < -0.32:
			_swim_combat_contact = hit.get_position()
			_finish_swim_combat(&"blocked")
			break


func _finish_swim_combat(result: StringName) -> void:
	if swim_combat_phase not in [SwimCombatPhase.PREPARE, SwimCombatPhase.ACTIVE]:
		return
	swim_combat_phase = SwimCombatPhase.RECOVER
	swim_combat_elapsed = 0.0
	swim_combat_outcome = result
	if result in [&"hit", &"defeated", &"repelled", &"blocked"]:
		_swim_combat_feedback = 0.17
	# Golpe aceptado: pierde impulso. Defensa: retroceso modesto con el
	# cuerpo normal, nunca una traslación que salte rocas ni una inmunidad.
	match result:
		&"hit", &"defeated":
			velocity *= 0.42
		&"repelled":
			velocity = -swim_combat_aim * 112.0
		&"blocked":
			velocity *= 0.20


func _swim_combat_surface_finish() -> void:
	_finish_swim_combat(&"surface")
	if swim_combat_aim.y < -0.3 and controls.jump_hold():
		_swim_combat_hold_blocked = false
		_normal_swim_kick()


func _advance_swim_combat(delta: float) -> void:
	_swim_combat_feedback = maxf(0.0, _swim_combat_feedback - delta)
	for i in range(_swim_combat_effects.size() - 1, -1, -1):
		var bubble := _swim_combat_effects[i]
		bubble.life = float(bubble.life) - delta
		if bubble.life <= 0.0:
			_swim_combat_effects.remove_at(i)
		else:
			bubble.at = Vector2(bubble.at) + Vector2(bubble.speed) * delta
	if reduced_actor_motion:
		_swim_combat_effects.clear()
	elif swim_combat_phase == SwimCombatPhase.ACTIVE and swim_rig.visible:
		_swim_combat_bubble_clock += delta
		if _swim_combat_bubble_clock >= 0.055:
			_swim_combat_bubble_clock = fmod(_swim_combat_bubble_clock, 0.055)
			# Burbujas nacen de la patada y de la palma que empuja agua;
			# se desligan del cuerpo y flotan según la corriente local.
			for local in [swim_rig.ankle_positions[0], swim_rig.palm_positions[1]]:
				var at: Vector2 = swim_rig.to_global(local)
				_swim_combat_effects.append({"at": at, "speed": -velocity * 0.20 + Vector2(0, -37),
					"life": 0.22, "radius": 4.0 if local == swim_rig.ankle_positions[0] else 2.8})
				if _swim_combat_effects.size() > 14:
					_swim_combat_effects.pop_front()
	if swim_combat_phase == SwimCombatPhase.IDLE:
		return
	swim_combat_elapsed += delta
	match swim_combat_phase:
		SwimCombatPhase.PREPARE:
			if swim_combat_elapsed + 0.00001 >= SWIM_COMBAT_PREP:
				swim_combat_phase = SwimCombatPhase.ACTIVE
				swim_combat_elapsed = 0.0
		SwimCombatPhase.ACTIVE:
			if swim_combat_elapsed + 0.00001 >= SWIM_COMBAT_ACTIVE:
				_finish_swim_combat(&"miss")
		SwimCombatPhase.RECOVER:
			if swim_combat_elapsed + 0.00001 >= SWIM_COMBAT_RECOVER:
				swim_combat_phase = SwimCombatPhase.IDLE
				swim_combat_elapsed = 0.0


func _reset_swim_combat(block_current_hold := false) -> void:
	swim_combat_phase = SwimCombatPhase.IDLE
	swim_combat_aim = Vector2(facing, 0)
	swim_combat_outcome = &""
	swim_combat_elapsed = 0.0
	swim_combat_cooldown = 0.0
	_swim_combat_hold_blocked = block_current_hold and controls.jump_hold()
	_swim_combat_entry_grace = 0.0
	_swim_combat_feedback = 0.0
	_swim_combat_contact = Vector2.ZERO
	_swim_combat_candidate = Vector2.ZERO
	_swim_combat_bubble_clock = 0.0
	_swim_combat_effects.clear()


## La cámara sellada de Corazán conserva su límite. En la costa el calado
## se suaviza únicamente en los últimos metros de la arena, de forma que
## el retorno a pie y la entrada gradual mantienen sus colisiones reales.
func _swim_float_line(water: CoralWater, world_x: float) -> float:
	var top := water.play_surface_y(world_x)
	if water.sealed and water.shore_banks.is_zero_approx():
		return top + 96.0
	var blend := SWIM_BEACH_BLEND if water.sealed else SWIM_CHANNEL_BLEND
	var draft := lerpf(SWIM_SHALLOW_DRAFT, SWIM_SURFACE_DRAFT,
		smoothstep(0.0, blend, water.shore_distance(world_x)))
	return top + draft


## Solo usa la malla de Diego y su material. La cápsula y los sensores
## conservan su orientación y los estados de salto normales.
func set_paraglider_pose(enabled: bool, delta: float = 0.0, adventure: bool = false, actual_lift: float = 0.0) -> void:
	if enabled and (dead or celebrating or controls.swimming or is_instance_valid(attached_vine) or not _action.is_empty()):
		enabled = false
	if not enabled:
		if not paraglider_pose_active:
			return
		paraglider_pose_active = false
		_paraglider_pitch = 0.0
		_paraglider_cycle = 0.0
		paraglider_realistic = false
		paraglider_deploy = 0.0
		paraglider_bank = 0.0
		_paraglider_brake = 0.0
		_paraglider_lift = 0.0
		if is_instance_valid(flight_rig):
			flight_rig.hide()
		swim_rig.transform = Transform2D.IDENTITY
		if not controls.swimming:
			swim_rig.hide()
			sprite.show()
		return
	if adventure:
		_set_adventure_flight_pose(delta, actual_lift)
		return
	if not paraglider_pose_active:
		_paraglider_pitch = 0.84
		paraglider_pose_active = true
	_paraglider_cycle = fposmod(_paraglider_cycle + delta * 2.9, TAU)
	var target := 1.42 + clampf(velocity.y / 900.0, -0.12, 0.17)
	_paraglider_pitch = move_toward(_paraglider_pitch, target, delta * 5.2)
	_paraglider_orientation()
	swim_rig.show_paraglider_pose(_paraglider_cycle, controls.horizontal() * facing, sprite.material, reduced_actor_motion)
	sprite.hide()


func _set_adventure_flight_pose(delta: float, actual_lift: float) -> void:
	if not is_instance_valid(flight_rig):
		flight_rig = FLIGHT_RIG.new()
		flight_rig.name = "FlightRig"
		flight_rig.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		add_child(flight_rig)
	if not paraglider_pose_active:
		paraglider_pose_active = true
		paraglider_realistic = true
		_paraglider_direction = signf(velocity.x) if absf(velocity.x) > 40.0 else facing
		_paraglider_pitch = -0.08
		paraglider_deploy = 0.0
	var pace := clampf(velocity.x / maxf(tuning.run_speed, 1.0), -1.25, 1.25)
	# Visual turn response follows velocity; steer independently by asymmetric
	# brake hands. This never contributes to any player/course physics.
	var target_brake := clampf(controls.horizontal() - pace, -1.0, 1.0)
	_paraglider_brake = move_toward(_paraglider_brake, target_brake, delta * 3.2)
	paraglider_bank = move_toward(paraglider_bank, clampf(pace * 0.66 + _paraglider_brake * 0.34, -1.0, 1.0), delta * 3.0)
	_paraglider_lift = move_toward(_paraglider_lift, actual_lift, delta * 3.0)
	paraglider_deploy = move_toward(paraglider_deploy, 1.0, delta / 0.22)
	var extension := smoothstep(0.0, 1.0, paraglider_deploy)
	var target := lerpf(-0.08, -0.43, extension) + clampf(velocity.y / 1250.0, -0.11, 0.13)
	_paraglider_pitch = move_toward(_paraglider_pitch, target, delta * 2.2)
	_paraglider_cycle = fposmod(_paraglider_cycle + delta * 2.9, TAU)
	_paraglider_orientation()
	flight_rig.show_flight_pose(_paraglider_cycle, _paraglider_brake * _paraglider_direction,
		extension, _paraglider_lift, sprite.material, reduced_actor_motion)
	swim_rig.hide()
	sprite.hide()


func _paraglider_orientation() -> void:
	if paraglider_realistic and is_instance_valid(flight_rig):
		# Retain the previous sign through a brake or neutral deadzone. The
		# mirror changes only after displacement has actually reversed.
		if absf(velocity.x) > 55.0:
			_paraglider_direction = signf(velocity.x)
		var pivot := Vector2(0, -41.0)
		var leaned := _paraglider_pitch + paraglider_bank * _paraglider_direction * 0.075
		var flight_pose := Transform2D(leaned * _paraglider_direction,
			Vector2(_paraglider_direction, 1.0), 0.0, Vector2.ZERO)
		flight_pose.origin = pivot - flight_pose.basis_xform(pivot)
		flight_rig.transform = flight_pose
		return
	# La mirada sigue el desplazamiento real durante el breve frenazo de
	# un giro, incluso aunque la entrada ya haya espejado el dibujo base.
	var direction := signf(velocity.x) if absf(velocity.x) > 40.0 else facing
	var side := direction * facing
	var pose := Transform2D(_paraglider_pitch, Vector2(side, 1.0), 0.0, Vector2.ZERO)
	pose.origin = SWIM_PIVOT - pose.basis_xform(SWIM_PIVOT)
	swim_rig.transform = pose


func paraglider_grip(index: int) -> Vector2:
	if paraglider_realistic and is_instance_valid(flight_rig):
		return flight_rig.to_global(flight_rig.palm_positions[clampi(index, 0, 1)])
	return swim_rig.to_global(swim_rig.palm_positions[clampi(index, 0, 1)])


func paraglider_load_anchor(index: int) -> Vector2:
	if paraglider_realistic and is_instance_valid(flight_rig):
		return flight_rig.to_global(flight_rig.load_socket(index))
	return paraglider_grip(index)


## Global bounds of the currently drawn foil; read-only camera input.
func paraglider_visual_top() -> Vector2:
	if paraglider_realistic and is_instance_valid(flight_rig):
		var foil := FLIGHT_ART.supported_foil(paraglider_bank, _paraglider_cycle if not reduced_actor_motion else 0.0,
			paraglider_deploy, paraglider_load_anchor(0), paraglider_load_anchor(1))
		return foil.top
	return paraglider_grip(0).lerp(paraglider_grip(1), 0.5) - Vector2(0, 132.0)


func _update_swim_pose(heading: Vector2, delta: float) -> void:
	set_paraglider_pose(false)
	var effort := minf(heading.length(), 1.0)
	var combat_pose := coral_combat_enabled and swim_combat_phase != SwimCombatPhase.IDLE
	var committed := combat_pose and swim_combat_phase != SwimCombatPhase.RECOVER
	var turn_speed := 27.0 if committed else SWIM_TURN_SPEED
	if effort >= SWIM_HEADING_DEAD_ZONE:
		# El arte mira hacia arriba desde el pecho. rotate_toward evita dar la
		# vuelta larga al cruzar el ángulo ±PI durante un giro bajo el agua.
		_swim_angle = rotate_toward(_swim_angle, heading.angle() + PI * 0.5, turn_speed * delta)
	elif velocity.y < -62.0:
		# Flotabilidad fuerte: cabeza arriba. Corrientes o ruido horizontal a
		# baja velocidad no cambian la mirada al soltar el pulgar.
		_swim_angle = rotate_toward(_swim_angle, 0.0, SWIM_TURN_SPEED * delta)
	var depth := global_position.y - swim_water.play_surface_y(global_position.x)
	# Mientras solo están mojadas las piernas, Diego mantiene el tronco
	# erguido. El giro de 360° entra de forma progresiva con la inmersión;
	# no se ve una figura horizontal flotando en el aire sobre la orilla.
	var turn := smoothstep(44.0, SWIM_SURFACE_DRAFT - 2.0, depth)
	var desired_angle := lerp_angle(0.0, _swim_angle, turn)
	if turn >= 1.0:
		_swim_visible_angle = rotate_toward(_swim_visible_angle, desired_angle, turn_speed * delta)
	else:
		# La interpolación desde arriba cambia de rama al cruzar ±PI.
		# En poca profundidad no espejar o girar instantáneamente la pose:
		# volver por el arco erguido, a la velocidad normal de giro.
		_swim_visible_angle = move_toward(wrapf(_swim_visible_angle, -PI, PI),
			desired_angle, SWIM_TURN_SPEED * delta)
	var visible_angle := _swim_visible_angle
	if depth < 44.0:
		visible_angle = 0.0
		_swim_visible_angle = 0.0
	var head := Vector2.UP.rotated(visible_angle)
	if absf(head.x) > 0.20:
		# Espejar el arte antes de girar conserva la misma postura natural
		# en ambos sentidos. Cerca de la vertical se conserva el último lado.
		facing = signf(head.x)
	elif turn < 0.5 and absf(heading.x) > 0.1:
		facing = signf(heading.x)
	_swim_effort = move_toward(_swim_effort, effort, delta * (3.4 if effort > _swim_effort else 1.9))
	_swim_stroke = fposmod(_swim_stroke + delta * lerpf(2.1, 7.3, _swim_effort), TAU)
	var pose := Transform2D(visible_angle, Vector2(facing, 1.0), 0.0, Vector2.ZERO)
	pose.origin = SWIM_PIVOT - pose.basis_xform(SWIM_PIVOT)
	# Facing contiene solo dibujo y mano; cuerpo, pisotón y sensor no giran.
	facing_node.transform = pose
	# Las animaciones de lanzar, recoger y daño conservan todos sus fotogramas
	# y marcadores. Las brazadas actúan en nado normal, también con un objeto.
	var rig_active := _action.is_empty() and depth >= 44.0
	sprite.visible = not rig_active
	swim_rig.visible = rig_active
	if rig_active:
		var carrying := is_instance_valid(held_object)
		var immersion := smoothstep(0.0, 490.0, depth - 54.0)
		swim_rig.show_pose(_swim_stroke, _swim_effort, carrying, sprite.material, immersion, reduced_actor_motion)
		if combat_pose:
			var seconds := SWIM_COMBAT_PREP if swim_combat_phase == SwimCombatPhase.PREPARE else (
				SWIM_COMBAT_ACTIVE if swim_combat_phase == SwimCombatPhase.ACTIVE else SWIM_COMBAT_RECOVER)
			swim_rig.blend_impulse_pose(int(swim_combat_phase), clampf(swim_combat_elapsed / seconds, 0, 1),
				swim_combat_outcome, carrying, reduced_actor_motion)
		hand.position = swim_rig.grip_position if carrying else _standing_hand_position
	else:
		hand.position = _standing_hand_position


func _leave_water() -> void:
	var was_swimming := controls.swimming
	if not was_swimming and not is_instance_valid(swim_water) and not is_instance_valid(_swim_ferry):
		if coral_combat_enabled and not controls.jump_hold():
			_swim_combat_hold_blocked = false
		return
	if coral_combat_enabled:
		_reset_swim_combat(_swim_combat_hold_blocked)
	if is_instance_valid(_swim_ferry):
		remove_collision_exception_with(_swim_ferry)
	_swim_ferry = null
	swim_water = null
	controls.aquatic_items = false
	controls.swimming = false
	_swim_kick_seconds = 0.0
	_swim_angle = 0.0
	_swim_visible_angle = 0.0
	_swim_stroke = 0.0
	_swim_effort = 0.0
	swim_rig.hide()
	sprite.show()
	hand.position = _standing_hand_position
	# Restablecer explícitamente ambos ejes: una matriz reflejada puede
	# descomponerse como escala Y negativa más media vuelta.
	facing_node.position = Vector2.ZERO
	facing_node.rotation = 0.0
	facing_node.scale = Vector2(facing, 1.0)
	sprite.speed_scale = 1.0
	jumps_used = 1
	if was_swimming:
		swimming_changed.emit(false)


func _start_jump(in_air: bool) -> void:
	jumps_used = 2 if in_air else 1
	velocity.y = -tuning.air_jump_speed if in_air else -tuning.jump_speed
	# El impulso de la rama solo se toma al pulsar estando realmente encima.
	var spring_jump := false
	if not in_air and is_on_floor():
		for i in get_slide_collision_count():
			var contact := get_slide_collision(i)
			var branch := contact.get_collider() as ForestSpringBranch
			if branch != null and contact.get_normal().y < -0.7:
				var impulse := branch.rebound()
				if impulse > 0.0:
					velocity.y = -impulse
					spring_jump = true
				break
	_buffer = 0.0
	_coyote = 0.0
	_jump_cut_allowed = not _buffered_tap_jump and not spring_jump
	_landing = 0.0
	_air_jump_pose = 0.18 if in_air else 0.0
	# Reiniciar las poses de impulso incluso si el salto anterior sigue ascendiendo.
	if not is_instance_valid(held_object) and _action.is_empty():
		_play(&"double_jump" if in_air else &"jump_up")
		sprite.set_frame_and_progress(0, 0.0)
		sprite.play()
	if OS.has_feature("android") and OS.is_debug_build():
		print("SUPER_DIEGO_JUMP in_air=%s" % in_air)
	jumped.emit()


## Vela de las Islas: impulso de una superficie real y no de un volumen.
## El rebote utiliza la misma integración que un pisotón y no desplaza los
## pies. Fuera de una vela con este contrato no altera ningún estado.
func launch_from_sky_sail(sail: Node, impulse: Vector2) -> bool:
	if not is_instance_valid(sail) or not sail.has_meta(&"sky_sail_launch") \
			or not is_on_floor() or dead or celebrating or crouching \
			or not controls.enabled or not _action.is_empty():
		return false
	var supported := false
	for i in get_slide_collision_count():
		var contact := get_slide_collision(i)
		if contact.get_collider() == sail and contact.get_normal().y < -0.7:
			supported = true
			break
	if not supported:
		return false
	# move_and_slide incorpora la velocidad de la vela al abandonar su
	# apoyo. Descontarla evita un doble empuje con el mismo paño en marcha.
	velocity = impulse - get_platform_velocity()
	jumps_used = 1
	_bounce_airborne = true
	_coyote = 0.0
	_buffer = 0.0
	controls.discard_jumps()
	_jump_cut_allowed = false
	_air_jump_pose = 0.0
	_landing = 0.0
	bounced.emit()
	return true


func _try_grab_swinging_vine(previous_hand: Vector2 = Vector2.INF) -> void:
	# Al saltar cerca del nudo de una liana, Diego se cuelga sin botón extra.
	if is_instance_valid(attached_vine) or crouching or not _action.is_empty() \
			or is_instance_valid(held_object) or swinging_vines.is_empty():
		return
	var hand_position: Vector2 = global_position + VINE_HAND_OFFSET
	if previous_hand == Vector2.INF:
		previous_hand = hand_position
	var nearest: ForestSwingingVine
	var nearest_distance: float = INF
	for vine in swinging_vines:
		if not is_instance_valid(vine):
			continue
		if vine == _recent_vine and _vine_regrab_seconds > 0.0:
			continue
		if vine.deliberate_grip and not controls.held(&"climb_up"):
			continue
		# Barrido relativo mano/nudo: no perder un agarre entre dos pasos físicos.
		var from: Vector2 = previous_hand - vine.previous_grip
		var to: Vector2 = hand_position - vine.grip_global_position()
		var segment: Vector2 = to - from
		var fraction: float = clampf(-from.dot(segment) / maxf(segment.length_squared(), 0.0001), 0.0, 1.0)
		var distance: float = (from + segment * fraction).length()
		if distance <= ForestSwingingVine.HAND_REACH and distance < nearest_distance:
			nearest = vine
			nearest_distance = distance
	if nearest == null:
		return
	# Si Diego alcanza el nudo, Lolo espera en el último apoyo.
	# La montura no corta un agarre que la ruta original ya permitía.
	_leave_ride()
	attached_vine = nearest
	vine_climb_distance = 0.0
	_recent_vine = null
	_vine_jump_lock = 0.19
	_buffer = 0.0
	_coyote = 0.0
	_jump_cut_allowed = false
	jumps_used = 0
	_air_jump_pose = 0.0
	controls.discard_jumps()
	_vine_attach_offset = global_position - (nearest.grip_global_position() - VINE_HAND_OFFSET)
	velocity = nearest.grip_velocity
	facing_node.rotation = 0.0
	_play(&"vine_hang")
	_update_vine_pose(nearest)
	bounced.emit()


func _swing_on_vine(delta: float) -> void:
	var vine: ForestSwingingVine = attached_vine
	var axis: float = controls.horizontal()
	vine.push(axis, delta)
	if absf(axis) > 0.15:
		facing = signf(axis)
	facing_node.scale.x = facing
	var last_position: Vector2 = global_position
	if controls.held(&"climb_up"):
		var next_distance: float = minf(vine_climb_distance + tuning.vine_climb_speed * delta,
			vine.length - VINE_TOP_MARGIN)
		var climb_step: Vector2 = vine.grip_global_position(next_distance) - vine.grip_global_position(vine_climb_distance)
		# Un techo sólido detiene la trepa; una plataforma unilateral deja pasar.
		if not test_move(global_transform, climb_step):
			vine_climb_distance = next_distance
	_vine_attach_offset = _vine_attach_offset.move_toward(Vector2.ZERO, delta * 800.0)
	global_position = vine.grip_global_position(vine_climb_distance) - VINE_HAND_OFFSET + _vine_attach_offset
	velocity = (global_position - last_position) / maxf(delta, 0.001)
	_play(&"vine_hang")
	_update_vine_pose(vine)
	controls.consume(&"grab_throw")
	if controls.consume(&"jump"):
		_buffer = maxf(tuning.jump_buffer_seconds, _vine_jump_lock + delta)
	else:
		_buffer = maxf(0.0, _buffer - delta)
	# Un toque durante el breve ajuste del agarre se conserva hasta poder soltar.
	if _vine_jump_lock <= 0.0 and _buffer > 0.0:
		var direction: float = signf(axis) if absf(axis) > 0.15 else facing
		var grip_velocity: Vector2 = vine.velocity_at(vine_climb_distance)
		var impulse: float = clampf(direction * 320.0 + grip_velocity.x * 0.75, -510.0, 510.0)
		_recent_vine = vine
		_vine_regrab_seconds = 0.72
		attached_vine = null
		vine_climb_distance = 0.0
		facing_node.rotation = 0.0
		facing_node.position = Vector2.ZERO
		velocity = Vector2(impulse, -510.0 + minf(grip_velocity.y * 0.35, 0.0))
		_vine_momentum_seconds = 0.85
		_buffer = 0.0
		_coyote = 0.0
		_jump_cut_allowed = false
		jumps_used = 1
		_air_jump_pose = 0.0
		# Renovar los contactos físicos al soltar; el estado de suelo anterior al
		# agarre no puede regalar otro impulso ni mostrar una pose de caminar.
		move_and_slide()
		_update_animation()
		sprite.set_frame_and_progress(0, 0.0)
		sprite.play()
		jumped.emit()


func _update_vine_pose(vine: ForestSwingingVine) -> void:
	# Girar alrededor de las manos, nunca alrededor de los pies: el contacto no deriva.
	sprite.rotation = 0.0
	if not reduced_actor_motion and vine_climb_distance > 0.0:
		if _vine_rig == null:
			_vine_rig = VINE_RIG.new()
			_vine_rig.name = "Trepa"
			facing_node.add_child(_vine_rig)
		_vine_rig.scale = sprite.scale
		_vine_rig.position = sprite.offset * sprite.scale
		_vine_rig.fit(vine_climb_distance, sprite.material)
		_vine_rig.show()
		sprite.hide()
	else:
		_end_climb_pose()
	facing_node.rotation = -vine.angle * 0.35
	facing_node.position = VINE_HAND_OFFSET - VINE_HAND_OFFSET.rotated(facing_node.rotation) - _vine_attach_offset


func _end_climb_pose() -> void:
	if _vine_rig != null and _vine_rig.visible:
		_vine_rig.hide()
		sprite.show()


func vine_hand_global_position() -> Vector2:
	return sprite.to_global(VINE_SPRITE_GRIP + sprite.offset)


func release_vine_on_failure() -> void:
	_end_climb_pose()
	attached_vine = null
	vine_climb_distance = 0.0
	_recent_vine = null
	_vine_regrab_seconds = 0.0
	_vine_jump_lock = 0.0
	_vine_attach_offset = Vector2.ZERO
	_vine_momentum_seconds = 0.0
	if not controls.swimming:
		facing_node.rotation = 0.0
		facing_node.position = Vector2.ZERO
	_air_jump_pose = 0.0
	_buffer = 0.0
	controls.discard_jumps()


func _update_stride(axis: float, grounded: bool, delta: float) -> void:
	if controls.using_direct_direction():
		_direct_motion = true
	elif not is_zero_approx(axis):
		# El perfil de gestos clásico y los ejes virtuales conservan la física de 0.35.
		_reset_stride()
		return
	elif grounded and absf(velocity.x) < 1.0:
		_reset_stride()
		return
	if not _direct_motion:
		return
	if grounded:
		if absf(axis) < 0.1 or is_on_wall():
			_stride_seconds = 0.0
			_stride_sign = 0.0
		else:
			if signf(axis) != _stride_sign:
				_stride_seconds = 0.0
			_stride_sign = signf(axis)
			_stride_seconds = minf(_stride_seconds + delta, 0.32)


func _reset_stride() -> void:
	_direct_motion = false
	_stride_seconds = 0.0
	_stride_sign = 0.0


func _apply_gravity(delta: float) -> void:
	velocity.y = minf(velocity.y + tuning.gravity * delta, tuning.maximum_fall_speed)


func _update_crouch(grounded: bool) -> void:
	if _riding():
		return
	if grounded and controls.held(&"crouch") and _action.is_empty():
		_set_crouching(true)
	elif crouching and can_stand():
		_set_crouching(false)


func can_stand() -> bool:
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = _standing_shape
	# Separar la consulta del contacto con el suelo; conservar un pequeño margen arriba.
	query.transform = global_transform * Transform2D(0.0, _standing_body_position - Vector2(0.0, safe_margin + 0.1))
	query.collision_mask = collision_mask
	query.exclude = [get_rid()]
	# intersect_shape no aplica la dirección de las superficies unilaterales.
	# Una repisa atravesable desde abajo no puede impedir recuperar la postura.
	var contacts: Array[Dictionary] = get_world_2d().direct_space_state.intersect_shape(query, 64)
	for contact in contacts:
		var collider := contact["collider"] as CollisionObject2D
		if collider == null:
			return false
		var owner_id: int = collider.shape_find_owner(int(contact["shape"]))
		if not collider.is_shape_owner_one_way_collision_enabled(owner_id):
			return false
	return contacts.size() < 64


func _set_crouching(value: bool) -> void:
	if crouching == value:
		return
	crouching = value
	body_collision.shape = _crouching_shape if value else _standing_shape
	# La base de la cápsula y el sensor de pisotón permanecen a la altura de los pies.
	body_collision.position = Vector2(_standing_body_position.x, -_crouching_shape.height / 2.0) if value else _standing_body_position
	var hand_drop: float = (_standing_shape.height - _crouching_shape.height) * 0.7 if value else 0.0
	hand.position = _standing_hand_position + Vector2(0.0, hand_drop)
	pickup_sensor.position = _standing_pickup_position + Vector2(0.0, hand_drop)
	if OS.has_feature("android") and OS.is_debug_build():
		print("SALTO_POSTURE state=%s x=%.2f y=%.2f" % ["crouch" if value else "stand", global_position.x, global_position.y])


func _exit_gate_action_available() -> bool:
	return is_instance_valid(exit_gate) and exit_gate.campaign_rules and (
		exit_gate.has_active_insertion or exit_gate.can_insert(self))


func _route_exit_gate_action() -> bool:
	if not is_instance_valid(exit_gate) or not exit_gate.campaign_rules:
		return false
	# Cualquier pulsación nacida en el alcance pertenece al cierre.
	# Si se abandona el alcance mientras se toca, nunca se lanza la piña
	# ni se dispara la lengua como efecto accidental de esa suelta.
	if controls.consumed_gate_action:
		exit_gate.try_insert(self)
		return true
	# Una pulsación comenzada fuera no puede insertar al entrar ni
	# interrumpir una inserción en curso.
	return _exit_gate_action_available()


func _exit_key_orientation(target: Vector2) -> float:
	var side := signf(target.x - global_position.x)
	return facing if is_zero_approx(side) else side


func _exit_key_shoulder(target: Vector2) -> Vector2:
	if controls.swimming and is_instance_valid(swim_water):
		return facing_node.to_global(EXIT_SHOULDER)
	var offset := facing_node.position if _riding() else Vector2.ZERO
	var shoulder := EXIT_SHOULDER + (EXIT_MOUNT_RIG_OFFSET if _riding() else Vector2.ZERO)
	return global_position + offset + Vector2(shoulder.x * _exit_key_orientation(target), shoulder.y)


func exit_key_can_reach(target: Vector2) -> bool:
	if not controls.enabled or dead or celebrating or not _action.is_empty() or crouching 			or is_instance_valid(attached_vine) or paraglider_pose_active:
		return false
	# El hombro erguido y el largo pintado de la llave más el brazo
	# determinan el alcance. No se mueve el cuerpo hacia el enchufe.
	var shoulder := _exit_key_shoulder(target)
	var maximum := EXIT_ARM_REACH + EXIT_KEY_LENGTH - 1.2
	if _riding() and not exit_key_insertion_active:
		# La silla oscila durante el último paso. La indicación de
		# disponibilidad debe seguir siendo cierta al frenar, no solo
		# durante el punto más bajo de la zancada. Comprobar la altura
		# neutra + peor oscilación y el frenado horizontal real.
		shoulder.y = global_position.y - forest_ride_mount.saddle_height + EXIT_SHOULDER.y
		var drift := velocity.x * absf(velocity.x) / (2.0 * maxf(1.0, tuning.braking))
		var gap := target - shoulder
		var worst_y := absf(gap.y) + 2.4
		var worst_x := maxf(absf(gap.x), absf(gap.x - drift))
		return Vector2(worst_x, worst_y).length() <= maximum
	return shoulder.distance_to(target) <= maximum


func begin_exit_key_insertion(door: KeyExitDoor, slot: int, target: Vector2, _duration: float) -> bool:
	if exit_key_insertion_active or door != exit_gate or not exit_key_can_reach(target):
		return false
	var texture := door.key_definition.icon_for(slot)
	if texture == null or texture.get_size().is_zero_approx():
		return false
	if not is_instance_valid(_exit_key_sprite):
		_exit_key_sprite = Sprite2D.new()
		_exit_key_sprite.name = "LlaveEnMano"
		_exit_key_sprite.centered = false
		_exit_key_sprite.z_index = 3
		_exit_key_sprite.material = door.key_definition.sprite_material()
		add_child(_exit_key_sprite)
	_exit_key_sprite.texture = texture
	var anchors: Array = EXIT_BRANCH_ANCHORS[clampi(slot, 0, 2)] if door.key_definition.theme_id == &"ramas" 		else EXIT_KEY_ANCHORS.get(door.key_definition.theme_id, EXIT_KEY_ANCHORS[&"arenisca"])
	var grip: Vector2 = anchors[0]
	var tip: Vector2 = anchors[1]
	_exit_key_sprite.offset = -grip * texture.get_size()
	_exit_key_tip_local = (tip - grip) * texture.get_size()
	_exit_key_sprite.scale = Vector2.ONE * (EXIT_KEY_LENGTH / _exit_key_tip_local.length())
	exit_key_insertion_active = true
	exit_key_slot = slot
	_exit_key_sprite.show()
	update_exit_key_insertion(0.0, target)
	return true


func update_exit_key_insertion(progress: float, target: Vector2) -> void:
	if not exit_key_insertion_active:
		return
	_exit_key_progress = progress
	_exit_key_target = target
	# Bajo el agua se conserva la inclinación física visual de nado
	# (también boca abajo); la cinemática alcanza en su sistema local.
	if not controls.swimming or not is_instance_valid(swim_water):
		facing = _exit_key_orientation(target)
		var offset := facing_node.position if _riding() else Vector2.ZERO
		facing_node.transform = Transform2D(0.0, Vector2(facing, 1.0), 0.0, offset)
	# El rig de silla sustituye, no superpone, el dibujo sentado. Su
	# cadera conserva la altura de la silla y se adelanta solo la mano.
	swim_rig.position = EXIT_MOUNT_RIG_OFFSET if _riding() else Vector2.ZERO
	swim_rig.z_index = 2 if _riding() else 0
	var shoulder := _exit_key_shoulder(target)
	var direction := shoulder.direction_to(target)
	if direction.is_zero_approx():
		direction = Vector2(facing, 0)
	# La llave gira alrededor de su punta SOLO al final del gesto.
	# Mantener el giro pequeño al extender el brazo conserva el alcance.
	var turn := smoothstep(0.80, 1.0, progress) * 0.35
	var key_axis := direction.rotated(turn * facing)
	var rest := shoulder + Vector2(facing * 6.0, 18.0)
	var palm := rest.lerp(target - key_axis * EXIT_KEY_LENGTH, smoothstep(0.04, 0.77, progress))
	var pace := minf(1.0, velocity.length() / 210.0)
	swim_rig.show_exit_key_pose(swim_rig.to_local(palm), sprite.material, is_instance_valid(held_object),
		_riding(), controls.swimming, progress * TAU, pace, reduced_actor_motion)
	sprite.hide()
	if is_instance_valid(held_object):
		hand.position = swim_rig.grip_position
	_exit_key_sprite.global_position = exit_key_hand_world()
	_exit_key_sprite.global_rotation = key_axis.angle() - _exit_key_tip_local.angle()


func exit_key_hand_world() -> Vector2:
	return swim_rig.to_global(swim_rig.palm_positions[1]) if exit_key_insertion_active else hand.global_position


func exit_key_tip_world() -> Vector2:
	return _exit_key_sprite.to_global(_exit_key_tip_local) if is_instance_valid(_exit_key_sprite) else Vector2.INF


func exit_key_insertion_contact(target: Vector2) -> bool:
	return exit_key_insertion_active and is_instance_valid(_exit_key_sprite) and _exit_key_sprite.visible 		and exit_key_tip_world().distance_to(target) <= 2.0


func end_exit_key_insertion(_committed: bool) -> void:
	if not exit_key_insertion_active:
		return
	exit_key_insertion_active = false
	exit_key_slot = -1
	_exit_key_progress = 0.0
	if is_instance_valid(_exit_key_sprite):
		_exit_key_sprite.hide()
	hand.position = _standing_hand_position
	swim_rig.position = Vector2.ZERO
	swim_rig.z_index = 0
	if controls.swimming and is_instance_valid(swim_water):
		_update_swim_pose(controls.swim_direction(), 0.0)
	else:
		swim_rig.hide()
		sprite.visible = not _riding()
		_update_animation()


func _cancel_exit_key_insertion() -> void:
	if exit_key_insertion_active:
		if is_instance_valid(exit_gate):
			exit_gate.cancel_insertion(self)
		end_exit_key_insertion(false)


func _notification(what: int) -> void:
	if what in [NOTIFICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		_cancel_exit_key_insertion()


func _interact() -> void:
	_release_done = false
	if is_instance_valid(held_object):
		_begin_action(&"throw")
		return
	var nearest: ThrowableObject
	var nearest_distance: float = INF
	for body in pickup_sensor.get_overlapping_bodies():
		if body is ThrowableObject and body.can_be_picked_up():
			var distance: float = global_position.distance_squared_to(body.global_position)
			var ray := PhysicsRayQueryParameters2D.create(hand.global_position, body.global_position, 1)
			if distance < nearest_distance and get_world_2d().direct_space_state.intersect_ray(ray).is_empty():
				nearest = body
				nearest_distance = distance
	if is_instance_valid(nearest):
		_pending_object = nearest
		_begin_action(&"grab")


func _begin_action(action: StringName) -> void:
	_action = action
	_action_time = 0.0
	_play(&"crouch" if crouching and action == &"hurt" else action)
	sprite.set_frame_and_progress(0, 0.0)
	sprite.play()


func _animation_marker() -> void:
	if sprite.frame != 2 or _release_done:
		return
	if _action == &"grab" and is_instance_valid(_pending_object):
		if _pending_object.can_be_picked_up() and global_position.distance_to(_pending_object.global_position) < 105.0:
			held_object = _pending_object
			held_object.pick_up(hand)
		_release_done = true
	elif _action == &"throw" and is_instance_valid(held_object):
		if controls.swimming and controls.aquatic_items:
			held_object.release_swimming(_swim_throw_aim, velocity)
		else:
			held_object.release(facing, velocity)
		held_object = null
		_release_done = true
		object_released.emit()


func _action_duration() -> float:
	return 0.4 if _action == &"hurt" else 4.0 / 12.0


func _update_animation() -> void:
	if is_instance_valid(attached_vine):
		_play(&"vine_hang")
	elif crouching:
		_play(&"crouch")
	elif not _action.is_empty():
		_play(_action)
	elif _riding():
		# Los pasos son de la montura. No ciclar carrera de Diego en la silla.
		_play(&"carry_idle")
	elif not is_on_floor():
		if is_instance_valid(held_object):
			_play(&"carry_idle")
		else:
			_play(&"double_jump" if _air_jump_pose > 0.0 else (&"jump_up" if velocity.y < -50.0 else &"fall"))
	elif ice_rink_active and absf(velocity.x) >= ICE_MIN_SPEED - 0.1:
		# La animación de aterrizaje flexiona mucho las rodillas. Sobre
		# hielo, usa la silueta erguida y deja el agachado al gesto real.
		_play(&"carry_idle" if is_instance_valid(held_object) else &"idle")
	elif _landing > 0.0 and not is_instance_valid(held_object):
		_play(&"land")
	elif absf(velocity.x) < 12.0:
		_play(&"carry_idle" if is_instance_valid(held_object) else &"idle")
	elif is_instance_valid(held_object):
		_play(&"carry_run")
	else:
		_play(&"run" if absf(velocity.x) > tuning.walk_speed + 12.0 else &"walk")
	# Ajustar el paso a la velocidad real evita pies rápidos al acelerar o frenar.
	if sprite.animation in [&"walk", &"run", &"carry_run"]:
		var reference_speed: float = tuning.run_speed if sprite.animation == &"run" else tuning.walk_speed
		sprite.speed_scale = clampf(absf(velocity.x) / reference_speed, 0.55, 1.25)
	elif sprite.animation == &"idle" and (reduced_actor_motion or ice_rink_active or not controls.enabled):
		sprite.speed_scale = 0.0
		if sprite.frame != 0:
			sprite.set_frame_and_progress(0, 0.0)
	else:
		sprite.speed_scale = 1.0


func _play(animation: StringName) -> void:
	if sprite.animation == &"vine_hang" and animation != &"vine_hang":
		_end_climb_pose()
	if sprite.animation == animation and sprite.is_playing():
		return
	# No reiniciar acciones de un solo uso una vez terminadas.
	if sprite.animation == animation and not sprite.sprite_frames.get_animation_loop(animation):
		return
	# Marcha y carrera tienen el mismo orden de apoyo. Mantener el pie al
	# acelerar evita volver a la primera zancada al cruzar el umbral.
	var carry_step := sprite.animation in [&"walk", &"run"] and animation in [&"walk", &"run"]
	var step := sprite.frame
	var progress := sprite.frame_progress
	sprite.scale = Vector2.ONE * float(_visual_scales.get(String(animation), 0.19))
	sprite.offset = -VINE_SPRITE_PIVOT if animation == &"vine_hang" else Vector2(-512, -900)
	sprite.speed_scale = 1.0
	sprite.play(animation)
	if carry_step:
		sprite.set_frame_and_progress(step, progress)
	if motion_state != animation:
		motion_state = animation
		state_changed.emit(animation)


func take_damage(source: Vector2) -> bool:
	if invulnerability > 0.0 or dead or celebrating:
		return false
	_cancel_exit_key_insertion()
	if coral_combat_enabled:
		_reset_swim_combat(true)
		_swim_kick_seconds = 0.0
		controls.discard_jumps()
		if controls.swimming:
			swim_rig.hide()
			sprite.show()
			hand.position = _standing_hand_position
	health -= 1
	set_paraglider_pose(false)
	health_changed.emit(health)
	_leave_ride()
	release_vine_on_failure()
	_drop_object()
	if health <= 0:
		_die()
	else:
		invulnerability = tuning.invulnerability_seconds
		velocity = Vector2(-230.0 if source.x >= global_position.x else 230.0, -280.0)
		_begin_action(&"hurt")
	return true


func _drop_object() -> void:
	if is_instance_valid(held_object):
		held_object.release(facing, Vector2.ZERO, false)
		held_object = null
	_pending_object = null


func _die() -> void:
	if dead:
		return
	_cancel_exit_key_insertion()
	_leave_ride()
	_leave_water()
	dead = true
	set_paraglider_pose(false)
	release_vine_on_failure()
	health = 0
	velocity.x = 0.0
	controls.clear_virtual()
	_drop_object()
	_begin_action(&"defeated")
	health_changed.emit(health)


func reward_glints(at: Vector2, tint: Color, major: bool) -> void:
	if not reduced_actor_motion:
		_travel.reward(at, tint, major)


func celebrate() -> void:
	if dead or celebrating:
		return
	_cancel_exit_key_insertion()
	_leave_ride()
	_leave_water()
	celebrating = true
	reward_glints(global_position + Vector2(0, -89), Color("ffce69"), true)
	set_paraglider_pose(false)
	release_vine_on_failure()
	_drop_object()
	controls.clear_virtual()
	_begin_action(&"victory")


## Un único brote secreto amplía la energía del intento hasta cuatro corazones.
func gain_bonus_heart() -> bool:
	if dead or celebrating or maximum_health >= 4:
		return false
	maximum_health += 1
	# El brote raro concede una vida y recarga por completo al recogerlo.
	health = maximum_health
	health_changed.emit(health)
	return true


func recover_energy() -> void:
	if dead or celebrating:
		return
	health = maximum_health
	health_changed.emit(health)


func _riding() -> bool:
	return is_instance_valid(forest_ride_mount) and forest_ride_mount.rider == self


func _leave_ride() -> void:
	if _riding():
		forest_ride_mount.dismount()


func respawn(at: Vector2, remaining_health := -1) -> void:
	_cancel_exit_key_insertion()
	_travel.clear()
	set_paraglider_pose(false)
	_leave_ride()
	_reset_stride()
	ice_rink_active = false
	_leave_water()
	if coral_combat_enabled:
		_reset_swim_combat()
	_drop_object()
	_set_crouching(false)
	release_vine_on_failure()
	global_position = at
	velocity = Vector2.ZERO
	health = maximum_health if remaining_health < 0 else clampi(remaining_health, 1, maximum_health)
	dead = false
	celebrating = false
	invulnerability = 0.0
	_coyote = 0.0
	_buffer = 0.0
	_landing = 0.0
	_action = &""
	_action_time = 0.0
	_jump_cut_allowed = false
	jumps_used = 0
	_buffered_tap_jump = false
	_bounce_airborne = false
	_defeat_notified = false
	controls.clear_virtual()
	controls.enabled = true
	_play(&"idle")
	health_changed.emit(health)


func suspend_controls() -> void:
	_cancel_exit_key_insertion()
	# El menú pausa también los pasos de física. La maniobra, el
	# rearme y sus burbujas conservan el instante exacto; clear_virtual
	# descarta toda nueva orden, no hay un ataque en cola tras reanudar.
	set_paraglider_pose(false)
	_reset_stride()
	controls.enabled = false
	controls.clear_virtual()
	_buffer = 0.0


func _tick_art_pose(delta: float) -> void:
	var pose := 0.0
	var intent := controls.horizontal()
	if not reduced_actor_motion and not dead and not celebrating and _action.is_empty() \
			and not controls.swimming and not paraglider_pose_active and not is_instance_valid(attached_vine) \
			and not is_instance_valid(held_object) and not _riding() and not crouching:
		if is_on_floor():
			var braking := absf(velocity.x) > 85.0 and (absf(intent) < 0.12 or velocity.x * intent < 0.0)
			var drive := intent * (1.0 - smoothstep(40.0, 285.0, absf(velocity.x)))
			pose = -signf(velocity.x) * 0.083 if braking else 0.060 * drive
			if _landing > 0.0:
				pose = signf(velocity.x) * _landing * 0.39
		elif _air_jump_pose > 0.0:
			pose = -facing * 0.14 * sin(PI * _air_jump_pose / 0.18)
		else:
			pose = facing * 0.055 * clampf(velocity.y / 480.0, -1.0, 1.0)
	else:
		_art_lean = 0.0
	_art_lean = move_toward(_art_lean, pose, delta * 1.8)
	sprite.rotation = _art_lean * facing


func _draw() -> void:
	if not reduced_actor_motion:
		_travel.paint(self)
		if coral_combat_enabled and controls.swimming:
			for bubble in _swim_combat_effects:
				var at := to_local(Vector2(bubble.at))
				var radius := float(bubble.radius)
				var alpha := clampf(float(bubble.life) / 0.22, 0.0, 1.0)
				draw_circle(at, radius, Color(0.72, 0.91, 1.0, alpha * 0.19))
				draw_arc(at, radius, 0.0, TAU, 12, Color(0.80, 0.97, 1.0, alpha * 0.72), 0.9, true)
				draw_circle(at + Vector2(-radius * 0.35, -radius * 0.35), 0.85, Color(1, 1, 1, alpha))
	if coral_combat_enabled and controls.swimming and _swim_combat_feedback > 0.0:
		var at := to_local(_swim_combat_contact)
		if swim_combat_outcome in [&"hit", &"defeated"]:
			PAINT.glint(self, at, 13.0, Color("fff5cb"))
		else:
			# Dos crestas cortas y opuestas, no círculo de ataque ni diana.
			var across := swim_combat_aim.orthogonal()
			for side in [-1.0, 1.0]:
				var edge: Vector2 = at + across * side * 8.0
				draw_line(edge, edge - swim_combat_aim * 8.0 + across * side * 4.0, Color("d0f0ffd7"), 2.0, true)
	if is_on_floor() and not controls.swimming and not _riding():
		PAINT.contact(self, 23.0)
	if ice_rink_active and is_on_floor() and absf(velocity.x) >= ICE_MIN_SPEED - 0.1:
		var tail := -signf(velocity.x)
		var spray := clampf(absf(velocity.x) / tuning.run_speed, 0.42, 1.0)
		draw_line(Vector2(15 * tail, -2), Vector2((23 + 26 * spray) * tail, 1), Color("e2faffc4"), 2.5, true)
		draw_line(Vector2(25 * tail, -6), Vector2((31 + 34 * spray) * tail, -3), Color("a8e7ffad"), 2.0, true)
	# Protección continua y visible: sin parpadeos ni destellos.
	if invulnerability > 0.0:
		var center := Vector2(0, -52)
		PAINT.glow(self, center, Vector2(72, 72), Color("86e5ed33"))
		draw_arc(center, 62.0, 0.0, TAU, 64, Color("28365492"), 5.0, true)
		draw_arc(center, 62.0, 0.0, TAU, 64, Color("ffe4a8"), 2.4, true)
		draw_arc(center, 57.0, 3.52, 4.12, 14, Color("fffdeee6"), 3.2, true)
		draw_arc(center, 58.0, 0.24, 1.15, 16, Color("99edffba"), 2.0, true)
		PAINT.glint(self, center + Vector2(-32, -53), 10.0, Color("fffde8"))




