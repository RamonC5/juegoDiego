class_name KeyExitDoor
extends Node2D
## Portón de cierre: inventario, inserciones confirmadas, paso físico y
## travesía son cuatro hechos distintos. La puerta de práctica conserva su
## contrato anterior; la nueva interacción solo se activa en las 24 aventuras.

signal entry_requested(body: Node2D)
signal slot_inserted(slot: int)
signal state_changed(new_state: int)
signal hint_requested(text: String)

enum State { LOCKED, INSERTING, UNLATCHING, OPENING, PASSABLE, CROSSED }

const REQUIRED_KEYS: int = 3
const INSERT_SECONDS := 0.36
const UNLATCH_SECONDS := 0.14
const OPEN_SECONDS := 0.72
const PASS_EPS := 2.0
const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")

@export var key_definition: LevelKeyDefinition
@export var panel_texture: Texture2D
@export var panel_region: Rect2 = Rect2(0, 0, 1, 1)

var campaign_rules := false
var state: State = State.LOCKED
var inserted_slots: Array[int] = []
var pending_slot := -1
var insertion_progress := 0.0
var opening_progress := 0.0
var is_open := false
var has_active_insertion: bool:
	get: return state == State.INSERTING and pending_slot >= 0
var gate_art: Node2D
var _world_id := ""
var _level_id := ""
var _found: Dictionary = {}
var _player: DiegoPlayer
var _pending_actor: DiegoPlayer
var _pending_health := -1
var _attempt_token := 0
var _pending_token := -1
var _unlatch_time := 0.0
var _leaf_bodies: Array[AnimatableBody2D] = []
var _leaf_shapes: Array[CollisionShape2D] = []
var _leaf_rectangles: Array[Rect2] = []
var _frame_colliders: Array[CollisionShape2D] = []
var _pending_safe_close := false
var _opening_waiting := false
var _opening_previous := Rect2()
var _opening_previous_valid := false
var _opening_armed := false
var _opening_inside := false
var _crossed_actor: DiegoPlayer
var _cross_previous := Rect2()
var _cross_previous_valid := false
var _cross_armed := false
var _cross_inside := false
var _last_hint := ""
var _cue: AudioStreamPlayer2D
var _slot_sound: AudioStreamWAV
var _unlock_sound: AudioStreamWAV
# Los siguientes nodos también conservan el banco/entrenamiento histórico.
var _icons: Array[Texture2D] = []
var _barrier: CollisionShape2D
var _sensor: Area2D
var _panel: Node2D


func set_biome(world_id: String, level_id: String = "") -> void:
	_world_id = world_id
	_level_id = level_id
	var world := int(world_id.right(2))
	var phase := int(level_id.right(2))
	campaign_rules = world in range(1, 9) and phase in [1, 2, 3] \
		and world_id == "world_%02d" % world and level_id == "%s_level_%02d" % [world_id, phase]
	if not campaign_rules:
		var index := clampi(world - 1, 0, 7)
		panel_texture = load("res://game/assets/textures/remaster/portals.webp")
		panel_region = Rect2((index % 4) * 0.25, floori(index / 4.0) * 0.5, 0.25, 0.5)


func _ready() -> void:
	if campaign_rules:
		_build_campaign()
	else:
		_build_legacy()


func _build_campaign() -> void:
	# Después del cuerpo y Ramón: comprobar la pose/contacto y el recorrido
	# del paso físico que acaba de ejecutar Diego, no un sensor retrasado.
	process_mode = Node.PROCESS_MODE_PAUSABLE
	process_physics_priority = 20
	var profile := load("res://game/features/levels/keys/exit_gate_art.gd") as Script
	if profile == null:
		push_error("Falta el perfil artístico aprobado del portón " + _level_id)
		return
	gate_art = profile.new()
	if not gate_art.configure(_world_id, _level_id, key_definition):
		push_error("Perfil del portón inválido: " + _level_id)
		gate_art.free()
		gate_art = null
		return
	add_child(gate_art)
	# Solo material realmente opaco del dintel/placa. Las jambas vistas
	# de frente están al fondo del sendero, no son paredes a izquierda y
	# derecha de una aventura lateral. El salto sobre todo el arco sigue
	# sin ser travesía válida: puede volver por el mismo camino.
	var frame := StaticBody2D.new()
	frame.name = "DintelFisico"
	frame.collision_layer = 1
	frame.collision_mask = 2
	for rect: Rect2 in gate_art.frame_rects():
		if rect.has_area():
			var shape := RectangleShape2D.new()
			shape.size = rect.size
			var roof := CollisionShape2D.new()
			roof.shape = shape
			roof.position = rect.get_center()
			frame.add_child(roof)
			_frame_colliders.append(roof)
	add_child(frame)
	var rectangles := _blockers_at(0.0)
	for index in rectangles.size():
		var body := AnimatableBody2D.new()
		body.name = "HojaFisica%d" % (index + 1)
		body.collision_layer = 1
		body.collision_mask = 2
		# No trasladar/soldar a Diego como si fuera una plataforma. Se
		# comprueba primero el volumen que va a ocupar cada hoja.
		body.sync_to_physics = false
		var collider := CollisionShape2D.new()
		collider.shape = RectangleShape2D.new()
		body.add_child(collider)
		add_child(body)
		_leaf_bodies.append(body)
		_leaf_shapes.append(collider)
	if not _leaf_shapes.is_empty():
		_barrier = _leaf_shapes[0]
	if rectangles.is_empty():
		push_error("Sin geometría de hoja física en " + _level_id)
	_sync_leaf_bodies(0.0)
	_update_art()


