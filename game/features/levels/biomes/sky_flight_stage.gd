extends CampaignStage
## El terreno antiguo queda como origen de IDs, no como pasarela bajo el vuelo.
## Se intercalan islas solas entre los lugares a preservar; la ruta es reversible.

const FLIGHT_PATH := "res://game/features/levels/biomes/sky_flight_course.gd"
const PRACTICE := preload("res://game/features/levels/biomes/highland_transport.gd")
const PICKUP_IDS := preload("res://game/features/levels/campaign_pickup_roster.gd")
const FORKS := preload("res://game/features/levels/route_choices.gd")
const AIRPORT_Y := 600.0
const STAGE_TIP := "Islas del Cielo · Salta cerca del borde y mantén Salto para abrir el parapente. Dirige a Diego hacia las corrientes para subir. Suelta y vuelve a mantener para bajar y retomar el vuelo."
const SIGNS := [
	"Mantén Salto para abrir el parapente. Busca las cintas blancas para recuperar altura.",
	"Aterriza en la vela móvil para abrir el enlace; despega al alcanzar las cintas claras.",
	"El frente empuja el parapente. Suelta Salto para bajar a sotavento y vuelve a abrirla tras la aguja.",
]

var crossings: Array[Vector2] = []
var flight: Node2D
var soaring_lanes := {}
var crossing_ordinals: Array[int] = []
var crossing_arrivals: Array[Vector2] = []


func apply_route_pacing() -> void:
	super.apply_route_pacing()
	# Las coordenadas de las llaves, faroles y trofeos, y los límites de la
	# campaña siguen siendo los originales compactados.
	var layout := DEFINITION.duplicate() as ForestLevelDefinition
	var safe: Array[Vector2] = [Vector2(0, 1150), Vector2(layout.goal.x - 420.0, layout.width)]
	for farol in layout.checkpoints:
		safe.append(Vector2(farol.x - 197.0, farol.x + 242.0))
	for key in layout.key_positions:
		safe.append(Vector2(key.x - 185.0, key.x + 195.0))
	var path := "res://game/data/worlds/world_07/secret_%02d.json" % layout.level_number
	var approved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var grotto := route_pacing.project(float(approved.x))
	safe.append(Vector2(grotto - 156.0, grotto + CampaignSecret.WIDTH + 155.0))
	var old_fork: Array = FORKS.CHOICES[layout.level_id]
	var fork_x := route_pacing.project(float(old_fork[0]))
	var fork_end := [405.0, 545.0, 830.0][layout.level_number - 1] as float
	safe.append(Vector2(fork_x - 81.0, fork_x + fork_end))
	safe.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var islands: Array[Vector2] = []
	for section in safe:
		# Los intervalos demasiado estrechos unirían dos peñascos saltando.
		# Unirlos es mejor que enmascarar un simple salto como vuelo.
		if not islands.is_empty() and section.x - islands[-1].y < 1100.0:
			islands[-1].y = maxf(islands[-1].y, section.y)
		else:
			islands.append(section)
	var ground: Array[Rect2] = []
	var ledges: Array[Rect2] = []
	var hints := {}
	var ordinal := 0
	var keep : Array = [[], [2, 6, 11], [2, 5, 8, 12, 14]][layout.level_number - 1]
	for i in islands.size():
		var bank := islands[i]
		ground.append(Rect2(bank.x, AIRPORT_Y, bank.y - bank.x, 262.0))
		if i >= islands.size() - 1:
			break
		# Cada puerto intermedio mide 220 px. No son losas móviles ni
		# escalones: queda más del alcance de un doble salto a cada lado.
		var next := islands[i + 1].x
		var distance := next - bank.y
		var legs := maxi(1, ceili((distance + 220.0) / 2800.0))
		var span := (distance - 220.0 * (legs - 1)) / legs
		var left := bank.y
		var leg := 0
		while leg < legs:
			var right := left + span
			var index := crossings.size()
			var combined := soaring_lanes.is_empty() and leg < legs - 1 and ordinal >= 3 \
					and ordinal not in keep and ordinal + 1 not in keep
			if combined:
				# El puerto deja de cortar el vuelo: queda como cubierta baja
				# atravesable de recuperación, no como una pared a media travesía.
				var deck_y := 615.0
				ledges.append(Rect2(right - 35.0, deck_y, 290.0, 32.0))
				soaring_lanes[index] = right + 110.0
				right += span + 220.0
			crossings.append(Vector2(left, right))
			crossing_ordinals.append(ordinal)
			if ordinal in [0, 2, 6]:
				hints[snappedf(left - 128, 1)] = SIGNS[layout.level_number - 1] if ordinal > 0 else STAGE_TIP
			var consumed := 2 if combined else 1
			if leg + consumed < legs:
				# Puertos de naturaleza distinta: las alturas cambian la
				# trazada, mientras los claros de misión permanecen a y600.
				var dock_y := _transit_height(layout.level_number, ordinal)
				ground.append(Rect2(right, dock_y, 220.0, 166.0))
			left = right + 220.0
			leg += consumed
			ordinal += consumed
	# Llaves y cristales conservan el orbe original y su ID. La escalera
	# corta de una isla de llave es un descanso, no otro recorrido de suelo.
	for at in layout.key_positions:
		var top := at.y + 48.0
		var steps := ceili((AIRPORT_Y - top) / 81.0)
		for j in range(1, steps):
			var x := at.x - (156.0 if j % 2 == 1 else 68.0)
			ledges.append(Rect2(x, lerpf(AIRPORT_Y, top, float(j) / steps), 125.0, 27.0))
		ledges.append(Rect2(at.x - 61, top, 122, 34))
	# Primer aprendizaje: ensanchar el puerto de llegada utilizando solo
	# la franja del vacío siguiente. No se toca ninguna isla de misión;
	# hay tiempo para frenar y observar la nueva salida hacia arriba.
	if layout.level_number == 1 and crossings.size() >= 2:
		var first := crossings[0]
		var second := crossings[1]
		for k in ground.size():
			var dock := ground[k]
			if is_equal_approx(dock.position.x, first.y) and is_equal_approx(dock.size.x, 220.0):
				if is_equal_approx(dock.end.x, second.x) and second.y - second.x > 1450.0:
					dock.size.x += 120.0
					ground[k] = dock
					crossings[1].x += 120.0
				break
	# Cada cruce consulta la altura de los dos apoyos auténticos.
	# El mismo dato gobierna señales y ensayos, no la altura histórica.
	for gap in crossings:
		var departure := AIRPORT_Y
		var arrival := AIRPORT_Y
		for bank in ground:
			if is_equal_approx(bank.end.x, gap.x):
				departure = bank.position.y
			if is_equal_approx(bank.position.x, gap.y):
				arrival = bank.position.y
		crossing_arrivals.append(Vector2(departure, arrival))
	layout.ground_sections = ground
	layout.raised_platforms = ledges
	layout.recovery_platforms = []
	layout.moving_platforms = []
	layout.route_hints = hints
	# Los mismos cinco tipos por la misma curva de introducción. Las especies
	# terrestres que quedaron en un vacío descansan en la isla más próxima.
	_reseat_fauna(layout)
	var objects: Array[Vector3] = []
	for old in layout.object_spawns:
		if _bank_for(old.x, ground, 24.0).has_area():
			objects.append(old)
	layout.object_spawns = objects
	DEFINITION = layout


