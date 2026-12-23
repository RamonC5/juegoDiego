extends Node2D
## Dos cámaras singulares en mitad de las aventuras de Ruinas. Los
## espejos reflejan con su ángulo real; arena y piedra cortan los rayos.
## La puerta solo asciende. Tras enclavarse, la vuelta queda siempre libre.

const OPTICS := preload("res://game/features/levels/biomes/solar_optics.gd")
const VIS := preload("res://game/features/levels/biomes/solar_ruins_art.gd")
const V2_ART := preload("res://game/features/levels/biomes/solar_ruins_v2_art.gd")
const STONE := preload("res://game/features/levels/biomes/campaign_stone_edges.gd")
const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const WIDTH := 870.0
const BASE := 600.0
const WALL_X := 510.0
const HIGH_TOP := 211.0
const CREST := 378.0
const LOW_TOP := 519.0
const CLOSED := 0
const OPEN_HIGH := 1
const HOLD := 0.26
const TURN_SPEED := 2.8
const LIGHT_HOLD := 1.35
const LOCK_HOLD := 0.48
const OPEN_SECONDS := 0.52
const SAND_CYCLE := 5.85
const SAND_WARNING := 1.4
const SAND_FALL := 1.25
const SAND_WIDTH := 72.0
const LIGHT_BOUNDS := Rect2(0, 80, 540, 520)
const SAND_SOURCE := Vector2(280, 110)
const SELECTOR := Vector2(280, 215)
const SAND_MIRRORS := [Vector2(170, 325), Vector2(410, 325)]
const SAND_RECEIVER := Vector2(487, 260)
const NICHE := Rect2(26, 502, 125, 24)
const WEIGHT_SOURCE_LOW := Vector2(56, 310)
const WEIGHT_SOURCE_HIGH := Vector2(230, 170)
const WEIGHT_MIRROR_LOW := Vector2(145, 518)
const WEIGHT_HIGH_X := 350.0
const LIFT_FLOOR := 535.0
const LENS_RISE := 53.0
const LIFT_SECONDS := 1.55
const LOWER_SECONDS := 1.15
const WEIGHT_RECEIVERS := [Vector2(487, 512), Vector2(487, 274)]
const SAND_LEDGES := [
	Rect2(126, 535, 183, 26),
	Rect2(221, 454, 183, 26),
	Rect2(331, CREST, 181, 26),
]
const WEIGHT_LEDGES := [
	Rect2(120, 548, 100, 26),
	Rect2(221, 454, 159, 26),
	Rect2(424, CREST, 88, 26),
]
const RETURN_LEDGES := [
	Rect2(545, CREST, 135, 32),
	Rect2(641, 452, 137, 30),
	Rect2(740, 526, 130, 30),
]
const LIFT_DECK := Rect2(-73, 0, 146, 26)
# Las dos bandejas conservan su cota de apoyo en vacío; la primera
# empieza justo al final del nicho, sin dos superficies coplanares.
const TRAY_BASES := [Rect2(151, 535, 158, 26), Rect2(221, 454, 183, 26)]
const TRAY_RISES := [32.0, 34.0]
const COUNTER_X := 455.0
const COUNTER_TOP := 415.0
const COUNTER_BOTTOM := 478.0
const COUNTER_DECK := Rect2(-30, 0, 60, 18)
const PREVIEW_X := 57.0
const PREVIEW_Y := 7.0

var stage: ForestStage
var phase: int
var variant: int
var holds_key := true
var passage := CLOSED
var _rock: StaticBody2D
var _upper: CollisionShape2D
var _lower: CollisionShape2D
var _lift: AnimatableBody2D
var _counterweight: AnimatableBody2D
var _sand_trays: Array[AnimatableBody2D] = []
var _furniture: Node2D
var _opening := 0.0
var _hint := false
var _press := 0.0
var _control := -1
var _press_latched := false
var _redraw_clock := 0.0
var _draw_state := -1
var _clock := 0.0
var _reduced := false
var _light_hold := 0.0
var _lock_hold := 0.0

