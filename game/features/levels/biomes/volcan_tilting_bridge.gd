extends Node2D
## Single rigid deck with an angular spring at its pivot. The visible deck and its
## walkable face share the AnimatableBody2D transform; only the chains flex.
const FORGE := preload("res://game/features/levels/biomes/volcan_foundry_art.gd")
const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")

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
var pier_depth := 178.0
var foundry_profile := 0
var foundry_texture: Texture2D
var reduced_motion := false
var _rig := Node2D.new()
var _live := true

const STOP := 0.54
const FAILED_STOP := 0.89
const SLIP := 0.30
const CABLE_X := 0.42
var _angle := 0.0
var _omega := 0.0
var _phase := 0.0
var _failure_side := 1.0
var _warning_side := 1
var _snap_age := 1.0
var _strain_latched := false
var _anchor_committed := false
var _audio: AudioStreamPlayer2D
var _creak: AudioStreamWAV
var _snap: AudioStreamWAV


func _ready() -> void:
	# La estructura es un plano propio, detrás del tablero y de su colisión.
	# Sus pilares alcanzan la roca o el cauce y no tienen borde transitable.
	_rig.name = "BastidorCimentado"
	_rig.z_index = -1
	_rig.draw.connect(_draw_frame)
	add_child(_rig)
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


func set_route_live(value: bool) -> void:
	_live = value
	deck_body.collision_layer = ground_layer if value else 0
	deck_body.visible = value
	set_physics_process(value)
	if not value:
		reset_bridge()
	queue_redraw()


func show_foundation_to(depth: float, settled := false) -> void:
	var tolerance := 0.001 if settled else 1.0
	if absf(depth - pier_depth) < tolerance:
		return
	pier_depth = depth
	_rig.queue_redraw()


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
	_warning_side = 1
	_snap_age = 1.0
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
	var animate_snap := _snap_age < 0.26
	_snap_age = minf(1.0, _snap_age + delta)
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
				_warning_side = int(_failure_side)
			warning_progress = minf(1.0, warning_progress + delta * (1.14 + stress * 0.55))
			_anchor_committed = warning_progress >= 0.42
			if not _strain_latched:
				_strain_latched = true
				tension_started.emit()
				_play(_creak)
			if warning_progress >= 1.0:
				anchor_broken = true
				_snap_age = 0.0
				anchor_failed.emit()
				_play(_snap)
		else:
			warning_progress = maxf(0.0, warning_progress - delta * 0.64)
			if warning_progress <= 0.0:
				_strain_latched = false
	elif not breakable:
		var load := absf(load_torque)
		var lean := absf(_angle)
		if load > 0.26:
			_warning_side = 1 if load_torque > 0.0 else -1
		# La carga abre primero la abrazadera de aviso. No se espera a la
		# pendiente de pérdida de agarre para mostrar qué lado se hunde.
		var prestrain := smoothstep(0.32, 0.74, load) * smoothstep(0.015, 0.10, lean) * 0.82
		var strain := maxf(prestrain, smoothstep(0.12, STOP, lean))
		warning_progress = move_toward(warning_progress, strain, delta * (5.0 if strain > warning_progress else 2.5))
		if warning_progress >= 0.26 and not _strain_latched:
			_strain_latched = true
			tension_started.emit()
			_play(_creak)
		elif warning_progress < 0.15:
			_strain_latched = false
	var limit := FAILED_STOP if anchor_broken else STOP
	var fail_torque := _failure_side * 6.9 if anchor_broken else 0.0
	_omega += (load_torque * 12.4 + fail_torque - _angle * 8.1 - _omega * 5.2) * delta
	var proposed := _angle + _omega * delta
	_angle = clampf(proposed, -limit, limit)
	if absf(proposed) > limit:
		_omega *= -0.07
	deck_body.rotation = _angle

	_phase += delta
	if (absf(_angle - before) > 0.00005 or absf(warning_progress - before_warning) > 0.001
			or (warning_progress > 0.0 and not anchor_broken) or animate_snap):
		queue_redraw()


