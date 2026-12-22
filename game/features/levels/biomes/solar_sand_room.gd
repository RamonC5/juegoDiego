extends Node2D
## Las tres cámaras bajas de 3-2 se convierten en dunas al caer arena.
## En 3-3, en cambio, el peso mueve losas ascendentes: no son espejos disfrazados.

const STONE := preload("res://game/features/levels/biomes/campaign_stone_edges.gd")
const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const VIS := preload("res://game/features/levels/biomes/solar_ruins_art.gd")
const V2_ART := preload("res://game/features/levels/biomes/solar_ruins_v2_art.gd")
const MIRROR := preload("res://game/features/levels/biomes/solar_pyramid_room.gd")
const WIDTH := MIRROR.WIDTH
const WALL_X := MIRROR.WALL_X
const BASE := MIRROR.BASE
const CREST := MIRROR.CREST
const HIGH_TOP := MIRROR.HIGH_TOP
const SAND := Color("f5cc8d")
const GOLD := Color("ffe6ac")
const BRONZE := Color("be845f")
const LOW_TOP := 519.0
const LEVER_X := 102.0
const LEFT_X := 239.0
const RIGHT_X := 403.0
const CHIP_Y := 205.0
const STONE_REFUGE := Rect2(26.0, 502.0, 125.0, 24.0)
const SLIDE_OFFSET := 84.0
const CLOSED := 0
const OPEN_HIGH := 1
const OPEN_LOW := 2
const SAND_TELL := 1.30
const SAND_FILL := 2.60
const PULSE_PERIOD := 4.85
const PULSE_TELL := 1.0
const PULSE_MOVE := 1.25
const PULSE_DROP := 38.0
const DUNE_SPEED := 205.0
const GATE_SECONDS := 0.52
const LOW_CLOSE_SECONDS := 0.52
const WEIGHT_HOLD := 0.17
const RETURN_LEDGES := [
	Rect2(545, CREST, 135, 32),
	Rect2(641, 452, 137, 30),
	Rect2(740, 526, 130, 30),
]
const DUNE_LEDGES := [
	Rect2(126, 535, 183, 26),
	Rect2(221, 454, 183, 26),
	Rect2(331, CREST, 181, 26),
]

var stage: ForestStage
var phase: int
var variant: int
var holds_key := true
var passage := CLOSED
var _rock: StaticBody2D
var _upper: CollisionShape2D
var _lower: CollisionShape2D
var _landing: Node2D
var _dune: AnimatableBody2D
var _dune_parts: Array[AnimatableBody2D] = []
var _left: AnimatableBody2D
var _right: AnimatableBody2D
var _left_pos := Vector2(LEFT_X, 581.0)
var _right_pos := Vector2(RIGHT_X, 502.0)
var _fill := 0.0
var _left_charge := 0.0
var _right_charge := 0.0
var _t := 0.0
var _started := false
var _second := false
var _low_buried := false
var _hint := false
var _next_hint := false
var _plate_time := 0.0
var _redraw := -1
var _gate_progress := 0.0
var _low_depth := 0.0
var _low_latched := false
var _first_latched := false
var _second_latched := false
var _second_time := 0.0
var weight_hold_index := -1
var _pulse_elapsed := -1.0
var pulse_warning := false
var pulse_bank := -1
var pulse_changing := false
var dune_clearance_hold := false
var _clearance_hint := false
var _visual_clock := 0.0
var _reduced := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	process_physics_priority = -10
	z_index = -1
	_rock = StaticBody2D.new()
	_rock.collision_layer = 1
	_rock.collision_mask = 0
	add_child(_rock)
	_block(_rock, Rect2(WALL_X, -780, 40, HIGH_TOP + 780))
	_block(_rock, Rect2(WALL_X, CREST, 40, LOW_TOP - CREST))
	_upper = _block(_rock, Rect2(WALL_X, HIGH_TOP, 40, CREST - HIGH_TOP))
	_lower = _block(_rock, Rect2(WALL_X, LOW_TOP, 40, BASE - LOW_TOP))
	_lower.disabled = phase == 2
	if phase == 2:
		_set_low_depth(0.0)
	for ledge: Rect2 in RETURN_LEDGES:
		_block(_rock, ledge, true)
	if phase == 2:
		for ledge: Rect2 in DUNE_LEDGES:
			var dune := _moving(Vector2(0, 241))
			_block(dune, ledge, true)
			_dune_parts.append(dune)
		_dune = _dune_parts[0]
		if variant == 1:
			# Cornisa seca y fija: un salto fallado no obliga a buscar
			# otra vez la palanca ni a esperar una segunda descarga.
			_block(_rock, STONE_REFUGE, true)
	else:
		_block(_rock, Rect2(85, 548, 89, 26), true)
		if variant == 2:
			_right_pos.x -= SLIDE_OFFSET
		_left = _moving(_left_pos)
		_right = _moving(_right_pos)
		_block(_left, Rect2(-72, 0, 146, 26), true)
		_block(_right, Rect2(-64, 0, 173, 26), true)
	_landing = Node2D.new()
	_landing.draw.connect(_draw_stonework)
	add_child(_landing)
	stage.biome_respawned.connect(_on_respawn)


