class_name IcePeaksRuns
extends Node2D
## Pista principal continua y descensos entre orillas reales.
## Los ascensos de llaves y los secretos conservan su propio soporte.

const SURFACE := preload("res://game/features/levels/biomes/ice_surface_art.gd")
const DESCENT := preload("res://game/features/levels/biomes/ice_descent.gd")
const ICE_BANK := preload("res://game/features/levels/biomes/ice_banked_route.gd")
const ALCOVE := preload("res://game/features/levels/biomes/ice_icicle_alcove.gd")
const CORNICE := preload("res://game/features/levels/biomes/ice_cracking_cornice.gd")
const CHOICE_CREST := preload("res://game/features/levels/biomes/ice_choice_crest.gd")
const SHELTER_CROSSING := preload("res://game/features/levels/biomes/ice_sheltered_crossing.gd")
const HIGH_PASS := preload("res://game/features/levels/biomes/ice_high_pass.gd")
const GLACIAL_FORK := preload("res://game/features/levels/biomes/ice_glacial_fork.gd")
const FORK_SITES := [[Vector2(3380,4250),Vector2(16560,17680)],
	[Vector2(3900,4510),Vector2(16050,16920)],
	[Vector2(4240,4930),Vector2(19870,20510)]]
const GLAZE_SEGMENT := 410.0
const GLAZE_SECTOR := 1024.0
# Coordenadas de autoría, no del mapa después de compactar. Los seis
# enclaves están entre repisas, fuera de faroles/secretos y del aterrizaje.
const ICICLE_SITES := [1600.0, 3695.0, 5860.0, 18670.0, 23470.0, 27010.0]
const PHASE_HELP := [
	"Cumbres de Hielo · La bajada de hielo da impulso. En nieve blanca puedes soltar el mando para frenar; al final elige la repisa alta o la curva de abajo.",
	"La gruta de carámbanos · Gotas, temblor y sombra te avisan. En la nieve protegida puedes esperar; si ya llevas velocidad puedes cruzar antes de la caída.",
	"Las aristas quebradizas · Toma altura y salta de la cornisa antes de que se desprenda. Puedes cruzar por las curvas bajas o recuperar la altura desde los peldaños."
]

var stage: ForestStage
var regions: Array[Rect2] = []
var snow_bays: Array[Rect2] = []
var forks: Array[GLACIAL_FORK] = []
var high_pass: HIGH_PASS
var expansion: Node2D
var bank: ICE_BANK
var descents: Array[DESCENT] = []
var alcoves: Array[ALCOVE] = []
var cornices: Array[CORNICE] = []
var choice_crest: CHOICE_CREST
var shelter_crossing: SHELTER_CROSSING
var _hero: DiegoPlayer
var _seen := false
var _bank_seen := false
var sliding := false


