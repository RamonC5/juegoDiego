class_name ForestSpringBranch
extends AnimatableBody2D
## La rama sostiene sin expulsar. Diego decide cuándo usar el salto normal.
## El anclaje raster queda quieto; solo cede el tramo con el apoyo unilateral.

const TIMED_IMPULSE := 1070.0
const EASY_IMPULSE := 900.0
const BEST_START := 0.13
const BEST_END := 0.53
const SUPPORT_WIDTH := 154.0

const FINISH := preload("res://game/features/levels/biomes/forest_mechanism_finish.gd")
const CANOPY_PAINT := preload("res://game/features/levels/biomes/forest_canopy_paint_v3.gd")
const _SOURCE := Rect2(0.007, 0.26, 0.987, 0.52)
var stage: ForestStage
var teaches_recovery := false
var illustrated_limb := false
var _used_landing := false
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


func recovery_open() -> bool:
	return not _used_landing and _load_time >= BEST_START and _load_time <= BEST_END


func rebound() -> float:
	if _used_landing:
		return 0.0
	var timed := recovery_open()
	if teaches_recovery:
		_used_landing = true
	_boosted = timed
	_release = 0.34
	queue_redraw()
	# Zero leaves the player's ordinary jump, including short-jump release.
	if teaches_recovery and not timed:
		return 0.0
	return TIMED_IMPULSE if timed else EASY_IMPULSE


func _physics_process(delta: float) -> void:
	var hero := stage.player
	var loaded := carries(hero)
	var was_loaded := _load_time > 0.0
	var was_releasing := _release > 0.0
	if not loaded and not was_loaded and not was_releasing and absf(_dip) < 0.01:
		return
	_load_time = minf(_load_time + delta, 1.0) if loaded else 0.0
	if not loaded:
		_used_landing = false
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
	_used_landing = false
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
	var bright := _boosted and _release > 0.0 or recovery_open()
	var tint := Color(1.11, 1.09, 0.88) if bright else Color.WHITE
	if illustrated_limb:
		_draw_illustrated_limb(tint)
		draw_set_transform(Vector2.ZERO)
		return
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
	if teaches_recovery:
		_draw_recovery_leaves()
	draw_set_transform(Vector2.ZERO)


func _draw_illustrated_limb(tint: Color) -> void:
	const STRIPS := 12
	# El borde opaco del musgo coincide con el apoyo. La madera del extremo
	# rígido anula el desplazamiento del cuerpo; el extremo sí cede con él.
	var height := 94.0
	var art := Rect2(-159.0, -height * FINISH.RIM, 246.0, height)
	# Sólo queda el hombro estático del tronco anterior, hasta el injerto.
	for i in 4:
		var a := float(i) / STRIPS
		var b := float(i + 1) / STRIPS
		FINISH.branch_ribbon(self, art, a, b,
			-_dip * (1.0 - smoothstep(0.0, 0.43, a)),
			-_dip * (1.0 - smoothstep(0.0, 0.43, b)), tint)
	CANOPY_PAINT.spring(self, _dip, tint)
	if teaches_recovery:
		_draw_recovery_shoots()


func _draw_recovery_shoots() -> void:
	# Dos brotes de la rama se abren cuando la madera recupera altura.
	# La silueta cambia también en gris; no es un contador ni una chispa.
	var outside := clampf(_load_time / BEST_START, 0.0, 1.0) * 0.18
	var opening := 1.0 if recovery_open() else outside
	var origin := Vector2(58.0, 0.0)
	var source := Rect2(31, 0, 109, 87)
	for side: float in [-1.0, 1.0]:
		draw_set_transform(Vector2(-anchor_side * origin.x, origin.y),
			-anchor_side * (side * lerpf(0.50, 1.04, opening) + 0.22),
			Vector2(-anchor_side * side, 1.0))
		var size := lerpf(18.0, 31.0, opening)
		draw_texture_rect_region(preload("res://game/assets/textures/environments/bosque_esmeralda/mechanisms/canopy_bud_v003.webp"),
			Rect2(-size * 0.67, -size, size, size * 0.86), source,
			Color("bcaf75").lerp(Color("f6f7c8"), opening), false, true)
	draw_set_transform(Vector2.ZERO)


func _draw_recovery_leaves() -> void:
	# Two shoots open with the branch: their silhouette, not only their hue,
	# distinguishes the timing window without a UI counter or extra input.
	var opening := 1.0 if recovery_open() else 0.18
	var stalk := Vector2(63.0, -6.0)
	var stem := stalk + Vector2(3.0, -14.0 - 4.0 * opening)
	draw_line(stalk, stem, Color("7eab36"), 3.2, true)
	for side in [-1.0, 1.0]:
		var leaf_tip := stem + Vector2(side * lerpf(3.0, 17.0, opening), -11.0 + opening * 4.5)
		var rib := stem.lerp(leaf_tip, 0.56)
		var pane := PackedVector2Array([stem, rib + Vector2(side * 3.0, -4.0), leaf_tip,
			rib + Vector2(-side * 2.5, 3.5)])
		draw_colored_polygon(pane, Color("e9ee9e") if recovery_open() else Color("8ba94c"))
		draw_line(stem, leaf_tip, Color("525d2a"), 1.2, true)


func _strand(t: float) -> Vector2:
	# La veta termina plana donde van los pies y conserva una raíz más gruesa.
	var load_weight := smoothstep(0.02, 0.43, t)
	return Vector2(lerpf(-158.0, 94.0, t), -7.0 - (1.0 - load_weight) * (22.0 + _dip))
