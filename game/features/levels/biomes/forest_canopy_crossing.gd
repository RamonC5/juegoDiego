extends Node2D
## 1-3: el paso alto tiene una señal legible, un hueco real y una caída recuperable.
## Plumín es un cruce del escenario, no una plaza de fauna nueva ni una llave.

const BIRD := preload("res://game/assets/textures/characters/plumin/canopy_flight_v003.webp")
const FINISH_ART := preload("res://game/features/levels/biomes/forest_mechanism_finish.gd")
const NET_TEXTURE := preload("res://game/assets/textures/environments/bosque_esmeralda/mechanisms/canopy_leaf_net_v002.webp")
const PROFILE := [Vector2(386, 505), Vector2(446, 511), Vector2(514, 528),
	Vector2(586, 545), Vector2(654, 555), Vector2(713, 557), Vector2(757, 553)]
const WARNING_TIME := 0.94
const TRAVEL_TIME := 0.84
const RECOVERY_TIME := 2.45
const START := Vector2(728, 169)
const PERCH := Vector2(728, 193)
const FINISH := Vector2(411, 208)
const POSE_REGION := 320.0
const BODY_CENTERS := [Vector2(162, 203), Vector2(158, 191), Vector2(172, 168), Vector2(171, 146)]
# Proyección cenital: pico delante, cola ahorquillada y primarias separadas.
# La pose ilustrada de perfil no se aplasta para fingir este punto de vista.
const SHADOW := [Vector2(-61, 0), Vector2(-48, -5), Vector2(-41, -11), Vector2(-29, -11),
	Vector2(-21, -8), Vector2(-16, -14), Vector2(-7, -28), Vector2(8, -42),
	Vector2(24, -45), Vector2(16, -33), Vector2(28, -38), Vector2(21, -27),
	Vector2(32, -31), Vector2(27, -21), Vector2(33, -22), Vector2(22, -9),
	Vector2(36, -7), Vector2(54, -13), Vector2(49, -4), Vector2(59, 0),
	Vector2(49, 4), Vector2(54, 13), Vector2(36, 7), Vector2(22, 9),
	Vector2(34, 20), Vector2(27, 21), Vector2(35, 29), Vector2(24, 27),
	Vector2(31, 37), Vector2(20, 33), Vector2(27, 44), Vector2(12, 41),
	Vector2(-6, 27), Vector2(-17, 15), Vector2(-24, 8), Vector2(-37, 11),
	Vector2(-47, 6)]
enum State { WAIT, WARNING, CROSS, REST }

var stage: ForestStage
var approach: ForestSpringBranch
var crown: ForestCanopyBranch
var vine: ForestSwingingVine
var net: StaticBody2D
var state := State.WAIT
var elapsed := 0.0
var _net_art: Node2D
var _bird: Sprite2D
var _poses: Array[AtlasTexture] = []
var _settings: ControlSettings
var _struck := false
var _route_briefed := false
var _grip_briefed := false
var _respawn_grace := 0.5