func attach_player(actor: DiegoPlayer) -> void:
	if _player != actor:
		cancel_insertion()
		_player = actor
	_reset_cross_detector()


func set_keys(collected_slots: Array[int]) -> void:
	_found.clear()
	for slot in collected_slots:
		if slot >= 0 and slot < REQUIRED_KEYS:
			_found[slot] = true
	if not campaign_rules:
		_refresh_legacy(true)
		return
	if has_active_insertion and not _found.has(pending_slot):
		cancel_insertion()
	var retained := inserted_slots.filter(func(slot: int) -> bool: return _found.has(slot))
	if retained.size() != inserted_slots.size():
		# Una restauración explícita puede reconciliar inventario; recoger
		# siempre es monotónico. Nunca retener una inserción sin su llave.
		inserted_slots.assign(retained)
		_restore_gate()
	_update_art()


func restore_attempt(collected_slots: Array[int]) -> void:
	if not campaign_rules:
		set_keys(collected_slots)
		return
	_attempt_token += 1
	cancel_insertion()
	_found.clear()
	for slot in collected_slots:
		if slot >= 0 and slot < REQUIRED_KEYS:
			_found[slot] = true
	inserted_slots.assign(inserted_slots.filter(func(slot: int) -> bool: return _found.has(slot)))
	_crossed_actor = null
	_last_hint = ""
	if is_instance_valid(_cue):
		_cue.stop()
	_restore_gate()
	_reset_cross_detector()


func _restore_gate() -> void:
	_unlatch_time = 0.0
	_opening_previous_valid = false
	_opening_armed = false
	_opening_inside = false
	_opening_waiting = false
	if inserted_slots.size() == REQUIRED_KEYS:
		opening_progress = 1.0
		_sync_leaf_bodies(opening_progress)
		_pending_safe_close = false
		# La desactivación de PhysicsServer se confirma en el siguiente
		# paso. No declarar paso libre mientras aún exista una hoja.
		is_open = _all_leaf_shapes_clear()
		_change_state(State.PASSABLE if is_open else State.OPENING)
	else:
		is_open = false
		if _leafs_safe_for_actor(0.0):
			opening_progress = 0.0
			_sync_leaf_bodies(0.0)
			_pending_safe_close = false
		else:
			# Si una restauración externa coloca al actor en el hueco, no
			# cerrar por encima de su cápsula. Esperar que pueda retirarse.
			_pending_safe_close = true
		_change_state(State.LOCKED)
	_reset_cross_detector()
	_update_art()


func _next_slot() -> int:
	for slot in REQUIRED_KEYS:
		if _found.has(slot) and not inserted_slots.has(slot):
			return slot
	return -1


func terminal_socket_world(slot: int) -> Vector2:
	if not is_instance_valid(gate_art):
		return global_position
	return gate_art.to_global(Vector2(gate_art.closure_point(clampi(slot, 0, REQUIRED_KEYS - 1))))


func approach_point_world(slot: int = -1) -> Vector2:
	var next := _next_slot() if slot < 0 else slot
	var target := terminal_socket_world(next if next >= 0 else 0)
	return Vector2(target.x - 28.0, global_position.y)


func passage_rect_world() -> Rect2:
	return global_transform * _opening_rect()


func camera_bounds() -> Rect2:
	return Rect2(gate_art.camera_bounds()) if is_instance_valid(gate_art) else Rect2(-125.0, -204.0, 250.0, 204.0)


func arch_height() -> float:
	return float(gate_art.arch_height()) if is_instance_valid(gate_art) else 204.0


func _opening_rect() -> Rect2:
	return Rect2(gate_art.opening_rect()) if is_instance_valid(gate_art) else Rect2(-54, -194, 108, 194)