# Lecturas de QA/cámara; ni las pruebas ni la presentación escriben ellas.
var selected_route := -1
var sand_cover := PackedFloat32Array([1.0, 0.0])
var next_spill := 1
var warning_remaining := 0.0
var falling := false
var sand_elapsed := 0.0
var sand_started := false
var niche_rect := NICHE
var _selector_angle := 0.0
var receiver_lit := false
var receiver_hits: Array[bool] = [false, false]
var beam_paths: Array[Dictionary] = []
var lower_orientation := 0
var upper_orientation := 0
var _lower_angle := 0.0
var _upper_angle := 0.0
var lift_fraction := 0.0
var locked := false
var weight_held := false
# Anticipación de un giro que todavía no se ha accionado. Su traza
# es puramente de lectura, jamás entra en el cómputo de los receptores.
var preview_control := -1
var preview_route := -1
var preview_mirror := -1
var preview_normal := 0.0
var preview_clear := false
var _upper_alignment_preview := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	process_physics_priority = -11
	z_index = -1
	_rock = StaticBody2D.new()
	_rock.collision_layer = 1
	_rock.collision_mask = 0
	add_child(_rock)
	_block(_rock, Rect2(WALL_X, -780, 40, HIGH_TOP + 780))
	_block(_rock, Rect2(WALL_X, CREST, 40, LOW_TOP - CREST))
	_upper = _block(_rock, Rect2(WALL_X, HIGH_TOP, 40, CREST - HIGH_TOP))
	_lower = _block(_rock, Rect2(WALL_X, LOW_TOP, 40, BASE - LOW_TOP))
	for ledge: Rect2 in RETURN_LEDGES:
		_block(_rock, ledge, true)
	if phase == 2:
		_block(_rock, SAND_LEDGES[2], true)
		_block(_rock, NICHE, true)
		for index in TRAY_BASES.size():
			var base: Rect2 = TRAY_BASES[index]
			var support := _moving_deck(Vector2(base.get_center().x, base.position.y - float(TRAY_RISES[index]) * sand_cover[index]),
				Rect2(-base.size.x * 0.5, 0.0, base.size.x, base.size.y))
			_sand_trays.append(support)
		_selector_angle = _selector_angle_for(-1)
	else:
		for ledge: Rect2 in WEIGHT_LEDGES:
			_block(_rock, ledge, true)
		_lift = _moving_deck(Vector2(WEIGHT_HIGH_X, LIFT_FLOOR), LIFT_DECK)
		# Torno reductor: carrera invertida de 63px. El apoyo no cruza
		# la repisa superior y deja libre la cápsula en el pedal.
		_counterweight = _moving_deck(Vector2(COUNTER_X, COUNTER_TOP), COUNTER_DECK)
		_lower_angle = _weight_angle_for(0, 0)
		_upper_angle = _weight_angle_for(1, 0)
	_furniture = Node2D.new()
	_furniture.z_index = -1
	_furniture.draw.connect(_draw_stonework)
	add_child(_furniture)
	stage.biome_respawned.connect(_on_respawn)
	queue_redraw()


func _block(body: PhysicsBody2D, rect: Rect2, step := false) -> CollisionShape2D:
	var piece := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	piece.shape = shape
	piece.position = rect.get_center()
	piece.one_way_collision = step
	piece.one_way_collision_margin = 8.0
	body.add_child(piece)
	return piece


func _moving_deck(at: Vector2, deck: Rect2) -> AnimatableBody2D:
	var body := AnimatableBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = at
	add_child(body)
	_block(body, deck, true)
	return body


func _reset_deck(body: AnimatableBody2D, at: Vector2) -> void:
	body.sync_to_physics = false
	body.position = at
	body.reset_physics_interpolation()
	body.sync_to_physics = true


func sand_tray_rect(index: int) -> Rect2:
	var base: Rect2 = TRAY_BASES[index]
	return Rect2(Vector2(base.position.x, _sand_trays[index].position.y), base.size)


func counterweight_rect() -> Rect2:
	return Rect2(_counterweight.position + COUNTER_DECK.position, COUNTER_DECK.size) if is_instance_valid(_counterweight) else Rect2()


func support_targets() -> Array[Vector2]:
	var points: Array[Vector2] = []
	if phase == 2:
		points.append(Vector2(NICHE.get_center().x, NICHE.position.y))
		for tray in _sand_trays:
			points.append(tray.position)
		points.append(Vector2(SAND_LEDGES[2].get_center().x, CREST))
	else:
		for ledge: Rect2 in WEIGHT_LEDGES:
			points.append(Vector2(ledge.get_center().x, ledge.position.y))
		if is_instance_valid(_lift):
			points.append(_lift.position)
		if is_instance_valid(_counterweight):
			points.append(_counterweight.position)
	if passage != CLOSED:
		for ledge: Rect2 in RETURN_LEDGES:
			points.append(Vector2(ledge.get_center().x, ledge.position.y))
	return points


func upper_alignment_preview() -> bool:
	return _upper_alignment_preview


func control_points() -> Array[Vector2]:
	if phase == 2:
		# La repisa de observación y el selector en suelo actúan sobre la
		# misma montura. El mando de retorno reforzará el descubrimiento.
		return [Vector2(103, NICHE.position.y), Vector2(295, BASE), Vector2(607, CREST)]
	return [Vector2(90, BASE), Vector2(245, BASE), Vector2(465, BASE)]


