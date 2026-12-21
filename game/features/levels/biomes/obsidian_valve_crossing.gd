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
const FOUNDRY := preload("res://game/features/levels/biomes/volcan_foundry_art.gd")
const COPPER := Color("c48c5c")
const DARK_PIPE := Color("382830")

var phase_number := 1
var chamber_index := 0
var practice := false
var forged_channel := false
var finale := false
# Formas escritas a ambos lados: la ruta de vuelta usa los mismos apoyos.
const COOLED_FINALE_Y := [598.0, 560.0, 521.0, 521.0, 556.0, 595.0]
const DIVERSION_FINALE_Y := [637.0, 672.0, 686.0, 689.0, 655.0, 624.0]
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
var _steam_stops: Array[int] = []
var _steam_ratios := {}
var _basalt_decks: Array[StaticBody2D] = []
var _steam_art_clock := 0.0
var bridge_route: Node2D


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	process_physics_priority = 12
	z_index = -1
	var span := right_bank - left_bank
	if finale:
		_install_bridge_finale()
		return
	if practice:
		_add_valve(left_bank - 62.0, COOL)
		surfaces.append(Rect2(left_bank + 98.0, 526.0, 112.0, 19.0))
	else:
		var dual := phase_number > 1
		for side in [-1, 1]:
			var bank := left_bank if side < 0 else right_bank
			_add_valve(bank + float(side) * _valve_offset(side, COOL, dual), COOL)
			if dual:
				_add_valve(bank + float(side) * _valve_offset(side, DRIVE, true), DRIVE)
		var fractions := [0.18, 0.5, 0.82] if chamber_index % 2 == 0 else [0.22, 0.5, 0.78]
		if span > 1000.0:
			fractions = [0.125, 0.275, 0.425, 0.575, 0.725, 0.875]
		for i in fractions.size():
			var x: float = left_bank + span * fractions[i] - 56.0
			var low_y := 633.0 + 13.0 * float(i % 2) if phase_number == 3 else 599.0
			var width := 112.0
			if finale and fractions.size() == 6:
				if phase_number == 1:
					low_y = COOLED_FINALE_Y[i]
					width = 182.0 if i in [2, 3] else 128.0
				elif phase_number == 3:
					low_y = DIVERSION_FINALE_Y[i]
					width = 153.0 if i in [2, 3] else 120.0
			surfaces.append(Rect2(x + (112.0 - width) * 0.5, low_y, width, 19.0))
			if dual:
				var arch := 1.0 - absf(float(fractions[i]) - 0.5) * 2.0
				var upper := (572.0 - arch * 131.0) if phase_number == 3 else (582.0 - arch * 115.0)
				if finale and fractions.size() == 6:
					# Final de chimeneas: ascenso, pasarela alta y descenso.
					upper = [565.0, 515.0, 447.0, 447.0, 516.0, 559.0][i] if phase_number == 2 						else [558.0, 495.0, 460.0, 430.0, 488.0, 531.0][i]
				_drive_surfaces.append(Rect2(x, upper, 112.0, 19.0))

	if not practice and phase_number == 3:
		_build_basalt_decks()
	else:
		_build_coils(surfaces, _cool_pistons)
	if not practice and ((phase_number == 2 and (finale or chamber_index % 2 == 0)) or (phase_number == 3 and finale)):
		_steam_stops.append(2 if phase_number == 3 else 1)
		if _drive_surfaces.size() >= 6 and phase_number == 2:
			_steam_stops.append(4)
		for index in _steam_stops:
			_steam_ratios[index] = 0.0
	_build_coils(_drive_surfaces, _drive_pistons, true)
	stage.biome_respawned.connect(_on_respawn)
	queue_redraw()


func _valve_offset(side: int, valve_mode: int, dual: bool) -> float:
	# El banco x6288–6608 une dos cámaras de 8-2. Cuatro peanas
	# explícitas a 80 px: el mismo arrastre no puede alcanzar dos radios
	# de 38 px. Los centros exteriores conservan 40 px de banco firme.
	if stage._authored_campaign and phase_number == 2 and (
			(side == 1 and is_equal_approx(right_bank, 6288.0))
			or (side == -1 and is_equal_approx(left_bank, 6608.0))):
		return 40.0 if valve_mode == DRIVE else 120.0
	if valve_mode == DRIVE:
		return 65.0
	return 157.0 if dual else 73.0


