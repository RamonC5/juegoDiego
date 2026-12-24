class_name ObsidianVolcano
extends Node2D
## Cruces de roca fija con pulsos de calor visibles: frío, aviso y calor.
## El vapor no daña. El calor solo hace daño al tocar la superficie activa.

const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const PISTON := preload("res://game/features/levels/biomes/pressure_piston.gd")
const SAFE_Y := 600.0
const COLD := 0
const WARNING := 1
const HOT := 2

var stage: ForestStage
var left_bank: float
var right_bank: float
var surfaces: Array[Rect2] = []
var warm_slots: Array[int] = []
var clocks: Array[float] = []
var seconds := 0.0
var taught := false
var training_surface := false
var cold_seconds: float
var hot_seconds: float
var workshop := false
var pistons: Array[AnimatableBody2D] = []
const WARNING_SECONDS := 1.25


static func install(level: ForestStage) -> void:
	var number := level.DEFINITION.level_number
	if level.DEFINITION.world_id != "world_08" or number not in [1, 2, 3]:
		return
	var controlled := load("res://game/features/levels/biomes/obsidian_valve_crossing.gd") as GDScript
	var help: String = [
		"Volcán de Obsidiana · Aprende a equilibrarte en el puente de ensayo. Agáchate sobre el cobre para enfriar otros pasos.",
		"Volcán de Obsidiana · Espera cerca del eje del puente y salta cuando el pistón de vapor empiece a subir.",
		"Volcán de Obsidiana · Desvía el magma con la válvula. No esperes en el extremo de un puente que cruje.",
	][number - 1]
	level.set_meta(&"biome_help", help)
	var count := 0
	if number == 1:
		# La primera válvula se ensaya encima de suelo firme, sin lava ni multa.
		var sample: ObsidianVolcano = controlled.new()
		sample.name = "ObsidianValvePractice"
		sample.stage = level
		sample.left_bank = 1380.0
		sample.right_bank = 1640.0
		sample.set("practice", true)
		sample.training_surface = true
		level.add_child(sample)
		level.set_meta(&"biome_view", Vector2(1255.0, SAFE_Y))
		if level._authored_campaign:
			var bridge_practice := load("res://game/features/levels/biomes/volcan_bridge_route.gd").new() as Node2D
			bridge_practice.name = "PuenteDeEnsayo"
			bridge_practice.set("stage", level)
			bridge_practice.set("phase", 0)
			bridge_practice.set("start_x", 1710.0)
			level.add_child(bridge_practice)
	for mover in level.moving_platforms:
		var data := mover.definition
		if number == 1 and data.platform_id == &"obsidiana_01_losa_01":
			_disable_deck(level, mover)
			_replace_ride_hint(level, data.start_position.x - 320.0, data.start_position.x + 20.0)
			continue
		if absf(data.start_position.y - 613.0) > 0.5 or not is_equal_approx(data.start_position.y, data.end_position.y):
			continue
		var left := data.start_position.x - 156.0
		for i in range(1, level.DEFINITION.ground_sections.size()):
			var before := level.DEFINITION.ground_sections[i - 1]
			var after := level.DEFINITION.ground_sections[i]
			if not is_equal_approx(before.end.x, left) or after.position.x <= left + 550.0:
				continue
			var route := _add_controlled_crossing(level, controlled, left, after.position.x, count)
			if not level.has_meta(&"biome_view"):
				level.set_meta(&"biome_view", Vector2(left - 100.0, SAFE_Y))
			mover.set_meta(&"heat_crossing", route)
			_disable_deck(level, mover)
			_replace_ride_hint(level, left - 360.0, left + 150.0)
			count += 1
			break

	# Los antiguos conjuntos de cuatro saltos cortos también se sustituyen:
	# las tres rocas intermedias se ven al elevarlas desde la fragua.
	var ground := level.DEFINITION.ground_sections
	# El último encuentro no recicla la misma silueta que el primero.
	# La lista se ordena de izquierda a derecha por terreno, no por índice
	# de los transportes: conservar IDs e índices de las salas anteriores.
	var finale_left := -1.0
	for i in range(1, ground.size() - 3):
		if _is_forged_span(ground, i):
			finale_left = ground[i - 1].end.x
	for i in range(1, ground.size() - 3):
		if not _is_forged_span(ground, i):
			continue
		var left := ground[i - 1].end.x
		var right := ground[i + 3].position.x
		var removable := ground.slice(i, i + 3)
		var scenery: Array[ForestPlatform] = []
		for child in level.get_children():
			var tile := child as ForestPlatform
			if tile != null and tile.is_ground and Rect2(tile.position, tile.dimensions) in removable:
				scenery.append(tile)
		if scenery.size() != removable.size():
			continue
		for tile in scenery:
			tile.collision_layer = 0
			tile.hide()
		var route := _add_controlled_crossing(level, controlled, left, right, count,
			level._authored_campaign and is_equal_approx(left, finale_left))
		route.set("forged_channel", true)
		_replace_ride_hint(level, left - 360.0, left + 100.0)
		count += 1
	# El ejercicio heredado sobre suelo firme sigue siendo opcional, separado
	# de la válvula inicial y sin transporte autónomo en la ruta de lava.
	load("res://game/features/levels/biomes/highland_transport.gd").ensure_practice(level, "world_08")
	if level._authored_campaign:
		load("res://game/features/levels/biomes/volcan_bank_forks.gd").install(level)
		load("res://game/features/levels/biomes/volcan_independent_foundry.gd").install(level)


