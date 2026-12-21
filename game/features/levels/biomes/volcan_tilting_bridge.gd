extends Node2D
## Single rigid deck with an angular spring at its pivot. The visible deck and its
## walkable face share the AnimatableBody2D transform; only the chains flex.
signal anchor_failed
signal tension_started

@export var span := 216.0
@export var breakable := false
@export var player_mass := 1.0
@export var enemy_mass := 1.15
@export var ground_layer := 1
@export var deck_texture: Texture2D
@export var pivot_texture: Texture2D
@export var chain_texture: Texture2D
var player: CharacterBody2D
var enemy: Node2D
var deck_body: AnimatableBody2D
var warning_progress := 0.0
var anchor_broken := false

const STOP := 0.54
const FAILED_STOP := 0.89
const SLIP := 0.30
const CABLE_X := 0.42
var _angle := 0.0
var _omega := 0.0
var _phase := 0.0
var _failure_side := 1.0
var _strain_latched := false
var _anchor_committed := false
var _audio: AudioStreamPlayer2D
var _creak: AudioStreamWAV
var _snap: AudioStreamWAV


func _ready() -> void:
	deck_body = AnimatableBody2D.new()
	deck_body.name = "Deck"
	deck_body.collision_layer = ground_layer
	deck_body.collision_mask = 0
	deck_body.set_meta(&"volcan_tilt_surface", self)
	deck_body.sync_to_physics = true
	var shape := RectangleShape2D.new()
	shape.size = Vector2(span, 12.0)
	var collision := CollisionShape2D.new()
	collision.shape = shape
	collision.position.y = 6.0
	collision.one_way_collision = true
	collision.one_way_collision_margin = 8.0
	deck_body.add_child(collision)
	add_child(deck_body)
	var visuals := Node2D.new()
	visuals.draw.connect(_draw_deck.bind(visuals))
	deck_body.add_child(visuals)
	_audio = AudioStreamPlayer2D.new()
	_audio.volume_db = -14
	_audio.max_distance = 720.0
	add_child(_audio)
	_creak = _sound(false)
	_snap = _sound(true)


func angle_degrees() -> float:
	return rad_to_deg(_angle)


func surface_point(x_local: float) -> Vector2:
	return deck_body.to_global(Vector2(x_local, 0.0))


func reset_bridge() -> void:
	_angle = 0.0
	_omega = 0.0
	warning_progress = 0.0
	anchor_broken = false
	_failure_side = 1.0
	_strain_latched = false
	_anchor_committed = false
	if is_instance_valid(deck_body):
		deck_body.rotation = 0.0
		_audio.stop()
	queue_redraw()


func _supported(body: CharacterBody2D) -> bool:
	if not is_instance_valid(body) or not body.is_on_floor():
		return false
	for index in body.get_slide_collision_count():
		var contact := body.get_slide_collision(index)
		if contact.get_collider() == deck_body and contact.get_normal().dot(Vector2.UP) > 0.6:
			return true
	return false


func slope_target(before_input: float, after_input: float, axis: float, delta: float) -> float:
	var steepness := clampf((absf(_angle) - SLIP) / (STOP - SLIP), 0.0, 1.0)
	if steepness <= 0.0:
		return after_input
	var downhill := signf(_angle)
	# Lose static grip progressively. Neutral can slide; deliberate uphill input
	# still counters it, and an intentional downhill run is never slowed.
	var counter := 1.0 - clampf(-axis * downhill, 0.0, 1.0) * 0.80
	var drift := lerpf(downhill * 152.0 * counter * smoothstep(0.0, 0.9, steepness), before_input, exp(-26.0 * delta) * 0.25)
	var assisted := lerpf(after_input, drift, minf(1.0, steepness * 1.25))
	if axis * downhill > 0.0:
		return downhill * maxf(assisted * downhill, after_input * downhill)
	return assisted

func _lever(at: Vector2) -> float:
	return clampf(deck_body.to_local(at).x / (span * 0.5), -1.0, 1.0)


func _enemy_lever() -> float:
	if not is_instance_valid(enemy):
		return 0.0
	var body := enemy as CharacterBody2D
	if not _supported(body) or not body.is_visible_in_tree():
		return 0.0
	return _lever(enemy.global_position)


func _physics_process(delta: float) -> void:
	# Sin reloj ni redibujado fuera de la zona de juego. Mantener el
	# estado mostrado y reanudarlo al entrar, no ocultar una rotura.
	if is_instance_valid(player) and absf(player.global_position.x - global_position.x) > 1050.0:
		return
	var before := _angle
	var before_warning := warning_progress
	var supported := _supported(player)
	var load_torque := _enemy_lever() * enemy_mass
	if supported:
		load_torque += _lever(player.global_position) * player_mass
	# alpha = (load torque - spring - damping) / I, in normalized units.
	var stress := maxf(absf(load_torque) - 0.35, 0.0)
	if breakable and not anchor_broken:
		if _anchor_committed or (supported and stress > 0.0 and absf(_angle) > 0.14):
			if not _anchor_committed:
				_failure_side = signf(load_torque)
			warning_progress = minf(1.0, warning_progress + delta * (1.14 + stress * 0.55))
			_anchor_committed = warning_progress >= 0.42
			if not _strain_latched:
				_strain_latched = true
				tension_started.emit()
				_play(_creak)
			if warning_progress >= 1.0:
				anchor_broken = true
				anchor_failed.emit()
				_play(_snap)
		else:
			warning_progress = maxf(0.0, warning_progress - delta * 0.64)
			if warning_progress <= 0.0:
				_strain_latched = false
	elif not breakable:
		var old := warning_progress
		warning_progress = move_toward(old, clampf((absf(_angle) - 0.12) / 0.38, 0.0, 1.0), delta * 2.8)
		if old < 0.38 and warning_progress >= 0.38:
			tension_started.emit()
			_play(_creak)
	var limit := FAILED_STOP if anchor_broken else STOP
	var fail_torque := _failure_side * 6.9 if anchor_broken else 0.0
	_omega += (load_torque * 12.4 + fail_torque - _angle * 8.1 - _omega * 5.2) * delta
	var proposed := _angle + _omega * delta
	_angle = clampf(proposed, -limit, limit)
	if absf(proposed) > limit:
		_omega *= -0.07
	deck_body.rotation = _angle

	_phase += delta
	if absf(_angle - before) > 0.00005 or absf(warning_progress - before_warning) > 0.001 			or (warning_progress > 0.0 and not anchor_broken):
		queue_redraw()