func _install_bridge_finale() -> void:
	# Cooling is still needed for the third crossing; the first two are real
	# mechanical crossings and no longer require a repeated valve puzzle.
	if phase_number == 3:
		_add_valve(left_bank - 100.0, COOL)
		_add_valve(right_bank + 100.0, COOL)
	var route := load("res://game/features/levels/biomes/volcan_bridge_route.gd").new() as Node2D
	route.set("stage", stage)
	route.set("crossing", self)
	route.set("phase", phase_number)
	route.set("start_x", left_bank)
	add_child(route)
	bridge_route = route
	surfaces.assign(route.call("supports"))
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


func lava_surface() -> float:
	if phase_number == 3 and mode == COOL:
		return lerpf(724.0, 890.0, smoothstep(0.0, 1.0, _pressure))
	return 724.0


func steam_indices() -> Array[int]:
	return _steam_stops.duplicate()


func steam_dock(index: int) -> Vector2:
	assert(index in _steam_stops)
	return _drive_pistons[index].get("deck_home")


func _build_basalt_decks() -> void:
	for deck in surfaces:
		var step := StaticBody2D.new()
		step.position = deck.get_center()
		step.collision_layer = 0
		step.collision_mask = 0
		var shape := CollisionShape2D.new()
		var tile := RectangleShape2D.new()
		tile.size = deck.size
		shape.shape = tile
		shape.one_way_collision = true
		shape.one_way_collision_margin = 8.0
		step.add_child(shape)
		add_child(step)
		_basalt_decks.append(step)


func _build_coils(decks: Array[Rect2], output: Array[AnimatableBody2D], driven: bool = false) -> void:
	for index in decks.size():
		var deck := decks[index]
		var piston := PISTON.new()
		var dock := 600.0 if practice else 733.0
		if driven and index in _steam_stops:
			# El andén inferior se recoge por contacto, no por el reloj.
			dock = minf(588.0, deck.position.y + 92.0)
		piston.deck_home = Vector2(deck.get_center().x, dock)
		piston.deck_width = deck.size.x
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
		for index in _steam_stops:
			_steam_ratios[index] = 0.0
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
	if not finale and not _hint_sent and hero.position.x >= left_bank - 340.0 and hero.position.x <= right_bank + 340.0:
		_hint_sent = true
		if practice:
			stage.hint_requested.emit("VÁLVULA DE ENSAYO · Agáchate sobre la base de cobre. Tú pones el vapor en marcha.")
		elif _drive_surfaces.is_empty():
			stage.hint_requested.emit("TUBERÍA DE REFRIGERACIÓN · Agáchate sobre la válvula de cobre para levantar el paso bajo.")
		elif phase_number == 3:
			stage.hint_requested.emit("DERIVACIÓN · La rueda conduce la lava al aliviadero y descubre la senda. La palanca deja la lava alta y abre el paso elevado.")
		elif not _steam_stops.is_empty():
			stage.hint_requested.emit("CHIMENEAS · Abre la palanca. Aterriza en la bandeja de vapor: tu peso activa el ascenso. Salta hacia la siguiente.")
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
			for index in _steam_stops:
				_steam_ratios[index] = 0.0
			_press = 0.0
			if phase_number == 3:
				stage.hint_requested.emit("ALIVIADERO · La lava baja y deja las rocas al descubierto."
					if mode == COOL else "RAMAL ALTO · La lava vuelve al cauce. Cruza por las cubiertas elevadas.")
			else:
				stage.hint_requested.emit("PASO BAJO · El refrigerante endurece las losas. El circuito queda abierto."
					if mode == COOL else "PASO ALTO · El vapor impulsa los pistones. Sube de uno a otro.")
		queue_redraw()
	if mode != CLOSED and _pressure < 1.0:
		_pressure = minf(1.0, _pressure + delta / FILL_SECONDS)
		_update_coils()
		queue_redraw()
	if mode == DRIVE and not _steam_stops.is_empty() and settled():
		_ride_steam(hero, delta)


