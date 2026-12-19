class_name ForestVineCrossing
extends Node2D
## Cinco lianas independientes oscilan sobre el barranco.
## Diego salta, se agarra al nudo, se balancea y vuelve a saltar entre ellas.

signal fell

const BRANCH: Texture2D = preload("res://game/assets/textures/environments/bosque_esmeralda/mechanisms/root_bridge_v001.png")
const FIRST_VINE_X: float = 1700.0
const ANCHOR_XS: Array[float] = [1700.0, 2050.0, 2400.0, 2750.0, 3100.0]
const ANCHOR_Y: float = 110.0
const RAVINE_LEFT: float = 1900.0
const RAVINE_RIGHT: float = 3260.0

var vines: Array[ForestSwingingVine] = []
var player: DiegoPlayer
var gusts_enabled := false
var _wind_clock := 0.0
var _draw_frame := 0
var _wind_visible := false
var _intro_seen := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	z_index = -2
	for index in ANCHOR_XS.size():
		var vine := ForestSwingingVine.new()
		vine.position = Vector2(ANCHOR_XS[index], ANCHOR_Y)
		# Fases distintas: las lianas vecinas nunca se mueven como un bloque.
		vine.phase_offset = float(index) * 0.83
		add_child(vine)
		vines.append(vine)
	queue_redraw()


func attach_player(hero: DiegoPlayer) -> void:
	player = hero
	for vine in vines:
		if not hero.swinging_vines.has(vine):
			hero.swinging_vines.append(vine)


func enable_gusts(offset: float) -> void:
	gusts_enabled = true
	for i in vines.size():
		var vine := vines[i]
		vine.gust_side = 1.0 if i % 2 == 0 else -1.0
		vine.gust_offset = offset
		vine.reset_cycle()


func _physics_process(_delta: float) -> void:
	if not is_instance_valid(player) or player.dead or player.celebrating:
		return
	if gusts_enabled:
		_update_wind()
	if player.global_position.x > global_position.x + RAVINE_LEFT \
			and player.global_position.x < global_position.x + RAVINE_RIGHT \
			and player.global_position.y > 775.0:
		fell.emit()


func _update_wind() -> void:
	var local_x := player.global_position.x - global_position.x
	_wind_clock = vines[0].elapsed
	var near := local_x > FIRST_VINE_X - 740.0 and local_x < RAVINE_RIGHT + 610.0
	if _wind_visible != near or near and _draw_frame % 4 == 0:
		_wind_visible = near
		queue_redraw()
	_draw_frame += 1
	if not _intro_seen and local_x > FIRST_VINE_X - 340.0 and local_x < RAVINE_LEFT:
		_intro_seen = true
		var stage := get_parent() as ForestStage
		stage.hint_requested.emit("Viento entre lianas · Salta cuando las dos lianas se acerquen. Las hojas se mueven antes del soplo.")


func reset_vines() -> void:
	for vine in vines:
		vine.reset_cycle()


func _draw() -> void:
	# Rama de raíces y musgo del mismo atlas que puentes y plataformas.
	var source := Rect2(BRANCH.get_size() * Vector2(0.007, 0.26), BRANCH.get_size() * Vector2(0.987, 0.52))
	draw_texture_rect_region(BRANCH, Rect2(1430, ANCHOR_Y - 28, 1900, 72), source)

	if not _wind_visible or vines.is_empty():
		return
	var wind := vines[0].gust_at(_wind_clock + 0.29)
	for i in vines.size():
		var vine := vines[i]
		var tip := to_local(vine.grip_global_position())
		var lean := wind * vine.gust_side
		var twig := vine.position + Vector2(0, 36)
		draw_line(twig, twig + Vector2(35.0 * lean, 15.0), Color("9bba73"), 3.8, true)
		for j in 3:
			var p := tip + Vector2(sin(j * 2.8 + _wind_clock * 2.2) * 28.0 + lean * 53.0,
				-42.0 - 20.0 * j + cos(_wind_clock * 2.1 + j) * 12.0)
			var stem := Vector2(8.0 * signf(lean), -3.0).normalized()
			var normal := stem.orthogonal()
			draw_colored_polygon(PackedVector2Array([p - stem * 8.0, p + normal * 4.0,
				p + stem * 10.0, p - normal * 4.0]), Color(0.71, 0.82, 0.39, absf(lean) * 0.82))