func mirror_positions() -> Array[Vector2]:
	if phase == 2:
		return [SELECTOR, SAND_MIRRORS[0], SAND_MIRRORS[1]]
	var up := Vector2(WEIGHT_HIGH_X, LIFT_FLOOR - LENS_RISE) if not is_instance_valid(_lift) else _lift.position - Vector2(0, LENS_RISE)
	return [WEIGHT_MIRROR_LOW, up]


func receiver_positions() -> Array[Vector2]:
	if phase == 2:
		return [SAND_RECEIVER]
	return [WEIGHT_RECEIVERS[0], WEIGHT_RECEIVERS[1]]


func camera_preview_points() -> Array[Vector2]:
	var points: Array[Vector2]
	if phase == 2:
		points = [SAND_SOURCE, SELECTOR, SAND_MIRRORS[0], SAND_MIRRORS[1],
			SAND_RECEIVER, NICHE.get_center(), Vector2(295, BASE), _sand_outlet(0), _sand_outlet(1)]
	else:
		points = [WEIGHT_SOURCE_LOW, WEIGHT_SOURCE_HIGH, WEIGHT_MIRROR_LOW,
			mirror_positions()[1], WEIGHT_RECEIVERS[0], WEIGHT_RECEIVERS[1], control_points()[2]]
	points.append_array(support_targets())
	return points


func orientation(index: int) -> int:
	return lower_orientation if index == 0 else upper_orientation


func required_orientation(index: int) -> int:
	return 1 if index == 0 else 2


func _selector_angle_for(route: int) -> float:
	var normal := OPTICS.normal_angle(SAND_SOURCE, SELECTOR, SELECTOR + Vector2(0, 360)) if route < 0 else OPTICS.normal_angle(SAND_SOURCE, SELECTOR, SAND_MIRRORS[route])
	# Un plano con normal n y -n refleja igual. Elige la cara más
	# cercana para que cambiar de reflector no haga girar casi 180º.
	return fposmod(normal + PI * 0.5, PI) - PI * 0.5


func _weight_angle_for(index: int, state: int) -> float:
	var source := WEIGHT_SOURCE_LOW if index == 0 else WEIGHT_SOURCE_HIGH
	var mirror := WEIGHT_MIRROR_LOW if index == 0 else Vector2(WEIGHT_HIGH_X, CREST - LENS_RISE)
	var receiver: Vector2 = WEIGHT_RECEIVERS[index]
	var correct := OPTICS.normal_angle(source, mirror, receiver)
	var offsets := [-0.38, 0.0, 0.38] if index == 0 else [-0.38, 0.38, 0.0]
	return correct + offsets[state]


func _sand_outlet(index: int) -> Vector2:
	return Vector2(SAND_MIRRORS[index].x, 110.0)


func _sand_impact(index: int) -> Vector2:
	return SAND_MIRRORS[index] + Vector2(0, 27.0)


func _sand_poly(index: int) -> PackedVector2Array:
	return VIS.sand_mound(_sand_impact(index), SAND_WIDTH, sand_cover[index])


func is_blocked(index: int) -> bool:
	# La prueba de visibilidad usa la forma del mismo montón que se
	# dibuja, no la fase de un temporizador como sustituto del rayo.
	var poly := _sand_poly(index)
	return poly.size() >= 3 and Geometry2D.is_point_in_polygon(SAND_MIRRORS[index], poly)


