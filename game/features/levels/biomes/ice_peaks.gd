class_name IcePeaksRuns
extends Node2D
## Valores locales del personaje, sin tocar su recurso compartido ni la física en aire.

const RUNS := {
	"world_04_level_01": [Rect2(1340, 600, 410, 20), Rect2(4690, 364, 505, 20)],
	"world_04_level_02": [Rect2(1350, 600, 360, 20), Rect2(1870, 600, 370, 20),
		Rect2(4900, 364, 525, 20)],
	"world_04_level_03": [Rect2(1370, 600, 470, 20), Rect2(5420, 270, 245, 20),
		Rect2(5700, 270, 410, 20)],
}
const ICE := Color("6bc9e1")
const ICE_DARK := Color("438cae")
const RIM := Color("e7fbff")

var stage: ForestStage
var regions: Array[Rect2] = []
var _hero: DiegoPlayer
var _dry: PlayerTuning
var _ice: PlayerTuning
var _seen: bool = false
var sliding: bool = false


static func install(target: ForestStage) -> void:
	var layout: Array = RUNS.get(target.DEFINITION.level_id, [])
	if layout.is_empty():
		return
	var course := IcePeaksRuns.new()
	course.name = "IcePeaksRuns"
	course.stage = target
	var pacing := target.route_pacing
	for rect: Rect2 in layout:
		if pacing != null:
			var start := pacing.project(rect.position.x)
			var end := pacing.project(rect.end.x)
			rect = Rect2(start, rect.position.y, end - start, rect.size.y)
		course.regions.append(rect)
	# Las otras dos llaves también se consiguen en hielo. Los márgenes de nieve
	# dejan llegar desde el elevador y frenar con espacio antes de cada borde.
	for key: Vector2 in target.DEFINITION.key_positions.slice(1):
		for crest in target.DEFINITION.recovery_platforms:
			if not is_equal_approx(key.y + 50.0, crest.position.y) \
					or key.x <= crest.position.x + 120.0 or key.x >= crest.end.x - 120.0:
				continue
			course.regions.append(Rect2(crest.position + Vector2(68.0, 0.0),
				Vector2(crest.size.x - 136.0, 20.0)))
			break
	target.set_meta("biome_view", course.regions[0].position - Vector2(90.0, 0.0))
	target.add_child(course)


func _ready() -> void:
	# La selección de la superficie va antes de la física del jugador, no un frame después.
	process_physics_priority = -6
	stage.biome_respawned.connect(_on_respawn)
	queue_redraw()


func _physics_process(_delta: float) -> void:
	var player := stage.player
	if not is_instance_valid(player):
		return
	if _hero != player:
		_hero = player
		_dry = player.tuning
		_ice = _dry.duplicate() as PlayerTuning
		_ice.acceleration *= 0.48
		_ice.braking *= 0.20
		_ice.run_speed *= 1.08
	# Un salto o un aterrizaje siguen usando los valores originales. Agacharse da
	# agarre extra para que el impulso no obligue a saltar desde el borde.
	var on_ice := not player.dead and not player.celebrating and player.is_on_floor() \
		and _region_at(player.position) and not player.controls.held(&"crouch")
	if not _seen and absf(player.position.x - regions[0].position.x + 170.0) < 140.0:
		_seen = true
		stage.hint_requested.emit("El hielo conserva el impulso. Suelta pronto o agáchate para frenar; los bordes blancos tienen agarre.")
	if on_ice != sliding:
		sliding = on_ice
		player.tuning = _ice if on_ice else _dry


func _region_at(feet: Vector2) -> bool:
	for region in regions:
		if absf(feet.y - region.position.y) <= 4.0 and feet.x >= region.position.x and feet.x < region.end.x:
			return true
	return false


func _on_respawn(_at: Vector2) -> void:
	if is_instance_valid(_hero) and _hero.tuning == _ice:
		_hero.tuning = _dry
	sliding = false


func _exit_tree() -> void:
	if is_instance_valid(_hero) and _hero.tuning == _ice:
		_hero.tuning = _dry


func _draw() -> void:
	for region in regions:
		draw_rect(region.grow_side(SIDE_TOP, -2.0), ICE_DARK)
		draw_rect(Rect2(region.position, Vector2(region.size.x, 11)), ICE)
		draw_line(region.position, Vector2(region.end.x, region.position.y), RIM, 3.0)
		for edge: float in [region.position.x, region.end.x]:
			for i in range(-2, 3):
				var x := edge + float(i) * 5.0
				draw_line(Vector2(x - 3.0, region.position.y), Vector2(x, region.position.y - 5.0), RIM, 2.0)
		for n in range(1, int(region.size.x / 34.0)):
			var x := region.position.x + float(n) * 34.0
			var y := region.position.y + (4.0 if n % 2 == 0 else 8.0)
			draw_line(Vector2(x - 5.0, y), Vector2(x + 13.0, y + 1.0),
				Color(0.86, 0.99, 1.0, 0.68), 2.0)
			if n % 3 == 0:
				draw_line(Vector2(x + 2.0, y + 1.0), Vector2(x + 8.0, y + 9.0),
					Color(0.59, 0.87, 0.93, 0.82), 2.0)