func _ride_steam(hero: DiegoPlayer, delta: float) -> void:
	for index in _steam_stops:
		var coil: AnimatableBody2D = _drive_pistons[index]
		if absf(hero.position.x - coil.position.x) > 370.0:
			continue
		var standing := false
		if hero.is_on_floor():
			for i in hero.get_slide_collision_count():
				var hit := hero.get_slide_collision(i)
				if hit.get_collider() == coil and hit.get_normal().y < -0.75:
					standing = true
					break
		var old: float = _steam_ratios[index]
		# A pie mantiene la cima. Cerca, la presión cae lentamente para que
		# se pueda regresar desde la bandeja siguiente tras un salto corto.
		var target := 1.0 if standing else (old if absf(hero.position.x - coil.position.x) < 114.0 else 0.0)
		var lift := move_toward(old, target, delta * (2.05 if standing else 0.55))
		if is_equal_approx(lift, old):
			continue
		_steam_ratios[index] = lift
		coil.call("read_chamber", lift, lift, true)
	_steam_art_clock = fposmod(_steam_art_clock + delta, TAU * 8.0)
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
	_drive_coils(_drive_pistons, mode == DRIVE, true)
	for i in _basalt_decks.size():
		_basalt_decks[i].collision_layer = 1 if mode == COOL and lava_surface() > surfaces[i].position.y + 64.0 and _pressure > 0.45 else 0


func _drive_coils(deck_group: Array[AnimatableBody2D], active: bool, driven: bool = false) -> void:
	for i in deck_group.size():
		var coil = deck_group[i]
		var lag := 0.45 * float(i) / float(maxi(deck_group.size() - 1, 1))
		var progress := smoothstep(lag, 1.0, _pressure) if active else 0.0
		coil.visible = active
		coil.collision_layer = 1 if active and progress > 0.86 else 0
		var lift: float = _steam_ratios[i] if active and driven and i in _steam_stops else progress
		coil.read_chamber(progress, lift, active)


func _draw() -> void:
	if mode == DRIVE and settled():
		for index in _steam_stops:
			_draw_steam_chimney(index)
	var span := right_bank - left_bank
	var line_y := 653.0 if practice else 695.0
	if phase_number == 3 and not practice:
		_draw_diversion(span)
	# Todo tubo pasa DEBAJO del suelo y conserva su forma cuando se corta
	# la presión; el desplazamiento del émbolo y del mando también es visible.
	if not practice:
		_pipe(PackedVector2Array([Vector2(left_bank, line_y), Vector2(right_bank, line_y)]), mode == COOL, true)
		if not _drive_surfaces.is_empty():
			_pipe(PackedVector2Array([Vector2(left_bank, line_y + 15.0), Vector2(right_bank, line_y + 15.0)]), mode == DRIVE, true)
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
		var turn := 0.35 + fill * 0.7 + (0.8 if active else 0.0)
		var enamel := Color.WHITE if active or fill > 0.0 else Color("dbbdac")
		if coolant:
			draw_set_transform(tap, turn)
			ART.prop(self, ART.VALVE, Vector2.ZERO, 56, enamel)
			draw_set_transform(Vector2.ZERO)
		else:
			ART.lever(self, at, turn - 0.78, 60, enamel)
		if active or fill > 0.0:
			draw_arc(tap, 29.0, -PI / 2.0, -PI / 2.0 + TAU * (_pressure if active else fill),
				24, lip, 2.0, true)


func _draw_steam_chimney(index: int) -> void:
	var dock := steam_dock(index)
	var mast := Rect2(dock.x - 35.0, dock.y + 19.0, 70.0, 733.0 - dock.y)
	ART.slab(self, mast, ART.IRON, Color("8c7c75"))
	ART.slab(self, Rect2(dock.x - 32.0, dock.y + 19.0, 64.0, 11.0), ART.BRONZE, COPPER)
	var progress: float = _steam_ratios[index]
	for i in 5:
		var age := fposmod(_steam_art_clock * (0.86 if progress > 0.0 else 0.41) + i * 0.20 + index * 0.131, 1.0)
		var wobble := sin(age * TAU + float(i) * 2.11) * lerpf(5.0, 27.0, age)
		var puff := dock + Vector2(wobble, 11.0 - age * (82.0 + progress * 108.0))
		var diameter := Vector2(26.0 + 56.0 * age, 23.0 + 37.0 * age)
		var thickness := sin(age * PI) * (0.56 + progress * 0.38)
		ART.steam(self, puff, diameter, thickness)
		if i % 2 == 0:
			ART.steam(self, puff + Vector2(-13.0 + age * 26.0, 6), diameter * 0.63, thickness * 0.57)


