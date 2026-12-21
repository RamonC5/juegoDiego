class_name NudorVisual
extends Node2D
## Cuatro poses raster con mallas y articulaciones independientes de la colisión.

const ACTION := preload("res://game/features/bosses/guardian_action.gd")
const CUES := ["idle", "intro", "warn", "attack", "warn", "attack", "open", "hurt", "defeated"]
const READABILITY := preload("res://game/features/bosses/guardian_readability.gd")
const ART: Texture2D = preload("res://game/assets/textures/characters/nudor/poses_v001.png")
var closed: EnemyVisual
var opened: EnemyVisual
var _opening: float = 0.0
var _pose: float = 0.0
var _wrists: float = 0.0
var _load: float = 0.0
var reduced_motion: bool = false
var _action: ACTION
var _clarity: READABILITY


func _ready() -> void:
	for id in ["nudor_closed", "nudor_open"]:
		var actor := EnemyVisual.new()
		add_child(actor)
		actor.configure(id, ART)
		# Cada celda mantiene una raíz común. El margen superior queda libre.
		actor.scale = Vector2.ONE * 0.62
		actor.position.y = 60.14
		if id == "nudor_closed":
			closed = actor
		else:
			opened = actor
	_action = ACTION.new("nudor")
	add_child(_action)
	_clarity = READABILITY.new()
	add_child(_clarity)
	reset_pose()


func reset_pose() -> void:
	_opening = 0.0
	_pose = 0.0
	_wrists = 0.0
	_load = 0.0
	rotation = 0.0
	scale = Vector2.ONE
	modulate = Color.WHITE
	if is_instance_valid(opened):
		opened.modulate.a = 0.0
		closed.modulate.a = 1.0
		advance_pose(0.0, NudorBoss.State.WAITING, 0.0, 1.0)


func advance_pose(delta: float, state: int, elapsed: float, warning: float, phase: int = 1) -> void:
	var exposing: bool = state in [NudorBoss.State.OPEN, NudorBoss.State.HURT, NudorBoss.State.DEFEATED]
	_opening = move_toward(_opening, 1.0 if exposing else 0.0, delta * 5.0)
	opened.modulate.a = _opening
	closed.modulate.a = 1.0 - _opening
	var target: float = 0.0
	if state in [NudorBoss.State.SLAM_WARNING, NudorBoss.State.SWEEP_WARNING]:
		target = 1.18 * smoothstep(0.0, warning * 0.78, elapsed)
	elif state in [NudorBoss.State.SLAM, NudorBoss.State.SWEEP]:
		target = -0.70 - 0.23 * BossBodyMotion.strike(elapsed, 0.13, 0.40)
	elif state == NudorBoss.State.HURT:
		target = 0.28 * BossBodyMotion.recoil(elapsed, 0.78)
	_pose = BossBodyMotion.follow(_pose, target, 8.5, delta)
	_wrists = BossBodyMotion.follow(_wrists, _pose, 5.2, delta)
	_load = BossBodyMotion.follow(_load, _pose, 3.8, delta)
	var accent := float(not reduced_motion)
	var compress := _load * 0.052 * accent
	var charge := target if state in [NudorBoss.State.SLAM_WARNING, NudorBoss.State.SWEEP_WARNING] else 0.0
	var light := READABILITY.light_for(phase, charge, state == NudorBoss.State.HURT, elapsed, reduced_motion)
	for actor in [closed, opened]:
		actor.set_combat_light(light)
		actor.reduced_motion = reduced_motion
		actor.advance(delta, 0.0, true, target != 0.0)
		var angles: PackedFloat32Array = actor.pose_angles.duplicate()
		# Hombros y muñecas tienen amplitudes distintas; las raíces respiran.
		angles[0] += _pose * 0.42
		angles[1] -= lerpf(_pose, _wrists, accent) * 0.31
		angles[2] -= _pose * 0.35
		angles[3] += lerpf(_pose, _wrists, accent) * 0.27
		if exposing:
			angles[0] -= 0.14 * _opening
			angles[2] += 0.16 * _opening
		actor._motion_material.set_shader_parameter("angles", angles)
		actor.position.x = _load * 7.0 * accent
		actor.position.y += 60.14 + compress * 36.0
		actor.scale = Vector2(0.62 * (1.0 + compress * 0.6), 0.62 * (1.0 - compress))
	if state == NudorBoss.State.HURT:
		rotation = BossBodyMotion.recoil(elapsed, 0.92) * 0.06 * accent
	elif state == NudorBoss.State.DEFEATED:
		rotation = 0.0
	else:
		rotation = BossBodyMotion.follow(rotation, _load * 0.052 * accent, 5.0, delta)
	var pattern := "slam" if state in [NudorBoss.State.SLAM_WARNING, NudorBoss.State.SLAM] else "sweep"
	var alternate := _action.perform(CUES[state], pattern, phase, elapsed, charge, reduced_motion)
	closed.visible = not alternate and _opening < 1.0
	opened.visible = not alternate and _opening > 0.0
	_clarity.paint(opened, "nudor", _opening if state == NudorBoss.State.OPEN else 0.0)