func _draw_deck(canvas: Node2D) -> void:
	var half := span * 0.5
	if deck_texture != null:
		canvas.draw_texture_rect(deck_texture, Rect2(-half, 0, span, 18), false)
	else:
		canvas.draw_rect(Rect2(-half, 0, span, 13), Color("#302520"))
		canvas.draw_line(Vector2(-half, 1), Vector2(half, 1), Color("#ffb56e"), 2.0, true)
		var count := maxi(2, int(span / 17.0))
		for index in count:
			var x := lerpf(-half + 6, half - 6, float(index) / float(count - 1))
			canvas.draw_line(Vector2(x, 3), Vector2(x, 12), Color("#6a4b3b"), 2.0)
			canvas.draw_circle(Vector2(x + 4, 8), 1.6, Color("#ead2a2"))
	if pivot_texture != null:
		canvas.draw_texture_rect(pivot_texture, Rect2(-14, 1, 28, 22), false)
	else:
		canvas.draw_circle(Vector2(0, 7), 7, Color("#181219"))
		canvas.draw_circle(Vector2(0, 7), 4, Color("#c58c56"))


func _draw() -> void:
	if not is_instance_valid(deck_body):
		return
	# Un bastidor fijo distingue el anclaje del tablero que sí gira.
	var saddle := PackedVector2Array([Vector2(-span * 0.47, -111), Vector2(-span * 0.30, -148),
		Vector2(span * 0.30, -148), Vector2(span * 0.47, -111)])
	draw_polyline(saddle, Color("#281e2a"), 12.0, true)
	draw_polyline(saddle, Color("#785d57"), 4.0, true)
	draw_line(Vector2(0, 5), Vector2(0, 106), Color("#302330"), 28.0, true)
	draw_line(Vector2(-4, 17), Vector2(-4, 92), Color("#89756e"), 3.0, true)
	for side: int in [-1, 1]:
		var pin := Vector2(side * span * 0.37, -127.0)
		var end := to_local(deck_body.to_global(Vector2(side * span * CABLE_X, 6.0)))
		var broken := anchor_broken and side == int(_failure_side)
		var tint := Color("#d3ae7e").lerp(Color("#ff723f"), warning_progress)
		if broken:
			_chain(pin, pin + Vector2(-4 * side, 14), tint)
			_chain(end, end + Vector2(side * 9, 15), tint.darkened(0.28))
		else:
			var slack := (1.0 - warning_progress) * 7.0 * float(side)
			var wobble := Vector2(slack + sin(_phase * 53.0) * warning_progress * 3.2, 0)
			var mid := pin.lerp(end, 0.48) + wobble
			_chain(pin, mid, tint)
			_chain(mid, end, tint)
		draw_circle(pin, 7.0, Color("#21161b"))
		draw_arc(pin, 5.2, 0.0, TAU, 12, tint, 2.0, true)
		if warning_progress > 0.35:
			var size := lerpf(3.0, 7.0, warning_progress)
			draw_polyline(PackedVector2Array([pin + Vector2(-size, -3), pin + Vector2(1, -8), pin + Vector2(size, -3)]), tint, 2.0, true)


func _chain(a: Vector2, b: Vector2, tint: Color) -> void:
	draw_line(a, b, Color("#221a21"), 4.0, true)
	if chain_texture != null:
		var length := a.distance_to(b)
		var width := clampf(length * 0.22, 4.0, 9.0)
		draw_set_transform(a, (b - a).angle() - PI * 0.5)
		draw_texture_rect(chain_texture, Rect2(-width * 0.5, 0, width, length), false, tint.lightened(0.60))
		draw_set_transform(Vector2.ZERO)
		return
	var links := maxi(1, roundi(a.distance_to(b) / 6.0))
	for index in links:
		var pos := a.lerp(b, (float(index) + 0.5) / float(links))
		draw_arc(pos, 2.2, 0.0, TAU, 8, tint, 1.6, true)

func _play(stream: AudioStreamWAV) -> void:
	_audio.stream = stream
	_audio.play()


func _sound(snapped: bool) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 22050
	var frames := 4851
	var data := PackedByteArray()
	data.resize(frames * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 914 if snapped else 626
	var smooth := 0.0
	for i in frames:
		var t := float(i) / float(wav.mix_rate)
		smooth = lerpf(smooth, rng.randf_range(-1, 1), 0.14)
		var decay := exp(-t * (24.0 if snapped else 11.0))
		var ring := sin(TAU * (68.0 * t + 36.0 * t * t)) + 0.33 * sin(TAU * 183.0 * t)
		var ticks := (sin(TAU * 34.0 * t) + 1.0) * 0.5
		var sample := clampf((smooth * (1.7 if snapped else 0.65 * ticks) + ring * 0.24) * decay * minf(t * 570, 1), -0.95, 0.95)
		data.encode_s16(i * 2, int(sample * 32767))
	wav.data = data
	return wav
