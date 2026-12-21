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
# Carga del apoyo, respiración en px, rapidez y eco del apéndice.
# Las aves tienen un batido más amplio que la cola de los apoyados.
const MOTION := {
	"escaral": Vector4(0.070, 2.0, 4.7, 0.34),
	"ventisquin": Vector4(0.095, 3.2, 5.2, 0.24),
	"amatista": Vector4(0.054, 7.0, 6.6, 0.63),
	"manglon": Vector4(0.072, 2.8, 3.6, 0.41),
	"alisol": Vector4(0.052, 6.0, 5.7, 0.55),
	"calderon": Vector4(0.088, 2.4, 4.0, 0.46),
}
const ACTION := preload("res://game/features/bosses/guardian_action.gd")
const CUES := ["idle", "intro", "warn", "attack", "open", "hurt", "defeated"]
const READABILITY := preload("res://game/features/bosses/guardian_readability.gd")
# Cambio de silueta por biome y por pose: carga, golpe, apertura. Sin desplazamiento físico.
const POSTURE := {
	"escaral": Vector3(0.13, -0.07, 0.18),
	"ventisquin": Vector3(0.16, -0.11, 0.21),
	"amatista": Vector3(0.19, -0.18, 0.28),
	"manglon": Vector3(0.14, -0.09, 0.18),
	"alisol": Vector3(0.22, -0.17, 0.25),
	"calderon": Vector3(0.14, -0.14, 0.28),
}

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
var rhythm := BossRhythm.new()
var _open_recoil: float
var _closed: Sprite2D
var _open: Sprite2D
var _limb: Sprite2D
var _mix: float
var _pose: float
var _follow_through: float
var _weight: float
var _breath: float
var _body_home: float
var _body_scale: Vector2
var _closed_x: float
var _color := Color("78ced0")
var _tracks: Array[float] = []
var _art_id: String
var _limb_at: Vector2
var _swing: float
var _action: ACTION
var _clarity: READABILITY


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	collision_layer = 64
	collision_mask = 0
	_color = Color.html(str(config.get("color", "78ced0")))
	var collider := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(158, 177)
	collider.shape = shape
	collider.position = Vector2(6, -104)
	add_child(collider)
	var art := ResourceLoader.load(str(config.art)) as Texture2D
	_art_id = str(config.art).get_base_dir().get_file()
	maximum_health = int(BossRhythm.HEALTH[_art_id])
	var rig: Array = RIGS[_art_id]
	_closed = _piece(art, 0, Vector2.ZERO, Vector2(245, 220))
	_body_home = -(float(rig[0]) - float(art.get_height()) / 2.0) * _closed.scale.y - 3.0
	_body_scale = _closed.scale
	_closed.position.y = _body_home
	_open = _piece(art, 1, Vector2(0, _body_home), Vector2(245, 220))
	_limb_at = rig[2]
	_swing = rig[3]
	_limb = _piece(art, 2, _limb_at, Vector2(123, 108))
	_limb.centered = false
	_limb.offset = -_limb.texture.get_size() * Vector2(rig[1])
	if _art_id in ["manglon", "calderon"]:
		move_child(_limb, _closed.get_index())

	_action = ACTION.new(_art_id)
	add_child(_action)
	_clarity = READABILITY.new()
	add_child(_clarity)
	reset_encounter()


func _piece(art: Texture2D, index: int, at: Vector2, dimensions: Vector2) -> Sprite2D:
	var texture := AtlasTexture.new()
	texture.atlas = art
	var cell := Vector2(art.get_width() / 3.0, art.get_height())
	texture.region = Rect2(Vector2(cell.x * index, 0), cell)
	texture.filter_clip = true
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.position = at
	var scale_fit := dimensions / cell
	sprite.scale = Vector2.ONE * minf(scale_fit.x, scale_fit.y)
	sprite.material = READABILITY.material_for(texture, _art_id, sprite.scale.x)
	add_child(sprite)
	return sprite


func reset_encounter() -> void:
	health = maximum_health
	cycle = 0
	_mix = 0.0
	_pose = 0.0
	_follow_through = 0.0
	_weight = 0.0
	_breath = 0.0
	_closed_x = 0.0
	_open.rotation = 0.0
	rhythm.reset()
	_open_recoil = 0.0
	attack = ""
	_enter(State.WAITING)
	_apply_pose(0.0)
	health_changed.emit(health, maximum_health)


func begin_encounter() -> void:
	if state == State.WAITING:
		_enter(State.INTRO)


func combat_phase() -> int:
	return BossRhythm.phase_for(_art_id, health, maximum_health)


func warning_seconds() -> float:
	var base := 1.86 if combat_phase() == 1 else 1.65
	# El aviso de las columnas reserva margen para elegir y alcanzar un hueco.
	if attack == "pillars":
		base += 0.18
	return maxf(1.40, base - 0.09 * rhythm.warning_index())


