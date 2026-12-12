class_name CampaignBoss
extends StaticBody2D
## Mecánica de combate independiente del raster y compartida por los seis guardianes.

signal health_changed(remaining: int, maximum: int)
signal warning_started(text: String)
signal defeated

enum State { WAITING, INTRO, WARNING, ATTACK, OPEN, HURT, DEFEATED }
# Pie vertical en la primera celda, pivote UV del miembro y ancla local.
const RIGS := {
	"escaral": [591.0, Vector2(0.75, 0.53), Vector2(-60, -79), 1.0],
	"ventisquin": [710.0, Vector2(0.34, 0.22), Vector2(47, -90), 1.0],
	"amatista": [697.0, Vector2(0.77, 0.50), Vector2(-43, -118), 1.0],
	"manglon": [603.0, Vector2(0.20, 0.54), Vector2(78, -61), -1.0],
	"alisol": [489.0, Vector2(0.16, 0.39), Vector2(47, -103), -1.0],
	"calderon": [563.0, Vector2(0.11, 0.56), Vector2(78, -66), -1.0],
}
const ALPHA := preload("res://game/features/bosses/corazan_alpha.gdshader")

var config: Dictionary
var hero: DiegoPlayer
var state: State = State.WAITING
var maximum_health: int = 4
var health: int
var attack: String = ""
var cycle: int
var elapsed: float
var focal_x: float
var traveling_x: float
var reduced_motion: bool
var _already_hit: bool
var _launches: Dictionary = {}
var _closed: Sprite2D
var _open: Sprite2D
var _limb: Sprite2D
var _mix: float
var _pose: float
var _color := Color("78ced0")
var _tracks: Array[float] = []
var _art_id: String
var _limb_at: Vector2
var _swing: float


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	collision_layer = 64
	collision_mask = 0
	_color = Color.html(str(config.get("color", "78ced0")))
	maximum_health = 5 if bool(config.get("final_phase", false)) else 4
	var collider := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(158, 177)
	collider.shape = shape
	collider.position = Vector2(6, -104)
	add_child(collider)
	var art := ResourceLoader.load(str(config.art)) as Texture2D
	var mat := ShaderMaterial.new()
	mat.shader = ALPHA
	_art_id = str(config.art).get_base_dir().get_file()
	var rig: Array = RIGS[_art_id]
	_closed = _piece(art, 0, Vector2.ZERO, Vector2(245, 220), mat)
	var body_y: float = -(float(rig[0]) - float(art.get_height()) / 2.0) * _closed.scale.y - 3.0
	_closed.position.y = body_y
	_open = _piece(art, 1, Vector2(0, body_y), Vector2(245, 220), mat)
	_limb_at = rig[2]
	_swing = rig[3]
	_limb = _piece(art, 2, _limb_at, Vector2(123, 108), mat)
	_limb.centered = false
	_limb.offset = -_limb.texture.get_size() * Vector2(rig[1])
	if _art_id in ["manglon", "calderon"]:
		move_child(_limb, _closed.get_index())

	reset_encounter()


func _piece(art: Texture2D, index: int, at: Vector2, dimensions: Vector2, mat: ShaderMaterial) -> Sprite2D:
	var texture := AtlasTexture.new()
	texture.atlas = art
	var cell := Vector2(art.get_width() / 3.0, art.get_height())
	texture.region = Rect2(Vector2(cell.x * index, 0), cell)
	texture.filter_clip = true
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.material = mat
	sprite.position = at
	var scale_fit := dimensions / cell
	sprite.scale = Vector2.ONE * minf(scale_fit.x, scale_fit.y)
	add_child(sprite)
	return sprite


func reset_encounter() -> void:
	health = maximum_health
	cycle = 0
	_mix = 0.0
	_pose = 0.0
	_launches.clear()
	attack = ""
	_enter(State.WAITING)
	_apply_pose(0.0)
	health_changed.emit(health, maximum_health)


func begin_encounter() -> void:
	if state == State.WAITING:
		_enter(State.INTRO)


func warning_seconds() -> float:
	return 1.65 if bool(config.get("final_phase", false)) and health <= 2 else 1.9


func _next_attack() -> void:
	var patterns: Array = config.attacks
	var index: int = cycle % patterns.size()
	attack = str(patterns[index])
	focal_x = clampf(hero.global_position.x, 170.0, 1100.0)
	traveling_x = global_position.x - 70.0
	_tracks.assign([330.0, 638.0, 873.0] if cycle % 2 == 0 else [225.0, 514.0, 821.0])
	_already_hit = false
	var warnings: Array = config.warning
	warning_started.emit(str(warnings[index]))
	_enter(State.WARNING)


func _enter(next: State) -> void:
	state = next
	elapsed = 0.0
	# Durante el viaje el cuerpo solo es decorativo; no deja un escudo invisible.
	set_deferred("collision_layer", 0 if state == State.ATTACK and attack in ["charge", "dive"] else 64)
	queue_redraw()


func receive_thrown_hit(object: ThrowableObject) -> void:
	if state != State.OPEN or not is_instance_valid(object) or not object.can_cause_thrown_damage():
		return
	var point := to_local(object.global_position)
	if absf(point.x) > 110.0 or point.y < -171.0 or point.y > -48.0:
		return
	var id := "%d:%d" % [object.get_instance_id(), object.launch_serial]
	if _launches.has(id):
		return
	_launches[id] = true
	health -= 1
	health_changed.emit(health, maximum_health)
	_enter(State.DEFEATED if health == 0 else State.HURT)
	if state == State.DEFEATED:
		defeated.emit()