func _actor_live(actor: DiegoPlayer) -> bool:
	return is_instance_valid(actor) and actor == _player and not actor.dead and not actor.celebrating \
		and is_instance_valid(actor.body_collision) and not actor.body_collision.disabled


func _within_reach(actor: DiegoPlayer, slot: int) -> bool:
	if not _actor_live(actor) or not is_instance_valid(gate_art) or is_instance_valid(actor.attached_vine):
		return false
	var target := terminal_socket_world(slot)
	var center := actor.body_collision.global_position
	var aperture := passage_rect_world()
	if absf(center.x - target.x) > 85.0 or absf(center.y - target.y) > 85.0 or center.x > aperture.position.x:
		return false
	return actor.exit_key_can_reach(target)


func can_insert(actor: DiegoPlayer) -> bool:
	var slot := _next_slot()
	return campaign_rules and is_inside_tree() and state == State.LOCKED and not _pending_safe_close and slot >= 0 \
		and _within_reach(actor, slot) and not get_tree().paused


func try_insert(actor: DiegoPlayer) -> bool:
	# Llamada únicamente por una pulsación de Acción consumida en el
	# controlador original (tierra, agua y montura comparten el evento).
	if not campaign_rules or not _actor_live(actor) or get_tree().paused:
		return false
	if has_active_insertion:
		if _pending_valid():
			return true # Consumir durante el gesto nunca reserva otra llave.
		cancel_insertion(actor)
		return false
	if not can_insert(actor):
		return false
	var slot := _next_slot()
	if not actor.begin_exit_key_insertion(self, slot, terminal_socket_world(slot), INSERT_SECONDS):
		return false
	_pending_actor = actor
	_pending_health = actor.health
	_pending_token = _attempt_token
	pending_slot = slot
	insertion_progress = 0.0
	_change_state(State.INSERTING)
	_update_art()
	return true


func _pending_valid() -> bool:
	return pending_slot >= 0 and pending_slot < REQUIRED_KEYS and _pending_token == _attempt_token \
		and _actor_live(_pending_actor) and _pending_actor.health == _pending_health \
		and _found.has(pending_slot) and not inserted_slots.has(pending_slot) \
		and _within_reach(_pending_actor, pending_slot)


func cancel_insertion(actor: DiegoPlayer = null) -> void:
	if not has_active_insertion or (actor != null and actor != _pending_actor):
		return
	var old_actor := _pending_actor
	_clear_pending()
	_change_state(State.LOCKED)
	if is_instance_valid(old_actor):
		old_actor.end_exit_key_insertion(false)
	_update_art()


func _clear_pending() -> void:
	pending_slot = -1
	insertion_progress = 0.0
	_pending_actor = null
	_pending_health = -1
	_pending_token = -1


func _tick_insertion(delta: float) -> void:
	if not _pending_valid():
		cancel_insertion()
		return
	var actor := _pending_actor
	var socket := terminal_socket_world(pending_slot)
	insertion_progress = minf(1.0, insertion_progress + delta / INSERT_SECONDS)
	actor.update_exit_key_insertion(insertion_progress, socket)
	_update_art()
	if insertion_progress < 1.0 - 0.00001:
		return
	# Commit único TOMADO DEL CONTACTO REAL de la pieza con la ranura.
	# Ni el tiempo solo, ni una vieja animación, ni la recogida de llaves
	# pueden cambiar inserted_slots. El token y la salud siguen vigentes.
	if not _pending_valid() or not actor.exit_key_insertion_contact(socket):
		cancel_insertion()
		return
	var confirmed := pending_slot
	inserted_slots.append(confirmed)
	_clear_pending()
	if inserted_slots.size() == REQUIRED_KEYS:
		_unlatch_time = 0.0
		_opening_previous_valid = false
		_opening_armed = false
		_opening_inside = false
		_track_opening_approach()
		_change_state(State.UNLATCHING)
	else:
		_change_state(State.LOCKED)
	actor.end_exit_key_insertion(true)
	_update_art()
	_play_gate_cue(false, confirmed)
	slot_inserted.emit(confirmed)


func _change_state(value: State) -> void:
	if state != value:
		state = value
		state_changed.emit(int(state))


func _update_art() -> void:
	if is_instance_valid(gate_art):
		gate_art.reduced_motion = is_instance_valid(_player) and _player.reduced_actor_motion
		gate_art.set_state(_found.keys(), inserted_slots, pending_slot, opening_progress, is_open, insertion_progress)


func _blockers_at(progress: float) -> Array[Rect2]:
	var result: Array[Rect2] = []
	if not is_instance_valid(gate_art):
		return result
	var aperture := _opening_rect()
	for rect: Rect2 in gate_art.leaf_rects(progress):
		# Una hoja encajada tras la jamba deja el plano del sendero. La
		# colisión existe solo en su sección real dentro del vano visible.
		result.append(rect.intersection(aperture) if rect.has_area() else Rect2())
	return result