func _moving(at: Vector2) -> AnimatableBody2D:
	var platform := AnimatableBody2D.new()
	platform.collision_layer = 1
	platform.collision_mask = 0
	platform.position = at
	add_child(platform)
	return platform


func _block(body: PhysicsBody2D, rect: Rect2, step := false) -> CollisionShape2D:
	var chip := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	chip.shape = shape
	chip.position = rect.get_center()
	chip.one_way_collision = step
	chip.one_way_collision_margin = 8.0
	body.add_child(chip)
	return chip


func _physics_process(delta: float) -> void:
	var hero := stage.player
	if not is_instance_valid(hero) or hero.dead or stage.completed:
		return
	var at := to_local(hero.global_position)
	if at.x < -990.0 or at.x > WIDTH + 500.0:
		return
	_t += delta
	var host := stage.get_parent()
	_reduced = hero.reduced_actor_motion or (is_instance_valid(host) and "settings" in host and is_instance_valid(host.settings) and host.settings.menu_reduced_motion)
	if not _hint and at.x > -175.0 and at.x < 140.0:
		_hint = true
		if phase == 2:
			stage.hint_requested.emit("LLUVIA DE ARENA · Corre al paso bajo antes del derrame o espera a que crezcan las dunas. Si cruzas, el regreso queda libre."
				if variant == 0 else "COMPUERTA · Agáchate en el torno para desviar la arena a las dunas, o cruza por abajo y sube por la otra galería.")
		else:
			stage.hint_requested.emit("CÁMARA DE PESOS · Mantén agachado el torno hasta fijar la losa. Si sueltas demasiado pronto, baja de nuevo.")
	if phase == 2:
		_rain(hero, at, delta)
	else:
		_counterweights(hero, at, delta)
	if passage == OPEN_HIGH and _gate_progress < 1.0:
		_gate_progress = minf(1.0, _gate_progress + delta / GATE_SECONDS)
		_set_high_depth((CREST - HIGH_TOP) * (1.0 - smoothstep(0.0, 1.0, _gate_progress)))
	# El reloj de motas es sólo presentación. Las dunas, contrapesos,
	# avisos y puertas siempre siguen su propio delta y sus colisiones.
	# Retener los comandos de un ambiente quieto (también durante la
	# muesca estática de un futuro pulso) en vez de reconstruirlo a 14Hz.
	var ornament := _ornament_flags()
	var animate := not _reduced and ornament != 0 and _ornament_visible()
	if animate:
		_visual_clock = fmod(_visual_clock + delta, 120.0)
	var supports: Array[Vector2i] = []
	for point in support_targets():
		supports.append(Vector2i(roundi(point.x * 2.0), roundi(point.y * 2.0)))
	var draw_state := hash([int(_fill * 40), int(_left_charge * 40), int(_right_charge * 40), _started,
		passage, int(_gate_progress * 100), int(_low_depth * 2), _low_latched, pulse_warning, pulse_bank, pulse_changing,
		_first_latched, _second_latched, weight_hold_index, supports, dune_clearance_hold,
		ornament, _reduced, animate, int(_visual_clock * 14.0) if animate else 0])
	if draw_state != _redraw:
		_redraw = draw_state
		queue_redraw()


func _sand_hopper_flags(index: int) -> int:
	# Una sola condición para dibujo y retención: bit 0 advierte,
	# bit 1 vierte. El recipiente anterior se vuelve a llenar; el que
	# baja se vacía por la rejilla, conservando el aviso estático.
	var order := index if variant == 0 else 2 - index
	var start := float(order) * 0.14
	var warning := _started and ((_fill <= 0.0 and order == 0) or (_fill > maxf(0.0, start - 0.16) and _fill <= start))
	var live := _started and _fill > start and _fill < start + 0.72
	live = live or (pulse_changing and _pulse_elapsed >= PULSE_PERIOD and index == 1 - pulse_bank)
	if index == 2 and dune_clearance_hold:
		live = false
	return int(warning) | (int(live) << 1)


func _ornament_flags() -> int:
	if phase == 3:
		return 1 if weight_hold_index >= 0 else 0
	var flags := 0
	for i in DUNE_LEDGES.size():
		flags |= _sand_hopper_flags(i) << (i * 2)
	# Grano del distribuidor y corriente de vaciado de la rejilla.
	if variant != 0 and _started and passage == CLOSED:
		flags |= 1 << 6
	if pulse_changing:
		flags |= 1 << 7
	return flags