func _draw_diversion(span: float) -> void:
	var surface := lava_surface()
	# El cauce y su contacto se dibujan en el campo común de lava.
	# Solo se conservan aquí las piezas de la compuerta del aliviadero.
	if mode == COOL:
		if finale:
			# El desagüe entra en la pared de salida. No hay un panel plano
			# atravesando el camino inferior ni una arista falsa para saltar.
			_draw_final_sluice(surface)
		else:
			var sluice := Rect2(left_bank + span * 0.5 - 45, 668, 90, surface - 641.0)
			ART.slab(self, sluice, ART.IRON, Color("956b54"))
			draw_line(sluice.get_center() - Vector2(0, sluice.size.y * 0.5), Vector2(sluice.get_center().x, surface),
				Color("de653baf"), 7.0, true)
		for i in _basalt_decks.size():
			var deck := surfaces[i]
			if _basalt_decks[i].collision_layer == 0:
				continue
			ART.slab(self, deck, ART.OBSIDIAN, Color("b4a094"))
			ART.physical_edge(self, deck.position, Vector2(deck.end.x, deck.position.y), Color("423139"), Color("d9b8a5"))


func _draw_final_sluice(surface: float) -> void:
	var at := Vector2(right_bank - 48.0, 704.0)
	var depth := maxf(surface - at.y, 13.0)
	var face := PackedVector2Array([at + Vector2(-39, 19), at + Vector2(-9, 0), at + Vector2(49, 0),
		at + Vector2(49, depth + 5.0), at + Vector2(-39, depth)])
	var area := Rect2(at.x - 39.0, at.y, 88.0, depth + 6.0)
	ART.facet(self, face, area, ART.OBSIDIAN, Color("67535e"), Color("a45a49"))
	var intake := at + Vector2(3.0, 25.0)
	draw_line(intake, Vector2(intake.x, surface - 1.0), Color("3c2b36"), 28.0, true)
	var glow := sin(_pressure * PI) * 0.38 + 0.35
	draw_line(intake, Vector2(intake.x, surface - 1.0), Color(0.83, 0.41, 0.20, glow), 12.0, true)
	for x in [-12.0, 0.0, 12.0]:
		var a := intake + Vector2(x, -6.0)
		FOUNDRY.girder(self, a, a + Vector2(0, 27.0), 6.0, Color("7e645b"))
	ART.rivet(self, intake + Vector2(-25.0, 0.0), 4.0, Color("9a7766"))
	ART.rivet(self, intake + Vector2(25.0, 0.0), 4.0, Color("9a7766"))


func _pipe(points: PackedVector2Array, active: bool, buried: bool = false) -> void:
	draw_polyline(points, DARK_PIPE, 9.0, true)
	draw_polyline(points, COPPER.darkened(0.40 if buried else 0.28), 5.0, true)
	draw_polyline(points, Color("88513e") if buried else (Color("d8a675") if active else Color("8c6255")), 2.1, true)
	if not active:
		return
	var color := COOL_FINISH if mode == COOL else DRIVE_FINISH
	if buried:
		# Los aros sellados contrastan con el borde continuo de las losas:
		# una tubería no parece una barra por la que se pueda caminar.
		for x in range(int(points[0].x + 29.0), int(points[1].x - 16.0), 77):
			var at := Vector2(x, points[0].y)
			draw_line(at - Vector2(0, 4.0), at + Vector2(0, 4.0), color.darkened(0.14), 3.0, true)
		return
	for i in range(1, points.size()):
		var end := points[i - 1].lerp(points[i], _pressure)
		draw_line(points[i - 1], end, color, 2.6, true)