func physical_leaf_rects() -> Array[Rect2]:
	# Lectura de las cajas activas, para instrumentación y pruebas físicas.
	var result: Array[Rect2] = []
	for i in _leaf_shapes.size():
		var collider := _leaf_shapes[i]
		if not collider.disabled:
			var box := collider.shape as RectangleShape2D
			result.append(collider.global_transform * Rect2(-box.size * 0.5, box.size))
	return result


func physical_frame_rects() -> Array[Rect2]:
	var result: Array[Rect2] = []
	for collider in _frame_colliders:
		var box := collider.shape as RectangleShape2D
		result.append(collider.global_transform * Rect2(-box.size * 0.5, box.size))
	return result


func _sync_leaf_bodies(progress: float) -> void:
	var rectangles := _blockers_at(progress)
	for i in _leaf_shapes.size():
		var rect := rectangles[i] if i < rectangles.size() else Rect2()
		var collider := _leaf_shapes[i]
		if not rect.has_area():
			if not collider.disabled:
				collider.set_deferred("disabled", true)
			continue
		_leaf_bodies[i].position = rect.get_center()
		var box := collider.shape as RectangleShape2D
		if not box.size.is_equal_approx(rect.size):
			box.size = rect.size
		if collider.disabled:
			collider.set_deferred("disabled", false)
	_leaf_rectangles.assign(rectangles)


func _all_leaf_shapes_clear() -> bool:
	return not _leaf_shapes.is_empty() and _leaf_shapes.all(func(collider: CollisionShape2D) -> bool: return collider.disabled)


func _actor_rect(actor: DiegoPlayer) -> Rect2:
	var capsule := actor.body_collision.shape as CapsuleShape2D
	var size := Vector2(capsule.radius * 2.0, capsule.height) if capsule != null else Vector2(38.0, 98.0)
	return global_transform.affine_inverse() * (actor.body_collision.global_transform * Rect2(-size * 0.5, size))


func _mount_of(actor: DiegoPlayer) -> ForestRideMount:
	var mount := actor.forest_ride_mount
	return mount if is_instance_valid(mount) and mount.rider == actor else null


func _travel_rect(actor: DiegoPlayer) -> Rect2:
	var rect := _actor_rect(actor)
	var mount := _mount_of(actor)
	if mount == null:
		return rect
	# Ramón no añade un collider, pero la cabeza, grupa y Diego sentado
	# también deben despejar el dintel y terminar de salir del cuadro.
	# Raster aprobado de Ramón: alfa de idle x48..1055, pivote555,
	# escala .112 (±57 px); paso máximo del rig ±26 px. El hocico de
	# combate (34px) no mide la grupa. Diego sentado: cabeza a −163px,
	# más el balance/bob de la silla; conservar margen sin otro collider.
	var center := rect.get_center().x
	var half_width := 84.0
	var top := rect.end.y - maxf(170.0, mount.saddle_height + 112.0 + 9.0)
	return rect.expand(Vector2(center - half_width, top)).expand(Vector2(center + half_width, rect.end.y))


func clip_mounted_motion(actor: DiegoPlayer, motion: Vector2) -> Vector2:
	if not campaign_rules or _mount_of(actor) == null or actor != _player \
			or not is_instance_valid(gate_art) or absf(actor.global_position.x - global_position.x) > 400.0:
		return motion
	# Ramón no cambia la cápsula que usa el resto de la aventura. Aquí
	# barrer también el volumen visible del binomio contra el material
	# REAL de las hojas/dintel evita que el asiento se cuele por debajo
	# de una hoja aún cerrada sobre la cabeza. No modificar terrenos,
	# capas, aceleración general, ni retener el actor en una coordenada.
	var obstacles: Array[Rect2] = []
	for rect in physical_leaf_rects() + physical_frame_rects():
		obstacles.append(global_transform.affine_inverse() * rect)
	if obstacles.is_empty():
		return motion
	var local_start := to_local(actor.global_position)
	var requested := to_local(actor.global_position + motion) - local_start
	var at := _travel_rect(actor)
	var slide_x := Vector2(requested.x, 0.0)
	slide_x *= _mounted_axis_fraction(at, slide_x, obstacles)
	at.position += slide_x
	var slide_y := Vector2(0.0, requested.y)
	slide_y *= _mounted_axis_fraction(at, slide_y, obstacles)
	return to_global(local_start + slide_x + slide_y) - to_global(local_start)


func _mounted_overlap(at: Rect2, obstacles: Array[Rect2]) -> float:
	var area := 0.0
	for obstacle in obstacles:
		area += at.intersection(obstacle).get_area()
	return area


