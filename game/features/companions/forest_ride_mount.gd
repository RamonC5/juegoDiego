class_name ForestRideMount
extends Node2D
## Montura opcional de Bosque 1-2: Diego sigue siendo el único cuerpo físico.
## No concede llaves, no altera el perfil y no aparece en otros recorridos.

signal voice_cue(cue: StringName)
signal mounted(hero: DiegoPlayer)
signal dismounted(hero: DiegoPlayer)
signal hint_requested(message: String)

const START := Vector2(310.0, 600.0)
const APPROACH_DISTANCE := 92.0
const FALL_SUPPORT_SECONDS := 0.33
const FALL_SUPPORT_SPEED := 134.0
const VOICE_REUSE_SECONDS := 2.8
const RUN_ENTER_SPEED := 150.0
const STOP_SPEED := 13.0
const PHYSICS_PRIORITY := 10

## El artista puede montar su rig bajo Visual y consultar el estado físico.
@export var saddle_height := 49.0
@export var mouth_offset := Vector2(63.0, -73.0)
var visual: Node2D
var rider: DiegoPlayer
var gait_phase := 0.0
var gait_speed := 0.0
var facing := 1.0
var pose: StringName = &"idle"
## Entrada de combate opcional. Se llama solo una vez por pulsación real.
var try_eat: Callable
var tick_food: Callable
var reset_food: Callable
var cancel_food: Callable
var _candidate: DiegoPlayer
var _near_hint := false
var _saddle_origin := Vector2.ZERO
var _last_ground := START
var _voice_now := 0.0
var _last_arre := -30.0
var _last_shoo := -30.0
var _gallop_time := 0.0
var _still_time := 0.0
var _announced_run := false
var _food_mute := 0.0
var _flutter_left := FALL_SUPPORT_SECONDS
var _fluttering := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	process_physics_priority = PHYSICS_PRIORITY
	visual = get_node_or_null("Visual") as Node2D
	if visual == null:
		visual = Node2D.new()
		visual.name = "Visual"
		add_child(visual)
	z_index = 1
	_last_ground = global_position


func _draw() -> void:
	draw_set_transform(Vector2(0, -2.0), 0.0, Vector2(1.0, 0.23))
	draw_circle(Vector2.ZERO, 43.0, Color("16263364"))
	draw_circle(Vector2.ZERO, 33.0, Color("1d222a48"))
	draw_set_transform(Vector2.ZERO)


func attach_candidate(hero: DiegoPlayer) -> void:
	_candidate = hero
	hero.forest_ride_mount = self


func attach_visual(node: Node2D) -> void:
	visual.add_child(node)


func mouth_global_position() -> Vector2:
	return visual.to_global(mouth_offset)


func handle_action(hero: DiegoPlayer) -> bool:
	if hero != _candidate or not hero.controls.enabled or hero.dead or hero.celebrating:
		return false
	if rider == hero:
		if hero.controls.held(&"crouch"):
			dismount()
		elif try_eat.is_valid():
			# Actualizar la boca también si se gira y usa Acción en este mismo paso.
			_sync_rider(0.0)
			# Un fallo de puntería nunca desensilla. El gesto explícito es ↓ + Acción.
			if bool(try_eat.call(hero, mouth_global_position(), facing)):
				_food_mute = 0.44
		return true
	if is_instance_valid(rider) or not hero.is_on_floor() or hero.velocity.y < -1.0 or hero.crouching \
			or is_instance_valid(hero.held_object) or hero.controls.swimming \
			or is_instance_valid(hero.attached_vine) or not _near(hero):
		return false
	var ray := PhysicsRayQueryParameters2D.create(hero.global_position - Vector2(0, 41),
		global_position - Vector2(0, 41), 1, [hero.get_rid()])
	if not get_world_2d().direct_space_state.intersect_ray(ray).is_empty():
		return false
	rider = hero
	_saddle_origin = hero.facing_node.position
	_last_ground = hero.global_position
	_flutter_left = FALL_SUPPORT_SECONDS
	_clear_gallop()
	_sync_rider(0.0)
	mounted.emit(hero)
	hint_requested.emit("Mantén Salto en el aire para planear. Acción: come o rompe dianas cercanas. Abajo + Acción: bajarse.")
	return true


func dismount() -> void:
	if not is_instance_valid(rider):
		return
	var old := rider
	var at := old.global_position if old.is_on_floor() and old.velocity.y >= -1.0 else _last_ground
	old.facing_node.position = _saddle_origin
	rider = null
	global_position = at
	gait_speed = 0.0
	pose = &"idle"
	_flutter_left = FALL_SUPPORT_SECONDS
	_fluttering = false
	_clear_gallop()
	if cancel_food.is_valid():
		cancel_food.call()
	dismounted.emit(old)