func opening_hit_limit() -> int:
	return 1 if combat_phase() == 3 else 2


func _opening_time() -> float:
	return 3.7 if opening_hit_limit() == 1 else 4.8


func _next_attack() -> void:
	_warn(rhythm.start(_art_id, config.attacks, cycle, combat_phase()))


func _warn(pattern: String) -> void:
	attack = pattern
	focal_x = clampf(hero.global_position.x, 170.0, 1100.0)
	traveling_x = global_position.x - 70.0
	_tracks.assign([330.0, 638.0, 873.0] if (cycle + rhythm.warning_index()) % 2 == 0
		else [225.0, 514.0, 821.0])
	_already_hit = false
	var index: int = config.attacks.find(attack)
	_enter(State.WARNING)
	var message := str(config.warning[index]) if index >= 0 else (
		"Las grietas se iluminan: quédate en un hueco hasta que baje el calor.")
	warning_started.emit(message)


func _finish_attack() -> void:
	var pattern := rhythm.following()
	if pattern.is_empty():
		_enter(State.OPEN)
	else:
		_warn(pattern)


func _enter(next: State) -> void:
	state = next
	elapsed = 0.0
	if state == State.OPEN:
		rhythm.begin_opening()
		_open_recoil = 0.0
	# Durante el viaje el cuerpo solo es decorativo; no deja un escudo invisible.
	set_deferred("collision_layer", 0 if state == State.ATTACK and attack in ["charge", "dive"] else 64)
	queue_redraw()


func receive_thrown_hit(object: ThrowableObject) -> void:
	if state != State.OPEN or not is_instance_valid(object) or not object.can_cause_thrown_damage():
		return
	var point := to_local(object.global_position)
	if absf(point.x) > 110.0 or point.y < -171.0 or point.y > -48.0:
		return
	if not rhythm.accept_throw(object, opening_hit_limit()):
		return
	var before := combat_phase()
	health = maxi(0, health - 1)
	health_changed.emit(health, maximum_health)
	if health == 0:
		_enter(State.DEFEATED)
		defeated.emit()
	elif rhythm.opening_full(opening_hit_limit()) or combat_phase() != before:
		_enter(State.HURT)
	else:
		_open_recoil = 0.32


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


func travel_end_x() -> float:
	return 154.0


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
				var speed := (490.0 if attack == "charge" else 360.0) + 35.0 * (combat_phase() - 1)
				var endpoint := travel_end_x()
				traveling_x = move_toward(traveling_x, endpoint, delta * speed)
				if traveling_x <= endpoint:
					_finish_attack()
			elif elapsed >= 0.55:
				_finish_attack()
		State.OPEN, State.HURT:
			if elapsed >= (_opening_time() if state == State.OPEN else 0.9):
				cycle += 1
				_next_attack()
	if state == State.ATTACK and not _already_hit and not _behind_windbreak():
		var frame := Rect2(hero.global_position - Vector2(20, 82), Vector2(40, 82))
		for area in attack_boxes():
			if area.intersects(frame):
				_already_hit = true
				hero.take_damage(area.get_center())
				break
	_open_recoil = maxf(0.0, _open_recoil - delta)
	_apply_pose(delta)
	queue_redraw()



func _behind_windbreak() -> bool:
	# La ráfaga de Alisol llega de la derecha; las dos rocas dan abrigo por el lado izquierdo.
	if _art_id != "alisol" or attack != "wave":
		return false
	var x := hero.global_position.x
	return hero.is_on_floor() and ((x >= 190 and x <= 267) or (x >= 506 and x <= 585))