func _physics_process(delta: float) -> void:
	var hero := stage.player
	if not is_instance_valid(hero) or hero.dead or stage.completed:
		return
	var at := to_local(hero.global_position)
	if at.x < -990.0 or at.x > WIDTH + 500.0:
		return
	if not _hint and at.x >= -180.0 and at.x <= 151.0:
		_hint = true
		if phase == 2:
			stage.hint_requested.emit("La arena tapa por turnos los reflectores. Desde el nicho mira la sombra; agáchate y suelta para enviar el haz por el lado libre.")
		else:
			stage.hint_requested.emit("Primero gira los dos espejos con sus pedales. Luego mantén agachado el contrapeso hasta fijar los dos haces a distinta altura.")
	var host := stage.get_parent()
	_reduced = hero.reduced_actor_motion or (is_instance_valid(host) and "settings" in host and is_instance_valid(host.settings) and host.settings.menu_reduced_motion)
	var animate_ornament := not _reduced and OPTICS.room_ornament_visible(self)
	if animate_ornament:
		_clock = fmod(_clock + delta, 120.0)
	_read_controls(hero, at, delta)
	preview_control = _near_control(hero, at)
	preview_route = -1
	preview_mirror = -1
	preview_clear = false
	if phase == 2:
		_update_sand(at, delta)
		_move_sand_trays()
		_selector_angle = move_toward(_selector_angle, _selector_angle_for(selected_route), delta * TURN_SPEED)
		_read_sand_beams()
		if passage == CLOSED:
			if receiver_lit and absf(_selector_angle - _selector_angle_for(selected_route)) < 0.01:
				_light_hold = minf(LIGHT_HOLD, _light_hold + delta)
				if _light_hold >= LIGHT_HOLD:
					_open()
			else:
				_light_hold = 0.0
	else:
		_update_lift(hero, at, delta)
		_lower_angle = move_toward(_lower_angle, _weight_angle_for(0, lower_orientation), delta * TURN_SPEED)
		_upper_angle = move_toward(_upper_angle, _weight_angle_for(1, upper_orientation), delta * TURN_SPEED)
		_read_weight_beams()
		if not locked:
			# Dos fuentes independientes deben acertar físicamente a la vez,
			# incluida la cota REAL de la losa (sin adelantar al servidor).
			var at_top := absf(_lift.position.y - CREST) <= 1.0 and absf(_counterweight.position.y - COUNTER_BOTTOM) <= 1.0 and lift_fraction >= 0.999
			var steady := absf(_lower_angle - _weight_angle_for(0, lower_orientation)) < 0.01 and absf(_upper_angle - _weight_angle_for(1, upper_orientation)) < 0.01
			if weight_held and at_top and steady and receiver_hits[0] and receiver_hits[1]:
				_lock_hold = minf(LOCK_HOLD, _lock_hold + delta)
				if _lock_hold >= LOCK_HOLD:
					locked = true
					_open()
			else:
				_lock_hold = 0.0
	if passage != CLOSED and _opening < 1.0:
		_opening = minf(1.0, _opening + delta / OPEN_SECONDS)
		_set_door_depth((CREST - HIGH_TOP) * (1.0 - smoothstep(0.0, 1.0, _opening)))
	_redraw_clock -= delta
	# Retén las motas en modo reducido y fuera del encuadre. El hash
	# sigue los apoyos, haz, aviso, presión y puertas aunque Diego
	# no vea la cámara; no se congela ninguna etapa física.
	var support_heights: Array[int] = []
	for point in support_targets():
		support_heights.append(roundi(point.y * 2.0))
	var state := hash([int(_selector_angle * 40), int(_lower_angle * 40),
		int(_upper_angle * 40), int(lift_fraction * 100), int(_opening * 100),
		int(sand_cover[0] * 100), int(sand_cover[1] * 100), next_spill,
		warning_remaining > 0.0, falling, int(_press * 25.0), _control,
		int(_light_hold * 20.0), int(_lock_hold * 20.0), locked, receiver_hits,
		preview_control, preview_route, preview_mirror, preview_clear, _upper_alignment_preview, support_heights,
		OPTICS.presentation_signature(beam_paths), animate_ornament, _reduced])
	if state != _draw_state or (animate_ornament and _redraw_clock <= 0.0):
		_draw_state = state
		_redraw_clock = 0.055
		queue_redraw()


func _on_control(hero: DiegoPlayer, at: Vector2, point: Vector2) -> bool:
	return hero.is_on_floor() and hero.crouching and hero.controls.held(&"crouch") and absf(hero.controls.horizontal()) < 0.22 and absf(at.x - point.x) <= 33.0 and absf(at.y - point.y) <= 5.5


func _near_control(hero: DiegoPlayer, at: Vector2) -> int:
	if (phase == 3 and locked) or not hero.is_on_floor() or absf(hero.controls.horizontal()) > 0.40:
		return -1
	var points := control_points()
	var closest := -1
	var distance := PREVIEW_X + 1.0
	for i in points.size():
		if phase == 3 and i == 2:
			continue
		if phase == 2 and i == 2 and passage == CLOSED:
			continue
		var point := points[i]
		var dx := absf(at.x - point.x)
		if absf(at.y - point.y) <= PREVIEW_Y and dx <= PREVIEW_X and dx < distance:
			distance = dx
			closest = i
	return closest


