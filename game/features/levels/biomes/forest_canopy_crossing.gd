extends Node2D
## 1-3: el paso alto tiene una señal legible, un hueco real y una caída recuperable.
## Plumín es un cruce del escenario, no una plaza de fauna nueva ni una llave.

const BIRD := preload("res://game/assets/textures/characters/plumin/idle_v001.png")
const ART := preload("res://game/features/levels/biomes/mechanism_material.gd")
const NET_TEXTURE := "res://game/assets/textures/environments/bosque_esmeralda/mechanisms/canopy_leaf_net_v002.webp"
const PROFILE := [Vector2(386, 505), Vector2(446, 511), Vector2(514, 528),
	Vector2(586, 545), Vector2(654, 555), Vector2(713, 557), Vector2(757, 553)]
const WARNING_TIME := 0.94
const TRAVEL_TIME := 0.84
const RECOVERY_TIME := 2.45
const START := Vector2(738, 219)
const FINISH := Vector2(411, 208)
enum State { WAIT, WARNING, CROSS, REST }

var stage: ForestStage
var vine: ForestSwingingVine
var net: StaticBody2D
var state := State.WAIT
var elapsed := 0.0
var _net_art: Node2D
var _net_texture: Texture2D
var _bird: Node2D
var _flight_art: EnemyVisual
var _struck := false
var _briefed := false
var _respawn_grace := 0.5


static func install(target: ForestStage, start: float) -> Node2D:
	var crossing := new()
	crossing.name = "CruceEntreCopas"
	crossing.position.x = start
	crossing.stage = target
	target.add_child(crossing)
	target.set_meta(&"forest_canopy_crossing", crossing)
	return crossing


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	process_physics_priority = 14
	z_index = -1
	_build_vine()
	_build_net()
	_bird = Node2D.new()
	_bird.name = "PluminDelDosel"
	_bird.z_index = 1
	add_child(_bird)
	# Reutiliza el Plumín articulado, no amplía su zona de impacto.
	_flight_art = EnemyVisual.new()
	_flight_art.configure("plumin", BIRD)
	var atlas := _flight_art.texture as AtlasTexture
	_flight_art.scale = Vector2.ONE * (98.0 / atlas.region.size.y)
	_flight_art.position.y = 49.0
	_flight_art.face_left(true)
	_bird.add_child(_flight_art)
	stage.biome_respawned.connect(_reset_after)
	_sync_bird()


func _build_vine() -> void:
	vine = ForestSwingingVine.new()
	vine.name = "LianaDelDosel"
	vine.position = Vector2(460, 54)
	vine.length = 150.0
	vine.swing_amplitude = 0.27
	vine.phase_offset = -0.75
	vine.deliberate_grip = true
	add_child(vine)
	if is_instance_valid(stage.player):
		stage.player.swinging_vines.append(vine)
	# Fibras atadas al mismo punto de giro de la cuerda.
	var anchor := Sprite2D.new()
	var strip := AtlasTexture.new()
	strip.atlas = RootBridge.TEXTURE
	strip.region = Rect2(strip.atlas.get_size() * Vector2(0.10, 0.27),
		strip.atlas.get_size() * Vector2(0.80, 0.47))
	anchor.texture = strip
	anchor.position = vine.position + Vector2(13, -3)
	anchor.scale = Vector2(192, 34) / strip.region.size
	anchor.z_index = -2
	add_child(anchor)


func _build_net() -> void:
	net = StaticBody2D.new()
	net.name = "RedDeHojas"
	net.collision_layer = 1
	net.collision_mask = 0
	add_child(net)
	for i in range(PROFILE.size() - 1):
		var segment := SegmentShape2D.new()
		segment.a = PROFILE[i]
		segment.b = PROFILE[i + 1]
		var solid := CollisionShape2D.new()
		solid.shape = segment
		solid.one_way_collision = true
		solid.one_way_collision_margin = 8.0
		net.add_child(solid)
	if ResourceLoader.exists(NET_TEXTURE, "Texture2D"):
		_net_texture = load(NET_TEXTURE) as Texture2D
	_net_art = Node2D.new()
	_net_art.name = "MallaIlustrada"
	_net_art.z_index = -1
	_net_art.draw.connect(_draw_net)
	net.add_child(_net_art)


