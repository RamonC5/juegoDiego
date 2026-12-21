class_name CorazanVisual
extends Node2D
## Piezas raster con pivotes independientes: ninguna de ellas decide el daño.

const ART: Texture2D = preload("res://game/assets/textures/characters/corazan/parts_v001.png")
const ACTION := preload("res://game/features/bosses/guardian_action.gd")
const CUES := ["idle", "intro", "warn", "attack", "warn", "attack", "open", "hurt", "defeated"]
const READABILITY := preload("res://game/features/bosses/guardian_readability.gd")
# Crops en el atlas fuente 1536 × 1024. Los dos cuerpos comparten raíz, escala y encuadre.
const CROPS := [
	Rect2(22, 42, 450, 426), Rect2(534, 42, 450, 426), Rect2(1060, 83, 442, 342),
	Rect2(84, 558, 363, 427), Rect2(618, 588, 281, 344), Rect2(1058, 621, 432, 254),
]
var _action: ACTION
var _clarity: READABILITY
var claw_texture: Texture2D
var reduced_motion: bool = false
var _closed: Sprite2D
var _opening: Sprite2D
var _shoulder: Node2D
var _joint: Node2D
var _bell: Sprite2D
var _legs: Array[Node2D] = []
var _phase: float
var _pose: float
var _open_mix: float
var _wrist: float
var _weight: float


func _ready() -> void:
	var closed_art := _crop(0)
	var open_art := _crop(1)
	claw_texture = _crop(2)
	var leg_art := _crop(3)
	var bell_art := _crop(4)
	var arm_art := _crop(5)
	for i in 4:
		var root := Node2D.new()
		root.position = Vector2(-24 + i * 27, -51 - (i % 2) * 7)
		add_child(root)
		var leg := _sprite(root, leg_art, Vector2(-23, 25), Vector2(70, 65))
		leg.modulate = Color.WHITE if i % 2 == 0 else Color("baa3a4")
		_legs.append(root)
	_closed = _sprite(self, closed_art, Vector2(0, -117), Vector2(185, 164))
	_opening = _sprite(self, open_art, Vector2(0, -117), Vector2(185, 164))
	_bell = _sprite(self, bell_art, Vector2(49, -173), Vector2(54, 60))
	_shoulder = Node2D.new()
	_shoulder.position = Vector2(-32, -98)
	add_child(_shoulder)
	_sprite(_shoulder, arm_art, Vector2(-25, 2), Vector2(78, 40))
	_joint = Node2D.new()
	_joint.position = Vector2(-46, 1)
	_shoulder.add_child(_joint)
	_sprite(_joint, claw_texture, Vector2(-37, 1), Vector2(105, 75))
	_action = ACTION.new("corazan")
	add_child(_action)
	# La campana indica los dos tiempos del aviso, también con movimiento reducido.
	move_child(_bell, -1)
	_clarity = READABILITY.new()
	add_child(_clarity)
	reset_pose()


func _crop(index: int) -> Texture2D:
	var region := AtlasTexture.new()
	region.atlas = ART
	region.region = CROPS[index]
	region.filter_clip = true
	return region

func _sprite(parent: Node2D, art: Texture2D, at: Vector2, dimensions: Vector2) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = art
	sprite.position = at
	if art != null:
		var fit := dimensions / art.get_size()
		sprite.scale = Vector2.ONE * minf(fit.x, fit.y)
	sprite.material = READABILITY.material_for(art as AtlasTexture, "corazan", sprite.scale.x)
	parent.add_child(sprite)
	return sprite


func reset_pose() -> void:
	_phase = 0.0
	_open_mix = 0.0
	_pose = 0.0
	_wrist = 0.0
	_weight = 0.0
	scale = Vector2.ONE
	rotation = 0.0
	if _closed != null:
		_closed.modulate.a = 1.0
		_opening.modulate.a = 0.0
		advance_pose(0.0, CorazanBoss.State.WAITING, 0.0, 1.0, 0)


