extends BiomeEnemy
## Fauna local de las aventuras 3-1/2/3: leer una silueta y un carril antes
## del golpe. El escarabajo de la galería patrulla FUERA del nicho óptico.

const PLAN := preload("res://game/features/enemies/fauna/ruins_fauna_plan.gd")
const CUE_COLOR := Color("fbebc8")
const CUE_SHADOW := Color("493326")
const SCARAB_STRIKE := 0.84
const RECOVERY_GRACE := 0.48
var _scarab := false
var _gallery_end := Vector2.ZERO
var _gallery_start := Vector2.ZERO
var _enter_grace := 0.0


func _ready() -> void:
	_scarab = design.get("ruins_variant", &"") == &"scarab"
	super._ready()
	if _scarab:
		# La altura de las alas no convierte toda la silueta en daño.
		# El ojo/tórax quedan sobre el collider aunque el ala se extienda.
		_stomp.half_width = _half_width
		var stomp_shape := _stomp.get_child(0) as CollisionShape2D
		(stomp_shape.shape as RectangleShape2D).size.x = _half_width * 2.0
		_align_scarab_art()


func _visual_id() -> String:
	return "briznon" if _scarab else super._visual_id()


func _visual_spec() -> Dictionary:
	return EnemyMotionProfiles.get_profile("briznon") if _scarab else super._visual_spec()


func _align_scarab_art() -> void:
	var atlas := _visual.texture as AtlasTexture
	var torso_offset := atlas.region.size.x * _scale * 0.135
	_visual.position.x = torso_offset if _visual.flip_h else -torso_offset


func _point_visible(point: Vector2) -> bool:
	var viewport := get_viewport()
	return viewport.get_camera_2d() == null or viewport.get_visible_rect().has_point(get_canvas_transform() * point)


func _gallery_player() -> bool:
	# La entrada del nicho real se encuentra más allá de la marca. El
	# escarabajo nunca daña al resolver un reflector ni al recuperar altura.
	var x := player.global_position.x
	return x >= PLAN.GALLERY_LIMITS.x - 170.0 and x < PLAN.GALLERY_REFUGE_X


func _eligible() -> bool:
	if not is_instance_valid(player) or _enter_grace > 0.0 or not _point_visible(_source()) or not _point_visible(_player_center()):
		return false
	if _scarab and not _gallery_player():
		return false
	return super._eligible()


func _follow_between_attacks() -> bool:
	return not _scarab and _point_visible(_source()) and super._follow_between_attacks()


func _tick_entrance(delta: float) -> void:
	# No iniciar el aviso tras una cornisa fuera de cámara ni insertar el
	# cuerpo sólido si el jugador acaba de cruzar la nube de polvo.
	if not _point_visible(global_position - Vector2(0, _height * 0.65)):
		return
	if entrance_progress >= 1.0 and not entrance_ready and is_instance_valid(player) 			and (_contact.overlaps_body(player) or global_position.distance_to(player.global_position) < _half_width + 25.0):
		_animate(delta)
		return
	var before := entrance_ready
	super._tick_entrance(delta)
	if not before and entrance_ready:
		_enter_grace = RECOVERY_GRACE
		_rest = maxf(_rest, RECOVERY_GRACE)


func _physics_process(delta: float) -> void:
	if not active or not is_instance_valid(player):
		return
	_enter_grace = maxf(0.0, _enter_grace - delta)
	if action in [Action.TELL, Action.STRIKE]:
		var unreadable := not _point_visible(_source()) or not _point_visible(_player_center())
		if _scarab:
			unreadable = unreadable or not _gallery_player() or not _point_visible(_gallery_end - Vector2(0, _height * 0.53))
		if unreadable:
			_recover()
	super._physics_process(delta)


func _begin_tell() -> void:
	super._begin_tell()
	if not _scarab:
		return
	# Se fija el punto de llegada, no una persecución teledirigida.
	_gallery_start = global_position
	var x := clampf(player.global_position.x + 12.0 * _turn, PLAN.GALLERY_LIMITS.x, PLAN.GALLERY_LIMITS.y)
	var y := clampf(player.global_position.y - 7.0, 509.0, 592.0)
	_gallery_end = Vector2(x, y)
	if not _point_visible(_gallery_end - Vector2(0, _height * 0.53)):
		_recover()
		return
	var stage := get_parent() as ForestStage
	stage.hint_requested.emit("¡Escarabajo de la galería! Mira la curva de su vuelo. Salta o pasa al nicho cuando frene.")


func _begin_strike() -> void:
	super._begin_strike()
	if _scarab:
		duration = SCARAB_STRIKE
		remaining = duration


func _gallery_path(u: float) -> Vector2:
	# Trayectoria curvada que nace del reposo, desciende hacia el suelo y
	# se estabiliza antes del regreso. Las muestras del aviso son las mismas.
	return _gallery_start.lerp(_gallery_end, smoothstep(0.0, 1.0, u)) - Vector2(0, sin(PI * u) * 23.0)


func _body_strike(attack: String, u: float, delta: float) -> void:
	if not _scarab:
		super._body_strike(attack, u, delta)
		return
	var before := _source()
	_travel_air(to_local(_gallery_path(u)) + position, 530.0, delta)
	if not _struck:
		# La cápsula del héroe es separada por su colisión (19px).
		# La barrida debe reconocer el contacto antes de que la recuperación
		# del solape deje 50px entre centros sin daño alguno.
		var hero_shape := player.body_collision.shape as CapsuleShape2D
		var radius := _half_width + (hero_shape.radius if hero_shape != null else 19.0) + 3.0
		_struck = _hit_point(before, _source(), radius, _source())


func _hit_point(from: Vector2, to: Vector2, radius: float, source: Vector2) -> bool:
	if not _point_visible(source) or not _point_visible(_player_center()) or _enter_grace > 0.0:
		return false
	if _scarab and not _gallery_player():
		return false
	return super._hit_point(from, to, radius, source)


func _check_contact() -> void:
	if _point_visible(_source()) and _point_visible(_player_center()) and _enter_grace <= 0.0 			and (not _scarab or _gallery_player()):
		super._check_contact()


func _animate(delta: float) -> void:
	super._animate(delta)
	if _scarab:
		_align_scarab_art()


func _draw_warning(attack: String, progress: float) -> void:
	if not _scarab:
		super._draw_warning(attack, progress)
		return
	var path := PackedVector2Array()
	for i in 13:
		path.append(to_local(_gallery_path(float(i) / 12.0) - Vector2(0, _height * 0.53)))
	for i in range(1, path.size(), 2):
		draw_line(path[i - 1], path[i], CUE_SHADOW, 6.5, true)
		draw_line(path[i - 1], path[i], CUE_COLOR, 3.2, true)
	var tip := path[-1]
	var back := path[-2].direction_to(tip) * 12.0
	var arrow := PackedVector2Array([tip - back + back.orthogonal() * 0.55, tip, tip - back - back.orthogonal() * 0.55])
	draw_polyline(arrow, CUE_SHADOW, 6.5, true)
	draw_polyline(arrow, CUE_COLOR, 3.2, true)
	# El anillo de destino permanece estático incluso con movimiento reducido.
	draw_arc(tip, 12.0, 0.0, TAU, 22, CUE_SHADOW, 5.0, true)
	draw_arc(tip, 12.0, 0.0, TAU, 22, CUE_COLOR, 2.4, true)