func _transit_height(phase: int, ordinal: int) -> float:
	# La primera llegada continúa ancha y al mismo nivel que el despegue.
	# Solo cambian puertos intermedios sin llave, farol, tótem ni secreto.
	if ordinal == 0:
		return AIRPORT_Y
	var contour: Array = [
		[600.0, 538.0, 510.0, 600.0, 575.0, 525.0, 558.0, 600.0],
		[600.0, 550.0, 600.0, 520.0, 600.0, 575.0, 510.0, 600.0],
		[600.0, 505.0, 600.0, 540.0, 575.0, 615.0, 655.0, 620.0, 525.0, 570.0, 610.0, 655.0, 600.0, 560.0, 610.0, 650.0],
	][phase - 1]
	return float(contour[posmod(ordinal, contour.size())])


func _install_route_dynamics() -> void:
	set_meta(&"campaign_biome", DEFINITION.world_id)
	set_meta(&"biome_help", STAGE_TIP)
	set_meta(&"biome_view", Vector2(crossings[0].x + 270.0, 460.0))
	set_meta(&"route_feature_preview", Vector2(crossings[0].x + 470.0, 432.0))
	flight = load(FLIGHT_PATH).new()
	flight.name = "SkyFlightCourse"
	flight.stage = self
	flight.crossings.assign(crossings)
	flight.crossing_ordinals.assign(crossing_ordinals)
	flight.crossing_arrivals.assign(crossing_arrivals)
	flight.soaring_lanes = soaring_lanes
	add_child(flight)
	set_meta(&"main_rhythm_sites", [flight])
	PRACTICE.ensure_practice(self, "world_07")