static func install(target: ForestStage) -> void:
	var layout := target.DEFINITION
	if layout.world_id != "world_04" or layout.level_number not in [1, 2, 3]:
		return
	var course := IcePeaksRuns.new()
	course.name = "IcePeaksRuns"
	course.stage = target
	# Los dos faroles y la meta siguen teniendo nieve. El freno que no
	# guarda se sitúa donde enseña la mecánica de cada una de las fases.
	for at: Vector2 in target.authored_rest_positions():
		if not target.checkpoint_positions().has(at) and layout.level_number == 1:
			course.snow_bays.append(ICE_BANK.LEARNING_SNOW)
		elif not target.checkpoint_positions().has(at) and layout.level_number == 2:
			var icicle_x: float = ICICLE_SITES[ALCOVE.DECISION_VARIANT]
			if target.route_pacing != null:
				icicle_x = target.route_pacing.project(icicle_x)
			course.snow_bays.append(Rect2(Vector2(icicle_x, 600.0) + ALCOVE.DECISION_SNOW.position,
				ALCOVE.DECISION_SNOW.size))
		else:
			course._make_snow_bay(at, 146.0, 270.0)
	course._make_snow_bay(layout.goal, 254.0, 166.0)
	for child in target.get_children():
		var tile := child as ForestPlatform
		if tile == null or not tile.visible:
			continue
		var adventure := target as CampaignStage
		if adventure != null and adventure.campaign_secret != null and tile.position.y > 605.0:
			var secret_left := adventure.campaign_secret.position.x
			if tile.position.x >= secret_left and tile.position.x < secret_left + CampaignSecret.WIDTH:
				continue
		var edge := Rect2(tile.position, Vector2(tile.dimensions.x, 16.0))
		course._add_ice_segments(edge)
	if course.regions.is_empty():
		return
	target.set_meta(&"biome_help", PHASE_HELP[layout.level_number - 1])
	target.set_meta("biome_view", [Vector2(1390, 600), Vector2(1500, 600), Vector2(2950, 600)][layout.level_number - 1])
	target.add_child(course)
	var speed_art := preload("res://game/features/levels/biomes/ice_speed_art.gd").new()
	speed_art.name = "IceSpeedArt"
	speed_art.stage = target
	speed_art.piste = course
	course.add_child(speed_art)
	course.bank = ICE_BANK.new()
	course.bank.name = "BankedRoute"
	course.bank.configure(layout.level_number, target)
	course.add_child(course.bank)
	course._build_descents()
	course._build_phase_features(layout.level_number)
	course._build_forks(layout.level_number)
	course._build_high_pass(layout.level_number)


func _build_descents() -> void:
	var layout := stage.DEFINITION
	for i in range(layout.ground_sections.size() - 1):
		var left := layout.ground_sections[i]
		var right := layout.ground_sections[i + 1]
		var span := right.position.x - left.end.x
		if span < 810.0 or span > 1250.0 or left.position.y != 600.0 or right.position.y != 600.0:
			continue
		var safe_middle := Rect2()
		for rect in layout.raised_platforms:
			if rect.position.x > left.end.x and rect.end.x < right.position.x and rect.position.y < 530.0:
				safe_middle = rect
				break
		# El mismo hueco de terreno, con apoyos nuevos. No mover llaves,
		# guardados ni repisas de premio que están en las orillas.
		for tile in stage.get_children():
			if tile is ForestPlatform and tile.position.x > left.end.x and tile.position.x + tile.dimensions.x < right.position.x \
					and not is_equal_approx(tile.position.y, safe_middle.position.y):
				stage.remove_child(tile)
				tile.queue_free()
		for j in range(stage.moving_platforms.size() - 1, -1, -1):
			var move := stage.moving_platforms[j]
			var x := move.definition.start_position.x
			if x < left.end.x or x > right.position.x:
				continue
			var rail := stage.get_child(move.get_index() - 1) as Line2D
			if rail != null:
				stage.remove_child(rail)
				rail.queue_free()
			stage.moving_platforms.remove_at(j)
			stage.remove_child(move)
			move.queue_free()
		# Los avisos de los antiguos transbordadores eran parte de los datos
		# de autoría. El nuevo aviso del descenso se ocupa de la misma zona.
		for hint_x in stage._route_hints.keys():
			if float(hint_x) > left.end.x - 460.0 and float(hint_x) < left.end.x + 95.0:
				stage._route_hints.erase(hint_x)
		var downhill := DESCENT.new()
		downhill.name = "Descent%d" % (descents.size() + 1)
		downhill.stage = stage
		downhill.configure(left.end.x, right.position.x, layout.level_number, safe_middle)
		add_child(downhill)
		descents.append(downhill)