static func _is_forged_span(ground: Array[Rect2], i: int) -> bool:
	return is_equal_approx(ground[i].size.x, 260.0) and is_equal_approx(ground[i + 1].size.x, 240.0) 		and is_equal_approx(ground[i + 2].size.x, 230.0) and is_equal_approx(ground[i + 3].position.x - ground[i - 1].end.x, 1340.0)


static func _add_controlled_crossing(level: ForestStage, script: GDScript,
		left: float, right: float, index: int, finale: bool = false) -> ObsidianVolcano:
	# Relevos de recorrido sin añadir otro peaje, conservando el índice de los
	# canales preexistentes y el examen final intactos.
	var phase := level.DEFINITION.level_number
	var profile := 0
	if level._authored_campaign and not finale:
		if phase == 3 and is_equal_approx(left, 4042.0):
			profile = 4
		elif is_equal_approx(left, float([14934.0, 19772.0, 23895.0][phase - 1])):
			profile = phase
	var route: ObsidianVolcano
	if profile > 0:
		var variant := load("res://game/features/levels/biomes/volcan_rhythm_crossing.gd") as GDScript
		route = variant.new()
		route.set("rhythm_profile", profile)
	else:
		route = script.new()
	route.name = "ObsidianValveCrossing%d" % (index + 1)
	route.stage = level
	route.left_bank = left
	route.right_bank = right
	route.set("phase_number", level.DEFINITION.level_number)
	route.set("chamber_index", index)
	route.set("finale", finale)
	level.add_child(route)
	if finale:
		level.set_meta(&"obsidian_act_finale", route)
	var crossings: Array = level.get_meta(&"obsidian_pressure_crossings", [])
	crossings.append(route)
	level.set_meta(&"obsidian_pressure_crossings", crossings)
	if finale:
		var sites: Dictionary = level.get_meta(&"route_feature_pickups", {})
		var recovery: Array = route.get("bridge_route").get("rescue_decks")
		var shelf: Rect2 = recovery[-1]
		sites[Vector2(shelf.get_center().x, shelf.position.y - 42.0)] = "repisa de rescate"
		level.set_meta(&"route_feature_pickups", sites)
	# Conservar el tipo de reto de colección sin recuperar una roca que el
	# jugador pueda usar cuando la válvula está cerrada. Se reasigna un ID
	# histórico y nunca aumenta el número de premios.
	if index < 2:
		var bonus: Dictionary = level.get_meta(&"route_feature_pickups", {})
		var landing := route.surfaces[1]
		var at := Vector2(landing.get_center().x, landing.position.y - 152.0)
		if profile > 0:
			at = route.call("retained_pickup_position")
		bonus[at] = "salto entre refugios"
		level.set_meta(&"route_feature_pickups", bonus)
	return route


