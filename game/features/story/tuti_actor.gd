extends Node2D
## Tuti es actor de historia, nunca área de daño, enemigo o guardado.
## Las cuatro poses originales tienen una raíz fija en los apoyos.

const ATLAS := preload("res://game/assets/textures/characters/tuti/poses_v001.png")
const CELL := Vector2(256, 256)
const ROOTS := [Vector2(131, 241), Vector2(124, 241), Vector2(130, 238), Vector2(117, 239)]
const HEIGHT_FACTOR := 0.55
var _actor: Sprite2D
var _walking_phase := 0.0
var _pose := -1
var _faces_right := true


func _ready() -> void:
	_actor = Sprite2D.new()
	_actor.texture = ATLAS
	_actor.region_enabled = true
	_actor.region_filter_clip_enabled = true
	_actor.centered = false
	_actor.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(_actor)
	show_pose(0, true)


func show_pose(number: int, faces_right: bool) -> void:
	if not is_instance_valid(_actor) or (_pose == number and _faces_right == faces_right):
		return
	_pose = number
	_faces_right = faces_right
	_actor.region_rect = Rect2(Vector2(number % 2, number >> 1) * CELL, CELL)
	_actor.offset = -ROOTS[number]
	_actor.scale = Vector2(HEIGHT_FACTOR if faces_right else -HEIGHT_FACTOR, HEIGHT_FACTOR)


func walk_to(target: float, speed: float, delta: float, reduced: bool = false) -> bool:
	var old_x := position.x
	position.x = move_toward(position.x, target, speed * delta)
	var travel := position.x - old_x
	if absf(travel) > 0.01:
		_walking_phase = fposmod(_walking_phase + absf(travel) / 53.0, 1.0)
		show_pose(0 if reduced else (1 if _walking_phase < 0.5 else 2), travel > 0.0)
	else:
		show_pose(0, _faces_right)
	return is_equal_approx(position.x, target)