func _ornament_visible() -> bool:
	var local_view := get_global_transform_with_canvas().affine_inverse() * get_viewport_rect()
	return local_view.intersects(Rect2(0, -50, WIDTH, BASE + 50).grow(64.0))


func control_points() -> Array[Vector2]:
	var result: Array[Vector2] = []
	if phase == 2:
		if variant != 0:
			result.append(Vector2(LEVER_X, BASE))
			result.append(Vector2(607, CREST))
		return result
	result.append(Vector2(LEVER_X, BASE))
	if variant != 0:
		result.append(Vector2(LEFT_X + 19.0, _left.position.y if is_instance_valid(_left) else _left_pos.y))
	return result


func support_targets() -> Array[Vector2]:
	var result: Array[Vector2] = []
	if phase == 2:
		if variant == 1:
			result.append(Vector2(STONE_REFUGE.get_center().x, STONE_REFUGE.position.y))
		for i in _dune_parts.size():
			var ledge: Rect2 = DUNE_LEDGES[i]
			var y := ledge.position.y + _dune_parts[i].position.y
			if y < BASE - 1.0:
				result.append(Vector2(ledge.get_center().x, y))
	else:
		result.append(Vector2(129.5, 548.0))
		if is_instance_valid(_left):
			result.append(_left.position)
		if is_instance_valid(_right):
			result.append(_right.position + Vector2(22.5, 0))
	if passage != CLOSED:
		for ledge: Rect2 in RETURN_LEDGES:
			result.append(Vector2(ledge.get_center().x, ledge.position.y))
	return result


func camera_preview_points() -> Array[Vector2]:
	var result := control_points()
	result.append_array(support_targets())
	if phase == 2:
		for i in DUNE_LEDGES.size():
			result.append(Vector2(246.0 + i * 91.0, 182.0 - i * 19.0))
		if _lower.disabled:
			result.append(Vector2(WALL_X + 20, BASE))
		else:
			result.append(Vector2(WALL_X + 20, BASE - _low_depth))
	else:
		result.append(Vector2(LEFT_X, CHIP_Y))
		result.append(Vector2(RIGHT_X, CHIP_Y))
	if passage == OPEN_HIGH:
		result.append(Vector2(607, CREST))
	elif passage == OPEN_LOW:
		result.append(Vector2(607, BASE))
	return result


func _rain(hero: DiegoPlayer, at: Vector2, delta: float) -> void:
	# La galería inferior es una elección de verdad: al salir por la
	# otra orilla se enclava su regreso, aunque luego se desvíe arena.
	if not _low_latched and not _low_buried and at.x > WALL_X + 57.0 and at.x < WIDTH + 35.0 and at.y >= LOW_TOP:
		_low_latched = true
		if passage == CLOSED:
			passage = OPEN_LOW
		stage.hint_requested.emit("El paso bajo queda libre para volver. La llave está en las gradas del otro lado.")
	if not _started:
		if variant == 0:
			_started = at.x >= -200.0
		else:
			var points := control_points()
			var near_plate := points[0] if absf(at.x - points[0].x) < absf(at.x - points[1].x) else points[1]
			_started = _read_plate(hero, at, near_plate, delta)
		if _started:
			_t = 0.0
	if not _started:
		return
	dune_clearance_hold = false
	if _fill < 1.0:
		# La primera duna llega primero, la siguiente la acompaña.
		# El cielo no mueve las tres gradas como si fueran un único ascensor.
		_fill = clampf((_t - SAND_TELL) / SAND_FILL, 0.0, 1.0)
		for i in _dune_parts.size():
			var order := i if variant == 0 else 2 - i
			var start := float(order) * 0.14
			var fraction := smoothstep(start, start + 0.72, _fill)
			_move_dune(i, lerpf(241.0, 0.0, fraction), hero, at, delta)
	else:
		if variant == 2 and _upper.disabled:
			_pulse_dunes(delta)
		else:
			for i in _dune_parts.size():
				_move_dune(i, 0.0, hero, at, delta)
	if dune_clearance_hold and not _clearance_hint:
		_clearance_hint = true
		stage.hint_requested.emit("La arena del dintel espera a que salgas del paso bajo. Cruza o vuelve un paso a la zona libre.")
	elif not dune_clearance_hold:
		_clearance_hint = false
	# Antes de cerrar por arena se avisa y se deja el paso realmente
	# practicable. Si hay pies/cuerpo en el vano, la cota no crece.
	var clear_vault := absf(at.x - WALL_X - 20.0) > 68.0 or at.y < LOW_TOP - 4.0
	if _low_latched and _low_depth > 0.0:
		# Si Diego alcanzó la otra orilla mientras quedaba una parte de
		# la arena, vaciar el vano en vez de cerrarlo tras sus pies.
		_low_depth = move_toward(_low_depth, 0.0, delta * (BASE - LOW_TOP) / LOW_CLOSE_SECONDS)
		_set_low_depth(_low_depth)
		_low_buried = false
	elif _fill >= 0.82 and not _low_latched and clear_vault:
		_low_depth = move_toward(_low_depth, BASE - LOW_TOP, delta * (BASE - LOW_TOP) / LOW_CLOSE_SECONDS)
		_set_low_depth(_low_depth)
		_low_buried = _low_depth >= BASE - LOW_TOP - 0.5
	if _fill >= 0.999 and passage != OPEN_HIGH and _dune_parts.all(func(dune: AnimatableBody2D): return absf(dune.position.y) <= 1.0):
		_open()


