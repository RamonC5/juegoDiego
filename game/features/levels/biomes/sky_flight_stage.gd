extends CampaignStage
## El terreno antiguo queda como origen de IDs, no como pasarela bajo el vuelo.
## Se intercalan islas y bifurcaciones entre los lugares a preservar; la ruta es reversible.

const FLIGHT_PATH := "res://game/features/levels/biomes/sky_flight_course.gd"
const PRACTICE := preload("res://game/features/levels/biomes/highland_transport.gd")
const PICKUP_IDS := preload("res://game/features/levels/campaign_pickup_roster.gd")
const FORKS := preload("res://game/features/levels/route_choices.gd")
const AIRPORT_Y := 600.0
# Cruces ordinarios de cada aventura: ni enseñanza, ni velas, ni frentes,
# ni aguja ni travesía larga. Los ordinales no se renumeran: conservar
# estos pasos permite elegir sin hacer optativas las estaciones principales.
const WALK_FORKS_V9 := [[1, 6, 11], [3, 8, 11], [5, 8, 14]]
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
var walking_banks_v9: Array[Rect2] = []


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
	# V8: alternar recorrido de tierra y vuelo sin cambiar la misión. Cada
	# banco conserva su cota y los tramos reducidos conservan hueco físico
	# suficiente para requerir parapente; nunca ocultar suelo bajo el aire.
	_author_cloud_banks(layout, ground, ledges, hints)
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
	_author_walking_forks(layout.level_id, layout.level_number)
	layout.recovery_platforms = walking_banks_v9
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


func _author_cloud_banks(layout: ForestLevelDefinition, ground: Array[Rect2],
		ledges: Array[Rect2], hints: Dictionary) -> void:
	var phase := layout.level_number
	# No se mueve ningún punto de misión ni cambia el ordinal de un cruce.
	# El curso recalcula corrientes y apoyos desde estos nuevos bordes. Los
	# tres relevos y cinco frentes conservan la longitud mínima de autoría.
	for i in range(1, crossings.size()):
		var gap := crossings[i]
		var ordinal := crossing_ordinals[i]
		# 24/12: aproximadamente 40% vuelo en tiempo real para TODAS las
		# aventuras. La primera práctica se mantiene extensa. Las rutas
		# rápidas, relevos, frentes y agujas principales tienen prioridad;
		# las separaciones ordinarias se convierten en tramos breves.
		var targets: Array = [
			[1120.0, 980.0, 1260.0, 1060.0, 1160.0, 990.0],
			[1920.0, 1350.0, 1380.0, 810.0, 3450.0, 990.0, 1380.0, 1400.0,
				1340.0, 830.0, 910.0, 1380.0, 820.0, 810.0, 1340.0, 900.0],
			[2080.0, 1350.0, 1450.0, 3450.0, 990.0, 1810.0, 850.0, 870.0,
				1450.0, 900.0, 1350.0, 850.0, 1810.0, 840.0, 1810.0, 940.0, 900.0],
		][phase - 1]
		var bridge := float(targets[posmod(ordinal, targets.size())])
		if soaring_lanes.has(i):
			if phase == 1:
				continue
			bridge = 3450.0 # conservar pivot, cubierta, térmicas y aceleración
		var cut := maxf(0.0, gap.y - gap.x - bridge)
		if cut < 1.0:
			continue
		var from := -1
		var to := -1
		for k in ground.size():
			if absf(ground[k].end.x - gap.x) < 0.02:
				from = k
			if absf(ground[k].position.x - gap.y) < 0.02:
				to = k
		if from < 0 or to < 0:
			continue
		# La proporción alterna bancos asimétricos, sin crear un rosario
		# de piezas idénticas. Cada extremo sigue en su altura anterior.
		var left_cut := cut * (0.50 if soaring_lanes.has(i) else (0.63 if posmod(ordinal + phase, 3) == 1 else 0.43))
		ground[from].size.x += left_cut
		ground[to].position.x -= cut - left_cut
		ground[to].size.x += cut - left_cut
		crossings[i] = Vector2(ground[from].end.x, ground[to].position.x)
	# Sitios expresamente libres por delante y detrás de la criatura: bancos
	# de tránsito, nunca los que contienen el secreto, farol, llave o portón.
	var reserve_indices: Array = [[5, 8, 9, 13], [5, 8, 13], [5, 8, 10, 11, 15]][phase - 1]
	var reserves: Array[Rect2] = []
	for index: int in reserve_indices:
		if index < ground.size():
			var bank := ground[index]
			# Solo un claro ancho separado de los carriles de vuelo; el
			# plan de fauna puede exigir márgenes adicionales.
			if bank.size.x >= 500.0:
				reserves.append(bank)
	set_meta(&"sky_nimbon_banks", reserves)
	# Alternativas a pie/por arriba sobre bancos sin objetivo de misión.
	# Dos o tres alturas físicas, escalonadas con espacio de paso por
	# debajo. No ocupan plazas de caída ni entradas de velas o tormenta.
	var terraces: Array[Rect2] = []
	var terrace_banks: Array = [[2, 6, 11, 14], [6, 11, 14], [5, 9, 11, 13]][phase - 1]
	for index: int in terrace_banks:
		if index >= ground.size():
			continue
		var bank := ground[index]
		if bank.size.x < 670.0 or bank in reserves:
			continue
		var x := bank.get_center().x
		var y := bank.position.y
		var span := minf(440.0, bank.size.x - 280.0)
		var start := x - span * 0.5
		match phase:
			1:
				terraces.append(Rect2(start - 22.0, y - 118.0, 134.0, 31.0))
				terraces.append(Rect2(x - 86.0, y - 187.0, 172.0, 35.0))
				terraces.append(Rect2(start + span - 112.0, y - 132.0, 134.0, 30.0))
			2:
				terraces.append(Rect2(start, y - 122.0, 155.0, 30.0))
				terraces.append(Rect2(start + span - 166.0, y - 190.0, 166.0, 33.0))
			3:
				terraces.append(Rect2(start - 25.0, y - 190.0, 143.0, 31.0))
				terraces.append(Rect2(x - 82.0, y - 153.0, 164.0, 33.0))
				terraces.append(Rect2(start + span - 118.0, y - 112.0, 143.0, 29.0))
	ledges.append_array(terraces)
	set_meta(&"sky_terraces_v8", terraces)
	# Recolocar únicamente los avisos que ya estaban en puertos de salida.
	hints.clear()
	for i in crossings.size():
		var ordinal := crossing_ordinals[i]
		if ordinal in [0, 2, 6]:
			hints[snappedf(crossings[i].x - 128, 1)] = SIGNS[phase - 1] if ordinal > 0 else STAGE_TIP