func _physics_process(delta: float) -> void:
	var hero := stage.player
	if not is_instance_valid(hero):
		return
	if hero.dead or hero.celebrating or stage.completed:
		if state != State.WAIT:
			_set_state(State.WAIT)
		return
	_respawn_grace = maxf(0.0, _respawn_grace - delta)
	var feet := to_local(hero.global_position)
	var can_warn := _visible(Vector2(496, 352)) and _visible(Vector2(681, 320))
	if not can_warn or feet.x < 160.0 or feet.x > 900.0:
		if state != State.WAIT:
			_set_state(State.WAIT)
		return
	if not _briefed and feet.x > 210.0 and feet.x < 510.0 and feet.y < 480.0:
		_briefed = true
		stage.hint_requested.emit("La sombra avisa antes del vuelo. Mantén arriba para agarrar y trepar por la liana. Si sueltas pronto, la red te recoge.")
	var before := elapsed
	elapsed += delta
	match state:
		State.WAIT:
			if _respawn_grace <= 0.0 and feet.x > 295.0 and feet.x < 692.0 and feet.y < 430.0:
				_set_state(State.WARNING)
		State.WARNING:
			if feet.y > 485.0:
				_set_state(State.REST)
			elif elapsed >= WARNING_TIME:
				_set_state(State.CROSS)
		State.CROSS:
			var a := bird_at(before / TRAVEL_TIME)
			var b := bird_at(elapsed / TRAVEL_TIME)
			_strike(hero, feet, a, b)
			if elapsed >= TRAVEL_TIME:
				_set_state(State.REST)
		State.REST:
			if elapsed >= RECOVERY_TIME:
				_set_state(State.WAIT)
	if state in [State.WARNING, State.CROSS]:
		_sync_bird(delta)


func bird_at(t: float) -> Vector2:
	var s := clampf(t, 0.0, 1.0)
	return START.lerp(FINISH, s) + Vector2.DOWN * sin(PI * s) * 55.0


func _strike(hero: DiegoPlayer, feet: Vector2, a: Vector2, b: Vector2) -> void:
	if state != State.CROSS or _struck or _respawn_grace > 0.0 or not _visible(b):
		return
	# La silueta barre solo el cuerpo; no toda la altura de su sombra.
	var torso := feet - Vector2(0, 52)
	var nearest := Geometry2D.get_closest_point_to_segment(torso, a, b)
	if Vector2((torso.x - nearest.x) / 47.0, (torso.y - nearest.y) / 44.0).length_squared() <= 1.0:
		_struck = hero.take_damage(to_global(nearest))


func _visible(at: Vector2) -> bool:
	return get_viewport_rect().has_point(get_global_transform_with_canvas() * at)


func _set_state(value: State) -> void:
	state = value
	elapsed = 0.0
	if value == State.WARNING:
		_struck = false
	_sync_bird()


func _reset_after(_at: Vector2) -> void:
	vine.reset_cycle()
	_respawn_grace = 1.0
	_struck = false
	_set_state(State.WAIT)


func _sync_bird(delta: float = 0.0) -> void:
	_bird.visible = state in [State.WARNING, State.CROSS]
	if state == State.WARNING:
		var crouch := smoothstep(0.0, WARNING_TIME, elapsed)
		_bird.position = START + Vector2(0, -20.0 + crouch * 6.0)
		_bird.scale = Vector2(1.0 + crouch * 0.10, 1.0 - crouch * 0.10)
		_bird.rotation = -crouch * 0.17
		_flight_art.action_tell = crouch
		_flight_art.action_strike = 0.0
		_flight_art.advance(delta, 0.0, true, true, true)
	elif state == State.CROSS:
		var t := elapsed / TRAVEL_TIME
		_bird.position = bird_at(t)
		_bird.scale = Vector2(1.02, 0.90)
		_bird.rotation = -0.22 * cos(t * PI)
		_flight_art.action_tell = 0.0
		_flight_art.action_strike = 1.0 - 0.18 * t
		_flight_art.advance(delta, (FINISH.x - START.x) / TRAVEL_TIME, false, true)
	queue_redraw()