func _move_dune(index: int, wanted: float, hero: DiegoPlayer, at: Vector2, delta: float) -> void:
	var dune := _dune_parts[index]
	var ledge: Rect2 = DUNE_LEDGES[index]
	var offset := wanted
	if index == 2 and not _low_buried and absf(at.x - WALL_X - 20.0) < 90.0 and at.y >= LOW_TOP - 4.0:
		# La duna final llega hasta la jamba. Antes de dejar que eleve
		# unos pies bajo el dintel, mide la cápsula que usa Diego
		# AHORA (agachada o de pie), no un alto nominal. La arena se
		# descarga por el nicho mientras el corredor está ocupado.
		var top := ledge.position.y + dune.position.y
		var near_surface := absf(at.y - top) <= 11.0 or (top >= BASE - 5.0 and at.y >= BASE - 4.0)
		if near_surface and is_instance_valid(hero.body_collision):
			var capsule := hero.body_collision.shape as CapsuleShape2D
			if capsule != null:
				var clear_top := minf(BASE, LOW_TOP + capsule.height + 4.0)
				var safe_offset := maxf(0.0, clear_top - ledge.position.y)
				if safe_offset > offset:
					offset = safe_offset
					dune_clearance_hold = true
	# Al dejar el dintel no teletransportar la duna hasta una cota que
	# el reloj ya habría alcanzado. El cuerpo asciende a velocidad real.
	dune.position = Vector2(0, move_toward(dune.position.y, offset, delta * DUNE_SPEED))


func _pulse_dunes(delta: float) -> void:
	_pulse_elapsed += delta
	if _pulse_elapsed < 0.0:
		return
	var cycle := floori(_pulse_elapsed / PULSE_PERIOD)
	var t := fmod(_pulse_elapsed, PULSE_PERIOD)
	pulse_bank = cycle % 2
	var previous := (cycle - 1) % 2 if cycle > 0 else -1
	pulse_warning = t < PULSE_TELL
	pulse_changing = t >= PULSE_TELL and t < PULSE_TELL + PULSE_MOVE
	var travel := smoothstep(PULSE_TELL, PULSE_TELL + PULSE_MOVE, t)
	for i in 2:
		var offset := 0.0
		if i == previous:
			offset = PULSE_DROP * (1.0 - travel)
		elif i == pulse_bank:
			offset = PULSE_DROP * travel
		_dune_parts[i].position = Vector2(0, offset)
	_dune_parts[2].position = Vector2.ZERO


func _contact_weight(hero: DiegoPlayer, at: Vector2, plate: Vector2, body: PhysicsBody2D = null) -> bool:
	if not hero.is_on_floor() or not hero.crouching or not hero.controls.held(&"crouch") or absf(hero.controls.horizontal()) > 0.18 			or absf(at.x - plate.x) > 34.0 or absf(at.y - plate.y) > 8.0:
		return false
	if not is_instance_valid(body):
		return true
	for i in hero.get_slide_collision_count():
		var contact := hero.get_slide_collision(i)
		if contact.get_collider() == body and contact.get_normal().dot(Vector2.UP) > 0.60:
			return true
	return false