func _build_campaign_collectibles() -> void:
	super._build_campaign_collectibles()
	var occupied := {}
	var places: Array[Vector2] = []
	for item in collectibles:
		occupied[item.persistent_id] = true
		places.append(item.position)
	var site_pool: Array[Vector2] = flight.get_reward_sites()
	for historical: String in PICKUP_IDS.ROSTER[DEFINITION.level_id].split(" ", false):
		if occupied.has(DEFINITION.level_id + "/leaf/" + historical):
			continue
		var legacy := Vector2(historical.get_slice("/", 0).to_float(), historical.get_slice("/", 1).to_float())
		var target := route_pacing.point(legacy)
		var best := INF
		var choose := -1
		for i in site_pool.size():
			var at := site_pool[i]
			if places.any(func(old: Vector2) -> bool: return old.distance_squared_to(at) < 82.0 * 82.0):
				continue
			var score := absf(at.x - target.x)
			if score < best:
				best = score
				choose = i
		if choose < 0:
			push_error("Islas: no hay emplazamiento de vuelo libre para " + historical)
			return
		var at := site_pool[choose]
		site_pool.remove_at(choose)
		places.append(at)
		_add_collectible(at, false, legacy)
		collectibles[-1].set_meta(&"route_pickup", "corriente de cometa")


func _route_collectible(legacy: Vector2, crystal: bool = false) -> void:
	# La coordenada del cristal permanece como ID pero algunas repisas
	# antiguas ya no existen. En esos casos, úsese la curva de la corriente.
	if not crystal:
		super._route_collectible(legacy, false)
		return
	var at := route_pacing.point(legacy)
	for gap in crossings:
		if at.x >= gap.x and at.x <= gap.y:
			var lane: Vector2 = flight.call("stable_reward", at.x)
			_add_collectible(lane, true, legacy)
			return
	var shelf := Rect2(at.x - 56, clampf(at.y + 44.0, 365.0, 545.0), 112, 23)
	_add_platform(shelf, false)
	_add_collectible(shelf.get_center() - Vector2(0, 55.5), true, legacy)


func _bank_for(x: float, banks: Array[Rect2], margin: float) -> Rect2:
	for bank in banks:
		if x > bank.position.x + margin and x < bank.end.x - margin:
			return bank
	return Rect2()


func _reseat_fauna(layout: ForestLevelDefinition) -> void:
	var moved: Array[Vector4] = []
	var active := BiomeFauna.active_roster(7, layout.level_number)
	for i in layout.enemy_spawns.size():
		var old := layout.enemy_spawns[i]
		var item := BiomeFauna.profile(layout.enemy_kinds[i])
		if str(item.get("habitat")) != "ground":
			moved.append(old)
			continue
		var minimum_x := 360.0
		if layout.level_number > 1 and active.back().id == layout.enemy_kinds[i]:
			minimum_x = BiomeFauna.newcomer_gate(layout, active.back()) + 85.0
		var aim := old.x
		var support := Rect2()
		var best := INF
		for bank in layout.ground_sections:
			var minimum := maxf(bank.position.x + 74.0, minimum_x)
			var maximum := minf(bank.end.x - 74.0, layout.goal.x - 370.0)
			if minimum > maximum:
				continue
			var allowed: Array[Vector2] = [Vector2(minimum, maximum)]
			for lantern in layout.checkpoints:
				var avoid := Vector2(lantern.x - 182.0, lantern.x + 238.0)
				var filtered: Array[Vector2] = []
				for interval in allowed:
					if interval.y <= avoid.x or interval.x >= avoid.y:
						filtered.append(interval)
					else:
						if interval.x < avoid.x:
							filtered.append(Vector2(interval.x, avoid.x))
						if interval.y > avoid.y:
							filtered.append(Vector2(avoid.y, interval.y))
				allowed = filtered
			for range_x in allowed:
				var x := clampf(old.x, range_x.x, range_x.y)
				var busy := 0.0
				for point in moved:
					if absf(point.x - x) < 75.0 and absf(point.y - bank.position.y) < 5.0:
						busy += 40.0
				var distance := absf(x - old.x) + busy
				if distance < best:
					best = distance
					aim = x
					support = bank
		if not support.has_area():
			moved.append(old)
			continue
		moved.append(Vector4(aim, support.position.y, maxf(aim - 65.0, support.position.x + 33.0),
			minf(aim + 65.0, support.end.x - 33.0)))
	layout.enemy_spawns = moved