func _author_walking_forks(level_id: String, phase: int) -> void:
	# El cruce sigue siendo un corredor aéreo de origen a destino. Los
	# apoyos inferiores no alteran su separación, las térmicas, los
	# aterrizajes precedentes ni la elección de las plazas de fauna.
	# Son convexos sólidos (también sus laterales); no dibujamos un
	# puente plano en el aire con un collider invisible diferente.
	walking_banks_v9.clear()
	var forks: Array[Dictionary] = []
	for index: int in WALK_FORKS_V9[phase - 1]:
		var pair := crossings[index]
		var heights := crossing_arrivals[index]
		var span := pair.y - pair.x
		# Dos cotas de salida independientes. Los pasos inferiores son
		# accesibles con un salto normal o el doble salto sin mantenerlo.
		# El primero queda cerca del borde, como una bajada natural;
		# el último regresa a la cota del banco común antes del próximo
		# objetivo. Los centros bajos alternan caída y peldaños de subida.
		var count := maxi(3, ceili(span / 300.0))
		var gutter := [62.0, 72.0, 78.0][phase - 1] as float
		var first_gap := 60.0
		var last_gap := 63.0
		var width := (span - first_gap - last_gap - gutter * (count - 1)) / count
		var widths: Array[float] = []
		var total_width := 0.0
		for k in range(count - 1):
			# Variar longitud de los trechos de carrera, pero nunca hacer
			# una recepción estrecha y punitiva en pantalla pequeña.
			var w := maxf(135.0, width + 24.0 * sin((k + 1) * 2.2 + index * 0.5))
			widths.append(w)
			total_width += w
		widths.append(span - first_gap - last_gap - gutter * (count - 1) - total_width)
		var decks: Array[Rect2] = []
		var left := pair.x + first_gap
		for k in count:
			var w := widths[k]
			var t := float(k) / maxf(1.0, float(count - 1))
			var base := lerpf(heights.x, heights.y, t)
			var lower := 48.0 + sin(PI * t) * (102.0 if phase == 1 else (117.0 if phase == 2 else 133.0))
			# El arco bajo no es una rampa decorativa: son escalones
			# independientes, con saltos y descansos en las islas anchas.
			# Mantener cota siempre recuperable, con salidas de 48px
			# respecto del banco de entrada/llegada.
			var top := minf(732.0, base + lower)
			var thick := 76.0 + float(posmod(index * 3 + k * 5 + phase, 4)) * 13.0
			decks.append(Rect2(left, top, w, thick))
			left += w + gutter
		walking_banks_v9.append_array(decks)
		forks.append({
			"id": StringName("%s/paso_bajo_%02d" % [level_id, crossing_ordinals[index]]),
			"index": index, "gap_index": index, "ordinal": crossing_ordinals[index], "span": pair,
			"start": Vector2(pair.x - 34.0, heights.x), "end": Vector2(pair.y + 34.0, heights.y),
			"merge": Vector2(pair.y + 34.0, heights.y), "decks": decks,
			"air": Rect2(pair.x, 170.0, span, 370.0),
		})
	set_meta(&"sky_route_forks_v9", forks)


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