func _mounted_axis_fraction(at: Rect2, shift: Vector2, obstacles: Array[Rect2]) -> float:
	if shift.length_squared() <= 0.000001:
		return 1.0
	var occupied := _mounted_overlap(at, obstacles)
	var safe := 0.0
	var steps := maxi(1, ceili(shift.length() / 6.0))
	for i in range(1, steps + 1):
		var t := float(i) / float(steps)
		if _mounted_overlap(Rect2(at.position + shift * t, at.size), obstacles) <= occupied + 0.01:
			safe = t
			continue
		# Acercar hasta el primer contacto, sin atravesar la hoja aunque
		# llegue con inercia. Si ya hay solape, permitir salir de él.
		var outside := t
		for j in 8:
			var middle := (safe + outside) * 0.5
			if _mounted_overlap(Rect2(at.position + shift * middle, at.size), obstacles) <= occupied + 0.01:
				safe = middle
			else:
				outside = middle
		return safe
	return 1.0


func _leafs_safe_for_actor(progress: float) -> bool:
	if not _actor_live(_player):
		return true
	var at := _travel_rect(_player)
	var rectangles := _blockers_at(progress)
	for i in rectangles.size():
		var rect := rectangles[i]
		if not rect.has_area():
			continue
		var overlap := rect.intersection(at).get_area()
		if overlap > 0.2:
			var before := _leaf_rectangles[i].intersection(at).get_area() if i < _leaf_rectangles.size() else 0.0
			# Si ya hay contacto solo se permite separarse, nunca acercar
			# más el volumen ni empujar con la animación.
			if overlap >= before - 0.01:
				return false
	return true


func _passable_for_actor() -> bool:
	if _all_leaf_shapes_clear():
		return true
	if not _actor_live(_player):
		return false
	var aperture := _opening_rect()
	var body := _travel_rect(_player)
	if not _vertical_fits(body, aperture):
		return false
	# La hoja elevada puede dejar un pasillo completo antes de llegar
	# arriba. No poner un muro invisible para consumir el último segundo.
	# Se consultan las formas FÍSICAS en su posición actual, no el reloj.
	var corridor := Rect2(Vector2(aperture.position.x, body.position.y), Vector2(aperture.size.x, body.size.y))
	for rect in physical_leaf_rects():
		if (global_transform.affine_inverse() * rect).intersection(corridor).get_area() > 0.2:
			return false
	return not _leaf_shapes.is_empty()


func _mark_passable() -> void:
	if state != State.OPENING:
		return
	is_open = true
	_change_state(State.PASSABLE)
	_reset_cross_detector()
	if _opening_previous_valid and _opening_armed:
		# La cápsula redondeada puede asomar unos píxeles bajo la hoja
		# antes de que su caja completa tenga paso. Conservar SOLO una
		# aproximación continua validada desde la orilla, nunca un rodeo,
		# teleport ni cuerpo que ya hubiese salido antes de la apertura.
		_cross_previous = _opening_previous
		_cross_previous_valid = true
		_cross_armed = true
		_cross_inside = _opening_inside
		_tick_crossing()
	_update_art()


func _tick_opening(delta: float) -> void:
	if inserted_slots.size() != REQUIRED_KEYS or _found.size() != REQUIRED_KEYS:
		_restore_gate()
		return
	# Muestreo de la colisión del paso anterior: Diego acaba de moverse
	# contra esas formas. Si ya hay hueco, confirmar este mismo paso.
	if state == State.OPENING and _passable_for_actor():
		_mark_passable()
	if opening_progress < 1.0:
		var next := minf(1.0, opening_progress + delta / OPEN_SECONDS)
		_opening_waiting = not _leafs_safe_for_actor(next)
		if not _opening_waiting:
			opening_progress = next
			_sync_leaf_bodies(opening_progress)
			_update_art()
	else:
		_opening_waiting = false
	if state == State.OPENING:
		_track_opening_approach()


func _physical_step_matches(before: Rect2, after: Rect2) -> bool:
	# Movimiento del CharacterBody2D en este paso, no global_position
	# asignado directamente. Tolerancia solo para redondeo/plataforma.
	var dx := after.get_center().x - before.get_center().x
	var physical_dx := to_local(_player.global_position).x - to_local(_player.global_position - _player.get_position_delta()).x
	return absf(dx - physical_dx) <= 1.0