func advance_pose(delta: float, state: int, elapsed: float, warning: float, beats: int, phase: int = 1) -> void:
	var showing_pearl: bool = state in [CorazanBoss.State.OPEN, CorazanBoss.State.HURT, CorazanBoss.State.DEFEATED]
	_open_mix = move_toward(_open_mix, float(showing_pearl), delta * 8.0)
	_closed.modulate.a = 1.0 - _open_mix
	_opening.modulate.a = _open_mix
	var active := state != CorazanBoss.State.DEFEATED
	var flourish := float(active and not reduced_motion)
	_phase += delta * 3.2 * flourish
	var target := 0.0
	if state == CorazanBoss.State.CLAW_WARNING:
		target = 1.14 * smoothstep(0.0, warning * 0.76, elapsed)
	elif state == CorazanBoss.State.CLAW:
		target = -0.63 - BossBodyMotion.strike(elapsed, 0.11, 0.40) * 0.28
	elif state == CorazanBoss.State.BELL_WARNING:
		target = smoothstep(0.0, warning * 0.83, elapsed) * -0.22
	elif state == CorazanBoss.State.HURT:
		target = 0.31 + BossBodyMotion.recoil(elapsed, 0.73) * 0.27
	elif showing_pearl:
		target = 0.31
	_pose = BossBodyMotion.follow(_pose, target, 10.1, delta)
	_wrist = BossBodyMotion.follow(_wrist, _pose, 5.8, delta)
	_weight = BossBodyMotion.follow(_weight, _pose, 4.9, delta)
	var lean := _weight * flourish
	var shell_shift := Vector2(lean * 6.0, absf(lean) * 4.0 + sin(_phase) * 1.3 * flourish)
	_closed.position = Vector2(0, -117) + shell_shift
	_opening.position = _closed.position
	_bell.position = Vector2(49, -173) + shell_shift
	_shoulder.position = Vector2(-32, -98) + shell_shift
	_shoulder.rotation = _pose - (0.22 * _open_mix if state == CorazanBoss.State.OPEN else 0.0) + sin(_phase) * 0.055 * flourish
	var charge := 0.0
	if state in [CorazanBoss.State.CLAW_WARNING, CorazanBoss.State.BELL_WARNING]:
		charge = smoothstep(0.0, warning * 0.82, elapsed)
	_clarity.illuminate(_closed, _opening, _bell,
		READABILITY.light_for(phase, charge, state == CorazanBoss.State.HURT, elapsed, reduced_motion))
	_clarity.paint(_opening, "corazan", _open_mix if state == CorazanBoss.State.OPEN else 0.0)
	var settling := (_wrist - _pose) * 0.52
	_joint.rotation = -_pose * 0.36 + (settling + sin(_phase - 0.92) * 0.093) * flourish
	for i in _legs.size():
		var roll := lean * (float(i) - 1.5) * 0.065
		_legs[i].rotation = roll + sin(_phase + i * 1.3) * 0.064 * flourish
	_bell.rotation = 0.0
	if state == CorazanBoss.State.BELL_WARNING and beats > 0:
		var since := elapsed - (0.24 if beats == 1 else 0.90)
		# La campana hace dos movimientos visibles incluso sin sonido.
		_bell.rotation = (0.19 if reduced_motion else 0.45) * sin(clampf(since / 0.42, 0.0, 1.0) * TAU)
	var pattern := "claw" if state in [CorazanBoss.State.CLAW_WARNING, CorazanBoss.State.CLAW] else "wave"
	var alternate := _action.perform(CUES[state], pattern, phase, elapsed, charge, reduced_motion)
	_closed.visible = not alternate and _open_mix < 1.0
	_opening.visible = not alternate and _open_mix > 0.0
	_shoulder.visible = not alternate
	for leg in _legs:
		leg.visible = not alternate
	_bell.visible = state != CorazanBoss.State.DEFEATED
	if alternate:
		_bell.position = Vector2(49, -156) + shell_shift
	if state == CorazanBoss.State.DEFEATED:
		rotation = 0.0
	elif state == CorazanBoss.State.HURT:
		rotation = sin(clampf(elapsed / 0.9, 0.0, 1.0) * PI) * 0.045 * flourish
	else:
		rotation = move_toward(rotation, 0.0, delta * 0.12)
