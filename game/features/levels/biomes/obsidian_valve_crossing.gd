extends ObsidianVolcano
## Cruce imprescindible y reversible. Agacharse pone el vapor en marcha;
## dejar el mando quieto no cambia la ruta. Los apoyos retraídos no colisionan.
const CLOSED := 0
const COOL := 1
const DRIVE := 2
const PRESS_SECONDS := 0.23
const FILL_SECONDS := 0.68
const COOL_FINISH := Color("acd1ca")
const DRIVE_FINISH := Color("ffd597")
const COPPER := Color("c48c5c")
const DARK_PIPE := Color("382830")

var phase_number := 1
var chamber_index := 0
var practice := false
var forged_channel := false
var mode := CLOSED
var _pressure := 0.0
var _press := 0.0
var _held_handle := -1
var _hint_sent := false
var _visible_near := false
var _valves: Array[Vector2] = []
var _valve_modes: Array[int] = []
var _cool_pistons: Array[AnimatableBody2D] = []
var _drive_pistons: Array[AnimatableBody2D] = []
var _drive_surfaces: Array[Rect2] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	process_physics_priority = 12
	z_index = -1
	var span := right_bank - left_bank
	if practice:
		_add_valve(left_bank - 62.0, COOL)
		surfaces.append(Rect2(left_bank + 98.0, 526.0, 112.0, 19.0))
	else:
		var dual := phase_number > 1
		for side in [-1, 1]:
			var bank := left_bank if side < 0 else right_bank
			_add_valve(bank + float(side) * (157.0 if dual else 73.0), COOL)
			if dual:
				_add_valve(bank + float(side) * 65.0, DRIVE)
		var fractions := [0.18, 0.5, 0.82] if chamber_index % 2 == 0 else [0.22, 0.5, 0.78]
		if span > 1000.0:
			fractions = [0.125, 0.275, 0.425, 0.575, 0.725, 0.875]
		for i in fractions.size():
			var x: float = left_bank + span * fractions[i] - 56.0
			surfaces.append(Rect2(x, 599.0, 112.0, 19.0))
			if dual:
				var arch := 1.0 - absf(float(fractions[i]) - 0.5) * 2.0
				var upper := (572.0 - arch * 131.0) if phase_number == 3 else (582.0 - arch * 115.0)
				_drive_surfaces.append(Rect2(x, upper, 112.0, 19.0))

	_build_coils(surfaces, _cool_pistons)
	_build_coils(_drive_surfaces, _drive_pistons)
	stage.biome_respawned.connect(_on_respawn)
	queue_redraw()


func _add_valve(x: float, route_mode: int) -> void:
	_valves.append(Vector2(x, SAFE_Y))
	_valve_modes.append(route_mode)


func valve_position(route_mode: int, from_right: bool = false) -> Vector2:
	assert(not from_right or not practice)
	for i in _valves.size():
		if _valve_modes[i] == route_mode and (_valves[i].x > right_bank if from_right else _valves[i].x < left_bank):
			return _valves[i]
	return Vector2.INF


func supports_for(route_mode: int) -> Array[Rect2]:
	return _drive_surfaces if route_mode == DRIVE else surfaces


func settled() -> bool:
	return mode != CLOSED and _pressure >= 0.999


func _build_coils(decks: Array[Rect2], output: Array[AnimatableBody2D]) -> void:
	for deck in decks:
		var piston := PISTON.new()
		piston.deck_home = Vector2(deck.get_center().x, 600.0 if practice else 733.0)
		piston.travel = piston.deck_home.y - deck.position.y
		add_child(piston)
		piston.collision_layer = 0
		piston.hide()
		output.append(piston)


func _on_respawn(at: Vector2) -> void:
	_press = 0.0
	_held_handle = -1
	if right_bank >= at.x:
		mode = CLOSED
		_pressure = 0.0
		_hint_sent = false
		_update_coils()
		queue_redraw()


func _physics_process(delta: float) -> void:
	var hero := stage.player
	if not is_instance_valid(hero) or hero.dead or hero.celebrating:
		return
	var near := hero.position.x >= left_bank - 900.0 and hero.position.x <= right_bank + 900.0
	if not near:
		_press = 0.0
		_held_handle = -1
		_visible_near = false
		return
	if not _visible_near:
		_visible_near = true
		queue_redraw()
	if not _hint_sent and hero.position.x >= left_bank - 340.0 and hero.position.x <= right_bank + 340.0:
		_hint_sent = true
		if practice:
			stage.hint_requested.emit("VÁLVULA DE ENSAYO · Agáchate sobre la base de cobre. Tú pones el vapor en marcha.")
		elif _drive_surfaces.is_empty():
			stage.hint_requested.emit("TUBERÍA DE REFRIGERACIÓN · Agáchate sobre la válvula de cobre para levantar el paso bajo.")
		else:
			stage.hint_requested.emit("DOS CIRCUITOS · Agáchate en la rueda de radios para enfriar el paso bajo o en la de palanca para elevar los pistones.")
	var handle := _handle_under(hero)
	if handle != _held_handle and (_press > 0.0 or handle >= 0):
		_held_handle = handle
		_press = 0.0
		queue_redraw()
	if handle >= 0 and _valve_modes[handle] != mode:
		_press += delta
		if _press >= PRESS_SECONDS:
			mode = _valve_modes[handle]
			_pressure = 0.0
			_press = 0.0
			stage.hint_requested.emit("PASO BAJO · El refrigerante endurece las losas. El circuito queda abierto."
				if mode == COOL else "PASO ALTO · El vapor impulsa los pistones. Sube de uno a otro.")
		queue_redraw()
	if mode != CLOSED and _pressure < 1.0:
		_pressure = minf(1.0, _pressure + delta / FILL_SECONDS)
		_update_coils()
		queue_redraw()