func _track_opening_approach() -> void:
	if not _actor_live(_player) or not _player.is_physics_processing() or is_instance_valid(_player.attached_vine):
		_opening_previous_valid = false
		_opening_armed = false
		_opening_inside = false
		return
	var aperture := _opening_rect()
	var current := _travel_rect(_player)
	var starts_left := current.end.x <= aperture.position.x + PASS_EPS
	if starts_left or not _opening_previous_valid or not _physical_step_matches(_opening_previous, current):
		_opening_armed = starts_left
		_opening_inside = false
	elif _opening_armed:
		var overlaps := maxf(_opening_previous.end.x, current.end.x) >= aperture.position.x \
			and minf(_opening_previous.position.x, current.position.x) <= aperture.end.x
		if overlaps:
			if _continuous_sweep(_opening_previous, current, aperture):
				_opening_inside = true
			else:
				_opening_armed = false
				_opening_inside = false
		if current.position.x >= aperture.end.x - PASS_EPS:
			# Haber atravesado antes de que el paso admita el cuerpo no
			# acredita victoria. Solo se conserva una entrada parcial.
			_opening_armed = false
			_opening_inside = false
	_opening_previous = current
	_opening_previous_valid = true


func _reset_cross_detector() -> void:
	_cross_armed = false
	_cross_inside = false
	_cross_previous_valid = false
	if _actor_live(_player):
		_cross_previous = _travel_rect(_player)
		_cross_previous_valid = true
		_cross_armed = state in [State.PASSABLE, State.OPENING] and is_open \
			and _cross_previous.end.x <= _opening_rect().position.x + PASS_EPS


func _vertical_fits(rect: Rect2, aperture: Rect2) -> bool:
	return rect.position.y >= aperture.position.y - PASS_EPS and rect.end.y <= aperture.end.y + PASS_EPS


func _continuous_sweep(before: Rect2, after: Rect2, aperture: Rect2) -> bool:
	# Comprobar la parte del barrido en la que el cuerpo intersecta el
	# vano, incluso si un paso muy rápido abarca ambos bordes. Al saltar
	# sobre el dintel no hay recorrido válido por el interior del vano.
	var left_edge := aperture.position.x
	var right_edge := aperture.end.x
	var dx := after.get_center().x - before.get_center().x
	var begin := 0.0
	var finish := 1.0
	if dx > 0.001:
		begin = clampf((left_edge - before.end.x) / dx, 0.0, 1.0)
		finish = clampf((right_edge - before.position.x) / dx, 0.0, 1.0)
	elif dx < -0.001:
		begin = clampf((right_edge - before.position.x) / dx, 0.0, 1.0)
		finish = clampf((left_edge - before.end.x) / dx, 0.0, 1.0)
	return _vertical_fits(Rect2(before.position.lerp(after.position, begin), before.size.lerp(after.size, begin)), aperture) \
		and _vertical_fits(Rect2(before.position.lerp(after.position, finish), before.size.lerp(after.size, finish)), aperture)


func _tick_crossing() -> void:
	if not _actor_live(_player) or not _player.is_physics_processing() or is_instance_valid(_player.attached_vine) \
			or not is_open or not _passable_for_actor() or _found.size() != REQUIRED_KEYS or inserted_slots.size() != REQUIRED_KEYS:
		_reset_cross_detector()
		return
	var aperture := _opening_rect()
	var current := _travel_rect(_player)
	if not _cross_previous_valid:
		_reset_cross_detector()
		return
	var previous := _cross_previous
	_cross_previous = current
	var dx := current.get_center().x - previous.get_center().x
	# Un movimiento aceptado procede de CharacterBody2D: un respawn,
	# teletransporte, posición de prueba o empujón no físico no cuenta.
	# Comparar en el mismo sistema de coordenadas que el colisionador.
	if not _physical_step_matches(previous, current):
		_cross_armed = current.end.x <= aperture.position.x + PASS_EPS
		_cross_inside = false
		return
	if current.end.x <= aperture.position.x + PASS_EPS:
		_cross_armed = true
		_cross_inside = false
		return
	if not _cross_armed:
		return
	var overlaps_sweep := maxf(previous.end.x, current.end.x) >= aperture.position.x \
		and minf(previous.position.x, current.position.x) <= aperture.end.x
	if overlaps_sweep:
		if not _continuous_sweep(previous, current, aperture):
			_cross_armed = false
			_cross_inside = false
			return
		_cross_inside = true
	if _cross_inside and dx > 0.001 and previous.position.x < aperture.end.x - PASS_EPS \
			and current.position.x >= aperture.end.x - PASS_EPS:
		_crossed_actor = _player
		_change_state(State.CROSSED)
		entry_requested.emit(_crossed_actor)


func crossed_by(actor: DiegoPlayer) -> bool:
	return campaign_rules and state == State.CROSSED and is_instance_valid(actor) and actor == _crossed_actor \
		and actor == _player and is_open and _found.size() == REQUIRED_KEYS and inserted_slots.size() == REQUIRED_KEYS