static func install(target: ForestStage, start: float, lower: ForestSpringBranch,
	upper: ForestCanopyBranch) -> Node2D:
	var crossing := new()
	crossing.name = "CruceEntreCopas"
	crossing.position.x = start
	crossing.stage = target
	crossing.approach = lower
	crossing.crown = upper
	target.add_child(crossing)
	target.set_meta(&"forest_canopy_crossing", crossing)
	return crossing


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	process_physics_priority = 14
	z_index = -1
	_settings = stage.get_parent().get("settings") as ControlSettings
	_build_vine()
	_build_net()
	_bird = Sprite2D.new()
	_bird.name = "PluminDelDosel"
	_bird.z_index = 1
	_bird.centered = false
	_bird.flip_h = true
	add_child(_bird)
	for i in BODY_CENTERS.size():
		var pose := AtlasTexture.new()
		pose.atlas = BIRD
		pose.region = Rect2(Vector2(i % 2, i >> 1) * POSE_REGION, Vector2.ONE * POSE_REGION)
		pose.filter_clip = true
		_poses.append(pose)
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
	FINISH_ART.hanging_anchor(self, vine.position, 236.0, 1.0, Color("e4d4a0"))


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
	if feet.x < -160.0 or feet.x > 900.0:
		if state != State.WAIT:
			_set_state(State.WAIT)
		return
	if not _route_briefed and feet.x > -110.0 and feet.x < 185.0 and feet.y >= 470.0:
		var step := Vector2(106, 518)
		if _visible(step):
			_route_briefed = true
			stage.hint_requested.emit("La rama baja lleva al dosel. Salta a la red si prefieres cruzar por debajo de Plumín.")
	if not _grip_briefed and feet.x > 240.0 and feet.x < 470.0 and feet.y < 440.0 			and _warning_surface_readable(0.0):
		_grip_briefed = true
		stage.hint_requested.emit("Espera a que pase la sombra. Mantén Arriba para agarrar la liana. La red te recoge si sueltas pronto.")
	var before := elapsed
	elapsed += delta
	match state:
		State.WAIT:
			if _respawn_grace <= 0.0 and feet.x > 295.0 and feet.x < 692.0 and feet.y < 430.0 					and _visible(START) and _warning_surface_readable(0.0) and _warning_surface_readable(1.0):
				_set_state(State.WARNING)
		State.WARNING:
			var progress := clampf(elapsed / WARNING_TIME, 0.0, 1.0)
			if feet.y > 485.0 or not _warning_surface_readable(progress):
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
		_sync_bird()


func bird_at(t: float) -> Vector2:
	var s := clampf(t, 0.0, 1.0)
	return START.lerp(FINISH, s) + Vector2.DOWN * sin(PI * s) * 79.0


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


func warning_contact_points(t: float) -> PackedVector2Array:
	# Los puntos coinciden con el acabado y no con un rectángulo de
	# detección aproximado. Se mueven con el apoyo físico bajo los pies.
	var spring := to_local(approach.global_position)
	var deck := to_local(crown.global_position)
	return PackedVector2Array([
		spring + Vector2(lerpf(55.0, 27.0, t), 13.0),
		deck + Vector2(lerpf(151.0, 63.0, t), 12.0)])


func _warning_surface_readable(t: float) -> bool:
	var canvas := get_global_transform_with_canvas()
	var visible_area := get_viewport_rect().grow(-26.0)
	# Barra de campaña: un aviso cubierto por ella no es un aviso legible.
	visible_area.position.y += 53.0
	visible_area.size.y -= 53.0
	# Acota también el ancho legible; dejar solo unos píxeles de ala en
	# el borde no cuenta como haber anunciado el peligro.
	for point in warning_contact_points(t):
		if visible_area.has_point(canvas * (point - Vector2(32, 0))) 				and visible_area.has_point(canvas * (point + Vector2(32, 0))):
			return true
	return false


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


func _reduced_motion() -> bool:
	return is_instance_valid(_settings) and _settings.menu_reduced_motion


func _sync_bird() -> void:
	_bird.visible = state in [State.WARNING, State.CROSS]
	var frame := 0
	if state == State.WARNING:
		var crouch := smoothstep(0.0, WARNING_TIME, elapsed)
		_bird.scale = Vector2(0.40 + crouch * 0.04, 0.40 - crouch * 0.04)
		_bird.rotation = -crouch * 0.13
		var feet := (Vector2(2.0, 66.0) * _bird.scale).rotated(_bird.rotation)
		_bird.position = PERCH - feet
	elif state == State.CROSS:
		var t := elapsed / TRAVEL_TIME
		_bird.position = bird_at(t)
		_bird.scale = Vector2.ONE * 0.40
		_bird.rotation = -0.19 * cos(t * PI)
		# Tres aleteos en el cruce: impulso, planeo, alas hacia abajo.
		# El ajuste de accesibilidad conserva el planeo y el aviso.
		frame = 2 if _reduced_motion() else [1, 2, 3, 2][floori(t * 12.0) % 4]
	if _bird.visible:
		_bird.texture = _poses[frame]
		_bird.offset = Vector2(BODY_CENTERS[frame].x - POSE_REGION, -BODY_CENTERS[frame].y)
	queue_redraw()