func _build_phase_features(number: int) -> void:
	if number == 1:
		_install_choice_crest()
	elif number == 2:
		if descents.any(func(descend: DESCENT):
				return is_equal_approx(descend.position.x, SHELTER_CROSSING.LEFT)):
			shelter_crossing = SHELTER_CROSSING.new()
			shelter_crossing.name = "PasarelaDelNicho"
			shelter_crossing.stage = stage
			add_child(shelter_crossing)
		for i in ICICLE_SITES.size():
			var x: float = ICICLE_SITES[i]
			if stage.route_pacing != null:
				if stage.route_pacing.omits(x):
					continue
				x = stage.route_pacing.project(x)
			var alcove := ALCOVE.new()
			alcove.name = "GrutaCarambano%d" % (i + 1)
			alcove.configure(stage, x, i in [0, 3], i)
			add_child(alcove)
			alcoves.append(alcove)
			if i == ALCOVE.DECISION_VARIANT:
				var prizes: Dictionary = stage.get_meta(&"route_feature_pickups", {})
				prizes[Vector2(x - 118.0, 451.0)] = "refugio de carámbano"
				stage.set_meta(&"route_feature_pickups", prizes)
	elif number == 3:
		# Solo dos gargantas con una sola grieta y en suelo no reservado.
		# La repisa de llaves y el acercamiento al secreto conservan la ruta.
		for index in [0, 2]:
			if index >= descents.size() or descents[index].jump_gaps.size() != 1:
				continue
			var descent := descents[index]
			var cornice := CORNICE.new()
			cornice.name = "AristaQuebradiza%d" % (cornices.size() + 1)
			cornice.configure(stage, descent.position, descent.jump_gaps[0], index == 0, descent, index == 2)
			add_child(cornice)
			cornices.append(cornice)


func _build_forks(number: int) -> void:
	var descriptions: Array[Dictionary] = []
	for i in FORK_SITES[number - 1].size():
		var extent: Vector2 = FORK_SITES[number - 1][i]
		var fork := GLACIAL_FORK.new()
		fork.name = "EspolonesGlaciares%d" % (i + 1)
		fork.configure(stage, number, i, extent.x, extent.y, number == 3 and i == 0)
		add_child(fork)
		forks.append(fork)
		descriptions.append(fork.describe())
	stage.set_meta(&"campaign_forks_v1", descriptions)
	_place_fork_prizes.call_deferred()


func _build_high_pass(number: int) -> void:
	high_pass = HIGH_PASS.new()
	high_pass.name = "PasoAltoDeLaMontana"
	high_pass.configure(stage, number)
	add_child(high_pass)
	stage.set_meta(&"campaign_fork_routes_v2", [high_pass.describe(descents)])
	_place_high_pass_prize.call_deferred()


func _place_high_pass_prize() -> void:
	var core: PackedVector2Array = high_pass.tracks[high_pass.core_indices[1]]
	var target: Vector2 = core[1] - Vector2(0,48)
	var nearest: ForestCollectible
	var distance := INF
	for piece in stage.collectibles:
		if piece.position.x < high_pass.start.x+500 or piece.position.x > high_pass.merge.x-500 \
				or piece.get_meta(&"route_pickup","") != "derrape":
			continue
		var candidate := absf(piece.position.x-target.x)
		if candidate < distance:
			distance = candidate
			nearest = piece
	if is_instance_valid(nearest):
		nearest.position = target
		nearest.set_meta(&"route_pickup","paso alto de montaña")
	# El acceso se lee por el copo opcional sobre el primer peldaño:
	# otra pieza local, no una flecha ni una orden escrita.
	var entry: Vector2 = high_pass.tracks[0][1] - Vector2(0,46)
	nearest = null
	distance = INF
	for piece in stage.collectibles:
		if piece.position.x < high_pass.start.x or piece.position.x > high_pass.start.x+850 \
				or piece.get_meta(&"route_pickup","") != "derrape":
			continue
		var candidate := absf(piece.position.x-entry.x)
		if candidate < distance:
			distance = candidate
			nearest = piece
	if is_instance_valid(nearest):
		nearest.position = entry
		nearest.set_meta(&"route_pickup","entrada del paso alto")


