class_name PrologueTutiWalk
extends Node2D
## Marcha 2D sobre el raster publicado; (0,0) ancla la suela al suelo.
## El controlador conserva posición y reglas. Distancia ascendente en px recorridos.

const STORY_POSES := preload("res://game/features/story/tuti_actor.gd")
const ATLAS := preload("res://game/assets/textures/characters/tuti/poses_v002.png")
const DIEGO := preload("res://game/features/player/diego_frames.tres")
const TUNING := preload("res://game/features/player/default_tuning.tres")
const MATERIAL := preload("res://game/features/story/prologue_tuti_walk.gdshader")
const SIZE := 256.0
const ROOT := Vector2(128.0, 241.0)
const SCALE := 0.55
const STEP_SCALE := 0.68
const CELLS := 32
const SOLE_X := [-7.0, 27.0]
# Plantar/cargar/pasar, luego repetir sobre la pierna opuesta.
const WALK := &"walk"

static var _raster_mesh: ArrayMesh
var _actor: Node2D
var _story_pose: Node2D
var _travel := 0.0
var _faces_right := true
var _poses: Array[ShaderMaterial] = []
var _cycle_distance: float
var foot_offsets := PackedVector2Array([Vector2.ZERO, Vector2.ZERO])
var planted_foot := 0
var beat_index := 0


func _ready() -> void:
	_cycle_distance = TUNING.walk_speed * float(DIEGO.get_frame_count(WALK)) \
		/ DIEGO.get_animation_speed(WALK) * STEP_SCALE
	if _raster_mesh == null:
		_raster_mesh = _make_mesh()
	_actor = Node2D.new()
	add_child(_actor)
	for layer in [2, 1, 0]:
		var part := MeshInstance2D.new()
		part.mesh = _raster_mesh
		part.texture = ATLAS
		part.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		var material := ShaderMaterial.new()
		material.shader = MATERIAL
		material.set_shader_parameter("layer", layer)
		part.material = material
		_actor.add_child(part)
		_poses.append(material)
	_story_pose = STORY_POSES.new()
	add_child(_story_pose)
	_story_pose.hide()
	update_walk(0.0, false, true)


func stride_distance() -> float:
	return _cycle_distance


func show_pose(number: int, facing_right: bool) -> void:
	_actor.hide()
	_story_pose.show()
	_story_pose.show_pose(number, facing_right)


func walk_to(target: float, speed: float, delta: float, reduced: bool = false, look: int = 0) -> bool:
	var start := position.x
	position.x = move_toward(start, target, speed * delta)
	var dx := position.x - start
	var facing_right := (dx > 0.0 if absf(dx) > 0.025 else _faces_right) if look == 0 else look > 0
	update_walk(_travel + absf(dx), absf(dx) > 0.025,
		facing_right, 0.0, reduced, (dx > 0.0) != facing_right)
	return is_equal_approx(position.x, target)


func update_walk(distance: float, moving: bool, facing_right: bool, ground_slope: float = 0.0,
		reduced: bool = false, backwards: bool = false) -> void:
	_travel = distance
	_faces_right = facing_right
	_actor.show()
	_story_pose.hide()
	var side := 1.0 if facing_right else -1.0
	_actor.scale = Vector2(side * SCALE, SCALE)
	var phase := fposmod(distance, _cycle_distance) / _cycle_distance
	var step := _cycle_distance * 0.5
	planted_foot = 0 if phase < 0.5 else 1
	beat_index = mini(5, floori(phase * 6.0))
	for foot in 2:
		var cycle := fposmod(phase + float(foot) * 0.5, 1.0)
		var u := cycle * 2.0
		var forward := step * (0.5 - u)
		var lift := 0.0
		if u >= 1.0:
			var swing := u - 1.0
			# Continuidad de velocidad con el apoyo y levantamiento en arco.
			forward = step * (swing - 0.5) - step * sin(TAU * swing) / PI
			lift = (7.0 if reduced else 10.0) * pow(sin(PI * swing), 2.0)
		if backwards:
			forward = -forward
		if not moving:
			forward = 0.0
			lift = 0.0
		foot_offsets[foot] = Vector2(forward, side * ground_slope * (SOLE_X[foot] * SCALE + forward) - lift)
	var counter := sin(TAU * phase)
	for pose in _poses:
		pose.set_shader_parameter("step_a", foot_offsets[0] / SCALE)
		pose.set_shader_parameter("step_b", foot_offsets[1] / SCALE)
		pose.set_shader_parameter("arm_swing", counter * (6.0 if reduced else 14.0) if moving else 0.0)
		pose.set_shader_parameter("body_drop", 2.8 * pow(sin(TAU * phase), 2.0) if moving and not reduced else 0.0)


static func _make_mesh() -> ArrayMesh:
	var vertices := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for row in CELLS + 1:
		for col in CELLS + 1:
			var source := Vector2(col, row) * (SIZE / CELLS)
			var local := source - ROOT
			vertices.append(Vector3(local.x, local.y, 0.0))
			uvs.append(source / (SIZE * 2.0))
	for row in CELLS:
		for col in CELLS:
			var vertex := row * (CELLS + 1) + col
			indices.append_array(PackedInt32Array([
				vertex, vertex + 1, vertex + CELLS + 1,
				vertex + 1, vertex + CELLS + 2, vertex + CELLS + 1]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