func _add_platform(rect: Rect2, ground: bool, visible_art: bool = true) -> void:
	# Las paredes de límite, plataformas de llaves, obstáculos de curso y
	# cortes de gruta permanecen exactamente como antes. Solo bancos íntegros
	# y las nuevas terrazas usan esta geometría y material de soporte.
	var terraces: Array = get_meta(&"sky_terraces_v8", [])
	var low_fork := ground and rect in walking_banks_v9
	var bank := ground and (rect in DEFINITION.ground_sections and rect.size.x >= 240.0 or low_fork)
	if not visible_art or (not bank and rect not in terraces) or _biome_terrain == null:
		super._add_platform(rect, ground, visible_art)
		return
	var tile := preload("res://game/features/levels/biomes/sky_cloud_bank.gd").new()
	tile.name = "PasoBajoDeNube" if low_fork else ("IslaDeNube" if bank else "TerrazaDeNube")
	tile.position = rect.position
	tile.dimensions = rect.size
	tile.is_ground = ground
	tile.z_index = -1
	tile.biome_terrain = _biome_terrain
	tile.biome_cell = _biome_cell
	tile.biome_underlayer = _biome_underlayer
	tile.chapter = DEFINITION.level_number
	if low_fork:
		tile.add_to_group(&"route_choice_support")
		tile.add_to_group(&"sky_camera_landings")
		tile.set_meta(&"sky_walk_fork_v9", true)
	if not bank:
		for support in DEFINITION.ground_sections:
			if rect.position.x >= support.position.x and rect.end.x <= support.end.x:
				tile.tether_floor = support.position.y - rect.position.y
				break
	add_child(tile)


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
	# La selección de seis premios de mecanismos respeta la prioridad de
	# los balcones y rescates históricos. Antes de V8 no existía una lista
	# de terrazas que pudiera consumir ese cupo antes del primer balcón.
	var rewards: Dictionary = get_meta(&"route_feature_pickups", {})
	var ordered := {}
	var other: Array[Vector2] = []
	for at: Vector2 in rewards:
		if rewards[at] in ["balcón de precisión", "vela de rescate"]:
			ordered[at] = rewards[at]
		else:
			other.append(at)
	var terraces: Array = get_meta(&"sky_terraces_v8", [])
	for i in maxi(terraces.size(), other.size()):
		if i < terraces.size():
			var terrace: Rect2 = terraces[i]
			ordered[Vector2(terrace.get_center().x, terrace.position.y - 58.0)] = "terraza de nube"
		if i < other.size():
			ordered[other[i]] = rewards[other[i]]
	set_meta(&"route_feature_pickups", ordered)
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
	_place_fork_rewards_v9()


func _place_fork_rewards_v9() -> void:
	# Reasignar hojas del roster de la fase, nunca crear un ID ni duplicar
	# una recompensa. La rama baja merece un salto voluntario y la alta
	# conserva su pluma en una manga de viento. No tocar las especiales.
	var forks: Array = get_meta(&"sky_route_forks_v9", [])
	var sites: Array[Vector2] = flight.get_reward_sites()
	for fork: Dictionary in forks:
		var decks: Array = fork.decks
		var deck: Rect2 = decks[decks.size() / 2]
		var low := deck.get_center() - Vector2(0, deck.size.y * 0.5 + 177.0)
		if not _fork_has_reward_near(low):
			_move_fork_leaf(low, forks, "rama baja")
		var span: Vector2 = fork.span
		var high_exists := false
		for item in collectibles:
			if not item.crystal and span.x + 65.0 < item.position.x and item.position.x < span.y - 65.0 and item.position.y < 495.0:
				high_exists = true
				break
		if high_exists:
			continue
		var choice := Vector2.INF
		var score := INF
		for site in sites:
			if site.x <= span.x + 65.0 or site.x >= span.y - 65.0 or site.y >= 495.0 or _fork_has_reward_near(site):
				continue
			var distance := absf(site.x - (span.x + span.y) * 0.5)
			if distance < score:
				choice = site
				score = distance
		if choice.is_finite():
			_move_fork_leaf(choice, forks, "rama aérea")


func _fork_has_reward_near(at: Vector2) -> bool:
	return collectibles.any(func(item: ForestCollectible): return item.position.distance_squared_to(at) < 82.0 * 82.0)


func _move_fork_leaf(at: Vector2, forks: Array, label: String) -> void:
	var chosen: ForestCollectible
	var distance := INF
	for item in collectibles:
		if item.crystal or str(item.get_meta(&"route_pickup", "")) not in ["salto", ""]:
			continue
		# No robar una pluma de la alternativa alta existente ni el
		# primer ejemplo de recogida. La elección es independiente de
		# si el mismo ID ya está recogido en el guardado del jugador.
		if item.position.x < DEFINITION.spawn.x + 1000.0 or item.position.x > DEFINITION.goal.x - 350.0:
			continue
		if forks.any(func(f: Dictionary): return item.position.x > f.span.x - 25.0 and item.position.x < f.span.y + 25.0):
			continue
		var dx := absf(item.position.x - at.x)
		if dx < distance:
			distance = dx
			chosen = item
	if is_instance_valid(chosen):
		chosen.position = at
		chosen.set_meta(&"route_pickup", label)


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


func start(hero: DiegoPlayer) -> void:
	super.start(hero)
	load("res://game/features/levels/biomes/sky_independent_course.gd").install(self)