func _place_fork_prizes() -> void:
	# La distribución general ya eligió sus IDs históricos: mover solo
	# una pieza de derrape de la ventana local evita reasignar los premios
	# de cresta, refugio, llave, etc. que pertenecen a los mecanismos previos.
	for fork in forks:
		var at: Vector2 = fork.position + fork.profiles[1][1] - Vector2(0, 46)
		var nearest: ForestCollectible
		var distance := INF
		for prize in stage.collectibles:
			if prize.position.x < fork.start.x or prize.position.x > fork.merge.x \
					or prize.get_meta(&"route_pickup", "") != "derrape":
				continue
			var d := absf(prize.position.x - at.x)
			if d < distance:
				distance = d
				nearest = prize
		if is_instance_valid(nearest):
			nearest.position = at
			nearest.set_meta(&"route_pickup", "espolón de hielo")


func _install_choice_crest() -> void:
	# La definición se encarga de la llave, su ID y la montaña.
	# Solo se sustituye el montacargas de ida de esta cresta concreta.
	for i in range(stage.moving_platforms.size() - 1, -1, -1):
		var old := stage.moving_platforms[i]
		if not is_equal_approx(old.definition.start_position.x, CHOICE_CREST.REPLACES):
			continue
		var rail := stage.get_child(old.get_index() - 1) as Line2D
		if rail != null:
			stage.remove_child(rail)
			rail.queue_free()
		stage.moving_platforms.remove_at(i)
		stage.remove_child(old)
		old.queue_free()
		stage._route_hints.erase(13105)
		stage._route_hints.erase(13105.0)
		choice_crest = CHOICE_CREST.new()
		choice_crest.name = "CrestaDeLaLlave"
		add_child(choice_crest)
		return


func camera_floor(feet: Vector2, viewport_height := 720.0) -> float:
	if is_instance_valid(expansion):
		var floor: float = expansion.camera_floor(feet, viewport_height)
		if is_finite(floor):
			return floor
	# En 4-2 la altura normal ya muestra el nicho. Solo un lienzo
	# compacto necesita ver su apoyo antes de decidir si bajar.
	var weight := _shelter_camera_weight(feet)
	if weight > 0.0 and viewport_height < 700.0:
		var normal_edge := feet.y - 240.0 + viewport_height * 0.5
		var advised_edge := shelter_crossing.position.y + SHELTER_CROSSING.RESTS[0].position.y + 27.0
		return lerpf(normal_edge, maxf(normal_edge, advised_edge), weight)
	# En 4-3 se conserva el encuadre anterior de los rescates.
	for cornice in cornices:
		var at := to_local(cornice.global_position)
		if absf(feet.x - at.x) < 510.0:
			var first := cornice.ledges[0].position.y
			var last := cornice.ledges[-1].position.y
			return at.y + maxf(first, last) + 35.0
	return -INF


func camera_preview_x(feet: Vector2, viewport_width: float) -> float:
	var weight := _shelter_camera_weight(feet)
	if weight <= 0.0 or viewport_width >= 1280.0:
		return -INF
	# En ancho reducido, el soporte derecho de la pasarela quedaría
	# tras Acción sin un pequeño vistazo horizontal. No cambia el zoom
	# ni sustituye la anticipación por movimiento del controlador.
	# El tope proporcional deja a Diego cerca del centro en 640 px;
	# allí importa el primer apoyo, no mostrar simultáneamente toda la salida.
	return minf(viewport_width * 0.10, (1280.0 - viewport_width) * 0.30) * weight


func _shelter_camera_weight(feet: Vector2) -> float:
	if shelter_crossing == null:
		return 0.0
	var offset := feet.x - shelter_crossing.position.x
	var entering := smoothstep(-240.0, -55.0, offset)
	var leaving := 1.0 - smoothstep(545.0, 725.0, offset)
	# Durante un salto alto la cámara vuelve progresivamente a Diego.
	return entering * leaving * smoothstep(555.0, 581.0, feet.y)


func _boost_descent_jump() -> void:
	if is_instance_valid(_hero):
		if is_instance_valid(expansion):
			expansion.boost_jump(_hero)
		if choice_crest != null:
			choice_crest.boost_jump(_hero)
		for descent in descents:
			descent.boost_jump(_hero)


