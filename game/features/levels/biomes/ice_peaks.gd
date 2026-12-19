class_name IcePeaksRuns
extends Node2D
## Pista del recorrido principal. Los transportes y el interior de los secretos
## conservan su propio soporte; las curvas opcionales se montan por separado.

const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const ICE_BANK := preload("res://game/features/levels/biomes/ice_banked_route.gd")

var stage: ForestStage
var regions: Array[Rect2] = []
var snow_bays: Array[Rect2] = []
var bank: ICE_BANK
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
	# Los tres claros nevados y la meta suman cuatro frenos; solo dos
	# de esos claros tienen guardado. Usar coordenadas ya compactadas.
	for at: Vector2 in target.authored_rest_positions():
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
	target.set_meta("biome_view", Vector2(1390.0, 600.0))
	target.add_child(course)
	course.bank = ICE_BANK.new()
	course.bank.name = "BankedRoute"
	course.bank.configure(layout.level_number, target)
	course.add_child(course.bank)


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
	_hero = player
	bank.attach(player)
	var feet := player.position
	sliding = not player.dead and not player.celebrating and player.is_on_floor() and _region_at(feet)
	player.ice_rink_active = sliding
	if sliding and player.controls.enabled:
		bank.accelerate_descent(player, delta)
	if not _seen and feet.x > 320.0:
		_seen = true
		stage.hint_requested.emit("La pista de hielo no te deja parar. Salta para esquivar; suelta en la nieve blanca para frenar.")

	if not _bank_seen and feet.x > bank.position.x - 295.0 and feet.x < bank.position.x + bank.profile[-1].x:
		_bank_seen = true
		stage.hint_requested.emit("Aprovecha la velocidad: salta en el borde alto de la curva. La pista de abajo sigue abierta.")


func _region_at(feet: Vector2) -> bool:
	if is_instance_valid(bank) and bank.supports(stage.to_global(feet)):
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
	# La huella deslizante queda a ras de roca; el hielo refracta algo de
	# la veta original, sin la barra luminosa continua que tapaba el arte.
	const SEGMENT := 210.0
	var x := run.position.x
	while x < run.end.x:
		var width := minf(SEGMENT, run.end.x - x)
		var n := floori(x / SEGMENT)
		var y := run.position.y
		var deep := 12.0 + 1.8 * sin(float(n) * 2.1)
		var top := PackedVector2Array([Vector2(x, y), Vector2(x + width, y),
			Vector2(x + width, y + deep - 2.0), Vector2(x + width * 0.64, y + deep),
			Vector2(x + width * 0.29, y + deep - 2.1), Vector2(x, y + deep - 1.0)])
		ART.facet(self, top, Rect2(x, y, width, deep), ART.GLACIER,
			Color(0.94, 1.0, 1.0, 0.90), Color(0.62, 0.87, 0.99, 0.29))
		if width > 28.0:
			var start := x + width * (0.18 + 0.11 * sin(float(n) * 2.3))
			var tip := minf(x + width - 2.0, start + 24.0 + 6.0 * cos(float(n)))
			draw_line(Vector2(start - 4.0, y + 3.8), Vector2(tip, y + 2.0),
				Color(0.88, 0.98, 1.0, 0.67), 1.4, true)
		x += width


func _draw_snow_bank(bay: Rect2) -> void:
	var y := bay.position.y
	var shadow := PackedVector2Array([Vector2(bay.position.x + 5.0, y), Vector2(bay.end.x - 3.0, y),
		Vector2(bay.end.x - 17.0, y + 13.0), Vector2(bay.position.x + 18.0, y + 12.0)])
	ART.facet(self, shadow, bay, ART.POWDER, Color("c2dfe9"), Color("6592ae"))
	var shape := PackedVector2Array([bay.position])
	for i in range(1, 23):
		var t := float(i) / 23.0
		var drift := sin(PI * t) * (9.0 + 2.7 * cos(t * TAU * 2.1) + 1.8 * sin(t * TAU * 3.3))
		shape.append(Vector2(lerpf(bay.position.x, bay.end.x, t), y - drift))
	shape.append(Vector2(bay.end.x, y))
	shape.append(Vector2(bay.end.x - minf(8.0, bay.size.x * 0.08), y + 7.0))
	shape.append(Vector2(bay.position.x + minf(13.0, bay.size.x * 0.08), y + 8.0))
	ART.facet(self, shape, Rect2(bay.position - Vector2(0, 13), Vector2(bay.size.x, 23)), ART.POWDER,
		Color.WHITE, Color("a6cadf"))