func _counterweights(hero: DiegoPlayer, at: Vector2, delta: float) -> void:
	var first_contact := not _first_latched and _contact_weight(hero, at, Vector2(LEVER_X, BASE))
	_plate_time = minf(WEIGHT_HOLD, _plate_time + delta) if first_contact else 0.0
	var first_active := first_contact and _plate_time >= WEIGHT_HOLD
	weight_hold_index = 0 if first_active else -1
	if not _first_latched:
		_left_charge = move_toward(_left_charge, 1.0 if first_active else 0.0, delta / (0.95 if first_active else 1.02))
	var eased := smoothstep(0.0, 1.0, _left_charge)
	_left.position = Vector2(LEFT_X, lerpf(_left_pos.y, 454.0, eased))
	if variant != 0 and not _first_latched and first_active and _left_charge >= 0.999 and absf(_left.position.y - 454.0) <= 1.0:
		_first_latched = true
		_plate_time = 0.0
		weight_hold_index = -1
		stage.hint_requested.emit("Primer torno fijado. Sube a su losa y mantén la segunda palanca.")
	var second_active := false
	if variant == 0:
		# Aprendizaje: el mismo torno mueve las dos cestas; ninguna se
		# enclava hasta que los dos apoyos están realmente a su cota.
		second_active = first_active and _left_charge > 0.43
	elif _first_latched and not _second_latched:
		var on_second := _contact_weight(hero, at, Vector2(LEFT_X + 19.0, _left.position.y), _left)
		_second_time = minf(WEIGHT_HOLD, _second_time + delta) if on_second else 0.0
		second_active = on_second and _second_time >= WEIGHT_HOLD
		if second_active:
			weight_hold_index = 1
	if not _second_latched:
		_right_charge = move_toward(_right_charge, 1.0 if second_active else 0.0, delta / (1.14 if second_active else 1.04))
	var rise := smoothstep(0.0, 1.0, _right_charge)
	var slide := smoothstep(0.24, 0.86, _right_charge) if variant == 2 else 1.0
	_right.position = Vector2(lerpf(_right_pos.x, RIGHT_X, slide), lerpf(_right_pos.y, CREST, rise))
	_started = first_active or _first_latched or _left_charge > 0.001
	_second = second_active or _second_latched or _right_charge > 0.001
	var right_ready := _right_charge >= 0.999 and absf(_right.position.y - CREST) <= 1.0 and absf(_right.position.x - RIGHT_X) <= 1.0
	if not _second_latched and second_active and right_ready:
		if variant == 0:
			if _left_charge < 0.999 or absf(_left.position.y - 454.0) > 1.0:
				return
			_first_latched = true
		_second_latched = true
		weight_hold_index = -1
		_open()


func _read_plate(hero: DiegoPlayer, at: Vector2, plate: Vector2, delta: float) -> bool:
	if not _contact_weight(hero, at, plate):
		_plate_time = 0.0
		return false
	_plate_time += delta
	if _plate_time < WEIGHT_HOLD:
		return false
	_plate_time = 0.0
	return true


func _set_low_depth(depth: float) -> void:
	var height := clampf(depth, 0.0, BASE - LOW_TOP)
	var shape := _lower.shape as RectangleShape2D
	shape.size = Vector2(40, maxf(0.10, height))
	_lower.position.y = BASE - height * 0.5
	_lower.set_deferred("disabled", height < 1.0)


func _set_high_depth(depth: float) -> void:
	var height := clampf(depth, 0.0, CREST - HIGH_TOP)
	var shape := _upper.shape as RectangleShape2D
	shape.size = Vector2(40, maxf(0.10, height))
	_upper.position.y = HIGH_TOP + height * 0.5
	_upper.set_deferred("disabled", height < 1.0)


func _open() -> void:
	if passage == OPEN_HIGH:
		return
	passage = OPEN_HIGH
	_pulse_elapsed = -1.0
	stage.hint_requested.emit("Las dunas dejan ver la galería alta; puedes volver por el paso que has elegido." if phase == 2 else "Los pesos quedan fijados. Cruza las dos losas hasta la llave.")


func _on_respawn(at: Vector2) -> void:
	_plate_time = 0.0
	_second_time = 0.0
	if at.x > global_position.x + WIDTH + 15.0:
		return
	if passage != CLOSED and absf(at.x - global_position.x - WALL_X - 20.0) < 70.0:
		return
	_started = false
	_second = false
	_low_buried = false
	_low_latched = false
	_low_depth = 0.0
	_gate_progress = 0.0
	_first_latched = false
	_second_latched = false
	weight_hold_index = -1
	_pulse_elapsed = -1.0
	pulse_warning = false
	pulse_bank = -1
	pulse_changing = false
	dune_clearance_hold = false
	_clearance_hint = false
	passage = CLOSED
	_hint = false
	_next_hint = false
	_fill = 0.0
	_t = 0.0
	_visual_clock = 0.0
	_left_charge = 0.0
	_right_charge = 0.0
	_set_high_depth(CREST - HIGH_TOP)
	if phase == 2:
		_set_low_depth(0.0)
		for dune in _dune_parts:
			_reset_piece(dune, Vector2(0, 241))
	else:
		_lower.set_deferred("disabled", false)
		_reset_piece(_left, _left_pos)
		_reset_piece(_right, _right_pos)
	queue_redraw()


func _reset_piece(body: AnimatableBody2D, at: Vector2) -> void:
	body.sync_to_physics = false
	body.position = at
	body.reset_physics_interpolation()
	body.sync_to_physics = true