func _make_snow_bay(at: Vector2, before: float, after: float) -> void:
	for child in stage.get_children():
		var tile := child as ForestPlatform
		if tile == null or not tile.visible or not tile.is_ground:
			continue
		if absf(tile.position.y - at.y) > 1.0 or tile.position.x >= at.x or tile.position.x + tile.dimensions.x <= at.x:
			continue
		var left := maxf(at.x - before, tile.position.x + 8.0)
		var right := minf(at.x + after, tile.position.x + tile.dimensions.x - 8.0)
		snow_bays.append(Rect2(left, at.y, right - left, 12.0))
		return


func _add_ice_segments(edge: Rect2) -> void:
	var x := edge.position.x
	for bay in snow_bays:
		if absf(edge.position.y - bay.position.y) > 1.0 or bay.end.x <= x or bay.position.x >= edge.end.x:
			continue
		var before := minf(edge.end.x, bay.position.x)
		if before > x:
			regions.append(Rect2(x, edge.position.y, before - x, edge.size.y))
		x = maxf(x, bay.end.x)
	if x < edge.end.x:
		regions.append(Rect2(x, edge.position.y, edge.end.x - x, edge.size.y))


func _ready() -> void:
	process_physics_priority = -6
	stage.biome_respawned.connect(_on_respawn)
	_install_glaze_sectors()


func _physics_process(delta: float) -> void:
	var player := stage.player
	if not is_instance_valid(player):
		return
	if _hero != player:
		if is_instance_valid(_hero) and _hero.jumped.is_connected(_boost_descent_jump):
			_hero.jumped.disconnect(_boost_descent_jump)
		_hero = player
		_hero.jumped.connect(_boost_descent_jump)
	bank.attach(player)
	var feet := player.position
	sliding = not player.dead and not player.celebrating and player.is_on_floor() and _region_at(feet)
	player.ice_rink_active = sliding
	if sliding and player.controls.enabled:
		bank.accelerate_descent(player, delta)
		if is_instance_valid(expansion):
			expansion.accelerate(player, delta)
		if high_pass != null:
			high_pass.accelerate(player, delta)
		for fork in forks:
			if fork.contact_index(player) >= 0:
				var upper_grade := fork.slope_at(player.global_position)
				if upper_grade != Vector2.INF:
					fork.push_downhill(player, upper_grade.y, delta)
				break
		if choice_crest != null:
			var grade := choice_crest.slope_at(player.global_position)
			if grade != Vector2.INF:
				choice_crest.push_downhill(player, grade.y, delta)
		for descent in descents:
			var surface := descent.touched(player.global_position)
			if surface != Vector2.INF:
				descent.push_downhill(player, surface.y, delta)
				break
	for descent in descents:
		descent.hint_at(feet)
	if not _seen and feet.x > 320.0:
		_seen = true
		# En 4-1 solo se explica al llegar a la bajada; no competir
		# con el borde de salto con dos carteles consecutivos.
		if stage.DEFINITION.level_number != 1:
			stage.hint_requested.emit(PHASE_HELP[stage.DEFINITION.level_number - 1])

	if not _bank_seen and feet.x > bank.position.x - 295.0 and feet.x < bank.position.x + bank.profile[-1].x:
		_bank_seen = true
		stage.hint_requested.emit("Suelta en la nieve para frenar. Salta al final de la curva para alcanzar la repisa." \
			if stage.DEFINITION.level_number == 1 else "Aprovecha la velocidad: salta en el borde alto de la curva. La pista de abajo sigue abierta.")