func _handle_under(hero: DiegoPlayer) -> int:
	if not hero.is_on_floor() or not hero.crouching or absf(hero.position.y - SAFE_Y) > 5.0:
		return -1
	for i in _valves.size():
		if absf(hero.position.x - _valves[i].x) <= 38.0:
			return i
	return -1


func _update_coils() -> void:
	_drive_coils(_cool_pistons, mode == COOL)
	_drive_coils(_drive_pistons, mode == DRIVE)


func _drive_coils(deck_group: Array[AnimatableBody2D], active: bool) -> void:
	for i in deck_group.size():
		var coil = deck_group[i]
		var lag := 0.45 * float(i) / float(maxi(deck_group.size() - 1, 1))
		var progress := smoothstep(lag, 1.0, _pressure) if active else 0.0
		coil.visible = active
		coil.collision_layer = 1 if active and progress > 0.86 else 0
		coil.read_chamber(progress, progress, active)


func _draw() -> void:
	var span := right_bank - left_bank
	var line_y := 653.0 if practice else 695.0
	if forged_channel:
		# La lava visible se extiende bajo las antiguas piedras retiradas.
		draw_rect(Rect2(left_bank, 724.0, span, 460.0), Color("71312e"))
		draw_rect(Rect2(left_bank, 724.0, span, 27.0), Color("ed682f"))
		draw_line(Vector2(left_bank, 724), Vector2(right_bank, 724), Color("ffbd69"), 6.0)
	# Todo tubo pasa DEBAJO del suelo y conserva su forma cuando se corta
	# la presión; el desplazamiento del émbolo y del mando también es visible.
	if not practice:
		_pipe(PackedVector2Array([Vector2(left_bank, line_y), Vector2(right_bank, line_y)]), mode == COOL)
		if not _drive_surfaces.is_empty():
			_pipe(PackedVector2Array([Vector2(left_bank, line_y + 15.0), Vector2(right_bank, line_y + 15.0)]), mode == DRIVE)
	for i in _valves.size():
		var at := _valves[i]
		var valve_mode := _valve_modes[i]
		var coolant := valve_mode == COOL
		var active := valve_mode == mode
		var fill := clampf(_press / PRESS_SECONDS, 0.0, 1.0) if _held_handle == i else 0.0
		var lip := COOL_FINISH if coolant else DRIVE_FINISH
		var tap := Vector2(at.x, at.y - 27.0)
		var outlet := Vector2(left_bank + minf(span * 0.17, 100.0), line_y) if at.x < left_bank else Vector2(right_bank - minf(span * 0.17, 100.0), line_y)
		outlet.y += 15.0 if not coolant else 0.0
		_pipe(PackedVector2Array([tap + Vector2(0, 12), Vector2(at.x, outlet.y), outlet]), active)
		ART.slab(self, Rect2(at.x - 39.0, at.y - 7.0, 78.0, 8.0), ART.IRON, COPPER)
		draw_line(at + Vector2(-36, -7), at + Vector2(36, -7), lip.darkened(0.25), 2.2, true)
		ART.slab(self, Rect2(tap.x - 10.0, tap.y, 20.0, 23.0), ART.BRONZE, COPPER)
		draw_circle(tap, 18.0, DARK_PIPE, true, -1.0, true)
		draw_arc(tap, 15.0, 0, TAU, 30, COPPER.lightened(0.2), 3.8, true)
		var turn := 0.35 + fill * 0.7 + (0.8 if active else 0.0)
		if coolant:
			for spoke in 4:
				draw_line(tap, tap + Vector2.from_angle(turn + spoke * TAU / 4.0) * 13.0,
					lip if active else COPPER, 2.7, true)
		else:
			var lever := Vector2.from_angle(-2.2 + turn) * 23.0
			draw_line(tap, tap + lever, lip if active else COPPER, 4.8, true)
			draw_circle(tap + lever, 5.0, COPPER.lightened(0.39), true, -1.0, true)
		ART.rivet(self, tap, 4.4, lip if active else COPPER)
		if active or fill > 0.0:
			draw_arc(tap, 22.0, -PI / 2.0, -PI / 2.0 + TAU * (_pressure if active else fill),
				24, lip, 2.0, true)


func _pipe(points: PackedVector2Array, active: bool) -> void:
	draw_polyline(points, DARK_PIPE, 9.0, true)
	draw_polyline(points, COPPER.darkened(0.28), 5.0, true)
	draw_polyline(points, Color("d8a675") if active else Color("8c6255"), 2.1, true)
	if not active:
		return
	var color := COOL_FINISH if mode == COOL else DRIVE_FINISH
	for i in range(1, points.size()):
		var end := points[i - 1].lerp(points[i], _pressure)
		draw_line(points[i - 1], end, color, 2.6, true)