static func install_optional(level: ForestStage, x: float) -> bool:
	var number := level.DEFINITION.level_number
	var width: float = [725.0, 881.0, 914.0][number - 1]
	if not level.DEFINITION.ground_sections.any(func(bank: Rect2) -> bool:
			return is_equal_approx(bank.position.y, SAFE_Y) and bank.position.x <= x - 25.0 and bank.end.x >= x + width + 25.0):
		return false
	var plant := ObsidianVolcano.new()
	plant.name = "ObsidianPressureWorkshop"
	plant.stage = level
	plant.left_bank = x
	plant.right_bank = x + width
	plant.workshop = true
	plant.cold_seconds = 3.1 if number == 1 else 2.85
	plant.hot_seconds = [2.38, 2.23, 1.9][number - 1]
	plant.surfaces = [Rect2(x + 161, 524, 121, 34)]
	plant.warm_slots = [0]
	plant.clocks = [0.0]
	# Pisar la primera posición no requiere esperar ni cruzar una placa roja.
	level._add_platform(Rect2(x + 8, 524, 138, 29), false)
	level.get_child(-1).add_to_group("route_choice_support")
	if number == 1:
		level._add_platform(Rect2(x + 493, 397, 207, 32), false)
	else:
		level._add_platform(Rect2(x + 739, 345 if number == 2 else 332, 143, 30), false)
		plant.surfaces.append(Rect2(x + 454, 457, 111, 32))
		plant.warm_slots.append(1)
		# La segunda cámara alcanza presión un poco después de la primera.
		plant.clocks.append(-0.88 if number == 2 else -0.76)
	level.get_child(-1).add_to_group("route_choice_support")
	level.add_child(plant)
	plant._add_piston(Vector2(x + 373, 515), 123.0 if number == 1 else 133.0)
	if number > 1:
		plant._add_piston(Vector2(x + 651, 457), 108.0 if number == 2 else 158.0)
	# El reloj de la cámara puede mover la cubierta antes de que su cuerpo
	# sincronice la posición inicial. Usar la carrera completa, no la
	# transformada del primer fotograma, para evitar premios dentro de ella.
	var press_envelopes: Array[Rect2] = []
	for piston in plant.pistons:
		var home: Vector2 = piston.get("deck_home")
		var travel: float = piston.get("travel")
		press_envelopes.append(Rect2(home.x - 56.0, home.y - travel, 112.0, travel + 19.0))
	level.set_meta(&"obsidian_pickup_obstacles", press_envelopes)
	level.set_meta(&"route_choice_bounds", Rect2(x, 190, width, 410))
	level.set_meta(&"route_feature_preview", Vector2(x + 395, SAFE_Y))
	var points: Dictionary = level.get_meta(&"route_feature_pickups", {})
	match number:
		1: points[Vector2(x + 551, 352)] = "pistón tibio"
		2: points[Vector2(x + 800, 303)] = "dos cámaras de presión"
		3:
			points[Vector2(x + 637, 131)] = "ventana de brasas"
			points[Vector2(x + 696, 170)] = "ventana de brasas"
	level.set_meta(&"route_feature_pickups", points)
	return true


func _add_piston(at: Vector2, height: float) -> void:
	var piston := PISTON.new()
	piston.name = "SteamPiston%d" % pistons.size()
	piston.deck_home = at
	piston.travel = height
	add_child(piston)
	piston.add_to_group("route_choice_support")
	pistons.append(piston)


static func _disable_deck(level: ForestStage, mover: ForestMovingPlatform) -> void:
	mover.hide()
	mover.set_physics_process(false)
	mover.collision_layer = 0
	var previous := level.get_child(mover.get_index() - 1) as Line2D
	if previous != null:
		previous.hide()


static func _replace_ride_hint(level: ForestStage, from: float, to: float) -> void:
	for hint in level.DEFINITION.route_hints:
		if float(hint) >= from and float(hint) <= to and ("losa" in str(level.DEFINITION.route_hints[hint]) or "basalto" in str(level.DEFINITION.route_hints[hint])):
			level.DEFINITION.route_hints[hint] = level.get_meta(&"biome_help")