func net_y(x: float) -> float:
	for i in range(PROFILE.size() - 1):
		if x <= PROFILE[i + 1].x:
			return lerpf(PROFILE[i].y, PROFILE[i + 1].y, inverse_lerp(PROFILE[i].x, PROFILE[i + 1].x, x))
	return PROFILE[-1].y


func _draw_net() -> void:
	var edge := PackedVector2Array(PROFILE)
	var lower := PackedVector2Array()
	for i in range(PROFILE.size() - 1, -1, -1):
		var sag := 16.0 + 26.0 * sin(PI * float(i) / float(PROFILE.size() - 1))
		lower.append(PROFILE[i] + Vector2(0, sag))
	if _net_texture != null:
		var span := edge[-1] - edge[0]
		_net_art.draw_set_transform(edge[0], span.angle())
		_net_art.draw_texture_rect(_net_texture, Rect2(-5, -8, span.length() + 10, 78), false)
		_net_art.draw_set_transform(Vector2.ZERO)
	else:
		var basket := edge.duplicate()
		basket.append_array(lower)
		_net_art.draw_colored_polygon(basket, Color("254321"))
		for i in range(1, 23):
			var x := lerpf(PROFILE[0].x, PROFILE[-1].x, float(i) / 23.0)
			var a := Vector2(x, net_y(x))
			var b := a + Vector2(6.0, 22.0 + 21.0 * sin(PI * float(i) / 23.0))
			var width := 5.0 + sin(float(i) * 1.22) * 1.33
			var blade := PackedVector2Array([a, a.lerp(b, 0.56) + Vector2(width, -1.0), b,
				a.lerp(b, 0.51) - Vector2(width, -1.0)])
			_net_art.draw_colored_polygon(blade, Color("5b8f3c").lerp(Color("aec153"), (sin(i * 2.2) + 1.0) * 0.5))
			_net_art.draw_line(a, b, Color("294c2c"), 1.8, true)
	for i in range(1, edge.size()):
		ART.physical_edge(_net_art, edge[i - 1], edge[i], Color("3c4326"), Color("d6d48f"))
	for i in range(5):
		var t := float(i + 1) / 6.0
		var x := lerpf(edge[0].x, edge[-1].x, t)
		var a := Vector2(x, net_y(x) - 0.5)
		_net_art.draw_arc(a, 5.7, -0.60, 2.60, 8, Color("bc975d"), 2.0, true)


func _draw() -> void:
	if state not in [State.WARNING, State.CROSS]:
		return
	# Sombra en la red: una silueta de alas anuncia en la misma dirección
	# que el cruce, sin depender de un color o un aviso de audio.
	var t := elapsed / (WARNING_TIME if state == State.WARNING else TRAVEL_TIME)
	var x := lerpf(724.0, 424.0, t)
	var y := net_y(x) + 11.0
	var shadow := PackedVector2Array([Vector2(-55, -5), Vector2(-30, -12), Vector2(-9, -5),
		Vector2(0, -10), Vector2(13, -5), Vector2(39, -11), Vector2(54, -3),
		Vector2(24, 6), Vector2(8, 7), Vector2(-7, 11), Vector2(-18, 5), Vector2(-31, 5)])
	for i in shadow.size():
		shadow[i] = shadow[i] * Vector2(0.77 + t * 0.27, 1) + Vector2(x, y)
	draw_colored_polygon(shadow, Color("192119c8"))
	shadow.append(shadow[0])
	draw_polyline(shadow, Color("eddd9a9d"), 1.85, true)
