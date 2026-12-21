class_name IcePeaksRuns
extends Node2D
## Pista principal continua y descensos entre orillas reales.
## Los ascensos de llaves y los secretos conservan su propio soporte.

const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const DESCENT := preload("res://game/features/levels/biomes/ice_descent.gd")
const ICE_BANK := preload("res://game/features/levels/biomes/ice_banked_route.gd")
const ALCOVE := preload("res://game/features/levels/biomes/ice_icicle_alcove.gd")
const CORNICE := preload("res://game/features/levels/biomes/ice_cracking_cornice.gd")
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
var bank: ICE_BANK
var descents: Array[DESCENT] = []
var alcoves: Array[ALCOVE] = []
var cornices: Array[CORNICE] = []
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
	if number == 2:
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
			cornice.configure(stage, descent.position, descent.jump_gaps[0], index == 0)
			add_child(cornice)
			cornices.append(cornice)


func _boost_descent_jump() -> void:
	if is_instance_valid(_hero):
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
	queue_redraw()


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
		for descent in descents:
			var surface := descent.touched(player.global_position)
			if surface != Vector2.INF:
				descent.push_downhill(player, surface.y, delta)
				break
	for descent in descents:
		descent.hint_at(feet)
	if not _seen and feet.x > 320.0:
		_seen = true
		stage.hint_requested.emit(PHASE_HELP[stage.DEFINITION.level_number - 1])

	if not _bank_seen and feet.x > bank.position.x - 295.0 and feet.x < bank.position.x + bank.profile[-1].x:
		_bank_seen = true
		stage.hint_requested.emit("Suelta en la nieve para frenar, o mantén el impulso y salta en el último surco hasta la repisa alta." \
			if stage.DEFINITION.level_number == 1 else "Aprovecha la velocidad: salta en el borde alto de la curva. La pista de abajo sigue abierta.")


func _region_at(feet: Vector2) -> bool:
	# Dynamic colliders also need to obey authored snow, including a snow
	# bench built directly onto the sloping practice track in 4-1.
	if snow_at(feet):
		return false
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


func _draw() -> void:
	for region in regions:
		_draw_glaze(region)
	for bay in snow_bays:
		_draw_snow_bank(bay)


func _draw_glaze(run: Rect2) -> void:
	# La línea de contacto coincide con y del suelo. La cara azul continua
	# tapa la capa de nieve del atlas en tramos que realmente son hielo.
	const SEGMENT := 168.0
	var x := run.position.x
	var y := run.position.y
	var sparks := PackedVector2Array()
	while x < run.end.x:
		var width := minf(SEGMENT, run.end.x - x)
		var n := floori(x / SEGMENT)
		var a := Vector2(x, y)
		var b := Vector2(x + width, y)
		var deep := 29.0 + 2.7 * sin(float(n) * 2.1)
		var slab := PackedVector2Array([a, b, b + Vector2(0, 29),
			a.lerp(b, 0.73) + Vector2(0, deep - 4.0),
			a.lerp(b, 0.38) + Vector2(0, deep + 5.0), a + Vector2(0, 29)])
		ART.facet(self, slab, Rect2(x, y, width, maxf(34.0, deep + 5.0)), ART.GLACIER,
			Color("8dd9f6"), Color("254963"))
		if width > 31.0:
			var start := x + width * (0.25 + 0.13 * sin(float(n) * 2.3))
			var tip := minf(x + width - 2.0, start + 34.0 + 5.0 * cos(float(n)))
			sparks.append(Vector2(start - 4.0, y + 9.0))
			sparks.append(Vector2(tip, y + 5.8))
			sparks.append(Vector2(start + 8.0, y + 14.0))
			sparks.append(Vector2(minf(x + width - 1.0, tip + 7.0), y + 11.6))
		x += width
	draw_line(Vector2(run.position.x, y + 3.4), Vector2(run.end.x, y + 3.4), Color("27475ede"), 4.4, true)
	draw_line(Vector2(run.position.x, y + 0.35), Vector2(run.end.x, y + 0.35), Color("c2f0ff"), 2.3, true)
	if not sparks.is_empty():
		draw_multiline(sparks, Color("ddf7ffba"), 1.7, true)


func _draw_snow_bank(bay: Rect2) -> void:
	# La nieve no brilla como el hielo, ni dibuja una colina que el pie no
	# podría pisar. El volumen y el grano quedan debajo del borde físico.
	var y := bay.position.y
	var width := bay.size.x
	var deep := 36.0
	var shape := PackedVector2Array([bay.position, Vector2(bay.end.x, y)])
	for i in range(1, 21):
		var t := 1.0 - float(i) / 21.0
		var drift := (17.0 + 5.0 * cos(t * TAU * 2.1) + 2.6 * sin(t * TAU * 3.3)) * sin(PI * t)
		shape.append(Vector2(lerpf(bay.position.x, bay.end.x, t), y + 11.0 + drift))
	shape.append(Vector2(bay.position.x, y + 10.0))
	ART.facet(self, shape, Rect2(bay.position, Vector2(width, deep)), ART.POWDER,
		Color("fff4df"), Color("b4c5d5"))
	draw_line(Vector2(bay.position.x + 0.5, y + 1.75), Vector2(bay.end.x - 0.5, y + 1.75),
		Color("e4ded0"), 3.0, true)
	for i in floori(width / 13.0):
		var point := Vector2(bay.position.x + 6.0 + i * 13.0, y + 5.5 + 6.4 * (sin(i * 5.07) + 1.0) * 0.5)
		draw_circle(point, 0.8 + (i % 3) * 0.33, Color("728a9b71") if i % 4 != 0 else Color("fff7e9"),
			true, -1.0, true)