func _make_decks(level_number: int) -> void:
	var width := right_bank - left_bank
	# Ningún hueco entre baldosas pasa de 68 px ni es necesario esperar
	# encima de una placa caliente. Las tres negras son refugios.
	var fractions := [Vector2(0.055, 0.194), Vector2(0.241, 0.411), Vector2(0.459, 0.605),
		Vector2(0.65, 0.812), Vector2(0.862, 0.956)]
	var heights := [605.0, 593.0, 613.0, 588.0, 604.0] if level_number == 3 else [600.0, 600.0, 600.0, 600.0, 600.0]
	for i in fractions.size():
		var pair: Vector2 = fractions[i]
		var deck := Rect2(left_bank + pair.x * width, heights[i], (pair.y - pair.x) * width, 54)
		surfaces.append(deck)
	warm_slots = [1, 3]
	clocks = [0.0, [0.0, 1.38, 2.42][level_number - 1]]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	process_physics_priority = 12
	z_index = -1
	if not training_surface:
		for deck in surfaces:
			var body := StaticBody2D.new()
			body.collision_layer = 1
			body.collision_mask = 0
			body.position = deck.get_center()
			var shape := CollisionShape2D.new()
			var rect := RectangleShape2D.new()
			rect.size = deck.size
			shape.shape = rect
			shape.one_way_collision = true
			shape.one_way_collision_margin = 8.0
			body.add_child(shape)
			add_child(body)
	if stage.has_signal(&"biome_respawned"):
		stage.connect(&"biome_respawned", _on_respawn)
	queue_redraw()


func _on_respawn(at: Vector2) -> void:
	# La reaparición rearma solo los cruces no consolidados por el farol.
	if right_bank >= at.x:
		seconds = 0.0
		_update_pressure()
		queue_redraw()


func temperature(index: int) -> int:
	var slot := warm_slots.find(index)
	if slot < 0:
		return COLD
	var phase := _phase(slot)
	if phase < cold_seconds:
		return COLD
	return WARNING if phase < cold_seconds + WARNING_SECONDS else HOT


func _phase(slot: int) -> float:
	var cycle := cold_seconds + WARNING_SECONDS + hot_seconds
	return fposmod(seconds + clocks[slot], cycle)


func _charge(slot: int) -> float:
	var phase := _phase(slot)
	var intake := smoothstep(cold_seconds, cold_seconds + WARNING_SECONDS, phase)
	var cutoff := phase - cold_seconds - WARNING_SECONDS
	return intake * (1.0 - smoothstep(hot_seconds - 0.48, hot_seconds, cutoff))


func _update_pressure() -> void:
	for slot in pistons.size():
		var cutoff := _phase(slot) - cold_seconds - WARNING_SECONDS
		var extension := smoothstep(0.0, 0.46, cutoff) * (1.0 - smoothstep(hot_seconds - 0.64, hot_seconds, cutoff))
		pistons[slot].read_chamber(_charge(slot), extension, cutoff >= 0.0)


func _physics_process(delta: float) -> void:
	var hero := stage.player
	if not is_instance_valid(hero) or hero.dead or hero.celebrating:
		return
	if hero.position.x < left_bank - 850.0 or hero.position.x > right_bank + 850.0:
		return
	seconds += delta
	_update_pressure()
	queue_redraw()
	if not taught and hero.position.x >= left_bank - 280.0 and hero.position.x <= right_bank + 80.0:
		taught = true
		if workshop:
			stage.hint_requested.emit("CÁMARA DE PRESIÓN · El vapor blanco avisa. Cuando se corta, sube el pistón; úsalo para saltar por arriba o sigue por el suelo.")
		else:
			stage.hint_requested.emit("ROCA TÉRMICA · El vapor avisa: salta o espera en la roca negra. Cruza cuando baja el calor.")
	if training_surface or not hero.is_on_floor():
		return
	for i in warm_slots:
		var deck := surfaces[i]
		if temperature(i) == HOT and absf(hero.position.y - deck.position.y) <= 5.0 \
				and hero.position.x > deck.position.x + 5.0 and hero.position.x < deck.end.x - 5.0:
			# Retroceso hacia el refugio más próximo en vez de castigar hacia
			# el interior del abismo. El daño usa corazones normales.
			var source_x := deck.end.x if hero.position.x <= deck.get_center().x else deck.position.x
			hero.take_damage(stage.to_global(Vector2(source_x, deck.position.y)))
			return