func _read_controls(hero: DiegoPlayer, at: Vector2, delta: float) -> void:
	if not hero.controls.held(&"crouch"):
		_press_latched = false
		_control = -1
		_press = 0.0
		return
	if _press_latched or (phase == 3 and locked):
		return
	var points := control_points()
	var active := -1
	for i in points.size():
		if phase == 3 and i == 2:
			continue
		if phase == 2 and i == 2 and passage == CLOSED:
			continue
		if _on_control(hero, at, points[i]):
			active = i
			break
	if _control != active:
		_control = active
		_press = 0.0
	if active < 0:
		_press = 0.0
		return
	_press += delta
	if _press < HOLD:
		return
	_press = 0.0
	_press_latched = true
	if phase == 2:
		selected_route = (selected_route + 1) % 2
	elif active == 0:
		lower_orientation = (lower_orientation + 1) % 3
	else:
		upper_orientation = (upper_orientation + 1) % 3


func _update_sand(at: Vector2, delta: float) -> void:
	if not sand_started:
		sand_started = at.x >= -300.0
		if not sand_started:
			return
	var time := fmod(sand_elapsed, SAND_CYCLE)
	var old := floori(sand_elapsed / SAND_CYCLE) % 2
	next_spill = 1 - old
	var begin := SAND_CYCLE - SAND_FALL
	warning_remaining = begin - time if time >= begin - SAND_WARNING and time < begin else 0.0
	falling = time >= begin
	var progress := clampf((time - begin) / SAND_FALL, 0.0, 1.0)
	sand_cover[old] = 1.0 - smoothstep(0.22, 1.0, progress)
	sand_cover[next_spill] = smoothstep(0.0, 0.82, progress)
	sand_elapsed += delta


func _move_sand_trays() -> void:
	for i in _sand_trays.size():
		var base: Rect2 = TRAY_BASES[i]
		# La cota del montón cambia con la MISMA arena que tapa los
		# reflectores. Los cuerpos son animables y transportan el pie real.
		_sand_trays[i].position = Vector2(base.get_center().x, base.position.y - float(TRAY_RISES[i]) * sand_cover[i])


func _read_sand_beams() -> void:
	var blockers: Array[PackedVector2Array] = [_sand_poly(0), _sand_poly(1)]
	var incoming := OPTICS.aim(self, SAND_SOURCE, SELECTOR, blockers)
	beam_paths = [incoming]
	receiver_lit = false
	receiver_hits = [false, false]
	if int(incoming.hit) != 0:
		return
	var incident := (SELECTOR - SAND_SOURCE).normalized()
	var outgoing := OPTICS.trace(self, SELECTOR, OPTICS.reflected(incident, _selector_angle),
		PackedVector2Array(SAND_MIRRORS), blockers, 480.0, OPTICS.RECEIVER_RADIUS, LIGHT_BOUNDS)
	beam_paths.append(outgoing)
	# Si la cara del reflector está cubierta no hay reflejo aunque un
	# borde parcial de su montura siga asomando por la arena.
	var hit := int(outgoing.hit)
	if hit >= 0 and not is_blocked(hit):
		var mirror: Vector2 = outgoing.to
		var normal := OPTICS.normal_angle(SELECTOR, SAND_MIRRORS[hit], SAND_RECEIVER)
		var reflected_ray := OPTICS.trace(self, mirror, OPTICS.reflected((mirror - SELECTOR).normalized(), normal),
			PackedVector2Array([SAND_RECEIVER]), blockers, 430.0, OPTICS.RECEIVER_RADIUS, LIGHT_BOUNDS)
		beam_paths.append(reflected_ray)
		receiver_lit = int(reflected_ray.hit) == 0
		receiver_hits[hit] = receiver_lit
	var turning := selected_route >= 0 and absf(_selector_angle - _selector_angle_for(selected_route)) > 0.01
	# El siguiente detente se ve ANTES de pulsar, inclusive cuando la
	# arena de la rama prevista le corta la luz. Mantener pulsado tras
	# girar no anuncia otro giro hasta soltar.
	if turning or (preview_control >= 0 and not _press_latched and (not receiver_lit or _press > 0.0 or passage != CLOSED)):
		preview_route = selected_route if turning else (selected_route + 1) % 2
		preview_normal = _selector_angle_for(preview_route)
		var anticipated := OPTICS.trace(self, SELECTOR, OPTICS.reflected(incident, preview_normal),
			PackedVector2Array(SAND_MIRRORS), blockers, 480.0, OPTICS.RECEIVER_RADIUS, LIGHT_BOUNDS)
		beam_paths.append(OPTICS.preview(anticipated))
		var next_hit := int(anticipated.hit)
		if next_hit >= 0 and not is_blocked(next_hit):
			var next_mirror: Vector2 = anticipated.to
			var reflected_ray := OPTICS.trace(self, next_mirror,
				OPTICS.reflected((next_mirror - SELECTOR).normalized(), OPTICS.normal_angle(SELECTOR, SAND_MIRRORS[next_hit], SAND_RECEIVER)),
				PackedVector2Array([SAND_RECEIVER]), blockers, 430.0, OPTICS.RECEIVER_RADIUS, LIGHT_BOUNDS)
			beam_paths.append(OPTICS.preview(reflected_ray))
			preview_clear = int(reflected_ray.hit) == 0