func _tick_hint() -> void:
	if not _actor_live(_player) or absf(_player.global_position.x - global_position.x) > 330.0 \
			or absf(_player.global_position.y - global_position.y) > 260.0:
		_last_hint = ""
		return
	var hint := ""
	match state:
		State.LOCKED:
			if can_insert(_player):
				hint = "Acción: introducir llave · %d/3 insertadas" % inserted_slots.size()
			elif _next_slot() >= 0:
				hint = "Acércate al cierre. Acción: introducir llave" if _found.size() < REQUIRED_KEYS else "3 llaves recogidas. Introdúcelas en el cierre"
			elif _found.size() == 0:
				hint = "Necesitas 3 llaves. Puedes volver a buscarlas"
			elif _found.size() == 2:
				hint = "Te falta 1 llave. Puedes volver a buscarla"
			else:
				hint = "Te faltan 2 llaves. Puedes volver a buscarlas"
		State.UNLATCHING, State.OPENING:
			hint = "Deja espacio para que se abra el portón" if _opening_waiting else "3/3 llaves insertadas. El portón se está abriendo"
		State.PASSABLE:
			hint = "Puerta abierta: atraviesa el portón"
	if not hint.is_empty() and hint != _last_hint:
		_last_hint = hint
		hint_requested.emit(hint)


func _play_gate_cue(unlock: bool, slot: int = 0) -> void:
	# Clic mecánico local y breve, no otro tema de música. El relieve y
	# contador del portón siempre dan exactamente la misma confirmación
	# sin sonido. Crear al primer uso, no durante la carga de las fases.
	if not is_instance_valid(_cue):
		_cue = AudioStreamPlayer2D.new()
		_cue.name = "EncajeSonoro"
		_cue.position = to_local(terminal_socket_world(1))
		_cue.volume_db = -18.0
		_cue.max_distance = 520.0
		_cue.bus = &"Music"
		add_child(_cue)
	if unlock:
		if _unlock_sound == null:
			_unlock_sound = _make_gate_sound(true)
		_cue.stream = _unlock_sound
		_cue.pitch_scale = 1.0
	else:
		if _slot_sound == null:
			_slot_sound = _make_gate_sound(false)
		_cue.stream = _slot_sound
		_cue.pitch_scale = 1.0 + float(slot) * 0.04
	_cue.play()