func reset_for_respawn(at: Vector2) -> void:
	dismount()
	if reset_food.is_valid():
		reset_food.call()
	# Los faroles ya protegen el claro. La montura espera en ese mismo claro,
	# nunca concede otro farol ni obliga a retroceder a la entrada.
	var rest := at + Vector2(74.0, 0) if at.x > START.x + APPROACH_DISTANCE else START
	global_position = _supported_position(rest, at)
	_last_ground = global_position
	facing = 1.0
	visual.scale.x = facing
	_near_hint = false
	_last_arre = -30.0
	_last_shoo = -30.0
	_food_mute = 0.0


func _supported_position(at: Vector2, fallback: Vector2) -> Vector2:
	var sample := PhysicsRayQueryParameters2D.create(at - Vector2(0, 5), at + Vector2(0, 19), 1)
	var hit := get_world_2d().direct_space_state.intersect_ray(sample)
	if hit.is_empty():
		return fallback
	return hit.position


func support_fall(hero: DiegoPlayer, vertical: float, delta: float, grounded: bool) -> float:
	if rider != hero:
		return vertical
	_fluttering = false
	if grounded and vertical >= 0.0:
		_flutter_left = FALL_SUPPORT_SECONDS
		return vertical
	# No levita al despegar, no anula el impulso de una rama ni reemplaza
	# el segundo salto. No se repone hasta pisar un verdadero apoyo.
	if vertical < 80.0 or not hero.controls.jump_hold() or _flutter_left <= 0.0 or hero.crouching:
		return vertical
	_flutter_left = maxf(0.0, _flutter_left - delta)
	_fluttering = true
	return minf(vertical, move_toward(vertical, FALL_SUPPORT_SPEED, 4200.0 * delta))


func _physics_process(delta: float) -> void:
	_voice_now += delta
	_food_mute = maxf(0.0, _food_mute - delta)
	if is_instance_valid(rider):
		if rider.dead or rider.celebrating or rider.controls.swimming or is_instance_valid(rider.attached_vine):
			dismount()
			return
		_sync_rider(delta)
		if tick_food.is_valid():
			tick_food.call(delta, mouth_global_position())
		_update_voice(delta)
	elif is_instance_valid(_candidate) and not _near_hint and _near(_candidate):
		_near_hint = true
		hint_requested.emit("Acércate a Ramón y pulsa Acción para subir a caballito.")


func _sync_rider(delta: float) -> void:
	global_position = rider.global_position
	facing = rider.facing
	visual.scale.x = facing
	gait_speed = absf(rider.velocity.x)
	var grounded := rider.is_on_floor() and rider.velocity.y >= -1.0
	if grounded:
		_last_ground = global_position
		pose = &"run" if gait_speed > 17.0 else &"idle"
	else:
		pose = &"flutter" if _fluttering else &"air"
	var step_rate := gait_speed / 33.0
	if grounded:
		gait_phase = fposmod(gait_phase + step_rate * delta, TAU)
	var sway := sin(gait_phase) * 2.4 if pose == &"run" else 0.0
	# La animación queda aparte: sensores y cápsula no se trasladan.
	rider.facing_node.position = _saddle_origin + Vector2(0, -saddle_height + sway)


func _update_voice(delta: float) -> void:
	if pose in [&"air", &"flutter"] or rider.motion_state == &"hurt" or _food_mute > 0.0:
		_still_time = 0.0
		return
	if gait_speed >= RUN_ENTER_SPEED:
		_gallop_time += delta
		_still_time = 0.0
		if _gallop_time >= 0.12 and not _announced_run:
			_announced_run = true
			if _voice_now - _last_arre >= VOICE_REUSE_SECONDS:
				_last_arre = _voice_now
				voice_cue.emit(&"arre")
	elif gait_speed <= STOP_SPEED:
		_still_time += delta
		if _still_time >= 0.22:
			if _gallop_time >= 0.6 and _voice_now - _last_shoo >= VOICE_REUSE_SECONDS:
				_last_shoo = _voice_now
				voice_cue.emit(&"shoo")
			_gallop_time = 0.0
			_announced_run = false
	else:
		_still_time = 0.0


func _clear_gallop() -> void:
	_gallop_time = 0.0
	_still_time = 0.0
	_announced_run = false


func _near(hero: DiegoPlayer) -> bool:
	var gap := hero.global_position - global_position
	return not hero.dead and absf(gap.x) <= APPROACH_DISTANCE and absf(gap.y) <= 21.0