func _update_lift(hero: DiegoPlayer, at: Vector2, delta: float) -> void:
	weight_held = not locked and _on_control(hero, at, control_points()[2])
	if locked:
		return
	var goal := 1.0 if weight_held else 0.0
	lift_fraction = move_toward(lift_fraction, goal, delta / (LIFT_SECONDS if weight_held else LOWER_SECONDS))
	# Cambio monotónico y reversible de cota en la misma losa sólida.
	# La palanca queda fuera de su proyección, el soporte es unilateral.
	var ease_value := smoothstep(0.0, 1.0, lift_fraction)
	var y := lerpf(LIFT_FLOOR, CREST, ease_value)
	_lift.position = Vector2(WEIGHT_HIGH_X, y)
	_counterweight.position = Vector2(COUNTER_X, lerpf(COUNTER_TOP, COUNTER_BOTTOM, ease_value))


func _read_weight_beams() -> void:
	beam_paths.clear()
	receiver_hits = [false, false]
	var positions := mirror_positions()
	var no_sand: Array[PackedVector2Array] = []
	for i in 2:
		var source := WEIGHT_SOURCE_LOW if i == 0 else WEIGHT_SOURCE_HIGH
		var mirror := positions[i]
		var mirror_angle := _lower_angle if i == 0 else _upper_angle
		var incoming := OPTICS.aim(self, source, mirror, no_sand)
		beam_paths.append(incoming)
		if int(incoming.hit) != 0:
			continue
		var incident := (mirror - source).normalized()
		var outgoing := OPTICS.trace(self, mirror, OPTICS.reflected(incident, mirror_angle),
			PackedVector2Array([WEIGHT_RECEIVERS[i]]), no_sand, 430.0, OPTICS.RECEIVER_RADIUS, LIGHT_BOUNDS)
		beam_paths.append(outgoing)
		receiver_hits[i] = int(outgoing.hit) == 0
		var chosen := _weight_angle_for(i, orientation(i))
		var turning := absf(mirror_angle - chosen) > 0.01
		# En el pedal bajo se anticipa la próxima orientación errada o
		# acertada antes de presionar. Si ya hay luz, no invita a deshacerla
		# hasta que Diego decida volver a presionar.
		if i == 0 and not locked and (turning or (preview_control == 0 and not _press_latched and (not receiver_hits[0] or _press > 0.0))):
			preview_route = orientation(0) if turning else (orientation(0) + 1) % 3
			preview_mirror = 0
			preview_normal = _weight_angle_for(0, preview_route)
			var anticipated := OPTICS.trace(self, mirror, OPTICS.reflected(incident, preview_normal),
				PackedVector2Array([WEIGHT_RECEIVERS[0]]), no_sand, 430.0, OPTICS.RECEIVER_RADIUS, LIGHT_BOUNDS)
			beam_paths.append(OPTICS.preview(anticipated))
			preview_clear = int(anticipated.hit) == 0
	# Diagnóstico de altura físicamente trazado: responde sobre el
	# estado actual del espejo sin revelar un índice de solución.
	var raised := Vector2(WEIGHT_HIGH_X, CREST - LENS_RISE)
	var upper_in := OPTICS.aim(self, WEIGHT_SOURCE_HIGH, raised, no_sand)
	var upper_direction := (raised - WEIGHT_SOURCE_HIGH).normalized()
	var upper_now := OPTICS.trace(self, raised, OPTICS.reflected(upper_direction, _weight_angle_for(1, upper_orientation)),
		PackedVector2Array([WEIGHT_RECEIVERS[1]]), no_sand, 430.0, OPTICS.RECEIVER_RADIUS, LIGHT_BOUNDS)
	_upper_alignment_preview = int(upper_in.hit) == 0 and int(upper_now.hit) == 0
	# No superponga dos trayectorias fantasma contradictorias: cerca
	# del segundo pedal puede previsualizar el próximo detente en la
	# cota de trabajo; lejos se conserva la guía de altura elegida.
	if not locked:
		var turning := absf(_upper_angle - _weight_angle_for(1, upper_orientation)) > 0.01
		var anticipate := preview_control == 1 and not _press_latched and (not _upper_alignment_preview or _press > 0.0)
		if turning or anticipate or lift_fraction < 0.90:
			beam_paths.append(OPTICS.preview(upper_in))
			if int(upper_in.hit) == 0:
				if anticipate:
					preview_route = (upper_orientation + 1) % 3
					preview_mirror = 1
					preview_normal = _weight_angle_for(1, preview_route)
					var upper_next := OPTICS.trace(self, raised, OPTICS.reflected(upper_direction, preview_normal),
						PackedVector2Array([WEIGHT_RECEIVERS[1]]), no_sand, 430.0, OPTICS.RECEIVER_RADIUS, LIGHT_BOUNDS)
					beam_paths.append(OPTICS.preview(upper_next))
					preview_clear = int(upper_next.hit) == 0
				else:
					beam_paths.append(OPTICS.preview(upper_now))
					if turning and preview_control == 1:
						preview_route = upper_orientation
						preview_mirror = 1
						preview_normal = _weight_angle_for(1, upper_orientation)
						preview_clear = _upper_alignment_preview
	receiver_lit = receiver_hits[0] and receiver_hits[1]