func _draw_stonework() -> void:
	# Los soportes fijos y las bocas de las tolvas conservan la
	# textura original; el mismo lote de sillares se retiene.
	var masonry: Array = []
	for ledge: Rect2 in RETURN_LEDGES:
		masonry.append([ledge, Color("c49f82"), 0.31])
	for height: float in [HIGH_TOP, CREST, LOW_TOP]:
		masonry.append([Rect2(WALL_X - 10.0, height - 19, 61, 20), Color("c99e77"), 0.31])
	for y in range(4, int(HIGH_TOP) - 25, 30):
		masonry.append([Rect2(WALL_X, y, 40, 29), Color("967b75"), 0.31])
	for y in range(int(CREST), int(LOW_TOP), 28):
		masonry.append([Rect2(WALL_X, y, 40, minf(27.5, LOW_TOP - y)), Color("ad8d76"), 0.31])
	if phase == 2 and variant == 1:
		masonry.append([STONE_REFUGE, Color("c6a381"), 0.31])
	if phase == 3:
		masonry.append([Rect2(85, 548, 89, 26), Color("c6a381"), 0.31])
		for col: float in [LEFT_X, RIGHT_X]:
			for y in range(228, 582, 44):
				masonry.append([Rect2(col - 12, y, 24, 42), Color("87717c"), 0.31])
			masonry.append([Rect2(col - 51, CHIP_Y - 15, 102, 27), Color("aa877d"), 0.31])
	if phase == 3:
		# La garganta de las cestas viene del techo, no aparece de la nada.
		var ducts: Array = []
		for col: float in [LEFT_X, RIGHT_X]:
			var inlet:=col+72.0
			ducts.append([Vector2(inlet,-42),Vector2(inlet,CHIP_Y-43)])
			masonry.append([Rect2(inlet-16,-42,32,22),Color("ad9386"),0.31])
			masonry.append([Rect2(inlet-19,CHIP_Y-49,38,18),Color("a58b73"),0.31])
		V2_ART.duct_network(_landing,ducts)
	VIS.stone_batch(_landing,masonry)
	if phase == 2 and variant == 1:
		_landing.draw_line(STONE_REFUGE.position, Vector2(STONE_REFUGE.end.x, STONE_REFUGE.position.y), GOLD, 2.0, true)
	if phase == 3:
		if variant == 2:
			_landing.draw_line(_right_pos + Vector2(0, 23), Vector2(RIGHT_X, CREST + 23), Color("6c4a4b"), 7.0, true)
			_landing.draw_line(_right_pos + Vector2(0, 20), Vector2(RIGHT_X, CREST + 20), BRONZE, 2.0, true)
		for col: float in [LEFT_X, RIGHT_X]:
			ART.prop(_landing, ART.GEAR, Vector2(col, CHIP_Y), 48, Color("b4937e"))


func _draw() -> void:
	if _landing == null:
		return
	if phase == 2:
		if variant != 0:
			var points := control_points()
			VIS.plate(self, points[0], 33.0, float(_started), not _started, 0)
			VIS.plate(self, points[1], 33.0, float(_started), not _started, 0)
			_draw_diverter()
		for index in DUNE_LEDGES.size():
			var ledge: Rect2 = DUNE_LEDGES[index]
			var outlet := Vector2(246.0 + index * 91.0, 182.0 - index * 19.0)
			var crest_y := ledge.position.y + _dune_parts[index].position.y
			var flags := _sand_hopper_flags(index)
			_hopper(outlet, flags != 0, index * 0.21, minf(BASE, crest_y), bool(flags & 1))
			if crest_y > BASE - 1.0:
				continue
			_sandbank(ledge, crest_y)
			if variant == 2 and index < 2 and passage == OPEN_HIGH:
				V2_ART.dune_drain(self, ledge, crest_y, pulse_warning and index == pulse_bank,
					pulse_changing and index == pulse_bank, _visual_clock, _reduced)
		# El montón bajo es el volumen exacto que cierra el paso,
		# y crece solo cuando Diego no ocupa el vano.
		if _low_depth > 1.0:
			var bank := Rect2(WALL_X, BASE - _low_depth, 40, _low_depth)
			var poly := PackedVector2Array([bank.position, Vector2(bank.end.x, bank.position.y), bank.end, Vector2(bank.position.x, bank.end.y)])
			VIS.sand_surface(self, poly, bank, Color("ffe7bf"), Color("a86e49"))
	else:
		var points := control_points()
		VIS.plate(self, points[0], 33.0, _left_charge, not _first_latched, 1, &"hold")
		if variant != 0:
			VIS.plate(self, points[1], 33.0, _right_charge, not _second_latched and _first_latched, 2, &"hold")
		_weight(LEFT_X, _left.position.y, _left_charge, weight_hold_index == 0, 0.0, 146.0, 1.0)
		_weight(_right.position.x, _right.position.y, _right_charge, weight_hold_index >= 0, 0.45, 173.0, 22.5)
		_stone(self, Rect2(WALL_X, LOW_TOP, 40, BASE - LOW_TOP), Color("a4877d"))
	VIS.gate(self, Rect2(WALL_X, HIGH_TOP, 40, CREST - HIGH_TOP), smoothstep(0.0, 1.0, _gate_progress),
		0 if phase == 2 else 2, passage == OPEN_HIGH)