func attack_boxes() -> Array[Rect2]:
	var boxes: Array[Rect2] = []
	if state not in [State.WARNING, State.ATTACK]:
		return boxes
	match attack:
		"strike":
			boxes.append(Rect2(focal_x - 74.0, 490.0, 148.0, 110.0))
		"dive":
			boxes.append(Rect2(focal_x - 90.0, 444.0, 180.0, 156.0))
		"pillars":
			for x in _tracks:
				boxes.append(Rect2(x - 60.0, 480.0, 120.0, 120.0))
		"charge":
			boxes.append(Rect2(traveling_x - 62.0, 550.0, 124.0, 50.0))
		"wave":
			boxes.append(Rect2(traveling_x - 60.0, 563.0, 120.0, 37.0))
	return boxes


func _physics_process(delta: float) -> void:
	if not is_instance_valid(hero) or hero.dead:
		return
	elapsed += delta
	match state:
		State.INTRO:
			if elapsed >= 1.6:
				_next_attack()
		State.WARNING:
			if elapsed >= warning_seconds():
				_enter(State.ATTACK)
		State.ATTACK:
			if attack in ["charge", "wave"]:
				traveling_x = move_toward(traveling_x, 154.0, delta * (490.0 if attack == "charge" else 360.0))
				if traveling_x <= 154.0:
					_enter(State.OPEN)
			elif elapsed >= 0.55:
				_enter(State.OPEN)
		State.OPEN, State.HURT:
			if elapsed >= (4.4 if state == State.OPEN else 0.9):
				cycle += 1
				_next_attack()
	if state == State.ATTACK and not _already_hit and not _behind_windbreak():
		var frame := Rect2(hero.global_position - Vector2(20, 82), Vector2(40, 82))
		for area in attack_boxes():
			if area.intersects(frame):
				_already_hit = true
				hero.take_damage(area.get_center())
				break
	_apply_pose(delta)
	queue_redraw()



func _behind_windbreak() -> bool:
	# La ráfaga de Alisol llega de la derecha; las dos rocas dan abrigo por el lado izquierdo.
	if _art_id != "alisol" or attack != "wave":
		return false
	var x := hero.global_position.x
	return hero.is_on_floor() and ((x >= 190 and x <= 267) or (x >= 506 and x <= 585))


func _apply_pose(delta: float) -> void:
	var showing: bool = state in [State.OPEN, State.HURT, State.DEFEATED]
	_mix = move_toward(_mix, float(showing), delta * 8.0)
	_open.modulate.a = _mix
	_closed.modulate.a = 1.0 - _mix
	var prepare := 0.0
	if state == State.WARNING:
		prepare = 0.83 * smoothstep(0.0, warning_seconds() * 0.8, elapsed)
	elif state == State.ATTACK:
		prepare = -0.5
	elif showing:
		prepare = 0.20
	_pose = move_toward(_pose, prepare, delta * 4.8)
	_limb.rotation = _pose * _swing + (0.0 if reduced_motion or state == State.DEFEATED else sin(elapsed * 4.0) * 0.08)
	_limb.modulate.a = 0.75 if showing else 1.0
	if state == State.ATTACK and attack == "charge":
		_closed.position.x = traveling_x - global_position.x
	elif state == State.ATTACK and attack == "dive" and not reduced_motion:
		_closed.position.x = lerpf(0.0, focal_x - global_position.x, sin(clampf(elapsed / 0.55, 0.0, 1.0) * PI))
	elif state == State.OPEN:
		_closed.position.x = 0.0
	else:
		_closed.position.x = move_toward(_closed.position.x, 0.0, delta * 1900.0)
	_limb.position.x = _closed.position.x + _limb_at.x
	if state == State.DEFEATED:
		_open.rotation = move_toward(_open.rotation, 0.14, delta * 0.42)
	else:
		_open.rotation = 0.0


func _draw() -> void:
	if state == State.WARNING and attack in ["wave", "charge"]:
		var x := traveling_x - global_position.x
		draw_arc(Vector2(x, -25), 27.0, PI, TAU, 22, Color("fff3c9"), 4.0, true)
		draw_arc(Vector2(x, -25), 42.0, PI, TAU, 22, _color, 4.0, true)
		return
	for bounds in attack_boxes():
		var p := to_local(bounds.position)
		if state == State.WARNING:
			var bar := Rect2(p + Vector2(0, bounds.size.y - 16), Vector2(bounds.size.x, 16))
			draw_rect(bar, Color("20263be6"))
			draw_rect(bar, Color("ffedc5"), false, 3.0)
		elif attack == "wave" and _art_id == "calderon":
			var at := p + Vector2(bounds.size.x / 2.0, bounds.size.y / 2.0)
			draw_circle(at, 24.0, _color)
			draw_arc(at, 19.0, elapsed * 10.0, elapsed * 10.0 + PI, 19, Color("ffe6a3"), 5.0, true)
		elif attack != "charge":
			var w := bounds.size.x
			var h := bounds.size.y
			var points := PackedVector2Array([p + Vector2(0, h), p + Vector2(w * 0.19, h * 0.48),
				p + Vector2(w * 0.44, 0), p + Vector2(w * 0.78, h * 0.34), p + Vector2(w, h)])
			draw_colored_polygon(points, _color)
			draw_polyline(points, Color("fff0ca"), 4.0, true)
