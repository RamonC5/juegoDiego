class_name ForestSpringBranch
extends AnimatableBody2D
## La rama sostiene sin expulsar. Diego decide cuándo usar el salto normal.
## El anclaje raster queda quieto; solo cede el tramo con el apoyo unilateral.

const TIMED_IMPULSE := 1070.0
const EASY_IMPULSE := 900.0
const BEST_START := 0.13
const BEST_END := 0.53
const SUPPORT_WIDTH := 154.0

const _SOURCE := Rect2(0.007, 0.26, 0.987, 0.52)
var stage: ForestStage
var anchor_side := -1.0
var rest_position: Vector2
var _load_time := 0.0
var _release := 0.0
var _dip := 0.0
var _boosted := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	process_physics_priority = -11
	sync_to_physics = true
	collision_layer = 1
	collision_mask = 0
	z_index = -1
	rest_position = position
	var support := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(SUPPORT_WIDTH, 19.0)
	support.shape = shape
	support.position.y = shape.size.y * 0.5
	support.one_way_collision = true
	support.one_way_collision_margin = 8.0
	add_child(support)
	queue_redraw()


func carries(hero: DiegoPlayer) -> bool:
	if not is_instance_valid(hero) or absf(hero.position.x - rest_position.x) > SUPPORT_WIDTH * 0.5 + 35.0 \
			or not hero.is_on_floor() or hero.dead or hero.celebrating:
		return false
	for i in hero.get_slide_collision_count():
		var contact := hero.get_slide_collision(i)
		if contact.get_collider() == self and contact.get_normal().y < -0.7:
			return true
	return false


func rebound() -> float:
	var timed := _load_time >= BEST_START and _load_time <= BEST_END
	_boosted = timed
	_release = 0.34
	queue_redraw()
	return TIMED_IMPULSE if timed else EASY_IMPULSE


func _physics_process(delta: float) -> void:
	var hero := stage.player
	var loaded := carries(hero)
	var was_loaded := _load_time > 0.0
	var was_releasing := _release > 0.0
	if not loaded and not was_loaded and not was_releasing and absf(_dip) < 0.01:
		return
	_load_time = minf(_load_time + delta, 1.0) if loaded else 0.0
	_release = maxf(0.0, _release - delta)
	var target := 0.0
	if _release > 0.0:
		# Resorte amortiguado, sin mover el punto de unión al tronco.
		var fraction := 1.0 - _release / 0.34
		target = -sin(fraction * TAU) * (1.0 - fraction) * 9.0
	elif loaded:
		var compression := clampf(_load_time / BEST_START, 0.0, 1.0)
		var recovery := clampf((_load_time - BEST_START) / (BEST_END - BEST_START), 0.0, 1.0)
		target = sin(compression * PI * 0.5) * lerpf(15.0, 5.0, recovery)
	_dip = move_toward(_dip, target, delta * 136.0)
	position = rest_position + Vector2(0.0, _dip)
	queue_redraw()


func reset_motion() -> void:
	_load_time = 0.0
	_release = 0.0
	_dip = 0.0
	_boosted = false
	position = rest_position
	reset_physics_interpolation()
	queue_redraw()


func _draw() -> void:
	var sign_x := -anchor_side
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(sign_x, 1.0))
	# Dibujar por tramos de UV continuos: no se reescala una tabla plana ni
	# se anima todo el árbol. El verde sobre los brotes acompaña al movimiento.
	const STRIPS := 12
	var bright := _boosted and _release > 0.0 or (_load_time >= BEST_START and _load_time <= BEST_END)
	var tint := Color(1.11, 1.09, 0.88) if bright else Color.WHITE
	var colors := PackedColorArray([tint, tint, tint, tint])
	for i in STRIPS:
		var t0 := float(i) / STRIPS
		var t1 := float(i + 1) / STRIPS
		var a := _strand(t0)
		var b := _strand(t1)
		var h0 := lerpf(53.0, 25.0, t0)
		var h1 := lerpf(53.0, 25.0, t1)
		var x0 := lerpf(_SOURCE.position.x, _SOURCE.end.x, t0)
		var x1 := lerpf(_SOURCE.position.x, _SOURCE.end.x, t1)
		draw_polygon(PackedVector2Array([a, b, b + Vector2(0.0, h1), a + Vector2(0.0, h0)]),
			colors, PackedVector2Array([Vector2(x0, _SOURCE.position.y), Vector2(x1, _SOURCE.position.y),
				Vector2(x1, _SOURCE.end.y), Vector2(x0, _SOURCE.end.y)]), RootBridge.TEXTURE)
	draw_set_transform(Vector2.ZERO)


func _strand(t: float) -> Vector2:
	# La veta termina plana donde van los pies y conserva una raíz más gruesa.
	var load_weight := smoothstep(0.02, 0.43, t)
	return Vector2(lerpf(-158.0, 94.0, t), -7.0 - (1.0 - load_weight) * (22.0 + _dip))