func _draw_diverter() -> void:
	# Distribuidor encajado en el muro: el conducto vertical viene
	# de arriba y el ramal alcanza la boca de cada tolva REAL.
	# La corredera no cambia el reloj, peso ni mecanismo de arena.
	var hub:=Vector2(134,181)
	var manifold_start:=Vector2(246,142)
	var manifold_end:=Vector2(428,104)
	var segments:Array=[
		[Vector2(110,-42),Vector2(110,145)],
		[Vector2(110,145),hub],
		[hub,manifold_start],[manifold_start,manifold_end],
	]
	for i in 3:
		var x:=246.0+91.0*i
		segments.append([Vector2(x,142.0-19.0*i),Vector2(x,168.0-19.0*i)])
	V2_ART.duct_network(self,segments)
	_stone(self,Rect2(96,-42,28,21),Color("ad9386"))
	ART.prop(self,ART.GEAR,hub,40,Color("e5c4a0") if _started else Color("b09a87"))
	if _started and passage==CLOSED:
		# Grano dentro del conducto, no un rayo que parece óptica.
		var grain:=hub.lerp(manifold_start,fposmod(_visual_clock*2.7,1.0))
		draw_line(grain-Vector2(3,0),grain+Vector2(3,0),Color("e9cba5"),1.8,true)


func _sandbank(ledge: Rect2, y: float) -> void:
	var depth := BASE-y
	var a:=Vector2(ledge.position.x,y)
	var b:=Vector2(ledge.end.x,y)
	var left_foot:=a+Vector2(-depth*0.38,depth)
	var right_foot:=b+Vector2(depth*0.24,depth)
	# Exactamente la repisa horizontal de la colisión, con flancos
	# granulares y empinados SOLO de representación, sin laderas
	# falsas por las que se pueda caminar. Dentro del perfil previo.
	var mound:=PackedVector2Array([a,b])
	for i in [1,2,3,4]:
		var ratio:=float(i)/5.0
		var point:=b.lerp(right_foot,ratio)
		point.x-=minf(depth*0.044,float([2,5,3,6][i-1]))
		mound.append(point)
	mound.append(right_foot)
	mound.append(left_foot)
	for i in [4,3,2,1]:
		var ratio:=float(i)/5.0
		var point:=a.lerp(left_foot,ratio)
		point.x+=minf(depth*0.049,float([4,2,6,3][i-1]))
		mound.append(point)
	var frame:=Rect2(Vector2(left_foot.x,y),Vector2(right_foot.x-left_foot.x,depth))
	VIS.sand_surface(self,mound,frame,Color("ffe8c8"),Color("ad7952"))
	# La cresta REAL es el único borde continuo de apoyo; ondulaciones
	# de viento cortas, rotas y estáticas quedan dentro del material.
	draw_line(a,b,Color("edca8d"),2.0,true)
	if depth<11.0:
		return
	var points:=PackedVector2Array()
	var colors:=PackedColorArray()
	var tris:=PackedInt32Array()
	for wind in 5:
		var ratio:=0.12+float(wind)*0.18
		var center:=a.lerp(b,ratio)+Vector2(0,5.5+float(wind%3)*1.8)
		var length:=float([13,19,10,16,12][wind])
		var line:=PackedVector2Array([center+Vector2(-length*0.5,1.1),center+Vector2(-length*0.18,-0.6),
			center+Vector2(length*0.17,-1.2),center+Vector2(length*0.5,0.8)])
		VIS._stroke(points,colors,tris,line,1.15,Color("f7d8aa75"))
		var shade:=PackedVector2Array([line[0]+Vector2(0,2.2),line[1]+Vector2(0,2.0),
			line[2]+Vector2(0,1.5)])
		VIS._stroke(points,colors,tris,shade,1.05,Color("aa694969"))
	if not tris.is_empty():
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),tris,points,colors)