func _set_door_depth(amount: float) -> void:
	var depth := clampf(amount, 0.0, CREST - HIGH_TOP)
	var shape := _upper.shape as RectangleShape2D
	shape.size = Vector2(40, maxf(0.1, depth))
	_upper.position.y = HIGH_TOP + depth * 0.5
	_upper.set_deferred("disabled", depth < 1.0)


func _open() -> void:
	if passage != CLOSED:
		return
	passage = OPEN_HIGH
	stage.hint_requested.emit("Los dos haces quedan fijados. Salta al contrapeso descendido o sube por las losas; ambos llevan a la llave." if phase == 3 else "El reflector libre abre la galería. Pisa las bandejas de arena y aprovecha cómo cambian de altura.")


func _on_respawn(at: Vector2) -> void:
	var local := to_local(stage.to_global(at))
	if local.x > WIDTH + 15.0:
		return
	# No restaurar la hoja alrededor de los pies; un farol de usuario no
	# existe aquí, pero esta guardia cubre reapariciones de laboratorio.
	if passage != CLOSED and absf(local.x - WALL_X - 20.0) < 70.0:
		return
	_hint = false
	_control = -1
	_press = 0.0
	_press_latched = false
	_light_hold = 0.0
	_lock_hold = 0.0
	_opening = 0.0
	passage = CLOSED
	_set_door_depth(CREST - HIGH_TOP)
	receiver_lit = false
	receiver_hits = [false, false]
	beam_paths.clear()
	preview_control = -1
	preview_route = -1
	preview_mirror = -1
	preview_clear = false
	_upper_alignment_preview = false
	if phase == 2:
		selected_route = -1
		_selector_angle = _selector_angle_for(-1)
		sand_cover = PackedFloat32Array([1.0, 0.0])
		next_spill = 1
		warning_remaining = 0.0
		falling = false
		sand_elapsed = 0.0
		sand_started = false
		for i in _sand_trays.size():
			var base: Rect2 = TRAY_BASES[i]
			_reset_deck(_sand_trays[i], Vector2(base.get_center().x, base.position.y - float(TRAY_RISES[i]) * sand_cover[i]))
	else:
		locked = false
		weight_held = false
		lift_fraction = 0.0
		lower_orientation = 0
		upper_orientation = 0
		_lower_angle = _weight_angle_for(0, 0)
		_upper_angle = _weight_angle_for(1, 0)
		_reset_deck(_lift, Vector2(WEIGHT_HIGH_X, LIFT_FLOOR))
		_reset_deck(_counterweight, Vector2(COUNTER_X, COUNTER_TOP))
	queue_redraw()


func _draw_stonework() -> void:
	var canvas := _furniture
	var masonry: Array = []
	for ledge: Rect2 in RETURN_LEDGES:
		masonry.append([ledge, Color("c49f82"), 0.28])
	for ledge: Rect2 in [SAND_LEDGES[2]] if phase == 2 else WEIGHT_LEDGES:
		masonry.append([ledge, Color("d3b493"), 0.31])
	for region: Rect2 in [Rect2(WALL_X, -20.0, 40, HIGH_TOP + 20.0), Rect2(WALL_X, CREST, 40, BASE - CREST)]:
		for y in range(int(region.position.y), int(region.end.y), 36):
			masonry.append([Rect2(WALL_X, y, 40, minf(35.0, region.end.y - y)), Color("b18c77"), 0.36])
	if phase == 2:
		# La cámara conserva sus coordenadas ópticas; los conductos y
		# ménsulas son trasfondo decorativo unido al relieve, no apoyos.
		var outlets: Array[Vector2] = []
		for index in SAND_MIRRORS.size():
			outlets.append(_sand_outlet(index))
		VIS.sand_hardware(canvas, SAND_MIRRORS, SELECTOR, outlets)
		for index in SAND_MIRRORS.size():
			var p: Vector2 = SAND_MIRRORS[index]
			# Bandeja de fondo bajo cada espejo: la arena cae dentro
			# del bastidor, no crea una plataforma falsa transitable.
			masonry.append([Rect2(p + Vector2(-40, 30), Vector2(80, 14)), Color("987963"), 0.26])
	# Los mismos rectángulos/UV y bisel de cada apoyo, una sola malla.
	VIS.stone_batch(canvas, masonry)
	if phase == 2:
		VIS.niche(canvas, NICHE, variant)
		for p: Vector2 in SAND_MIRRORS:
			ART.slab(canvas, Rect2(p + Vector2(-42, 37), Vector2(84, 5)), ART.BRONZE, Color("ad805b"))
	ART.prop(canvas, ART.TORCH, Vector2(575, 190), 74, Color("e5c4a0"))


