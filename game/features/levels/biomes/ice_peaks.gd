class_name IcePeaksRuns
extends Node2D
## Pista del recorrido principal. Los transportes y el interior de los secretos
## conservan su propio soporte; no se modifican colisiones ni el terreno.

const ICE := Color("71c5dfb8")
const ICE_DARK := Color("367aa4b0")
const ICE_HIGHLIGHT := Color("dcf8ffd2")
const SNOW := Color("f5fcff")
const SNOW_SHADOW := Color("a6cde5")

var stage: ForestStage
var regions: Array[Rect2] = []
var snow_bays: Array[Rect2] = []
var _hero: DiegoPlayer
var _seen := false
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


func _physics_process(_delta: float) -> void:
	var player := stage.player
	if not is_instance_valid(player):
		return
	_hero = player
	var feet := player.position
	sliding = not player.dead and not player.celebrating and player.is_on_floor() and _region_at(feet)
	player.ice_rink_active = sliding
	if not _seen and feet.x > 320.0:
		_seen = true
		stage.hint_requested.emit("La pista de hielo no te deja parar. Salta para esquivar; suelta en la nieve blanca para frenar.")


func _region_at(feet: Vector2) -> bool:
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
		draw_rect(region, ICE_DARK)
		draw_rect(Rect2(region.position, Vector2(region.size.x, 7)), ICE)
		draw_line(region.position, Vector2(region.end.x, region.position.y), ICE_HIGHLIGHT, 2.0)
		for index in range(1, ceili(region.size.x / 196.0)):
			var x := region.position.x + float(index) * 196.0
			if x + 24.0 <= region.end.x:
				draw_line(Vector2(x, region.position.y + 5), Vector2(x + 24, region.position.y + 4), ICE_HIGHLIGHT, 1.5, true)
	for bay in snow_bays:
		draw_rect(bay, SNOW_SHADOW)
		var top := PackedVector2Array([bay.position])
		for index in range(1, 31):
			var t := float(index) / 31.0
			var height := sin(PI * t) * (12.0 + 3.2 * cos(float(index) * 1.6))
			top.append(Vector2(lerpf(bay.position.x, bay.end.x, t), bay.position.y - height))
		top.append(Vector2(bay.end.x, bay.position.y))
		top.append(Vector2(bay.end.x, bay.position.y + 9.0))
		top.append(bay.position + Vector2(0, 9))
		draw_colored_polygon(top, SNOW)