func _region_at(feet: Vector2) -> bool:
	# Dynamic colliders also need to obey authored snow, including a snow
	# bench built directly onto the sloping practice track in 4-1.
	if snow_at(feet):
		return false
	var world_feet := stage.to_global(feet)
	if is_instance_valid(expansion) and expansion.ice_at(feet):
		return true
	if high_pass != null and high_pass.slope_at(world_feet) != Vector2.INF:
		return true
	for fork in forks:
		if is_instance_valid(_hero) and _hero.is_on_floor() and fork.slope_at(world_feet) != Vector2.INF:
			return true
	if choice_crest != null:
		if choice_crest.rough_at(world_feet):
			return false
		if choice_crest.slope_at(world_feet) != Vector2.INF:
			return true
	if shelter_crossing != null:
		if shelter_crossing.rough_at(world_feet):
			return false
		if shelter_crossing.supports(world_feet):
			return true
	for alcove in alcoves:
		if alcove.supports(stage.to_global(feet)):
			return true
	for cornice in cornices:
		if cornice.supports(stage.to_global(feet)):
			return true
	if is_instance_valid(bank) and bank.supports(stage.to_global(feet)):
		return true
	for descent in descents:
		if descent.touched(stage.to_global(feet)) != Vector2.INF:
			return true
	for region in regions:
		if absf(feet.y - region.position.y) <= 5.0 and feet.x >= region.position.x and feet.x < region.end.x:
			return true
	return false


func snow_at(feet: Vector2) -> bool:
	for bay in snow_bays:
		if absf(feet.y - bay.position.y) <= 5.0 and feet.x >= bay.position.x and feet.x < bay.end.x:
			return true
	return false


func _on_respawn(_at: Vector2) -> void:
	sliding = false
	if is_instance_valid(_hero):
		_hero.ice_rink_active = false


func _exit_tree() -> void:
	if is_instance_valid(_hero):
		_hero.ice_rink_active = false


func _install_glaze_sectors() -> void:
	# La textura y el perfil son los mismos. Cada lienzo tiene sus límites
	# propios para que el renderer descarte los sectores fuera de cámara
	# en vez de enviar toda la pista de una fase larga en cada fotograma.
	var sectors: Dictionary = {}
	for run in regions:
		var x := run.position.x
		while x < run.end.x:
			var end := minf(x + GLAZE_SEGMENT, run.end.x)
			var sector := floori((x + end) / (2.0 * GLAZE_SECTOR))
			if not sectors.has(sector):
				sectors[sector] = []
			sectors[sector].append(Rect2(x, run.position.y, end - x, run.size.y))
			x = end
	for sector: int in sectors:
		var tile := Node2D.new()
		tile.name = "VetaGlaciar_%d" % sector
		tile.position.x = float(sector) * GLAZE_SECTOR
		tile.draw.connect(_draw_glaze_sector.bind(tile, sectors[sector]))
		add_child(tile)
	# Tras la veta y antes de construir peraltes: conserva el orden original.
	var snow := Node2D.new()
	snow.name = "NievePintada"
	snow.draw.connect(_draw_snow.bind(snow))
	add_child(snow)


func _draw_snow(snow: Node2D) -> void:
	for bay in snow_bays:
		if bay != ICE_BANK.LEARNING_SNOW:
			SURFACE.powder(snow, bay)


func _draw_glaze_sector(tile: Node2D, strips: Array) -> void:
	var lines := PackedVector2Array()
	for strip: Rect2 in strips:
		var x := strip.position.x - tile.position.x
		var b := strip.end.x - tile.position.x
		var y := strip.position.y
		var width := strip.size.x
		var cell := floori(strip.position.x / GLAZE_SEGMENT)
		var a := Vector2(x, y)
		var c := Vector2(b, y)
		SURFACE.glacier(tile, PackedVector2Array([a, a.lerp(c, 0.20), a.lerp(c, 0.63), c]),
			PackedFloat32Array([25.0, 28.0 + 3.5 * sin(float(cell) * 2.07), 29.0, 25.0]), float(cell) * 1.99, 0.86)
		if width > 64.0:
			var start := x + width * (0.32 + 0.08 * sin(float(cell) * 2.8))
			lines.append(Vector2(start, y + 11.0))
			lines.append(Vector2(minf(b - 4.0, start + 38.0), y + 7.0))
	if not lines.is_empty():
		tile.draw_multiline(lines, Color("d7edf3a0"), 1.8, true)