func _make_gate_sound(unlock: bool) -> AudioStreamWAV:
	const RATE := 22050
	var world := clampi(int(_world_id.right(2)) - 1, 0, 7)
	# Madera, nácar, arenisca, hielo, cristal, raíz húmeda, cobre y hierro.
	# Material y amortiguación propios, sin melodía ni extracciones ajenas.
	var root_hz: float = [172.0, 318.0, 212.0, 435.0, 512.0, 146.0, 286.0, 102.0][world]
	var upper_hz: float = [653.0, 1241.0, 817.0, 1689.0, 2092.0, 547.0, 1337.0, 781.0][world]
	var length := 0.23 if unlock else 0.095
	var frames := ceili(RATE * length)
	var pcm := PackedByteArray()
	pcm.resize(frames * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 702 + world * 13 + int(unlock)
	var filtered := 0.0
	for i in frames:
		var t := float(i) / RATE
		filtered = lerpf(filtered, rng.randf_range(-1.0, 1.0), 0.36 if world in [0, 2, 5] else 0.64)
		var body := (sin(TAU * root_hz * t) + 0.35 * sin(TAU * upper_hz * t)) * exp(-t * (24.0 if unlock else 53.0))
		var second_t := maxf(0.0, t - 0.08)
		var secondary := sin(TAU * root_hz * 0.74 * second_t) * exp(-second_t * 42.0) * smoothstep(0.0, 0.008, second_t) if unlock else 0.0
		var sample := clampf((body * 0.50 + filtered * 0.38 * exp(-t * 93.0) + secondary * 0.48) \
			* smoothstep(0.0, 0.004, t) * (1.0 - smoothstep(length * 0.70, length, t)), -0.88, 0.88)
		pcm.encode_s16(i * 2, int(sample * 32767.0))
	var effect := AudioStreamWAV.new()
	effect.format = AudioStreamWAV.FORMAT_16_BITS
	effect.mix_rate = RATE
	effect.data = pcm
	return effect


func _notification(what: int) -> void:
	if campaign_rules and (what == NOTIFICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT):
		cancel_insertion()


func _physics_process(delta: float) -> void:
	if not campaign_rules:
		_tick_legacy()
		return
	if not is_instance_valid(gate_art):
		return
	if _pending_safe_close and _leafs_safe_for_actor(0.0):
		opening_progress = 0.0
		_sync_leaf_bodies(0.0)
		_pending_safe_close = false
		_update_art()
	match state:
		State.INSERTING:
			_tick_insertion(delta)
		State.UNLATCHING:
			_track_opening_approach()
			_unlatch_time += delta
			if _unlatch_time >= UNLATCH_SECONDS:
				_change_state(State.OPENING)
				_play_gate_cue(true)
		State.OPENING:
			_tick_opening(delta)
		State.PASSABLE:
			_tick_crossing()
			if opening_progress < 1.0:
				_tick_opening(delta)
		State.CROSSED:
			if opening_progress < 1.0:
				_tick_opening(delta)
	_tick_hint()


# — Entrenamiento/laboratorio (contrato histórico, no las 24 aventuras) —
func _build_legacy() -> void:
	if key_definition != null:
		material = key_definition.sprite_material()
	_panel = Node2D.new()
	# El tablero siempre queda tras la ornamentación. Los números conservan la capa de la puerta.
	_panel.z_index = -4 - z_index
	_panel.position = Vector2(0, 4)
	add_child(_panel)
	if panel_texture != null:
		var atlas := AtlasTexture.new()
		atlas.atlas = panel_texture
		atlas.region = Rect2(panel_region.position * panel_texture.get_size(), panel_region.size * panel_texture.get_size())
		var sprite := Sprite2D.new()
		sprite.texture = atlas
		sprite.material = key_definition.sprite_material() if key_definition != null else null
		sprite.centered = false
		# El marco queda fuera de las hojas. El pie y el centro son comunes a los ocho arcos.
		sprite.offset = -atlas.get_size() * Vector2(0.5, 1.0)
		sprite.scale = Vector2.ONE * (204.0 / atlas.get_height())
		_panel.add_child(sprite)
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 2
	_barrier = CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(108, 194)
	_barrier.shape = rectangle
	_barrier.position = Vector2(0, -97)
	body.add_child(_barrier)
	add_child(body)
	_sensor = Area2D.new()
	_sensor.collision_layer = 0
	_sensor.collision_mask = 2
	var sensor_shape := CollisionShape2D.new()
	var sensor_rectangle := RectangleShape2D.new()
	sensor_rectangle.size = Vector2(240, 220)
	sensor_shape.shape = sensor_rectangle
	sensor_shape.position = Vector2(0, -90)
	_sensor.add_child(sensor_shape)
	_sensor.body_entered.connect(func(actor: Node2D): entry_requested.emit(actor))
	add_child(_sensor)
	for index in REQUIRED_KEYS:
		_icons.append(key_definition.icon_for(index) if key_definition != null else null)
		var number := Label.new()
		number.text = str(index + 1)
		number.position = Vector2((index - 1) * 31 - 10, -145)
		number.size = Vector2(20, 26)
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		number.add_theme_font_size_override("font_size", 18)
		number.add_theme_color_override("font_shadow_color", Color("092b25"))
		number.add_theme_constant_override("shadow_outline_size", 4)
		add_child(number)
	_refresh_legacy(false)


func _refresh_legacy(animate: bool) -> void:
	var was_open: bool = is_open
	is_open = _found.size() == REQUIRED_KEYS
	if _barrier == null:
		return
	_barrier.set_deferred("disabled", is_open)
	if is_open and not was_open and animate:
		var tween := create_tween()
		tween.set_parallel(true)
		tween.tween_property(_panel, "position:y", -104.0, 0.4)
		tween.tween_property(_panel, "modulate:a", 0.0, 0.4)
	else:
		_panel.position.y = -104.0 if is_open else 4.0
		_panel.modulate.a = 0.0 if is_open else 1.0
	queue_redraw()


func _tick_legacy() -> void:
	# También abre si la tercera llave se recoge sin abandonar el sensor de salida.
	if not is_open or _sensor == null:
		return
	for body in _sensor.get_overlapping_bodies():
		if body is DiegoPlayer and not body.dead and not body.celebrating:
			entry_requested.emit(body)


func _draw() -> void:
	if campaign_rules:
		return
	for index in REQUIRED_KEYS:
		var at := Vector2((index - 1) * 31, -112)
		if _found.has(index) and index < _icons.size() and _icons[index] != null:
			draw_circle(at, 14.0, Color("15352c"))
			draw_arc(at, 14.0, 0.0, TAU, 32, Color("ebce91"), 2.0, true)
			draw_texture_rect(_icons[index], Rect2(at - Vector2(12, 12), Vector2(24, 24)), false)
		else:
			draw_circle(at, 15, Color("2c1622"), true, -1.0, true)
			ART.prop(self, ART.LOCK, at, 33)
			draw_arc(at, 14.5, 0, TAU, 28, Color("ffda91"), 1.7, true)

