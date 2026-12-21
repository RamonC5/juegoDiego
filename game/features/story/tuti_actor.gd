extends Node2D
## Tuti es actor de historia, nunca área de daño, enemigo o guardado.
## Marcha y abrazo conservan su hoja original. Las reacciones se alinean
## por las botas, no por el centro de los brazos extendidos.

const ATLAS := preload("res://game/assets/textures/characters/tuti/poses_v002.png")
const CELL := Vector2(256, 256)
const ROOT := Vector2(128, 241)
const HEIGHT_FACTOR := 0.55
const EXPRESSIONS := preload("res://game/assets/textures/remaster/tuti.webp")
const EXPRESSION_CELL := Vector2(320, 384)
const FEET := [Vector2(171, 375), Vector2(168, 375), Vector2(168, 375), Vector2(156, 375)]
enum Pose { REST, STEP_L, STEP_R, HUG, WORRIED, RELIEF, CHEER, WAVE }
const PAINT := preload("res://game/features/player/painted_light.gd")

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
	var light := ShaderMaterial.new()
	light.shader = preload("res://game/features/player/sprite_alpha.gdshader")
	_actor.material = light
	add_child(_actor)
	show_pose(0, true)


func _draw() -> void:
	PAINT.contact(self, 24.0)


func show_pose(number: int, faces_right: bool) -> void:
	if not is_instance_valid(_actor) or (_pose == number and _faces_right == faces_right):
		return
	_pose = number
	_faces_right = faces_right
	var reaction := number >= Pose.WORRIED
	var index := number % 4
	var cell := EXPRESSION_CELL if reaction else CELL
	var ratio := 124.0 / 363.0 if reaction else HEIGHT_FACTOR
	_actor.texture = EXPRESSIONS if reaction else ATLAS
	_actor.region_rect = Rect2(Vector2(index % 2, index >> 1) * cell, cell)
	_actor.offset = -FEET[index] if reaction else -ROOT
	_actor.scale = Vector2(ratio if faces_right else -ratio, ratio)


func walk_to(target: float, speed: float, delta: float, reduced: bool = false) -> bool:
	var old_x := position.x
	position.x = move_toward(position.x, target, speed * delta)
	var travel := position.x - old_x
	if absf(travel) > 0.01:
		_walking_phase = fposmod(_walking_phase + absf(travel) / 105.0, 1.0)
		var beat := floori(_walking_phase * 4.0)
		# Intercalar apoyo entre los dos extremos evita el salto de tijera.
		var step: int = [Pose.STEP_L, Pose.REST, Pose.STEP_R, Pose.REST][beat]
		show_pose(Pose.REST if reduced else step, travel > 0.0)
	else:
		show_pose(0, _faces_right)
	return is_equal_approx(position.x, target)