func _hopper(at: Vector2, live: bool, seed: float, bottom: float, warning := false) -> void:
	var cap := Rect2(at - Vector2(24, 14), Vector2(48, 21))
	_stone(self, cap, BRONZE)
	draw_line(at + Vector2(-18, 8), at + Vector2(18, 8), BRONZE.darkened(0.45), 5, true)
	if not live:
		return
	var height := maxf(10.0, bottom - at.y)
	var count := 12 if warning else 30
	var points:=PackedVector2Array()
	var colors:=PackedColorArray()
	var tris:=PackedInt32Array()
	# Volumen tenue bajo la boca, como polvo granular y NO un haz.
	# El aviso únicamente deja caer las primeras motas, aun en gris.
	if not warning and height > 20.0:
		var head:=at+Vector2(0,10)
		var foot:=at+Vector2(0,height)
		for side:float in [-1.0,1.0]:
			VIS._quad(points,colors,tris,PackedVector2Array([head,head+Vector2(side*8,0),foot+Vector2(side*24,0),foot]),
				PackedColorArray([Color("dab18130"),Color("c49b7500"),Color("c49b7500"),Color("cba17a18")]))
	for i in count:
		var salt := fposmod((i * 43.0 + seed * 31.0) / 87.0, 1.0)
		var u := fposmod(_visual_clock * (0.66 + salt * 0.4) + float(i) / float(count), 1.0)
		if warning:
			u *= 0.32
		var x := at.x + sin(i * 3.79 + _visual_clock * (0.79 + salt)) * lerpf(8.0, 22.0, u)
		var y := at.y + 10.0 + (height - 10.0) * u * u
		var end_y := minf(at.y + height, y + 3.0 + 5.0 * u)
		if end_y <= y + 0.05:
			continue
		VIS._stroke(points,colors,tris,PackedVector2Array([Vector2(x,y),Vector2(x+0.8,end_y)]),1.6,
			Color(SAND,0.42+salt*0.35))
	if not tris.is_empty():
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),tris,points,colors)
	ART.rivet(self, at - Vector2(0, 5), 4, GOLD)


func _weight(x: float, deck_y: float, charge: float, live: bool, seed: float, width: float, offset: float) -> void:
	var bucket_x := x + 72.0
	var bucket_y := lerpf(322.0, 501.0, smoothstep(0.0, 1.0, charge))
	var deck := Rect2(x + offset - width / 2.0, deck_y, width, 26.0)
	var knot:=Vector2(deck.get_center().x,deck_y-19)
	var lip := Vector2(bucket_x, bucket_y - 7)
	var rope := PackedVector2Array([knot,Vector2(x,CHIP_Y+4),
		Vector2(bucket_x,CHIP_Y+4),lip-Vector2(0,17)])
	VIS._rope(self,rope,3.8)
	for side:float in [-1.0,1.0]:
		VIS._rope(self,PackedVector2Array([knot,Vector2(deck.get_center().x+side*minf(44.0,width*0.34),deck_y+3)]),2.6)
	ART.prop(self, ART.PULLEY, Vector2(x, CHIP_Y + 4), 51)
	ART.prop(self, ART.WINCH, Vector2(bucket_x, CHIP_Y + 4), 36)
	_stone(self, deck, Color("bd9676"))
	draw_line(deck.position, Vector2(deck.end.x, deck_y), Color("ebc8a9"), 2.3, true)
	var band := Rect2(deck.position + Vector2(4, 16), Vector2(deck.size.x - 8, 6))
	ART.slab(self, band, ART.BRONZE, Color("c08c69"))
	for joint in [0.20, 0.80]:
		ART.rivet(self, band.position + Vector2(band.size.x * joint, 2.0), 3.5, Color("765b61"))
	for side:float in [-1.0,1.0]:
		VIS._rope(self,PackedVector2Array([lip-Vector2(0,17),lip+Vector2(side*16,2)]),2.3)
	ART.prop(self, ART.BASKET, lip + Vector2(1, 16), 56)
	if charge > 0.015:
		# Tras enclavarse la losa sigue habiendo arena dentro de la
		# cesta: no desaparece simplemente porque acabe el derrame.
		var rim:=lip+Vector2(0,4)
		var fill:=lerpf(1.0,7.0,charge)
		var pile:=PackedVector2Array([rim+Vector2(-13,0),rim+Vector2(-8,-fill*0.64),
			rim+Vector2(0,-fill),rim+Vector2(9,-fill*0.56),rim+Vector2(14,0),rim+Vector2(0,3)])
		VIS.sand_surface(self,pile,VIS._bounds(pile),Color("efd2a1"),Color("b38d65"),false)
	_hopper(Vector2(bucket_x, CHIP_Y - 29), live, seed, bucket_y - 8.0)


func _lever(at: Vector2, used: bool) -> void:
	ART.lever(self, at, 0.51 if used else -0.51, 58, Color("cead8d") if used else Color.WHITE)


func _stone(canvas: Node2D, rect: Rect2, tint: Color) -> void:
	if rect.size.y <= 1.0:
		return
	var a := rect.position
	var b := rect.end
	var chip := minf(5.0, rect.size.y * 0.35)
	var polygon := PackedVector2Array([a + Vector2(chip, 0), Vector2(b.x - chip, a.y),
		Vector2(b.x, a.y + chip), b - Vector2(0, chip), b - Vector2(chip, 0),
		Vector2(a.x + chip, b.y), Vector2(a.x, b.y - chip), a + Vector2(0, chip)])
	STONE.sandstone(canvas, polygon, rect, 0.31, tint.lightened(0.28), tint.darkened(0.31))