func _draw_deck(canvas: Node2D) -> void:
	var half := span * 0.5
	if deck_texture != null:
		var depth := span * deck_texture.get_height() / deck_texture.get_width()
		canvas.draw_texture_rect(deck_texture, Rect2(-half, 0, span, depth), false, Color("f0decf"))
	else:
		ART.slab(canvas, Rect2(-half, 0, span, 14), ART.IRON, Color("a99d95"))
	FORGE.platform_edge(canvas, -half, half, 0.0, false)
	for side: int in [-1, 1]:
		var clip := Vector2(side * span * CABLE_X, 6)
		ART.rivet(canvas, clip, 5.3, Color("8c7064"))
	# El eje seguro es una moldura integrada en el apoyo, no otra plataforma.
	ART.slab(canvas, Rect2(-24.0, 1.0, 48.0, 7.0), ART.BRONZE, Color("b19b7c"))
	for at in [-15.0, 15.0]:
		ART.rivet(canvas, Vector2(at, 4), 2.2, Color("d1b596"))


func _top_pin(side: int) -> Vector2:
	var elevation: float = [-87.0, -114.0, -135.0, -125.0][foundry_profile]
	return Vector2(side * span * 0.389, elevation)


func _draw_frame() -> void:
	if not FORGE.stamp(_rig, foundry_texture, FORGE.bridge_key(foundry_profile, global_position.x, pier_depth)):
		# Mientras baja el magma se dibuja la profundidad exacta. La
		# fase cerrada y la fase asentada ya están horneadas por separado.
		_draw_frame_on(_rig, pier_depth)


func _draw_frame_on(canvas: Node2D, foundation_depth: float) -> void:
	var center := Vector2(0, 8)
	var left_pin := _top_pin(-1)
	var crown := Vector2(0, left_pin.y - (24.0 if foundry_profile == 1 else 18.0))
	var head := Vector2(0, crown.y + (35.0 if foundry_profile == 0 else 62.0))
	var pier_width: float = [66.0, 101.0, 88.0, 112.0][foundry_profile]
	var metal: Color = [Color("7d6968"), Color("776768"), Color("777987"), Color("766978")][foundry_profile]
	FORGE.base(canvas, center, foundation_depth, pier_width, 0.73, foundry_profile <= 1)
	if foundry_profile >= 2:
		# La chimenea se atornilla a dos costillas reforzadas y en el
		# aliviadero los contrafuertes llegan al lecho cuando baja el magma.
		var foot := maxf(31.0, foundation_depth - (14.0 if foundry_profile == 2 else 35.0))
		for side: int in [-1, 1]:
			var shoulder := Vector2(side * 13.0, -45.0)
			var bottom := Vector2(side * pier_width * 0.35, foot)
			FORGE.girder(canvas, shoulder, bottom, 11.0, metal.darkened(0.13))
			ART.rivet(canvas, bottom - Vector2(0, 4), 4.0, metal.lightened(0.30))
	FORGE.girder(canvas, crown, center + Vector2(0, 16), 19.0 if foundry_profile == 0 else 23.0, metal)
	FORGE.girder(canvas, Vector2(-17, -45), Vector2(17, -45), 10.0, Color("735753"))
	for side: int in [-1, 1]:
		var pin := _top_pin(side)
		var shoulder := Vector2(side * span * (0.25 if foundry_profile == 0 else 0.28), crown.y)
		# Pórtico con ménsulas: la carga se transmite a un pilar completo,
		# no a una raya que flota por encima de las cadenas.
		FORGE.girder(canvas, crown, shoulder, 13.0 if foundry_profile == 0 else 18.0, metal.lightened(0.12))
		FORGE.girder(canvas, shoulder, pin + Vector2(side * 21, 0), 16.0, metal.lightened(0.17))
		FORGE.girder(canvas, head, shoulder, 12.0, metal)
		ART.rivet(canvas, shoulder, 4.2, Color("946956"))
		var yoke := Rect2(pin.x - 12, pin.y - 8, 24, 13)
		ART.slab(canvas, yoke, ART.IRON, Color("947b72"))
	# La carcasa del cojinete no rota con el tablero. Su perno está en (0,0).
	if pivot_texture != null:
		var size := Vector2(42.0, 42.0 * pivot_texture.get_height() / pivot_texture.get_width())
		canvas.draw_texture_rect(pivot_texture, Rect2(Vector2(-21.0, -size.y * 0.40), size), false, Color("e4c4a6"))
	else:
		ART.rivet(canvas, Vector2.ZERO, 9.0, Color("b28871"))