func _draw() -> void:
	if workshop:
		_draw_feed_pipes()
	for i in surfaces.size():
		var deck := surfaces[i]
		var a := deck.position
		var b := deck.end
		var warm := warm_slots.has(i)
		var state := temperature(i)
		var slab := PackedVector2Array([a, Vector2(b.x, a.y), b - Vector2(8, 7),
			Vector2(lerpf(a.x, b.x, 0.48), b.y), a + Vector2(12, deck.size.y), a + Vector2(3, 21)])
		var lamp := Color("cfb0b4") if warm else Color("b4b1cc")
		if state == WARNING:
			lamp = Color("ffc19f")
		elif state == HOT:
			lamp = Color("ffe6a5")
		ART.facet(self, slab, deck, ART.OBSIDIAN, lamp, Color("9b8294"))
		var rim := Color("bd7662") if warm else Color("aca3bf")
		if state == WARNING:
			rim = Color("ffc47a")
		elif state == HOT:
			rim = Color("fff0b0")
		ART.physical_edge(self, a, Vector2(b.x, a.y), Color("403039"), rim.lightened(0.21))
		if state != COLD:
			var glow := PackedVector2Array([a, Vector2(b.x, a.y),
				Vector2(b.x - 8.0, a.y + 22.0), a + Vector2(8.0, 22.0)])
			draw_polygon(glow, PackedColorArray([Color(rim, 0.46), Color(rim, 0.46), Color(rim, 0.0), Color(rim, 0.0)]))
		for j in 3:
			var x := a.x + deck.size.x * (float(j) + 1.0) / 4.0
			var crack := PackedVector2Array([Vector2(x - 10.0, a.y + 3.0), Vector2(x + 2.0, a.y + 12.0),
				Vector2(x - 5.0, a.y + 22.0), Vector2(x + 11.0, a.y + 32.0)])
			draw_polyline(crack, Color(rim, 0.79 if warm else 0.37), 2.2 if warm else 1.2, true)
			if not warm or state == COLD:
				continue
			var pulse := fposmod(seconds * 1.42 + j * 0.31, 1.0)
			if state == WARNING:
				# Vapor blanquecino, no llamas: aviso inocuo.
				var start := Vector2(x, a.y - 6.0 - 20.0 * pulse)
				var curve := PackedVector2Array([start, start + Vector2(5, -6),
					start + Vector2(2, -13), start + Vector2(-7, -21)])
				draw_polyline(curve, Color(0.98, 0.92, 0.86, 0.65 * (1.0 - pulse)), 4.3, true)
				draw_polyline(curve, Color(1.0, 0.98, 0.91, 0.78 * (1.0 - pulse)), 1.8, true)
			else:
				var high := 18.0 + 14.0 * sin(pulse * PI)
				var flame := PackedVector2Array([Vector2(x - 12.0, a.y), Vector2(x - 7.0, a.y - high * 0.52),
					Vector2(x + 5.0, a.y - high), Vector2(x + 8.0, a.y - high * 0.42), Vector2(x + 12.0, a.y)])
				draw_polygon(flame, PackedColorArray([Color("ea622fbe"), Color("f99149cf"),
					Color("ffc97a59"), Color("ff9c40b2"), Color("ef7f38c9")]))


func _draw_feed_pipes() -> void:
	for slot in pistons.size():
		var plate := surfaces[warm_slots[slot]]
		var center := Vector2(plate.get_center().x, plate.end.y)
		var home: Vector2 = pistons[slot].deck_home
		var tube := PackedVector2Array([center, center + Vector2(0, 20),
			Vector2(home.x - 26, center.y + 20), Vector2(home.x - 26, home.y + 50)])
		draw_polyline(tube, Color("4a3641"), 8.0, true)
		draw_polyline(tube, Color("a97963"), 4.0, true)
		draw_polyline(tube, Color("e2ad87"), 1.5, true)
		ART.rivet(self, tube[1], 6.0, Color("b68c76"))
		ART.rivet(self, tube[2], 5.0, Color("b68c76"))
		var state := temperature(warm_slots[slot])
		var charged := _charge(slot)
		# El registro angular se cierra cuando cesa el chorro y deja pasar la
		# presión al émbolo; tiene forma y movimiento, no depende solo del color.
		var valve := center + Vector2(11, 10)
		draw_set_transform(valve, lerpf(-1.3, 0.0, charged))
		ART.prop(self, ART.VALVE, Vector2.ZERO, 35)
		draw_set_transform(Vector2.ZERO)
		var regulator := Vector2.from_angle(lerpf(-1.3, 0.0, charged)) * 11.0
		draw_line(valve - regulator, valve + regulator, Color("c4976c"), 3.0, true)
		if state == WARNING:
			for streak in 3:
				var age := fposmod(seconds * 2.12 + streak * 0.31, 1.0)
				var spot := tube[1] + Vector2(age * 45.0, -age * 21.0)
				ART.steam(self, spot, Vector2(13.0, 11.0) + Vector2(22.0, 17.0) * age, sin(age * PI) * 0.63)