func net_y(x: float) -> float:
	for i in range(PROFILE.size() - 1):
		if x <= PROFILE[i + 1].x:
			return lerpf(PROFILE[i].y, PROFILE[i + 1].y, inverse_lerp(PROFILE[i].x, PROFILE[i + 1].x, x))
	return PROFILE[-1].y


func _draw_net() -> void:
	# Raíces en ambas orillas: los extremos de la malla no acaban en aire.
	FINISH_ART.stamp(_net_art, FINISH_ART.BRACE, Vector2(254, 500), 156, Color("b8ae8a"))
	_net_art.draw_set_transform(Vector2(815, 545), 0.0, Vector2(-1, 1))
	FINISH_ART.stamp(_net_art, FINISH_ART.BRACE, Vector2.ZERO, 90, Color("b8ae8a"))
	_net_art.draw_set_transform(Vector2.ZERO)
	var tone := Color("e4e6b5")
	var colors := PackedColorArray([tone, tone, tone, tone])
	for i in range(PROFILE.size() - 1):
		var p: Vector2 = PROFILE[i]
		var q: Vector2 = PROFILE[i + 1]
		var u := inverse_lerp(PROFILE[0].x, PROFILE[-1].x, p.x)
		var v := inverse_lerp(PROFILE[0].x, PROFILE[-1].x, q.x)
		var depth_p := Vector2(0.0, 36.0 + 26.0 * sin(PI * u))
		var depth_q := Vector2(0.0, 36.0 + 26.0 * sin(PI * v))
		var edge := Vector2(0, -5)
		_net_art.draw_polygon(PackedVector2Array([p + edge, q + edge, q + depth_q, p + depth_p]), colors,
			PackedVector2Array([Vector2(u, 0), Vector2(v, 0), Vector2(v, 1), Vector2(u, 1)]), NET_TEXTURE)
	FINISH_ART.stamp(_net_art, FINISH_ART.KNOT, PROFILE[0] - Vector2(17, 18), 37, tone)
	FINISH_ART.stamp(_net_art, FINISH_ART.KNOT, PROFILE[-1] - Vector2(19, 17), 38, tone)


func _draw() -> void:
	if state not in [State.WARNING, State.CROSS]:
		return
	var t := clampf(elapsed / (WARNING_TIME if state == State.WARNING else TRAVEL_TIME), 0.0, 1.0)
	var alpha := 0.83 if state == State.WARNING else 0.61
	var spread := lerpf(0.25, 0.45, smoothstep(0.0, 0.5, t)) if not _reduced_motion() else 0.40
	# Proyección sobre las superficies donde el jugador puede decidir. Si la
	# cámara deja la red abajo, la sombra sigue siendo legible en la rama.
	for point in warning_contact_points(t):
		_project_shadow(point, Vector2(1.0, spread), alpha)
	var x := lerpf(724.0, 424.0, t)
	_project_shadow(Vector2(x, net_y(x) + 10.0), Vector2(1.0, spread * 0.69), alpha * 0.76)


func _project_shadow(point: Vector2, scale_for_surface: Vector2, opacity: float) -> void:
	var shape := PackedVector2Array()
	for feather: Vector2 in SHADOW:
		shape.append(feather * scale_for_surface + point)
	draw_colored_polygon(shape, Color(0.10, 0.07, 0.085, opacity))
	# Luz cálida del musgo junto al borde: legible sin depender del tono.
	shape.append(shape[0])
	draw_polyline(shape, Color(0.87, 0.76, 0.49, opacity * 0.48), 1.85, true)