func _draw() -> void:
	if not is_instance_valid(deck_body):
		return
	if not _live:
		# Un conjunto enclavado no parece un apoyo activo: no se insinúa
		# ninguna línea horizontal donde todavía no hay colisión.
		var seal := Vector2(0.0, -31.0)
		ART.rivet(self, seal, 15.0, Color("77616c"))
		ART.prop(self, ART.LOCK, seal, 42.0, Color("f1e1d3"))
		for side: int in [-1, 1]:
			var pin := _top_pin(side)
			_chain(pin, pin + Vector2(-float(side) * 17.0, 26.0), 0.0, 3.0)
		return
	for side: int in [-1, 1]:
		var pin := _top_pin(side)
		var end := to_local(deck_body.to_global(Vector2(side * span * CABLE_X, 6.0)))
		var is_loaded := side == _warning_side
		var stress := warning_progress if is_loaded else 0.0
		var broken := anchor_broken and side == int(_failure_side)
		if broken:
			_chain(pin, pin + Vector2(-12.0 * side, 22.0), 0.13, 3.0)
			_chain(end, end + Vector2(12.0 * side, 18.0), 0.10, 4.0)
			_draw_snap(pin, side)
		else:
			var vibration := 0.0 if reduced_motion else sin(_phase * 53.0) * stress * 2.2
			var slack := (1.0 - stress) * (4.0 if side == int(signf(_angle)) else 12.0) * float(side)
			_chain(pin, end, stress, slack + vibration)
		_draw_anchor(pin, side, stress, broken)


func _draw_anchor(pin: Vector2, side: int, stress: float, broken: bool) -> void:
	var facing := float(side)
	var release := stress * stress * 8.5 + stress * 4.1
	var hole := pin + Vector2(facing * release * 0.69, release)
	var rim := Color("bd9780").lerp(Color("f3bb84"), stress)
	ART.rivet(self, pin, 6.6, Color("6b555a"))
	if broken:
		# Pasador ausente y metal dentado: la rotura se distingue en grises.
		draw_polyline(PackedVector2Array([pin + Vector2(-7, -3), pin + Vector2(-2, 5),
			pin + Vector2(2, 1), pin + Vector2(7, 7)]), Color("dcc2a2"), 2.5, true)
		return
	ART.rivet(self, hole, 5.1, rim)
	if stress > 0.10:
		var step := 2.0 + 8.0 * stress
		var outside := pin + Vector2(facing * (9.0 + step), release * 0.52)
		# Dos piezas se separan físicamente: el hueco y la forma de
		# la lengüeta se distinguen en grises y con movimiento reducido.
		var fork := PackedVector2Array([outside + Vector2(-5.0 * facing, -8.0), outside,
			outside + Vector2(-5.0 * facing, 7.0)])
		draw_polyline(fork, Color("3c3037"), 4.7, true)
		draw_polyline(fork, Color("f1d8b8"), 2.1, true)


func _draw_snap(pin: Vector2, side: int) -> void:
	if reduced_motion or _snap_age >= 0.26:
		return
	var t := _snap_age / 0.26
	for i in 5:
		var drift := Vector2(float(side) * (6.0 + i * 3.0), -11.0 + i * 3.4)
		var at := pin + drift * (0.25 + 2.8 * t) + Vector2.DOWN * t * t * 38.0
		draw_line(at - drift.normalized() * 5.5, at, Color(1.0, 0.75, 0.45, 0.86 * (1.0 - t)), 1.9, true)


func _chain(a: Vector2, b: Vector2, stress: float, bow: float) -> void:
	var length := a.distance_to(b)
	var normal := (b - a).normalized().orthogonal()
	# Cada eslabón usa la misma escala. La tensión quita holgura de la
	# curva, no estira dos copias de una textura hasta formar una costura.
	var links := maxi(2, roundi(length / 10.3))
	var tint := Color("d5bdad").lerp(Color("ffdab0"), stress * 0.86)
	var rim := Color("241d27")
	var ratio := 0.315
	for i in links:
		var t := float(i + 0.5) / float(links)
		var center := a.lerp(b, t) + normal * (sin(t * PI) * bow)
		var tangent := b - a + normal * (cos(t * PI) * bow * PI)
		var slim := 0.69 if i % 2 == 1 else 1.0
		draw_set_transform(center, tangent.angle() - PI * 0.5, Vector2(slim, 1.0))
		if chain_texture != null:
			var crop := Rect2(Vector2.ZERO, Vector2(chain_texture.get_width(), chain_texture.get_height() * ratio))
			draw_texture_rect_region(chain_texture, Rect2(-4.4, -6.75, 8.8, 13.5), crop, tint, false, true)
		else:
			draw_arc(Vector2.ZERO, 4.4, 0.0, TAU, 11, rim, 3.1, true)
			draw_arc(Vector2.ZERO, 4.1, -2.80, 0.30, 8, tint, 1.4, true)
	draw_set_transform(Vector2.ZERO)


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