func _apply_pose(delta: float) -> void:
	var profile: Vector4 = MOTION[_art_id]
	var showing: bool = state in [State.OPEN, State.HURT, State.DEFEATED]
	_mix = move_toward(_mix, float(showing), delta * 8.0)
	_open.modulate.a = _mix
	_closed.modulate.a = 1.0 - _mix
	var prepare := 0.0
	var posture: Vector3 = POSTURE[_art_id]
	if state == State.WARNING:
		prepare = (0.90 + posture.x) * smoothstep(0.0, warning_seconds() * 0.73, elapsed)
	elif state == State.ATTACK:
		prepare = -0.57 + posture.y - 0.32 * BossBodyMotion.strike(elapsed, 0.12, 0.42)
	elif state == State.HURT:
		prepare = 0.2 + 0.36 * BossBodyMotion.recoil(elapsed, 0.7)
	elif showing:
		prepare = 0.20 + 0.36 * BossBodyMotion.recoil(0.32 - _open_recoil, 0.32) if _open_recoil > 0 else 0.20
	_pose = BossBodyMotion.follow(_pose, prepare, profile.z * 2.4, delta)
	_follow_through = BossBodyMotion.follow(_follow_through, _pose, profile.z, delta)
	var secondary := float(not reduced_motion and state != State.DEFEATED)
	_breath = fposmod(_breath + delta * (1.3 + profile.z * 0.16), TAU)
	_weight = BossBodyMotion.follow(_weight, _pose, 7.0, delta)
	var breathe := sin(_breath) * secondary
	var compress: float = (_weight * profile.x + breathe * 0.015) * secondary
	var lift: float = breathe * profile.y * 0.72
	var lean: float = _weight * -_swing * 0.066 * secondary
	# Ubica el apoyo real debajo de la forma al comprimir el pecho.
	var shape := Vector2(1.0 + compress * 0.52, 1.0 - compress)
	var rooted_y := _body_home * shape.y + lift
	if state == State.ATTACK and attack == "charge":
		_closed_x = traveling_x - global_position.x
	elif state == State.ATTACK and attack == "dive" and not reduced_motion:
		var dive := sin(clampf(elapsed / 0.55, 0.0, 1.0) * PI)
		_closed_x = (focal_x - global_position.x) * dive
		rooted_y -= 14.0 * dive
	else:
		_closed_x = BossBodyMotion.follow(_closed_x, 0.0, 20.0, delta)
	var shifted := _weight * _swing * 6.0 * secondary
	_closed.position = Vector2(_closed_x + shifted, rooted_y)
	# La abertura dibujada sigue en la zona que recibe el lanzamiento.
	_open.position = Vector2(shifted, _body_home * shape.y + lift)
	_closed.scale = _body_scale * shape
	_open.scale = _body_scale * shape
	_closed.rotation = lean
	if state == State.DEFEATED:
		_open.rotation = BossBodyMotion.follow(_open.rotation, 0.14, 2.4, delta)
	else:
		_open.rotation = lean
	var joint_offset := lerpf(_closed.position.x, _open.position.x, _mix)
	if absf(_closed_x) > 65.0 and showing:
		joint_offset = _closed.position.x if _mix < 0.5 else _open.position.x
	_limb.position = Vector2(joint_offset + _limb_at.x, _limb_at.y + rooted_y - _body_home)
	var trailing := (_follow_through - _pose) * profile.w + breathe * 0.075
	var release := posture.z * _mix if state == State.OPEN else 0.0
	_limb.rotation = (_pose - release + trailing * secondary) * _swing
	if state == State.OPEN:
		_limb.position.x += absf(_limb_at.x) * 0.14 * signf(_limb_at.x) * _mix
	var charge := prepare if state == State.WARNING else 0.0
	var light := READABILITY.light_for(combat_phase(), charge, state == State.HURT or _open_recoil > 0.0,
		0.32 - _open_recoil if _open_recoil > 0.0 else elapsed, reduced_motion)
	# La malla de ataque sigue al cuerpo viajero. El núcleo vulnerable conserva
	# su ancla y el controlador decide si se puede dar por válido un lanzamiento.
	var cue: String = "hurt" if state == State.OPEN and _open_recoil > 0.0 else CUES[state]
	var time := 0.32 - _open_recoil if state == State.OPEN and _open_recoil > 0.0 else elapsed
	var travel := Vector2(_closed.position.x, rooted_y - _body_home) if not showing else Vector2.ZERO
	var alternate := _action.perform(cue, attack, combat_phase(), time, charge, reduced_motion, travel)
	_closed.visible = not alternate and _mix < 1.0
	_open.visible = not alternate and _mix > 0.0
	_limb.visible = not alternate
	_clarity.illuminate(_closed, _open, _limb, light)
	_clarity.paint(_open, _art_id, _mix if state == State.OPEN else 0.0)
	_limb.modulate.a = lerpf(1.0, 0.83, _mix)
	if absf(_closed_x) > 65.0 and showing:
		_limb.modulate.a *= absf(2.0 * _mix - 1.0)


func _draw() -> void:
	if state == State.WARNING and attack in ["wave", "charge"]:
		var x := traveling_x - global_position.x
		var horn := Vector2(x, -25)
		draw_arc(horn, 33.0, PI, TAU, 22, Color("292137"), 7.0, true)
		draw_arc(horn, 33.0, PI, TAU, 22, Color("fff3c9"), 3.2, true)
		if attack == "wave":
			var lane_y := to_local(Vector2(0, 582)).y
			for dx in range(int(travel_end_x()) + 15, int(traveling_x), 83):
				var at := Vector2(to_local(Vector2(dx, 0)).x, lane_y)
				var wave_tip := PackedVector2Array([at + Vector2(9, -6), at, at + Vector2(9, 6)])
				draw_polyline(wave_tip, Color("282438"), 5.5, true)
				draw_polyline(wave_tip, Color("fff3c9"), 2.2, true)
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