func _draw() -> void:
	if _furniture == null:
		return
	VIS.gate(self, Rect2(WALL_X, HIGH_TOP, 40, CREST - HIGH_TOP), smoothstep(0.0, 1.0, _opening), 0 if phase == 2 else 2, passage != CLOSED)
	for segment in beam_paths:
		VIS.beam(self, segment.from, segment.to, _clock, not bool(segment.preview), 0.68 if segment.kind == &"miss" else 1.0, bool(segment.preview), segment.kind == &"miss")
	var points := control_points()
	if phase == 2:
		for i in _sand_trays.size():
			var tray := sand_tray_rect(i)
			var base: Rect2 = TRAY_BASES[i]
			var cover := clampf((base.position.y - tray.position.y) / float(TRAY_RISES[i]), 0.0, 1.0)
			V2_ART.sand_tray(self, base, tray.position.y, cover, _sand_impact(i) + Vector2(0, 14),
				falling and i != next_spill and cover < 0.999 and cover > 0.001, _clock, _reduced,
				falling and i == next_spill and cover < 0.999)
		VIS.source(self, SAND_SOURCE, 0)
		VIS.mirror(self, SELECTOR, _selector_angle, 0, selected_route >= 0, 0.0, true, SELECTOR.y)
		if preview_route >= 0:
			V2_ART.next_detent(self, SELECTOR, preview_normal, preview_clear)
		for i in 2:
			VIS.mirror(self, SAND_MIRRORS[i], OPTICS.normal_angle(SELECTOR, SAND_MIRRORS[i], SAND_RECEIVER), 0,
				receiver_hits[i], 0.0, selected_route == i, SAND_MIRRORS[i].y)
			VIS.sand_spill(self, _sand_outlet(i), _sand_impact(i), SAND_WIDTH, sand_cover[i],
				warning_remaining > 0.0 and next_spill == i, _clock, _reduced, falling and next_spill == i)
		VIS.receiver(self, SAND_RECEIVER, 0, receiver_lit, _light_hold / LIGHT_HOLD)
		for i in points.size():
			if i != 2 or passage != CLOSED:
				VIS.plate(self, points[i], 33.0, _press / HOLD if _control == i else 0.0, not _press_latched, 0)
	else:
		var positions := mirror_positions()
		VIS.source(self, WEIGHT_SOURCE_LOW, 1)
		VIS.source(self, WEIGHT_SOURCE_HIGH, 2)
		var counter_deck := counterweight_rect()
		VIS.lens_lift(self, positions[1], Vector2(WEIGHT_HIGH_X, 132), Vector2(counter_deck.get_center().x, counter_deck.position.y - 14.0),
			locked, lift_fraction, 28.0)
		V2_ART.counterweight_step(self, counter_deck, Vector2(COUNTER_X, 132), locked, lift_fraction)
		VIS.stone(self, Rect2(_lift.position + LIFT_DECK.position, LIFT_DECK.size), Color("c49f82"), 0.29)
		for i in 2:
			VIS.mirror(self, positions[i], _lower_angle if i == 0 else _upper_angle, i + 1, receiver_hits[i], 0.0, not locked,
				BASE if i == 0 else _lift.position.y)
			VIS.receiver(self, WEIGHT_RECEIVERS[i], i + 1, receiver_hits[i], _lock_hold / LOCK_HOLD)
			VIS.plate(self, points[i], 33.0, _press / HOLD if _control == i else 0.0, not locked, i + 1)
		if preview_route >= 0 and preview_mirror >= 0:
			V2_ART.next_detent(self, positions[preview_mirror], preview_normal, preview_clear)
		VIS.plate(self, points[2], 33.0, lift_fraction if weight_held or locked else 0.0, not locked, 2, &"hold")
