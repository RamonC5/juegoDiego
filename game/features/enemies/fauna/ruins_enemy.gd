extends BiomeEnemy
## Fauna local de las aventuras 3-1/2/3: leer una silueta y un carril antes
## del golpe. El escarabajo de la galería patrulla FUERA del nicho óptico.

const PLAN := preload("res://game/features/enemies/fauna/ruins_fauna_plan.gd")
const PATH := preload("res://game/features/enemies/fauna/ruins_attack_path.gd")
const PAINT := preload("res://game/core/components/painted_fx.gd")
const CUE_COLOR := Color("fbebc8")
const CUE_SHADOW := Color("493326")
const SCARAB_STRIKE := 0.84
const RECOVERY_GRACE := 0.48
const RETURN_PAUSE := 0.56
const RETURN_NOTICE := 1.28
const ROLL_DURATION := 0.80
const WAVE_DURATION := 0.72
const WAVE_HEIGHT := 17.0
const LEAP_LAUNCH := -390.0
const LEAP_GRAVITY := 1640.0
const PULSE_HEIGHT := 28.0
var _scarab := false
var _scarab_first_hint := false
var _gallery_end := Vector2.ZERO
var _gallery_start := Vector2.ZERO
var _enter_grace := 0.0
var _tactic: StringName
var _leap_path := PackedVector2Array()
var _leap_tick := 0
var _pulse_origin := Vector2.ZERO
var _pulse_left := Vector2.ZERO
var _pulse_right := Vector2.ZERO
var _pulse_front_left := Vector2.ZERO
var _pulse_front_right := Vector2.ZERO
var _pulse_live := false
var _puff_origin := Vector2.ZERO
var _puff_launch := Vector2.ZERO
var _puff_gravity := 0.0
var _puff_lifetime := 0.0
var _puff_path := PackedVector2Array()
var _wave_start := Vector2.ZERO
var _wave_end := Vector2.ZERO
var _wave_front := Vector2.ZERO
var _wave_live := false
var _roll_start := Vector2.ZERO
var _roll_end := Vector2.ZERO
var _roll_origin := Vector2.ZERO
var _roll_spin := 0.0
var _roll_last_x := 0.0
var _roll_armed := false
var _roll_returning := false
var _roll_wait := 0.0
var _roll_pending := false
var _stable_landing := 0.0


func _ready() -> void:
	_scarab = design.get("ruins_variant", &"") == &"scarab"
	_tactic = design.get("ruins_tactic", &"")
	super._ready()
	_roll_last_x = position.x
	# Separar la primera vasija rasante de la práctica inmediata de
	# 3-1 sin alterar ninguna coordenada de aparición ni índice.
	var stage := get_parent() as ForestStage
	if stage != null and stage.DEFINITION.level_number == 1 and spawn_index == 2 and kind == "arcilon":
		patrol.x = maxf(patrol.x, _home.x - 18.0)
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
	# Los ataques terrestres nacen de apoyo real, no de una caída
	# al vacío entre dos peldaños. La fauna aérea conserva su contrato.
	if (_is_puff() or _is_wave() or _is_roll() or _is_leap() or _is_ground_pulse()) and not is_on_floor():
		return false
	if _tactic == &"landing_guard" and _stable_landing < 0.35:
		return false
	return super._eligible()


func _follow_between_attacks() -> bool:
	return not _scarab and _point_visible(_source()) and super._follow_between_attacks()


func _local_turn_available() -> bool:
	if not super._local_turn_available():
		return false
	var stage := get_parent() as ForestStage
	if stage == null:
		return true
	# Dos ataques pueden cruzar el mismo aterrizaje aunque sus centros
	# estén a más de los 280px del turno genérico (Tablizo y Solrueda
	# en la última galería). Acotar por alcance y jugador, no convertir
	# toda la sala en inmune. El primero sigue siendo peligroso.
	var player_x := player.global_position.x
	var reach := float(design.reach)
	for other in stage.enemies:
		if not is_instance_valid(other) or other == self or not other.active or not other is BiomeEnemy:
			continue
		var foe := other as BiomeEnemy
		var foe_reach := float(foe.design.reach)
		if absf(foe.global_position.y - global_position.y) > 250.0 				or absf(foe.global_position.x - global_position.x) > reach + foe_reach + 65.0:
			continue
		if absf(player_x - global_position.x) > reach + 65.0:
			continue
		if foe.action in [Action.TELL, Action.STRIKE] and absf(player_x - foe.global_position.x) < foe_reach + 65.0:
			return false
		for shot in foe._attacks:
			if float(shot.ttl) > 0.18 and absf(Vector2(shot.point).x - player_x) < 190.0:
				return false
	return true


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
	if _tactic == &"landing_guard":
		_stable_landing = _stable_landing + delta if player.is_on_floor() and not _player_on_moving_support() else 0.0
	if action in [Action.TELL, Action.STRIKE]:
		var unreadable := not _point_visible(_source()) or not _point_visible(_player_center())
		if _scarab:
			unreadable = unreadable or not _gallery_player() or not _point_visible(_gallery_end - Vector2(0, _height * 0.53))
		if _tactic == &"landing_guard":
			unreadable = unreadable or _player_on_moving_support()
		if _is_puff() and action == Action.TELL and not _puff_path.is_empty():
			unreadable = unreadable or not _point_visible(_puff_path[-1])
		if _is_wave():
			unreadable = unreadable or not _point_visible(_wave_end)
		if _is_roll():
			unreadable = unreadable or not _point_visible(_roll_end - Vector2(0, _height * 0.53))
		if _is_leap() and not _leap_path.is_empty():
			unreadable = unreadable or not _point_visible(_leap_path[-1] - Vector2(0,_height*.53))
		if _is_ground_pulse():
			unreadable = unreadable or not _point_visible(_pulse_left) or not _point_visible(_pulse_right)
		# Saltar eleva la cámara en un lienzo compacto. Una onda cuyo
		# aviso ya se ha leído no debe esfumarse al salir del plano bajo:
		# termina físicamente su recorrido. _hit_point exige todavía
		# que fuente y jugador sean visibles, incluso durante este vuelo.
		if (_is_wave() or _is_ground_pulse() or _is_leap()) and (action == Action.STRIKE or duration - remaining >= 0.72):
			unreadable = false
		if unreadable:
			_roll_armed = false
			_roll_pending = false
			_recover()
	super._physics_process(delta)


func _begin_tell() -> void:
	super._begin_tell()
	if _is_puff() or _is_wave() or _is_roll() or _is_leap() or _is_ground_pulse():
		# La pausa de apoyos antes del ataque fija realmente el origen
		# de su aviso. No sigue deslizando la parábola durante el gesto.
		velocity.x = 0.0
		if _is_puff():
			_plan_puff()
		elif _is_wave():
			_plan_wave()
		elif _is_leap():
			_plan_leap()
		elif _is_ground_pulse():
			_plan_ground_pulse()
		else:
			_plan_roll()
		return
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
	# Primer aviso legible de la escena, incluso al volver de un farol.
	# Las siguientes embestidas conservan su curva y reloj, sin repetir
	# una explicación que puede interrumpir al lector de accesibilidad.
	if not _scarab_first_hint:
		_scarab_first_hint = true
		var stage := get_parent() as ForestStage
		stage.hint_requested.emit("Escarabajo: salta o espera en el nicho.")


func _begin_strike() -> void:
	super._begin_strike()
	if _scarab:
		duration = SCARAB_STRIKE
		remaining = duration
	elif _is_wave():
		duration = WAVE_DURATION
		remaining = duration
		_wave_front = _wave_start
		_wave_live = true
	elif _is_leap():
		_leap_tick = 1
		velocity.y = LEAP_LAUNCH
	elif _is_ground_pulse():
		_pulse_front_left = _pulse_origin
		_pulse_front_right = _pulse_origin
		_pulse_live = true
	elif _is_roll():
		duration = ROLL_DURATION
		remaining = duration
		_roll_last_x = position.x


func _gallery_path(u: float) -> Vector2:
	# Trayectoria curvada que nace del reposo, desciende hacia el suelo y
	# se estabiliza antes del regreso. Las muestras del aviso son las mismas.
	return _gallery_start.lerp(_gallery_end, smoothstep(0.0, 1.0, u)) - Vector2(0, sin(PI * u) * 23.0)


func _body_strike(attack: String, u: float, delta: float) -> void:
	if _is_leap() and attack == "leap":
		_strike_leap(delta)
		return
	if _is_roll() and attack == "charge":
		_strike_roll(u, delta)
		return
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
	if _tactic == &"landing_guard" and _player_on_moving_support():
		return false
	return super._hit_point(from, to, radius, source)


func _check_contact() -> void:
	if _point_visible(_source()) and _point_visible(_player_center()) and _enter_grace <= 0.0 			and (not _scarab or _gallery_player()):
		super._check_contact()


func _animate(delta: float) -> void:
	super._animate(delta)
	if _scarab:
		_align_scarab_art()
	elif _is_roll():
		_animate_roll(delta)


func _draw_warning(attack: String, progress: float) -> void:
	if _is_puff():
		_draw_puff_warning()
		return
	if _is_wave():
		_draw_lane(_wave_start, _wave_end, "wave")
		return
	if _is_leap():
		_draw_leap_warning()
		return
	if _is_ground_pulse():
		_draw_lane(_pulse_origin,_pulse_left,"wave")
		_draw_lane(_pulse_origin,_pulse_right,"wave")
		return
	if _is_roll():
		var h := Vector2(0.0, _height * 0.53)
		_draw_lane(_roll_start - h, _roll_end - h, "roll")
		return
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


func _is_puff() -> bool:
	return _tactic in [&"sand_loft", &"sand_skim"]


func _is_wave() -> bool:
	return _tactic == &"front_wave"


func _is_leap() -> bool:
	return _tactic == &"fixed_leap"


func _is_ground_pulse() -> bool:
	return _tactic == &"ground_pulse"


func _plan_leap() -> void:
	# El salto anterior se trasladaba ~116px con reach=141; conservar
	# esa distancia, no extender el cuerpo ni la embestida. El apoyo
	# final debe admitir ambos pies y la cabeza no puede tocar un techo.
	_leap_path = PATH.leap(self,global_position,_turn,float(design.reach)*0.84,LEAP_LAUNCH,LEAP_GRAVITY)
	if _leap_path.is_empty():
		_recover()
		return
	for at in _leap_path:
		if not _point_visible(at - Vector2(0,_height*.53)):
			_recover()
			return


func _strike_leap(delta: float) -> void:
	var before := _source()
	if _leap_tick < _leap_path.size():
		# Movimiento del CharacterBody2D, con impulso y gravedad reales,
		# no una interpolación de position ni un rumbo hacia Diego.
		velocity.x = clampf((_leap_path[_leap_tick].x-global_position.x)/delta,-380.0,380.0)
		velocity.y += LEAP_GRAVITY * delta
		move_and_slide()
		_leap_tick += 1
		if is_on_wall() or is_on_ceiling():
			_leap_tick = _leap_path.size()
	else:
		velocity.x = 0.0
		velocity.y = minf(velocity.y + LEAP_GRAVITY*delta,900.0)
		move_and_slide()
	# Sólo cuando los cuerpos realmente se cruzan: una cápsula de Diego
	# separada por su colisión no debe convertir al zorro en fantasma.
	# El sensor de pisotón conserva precedencia en caídas limpias.
	if not _struck and _contact.overlaps_body(player) and player.global_position.y > global_position.y - _stomp_height + _stomp.top_tolerance:
		var hero_shape := player.body_collision.shape as CapsuleShape2D
		var radius := _half_width + (hero_shape.radius if hero_shape != null else 19.0) + 2.0
		_struck = _hit_point(before,_source(),radius,_source())


func _plan_ground_pulse() -> void:
	var foot := global_position
	var rise := Vector2(0,PULSE_HEIGHT)
	var reach := float(design.reach)
	_pulse_origin = foot-rise
	_pulse_left = PATH.lane(self,foot,-1.0,reach,0.0)-rise
	_pulse_right = PATH.lane(self,foot,1.0,reach,0.0)-rise
	_pulse_live = false
	if _pulse_left.distance_to(_pulse_right)<48.0 or not _point_visible(_pulse_left) or not _point_visible(_pulse_right):
		_recover()


func _draw_large_tell(attack: String, progress: float) -> void:
	# La columna gigante tiene ya dos carreras de aviso verdaderas;
	# no superponerle además el semiarco ni una raya simbólica pequeña.
	if not _is_ground_pulse():
		super._draw_large_tell(attack,progress)


func _is_roll() -> bool:
	return _tactic in [&"fixed_roll", &"return_roll"]


func _plan_puff() -> void:
	var skim := _tactic == &"sand_skim"
	_puff_origin = _source() + Vector2(_turn * 15.0, -4.0)
	var dt := 1.0 / float(Engine.physics_ticks_per_second)
	var seconds := 0.60 if skim else 0.94
	_puff_gravity = 180.0 if skim else 520.0
	# La vasija escoge un arco y apunta al lugar visto una sola vez. El
	# rasante atraviesa una altura baja aunque Diego salte posteriormente.
	var aim := aimed_at
	aim.x = clampf(aim.x, _puff_origin.x - float(design.reach), _puff_origin.x + float(design.reach))
	if skim:
		aim.y = global_position.y - 36.0
	var offset := aim - _puff_origin
	_puff_launch = Vector2(offset.x / seconds, (offset.y - 0.5 * _puff_gravity * seconds * (seconds + dt)) / seconds)
	_puff_lifetime = seconds + 0.10
	_puff_path = PATH.ballistic(self, _puff_origin, _puff_launch, _puff_gravity, _puff_lifetime)
	if _puff_path.size() < 3 or not _point_visible(_puff_path[-1]):
		_recover()


func _throw(attack: String) -> void:
	if _is_puff() and attack == "puff":
		_add_projectile(_puff_origin, _puff_launch, _puff_gravity, _puff_lifetime, 15.0)
		return
	super._throw(attack)


func _plan_wave() -> void:
	var foot := global_position
	var floor_end := PATH.lane(self, foot, _turn, float(design.reach), 0.0)
	_wave_start = foot - Vector2(0.0, WAVE_HEIGHT)
	_wave_end = floor_end - Vector2(0.0, WAVE_HEIGHT)
	_wave_front = _wave_start
	_wave_live = false
	if foot.distance_to(floor_end) < 40.0 or not _point_visible(_wave_end):
		_recover()


func _pulse(attack: String, u: float) -> void:
	if _is_ground_pulse() and attack == "stomp":
		# Igual duración/radio y daño histórico de la onda a ambos lados;
		# solamente puede ocupar el apoyo real previamente anunciado.
		var reach := float(design.reach) * smoothstep(0.0,0.70,u)
		_pulse_front_left = _clip(_pulse_origin,_pulse_origin.move_toward(_pulse_left,reach))
		_pulse_front_right = _clip(_pulse_origin,_pulse_origin.move_toward(_pulse_right,reach))
		if not _struck and u > 0.17:
			_struck = _hit_point(_pulse_front_left,_pulse_front_right,19.0,_pulse_origin)
		_pulse_live = true
		queue_redraw()
		return
	if not _is_wave() or attack != "stomp":
		super._pulse(attack, u)
		return
	# A diferencia de la onda que rellena todo el intervalo, este frente
	# deja suelo seguro DETRÁS. La misma posición mueve el polvo raster
	# y la barrida física contra la cápsula del héroe.
	var before := _wave_front
	var next := _wave_start.lerp(_wave_end, smoothstep(0.0, 0.95, u))
	_wave_front = _clip(before, next)
	if not _struck and u > 0.05:
		_struck = _hit_point(before, _wave_front, 34.0, _wave_front)
	_wave_live = true
	queue_redraw()


func _plan_roll() -> void:
	_roll_start = global_position
	_roll_origin = _roll_start
	_roll_end = PATH.lane(self, _roll_start, _turn, float(design.reach), _half_width + 12.0)
	_roll_returning = false
	_roll_pending = false
	_roll_armed = _tactic == &"return_roll" and _roll_start.distance_to(_roll_end) >= 100.0
	if _roll_start.distance_to(_roll_end) < 42.0 or not _point_visible(_roll_end - Vector2(0, _height * 0.53)):
		_roll_armed = false
		_recover()


func _strike_roll(u: float, delta: float) -> void:
	var before := _source()
	var target := _roll_start.lerp(_roll_end, smoothstep(0.0, 1.0, u))
	var horizontal := target.x - global_position.x
	if not is_zero_approx(horizontal) and _can_step(signf(horizontal), absf(horizontal)):
		velocity.x = clampf(horizontal / delta, -430.0, 430.0)
	else:
		velocity.x = 0.0
	velocity.y = minf(velocity.y + 1640.0 * delta, 900.0)
	move_and_slide()
	# La cápsula se separa por contacto: reconocer sus dos radios y no
	# sólo un intervalo entre centros que ya quedaron despenetrados.
	if not _struck:
		var shape := player.body_collision.shape as CapsuleShape2D
		var radius := _half_width + (shape.radius if shape != null else 19.0) + 5.0
		_struck = _hit_point(before, _source(), radius, _source())
	var travel := position.x - _roll_last_x
	_roll_last_x = position.x
	_roll_spin += travel / maxf(_height * 0.50, 16.0)


func _recover() -> void:
	if _is_roll():
		# El retorno no nace en caso de cancelar el aviso, ni encadena
		# otro golpe sin volver a anunciarlo desde una posición parada.
		var natural_end := action == Action.STRIKE and remaining <= 0.001
		_roll_pending = natural_end and _roll_armed and not _roll_returning
		_roll_wait = RETURN_PAUSE
		if not _roll_pending:
			_roll_armed = false
	_wave_live = false
	_pulse_live = false
	super._recover()
	queue_redraw()


func _reposition(delta: float) -> void:
	if _is_roll() and _roll_pending:
		_hold(delta)
		_roll_wait -= delta
		if _roll_wait > 0.0:
			return
		_roll_pending = false
		var readable := _point_visible(_source()) and _point_visible(_player_center())
		readable = readable and not player.dead and not player.celebrating and not _inside_sanctuary(player.global_position) 			and absf(player.global_position.x - global_position.x) < float(design.reach) + 100.0 			and absf(player.global_position.y - global_position.y) < 115.0 and _local_turn_available()
		if readable and is_on_floor():
			var start := global_position
			var direction := signf(_roll_origin.x - start.x)
			var end := PATH.lane(self, start, direction, absf(_roll_origin.x - start.x), _half_width + 12.0)
			if start.distance_to(end) >= 70.0 and _point_visible(end - Vector2(0, _height * 0.53)):
				_roll_start = start
				_roll_end = end
				_turn = direction
				_direction = direction
				action = Action.TELL
				duration = RETURN_NOTICE
				remaining = duration
				_roll_returning = true
				_roll_armed = false
				queue_redraw()
				return
		_roll_armed = false
	super._reposition(delta)


func _animate_roll(delta: float) -> void:
	# La rotación sigue la distancia recorrida, no un reloj. Girar sobre
	# el centro de la rueda mantiene el contacto inferior de la imagen
	# y nunca rota la caja de colisión ni aumenta el alcance.
	if action != Action.STRIKE:
		var travel := position.x - _roll_last_x
		_roll_last_x = position.x
		if action in [Action.ROAM, Action.RECOVER] and absf(velocity.x) > 5.0 and absf(travel) < 60.0:
			_roll_spin += travel / maxf(_height * 0.50, 16.0)
		else:
			_roll_spin = lerp_angle(_roll_spin, 0.0, 1.0 - exp(-delta * 9.0))
	var angle := 0.0 if _visual.reduced_motion else _roll_spin
	var pivot := Vector2(0.0, -(_height + 5.0) * 0.5)
	_visual.rotation = angle
	_visual.position = _visual_home + pivot - pivot.rotated(angle)
	_visual.scale = Vector2.ONE * _scale


func reset_awareness() -> void:
	super.reset_awareness()
	_puff_path.clear()
	_leap_path.clear()
	_pulse_live = false
	_wave_live = false
	_roll_armed = false
	_roll_pending = false
	_roll_returning = false
	_roll_spin = 0.0
	_roll_last_x = position.x
	_stable_landing = 0.0
	_visual.rotation = 0.0
	queue_redraw()


func _draw_leap_warning() -> void:
	if _leap_path.size()<3:
		return
	var height := Vector2(0,_height*.53)
	for i in range(0,_leap_path.size()-1,4):
		var a := to_local(_leap_path[i]-height)
		var b := to_local(_leap_path[mini(i+2,_leap_path.size()-1)]-height)
		draw_line(a,b,CUE_SHADOW,6.0,true)
		draw_line(a,b,CUE_COLOR,2.8,true)
	var end := to_local(_leap_path[-1])
	# Pisada fijada: el marcador de llegada toca la piedra bajo el pie.
	var landing := PackedVector2Array([end+Vector2(-13,-7),end+Vector2(-13,-2),end+Vector2(13,-2),end+Vector2(13,-7)])
	draw_polyline(landing,CUE_SHADOW,6.0,true)
	draw_polyline(landing,CUE_COLOR,2.8,true)


func _draw_puff_warning() -> void:
	# Muestrear la misma parábola del proyectil, hasta la primera piedra.
	# La línea discontinua no se desplaza para seguir a Diego.
	if _puff_path.size() < 3:
		return
	var stride := maxi(2, floori(float(_puff_path.size()) / 13.0))
	for i in range(0, _puff_path.size() - 1, stride * 2):
		var end := mini(i + stride, _puff_path.size() - 1)
		draw_line(to_local(_puff_path[i]), to_local(_puff_path[end]), CUE_SHADOW, 6.0, true)
		draw_line(to_local(_puff_path[i]), to_local(_puff_path[end]), CUE_COLOR, 2.8, true)
	var tip := to_local(_puff_path[-1])
	draw_arc(tip, 12.0, 0.0, TAU, 22, CUE_SHADOW, 5.0, true)
	draw_arc(tip, 12.0, 0.0, TAU, 22, CUE_COLOR, 2.4, true)


func _draw_lane(from: Vector2, to: Vector2, tag: String) -> void:
	var a := to_local(from)
	var b := to_local(to)
	draw_dashed_line(a, b, CUE_SHADOW, 7.0, 13.0, true, true)
	draw_dashed_line(a, b, CUE_COLOR, 3.2, 13.0, true, true)
	var direction := a.direction_to(b)
	for i in [0.35, 0.72, 1.0]:
		var at := a.lerp(b, i)
		var rear := at - direction * 11.0
		var normal := direction.orthogonal() * (8.0 if tag == "wave" else 6.0)
		var chevron := PackedVector2Array([rear + normal, at, rear - normal])
		draw_polyline(chevron, CUE_SHADOW, 6.0, true)
		draw_polyline(chevron, CUE_COLOR, 2.6, true)
	if tag == "roll":
		# Marca final fija: la vuelta se dibujará sólo tras la pausa y
		# su propio aviso, nunca como amenaza permanente de dos lados.
		draw_line(b - Vector2(0, 11), b + Vector2(0, 11), CUE_SHADOW, 5.5, true)
		draw_line(b - Vector2(0, 11), b + Vector2(0, 11), CUE_COLOR, 2.4, true)


func _draw() -> void:
	super._draw()
	if _is_ground_pulse() and _pulse_live and action == Action.STRIKE:
		# Su ancho histórico se lee como tierra levantada, no como polen
		# coleccionable. El tramo entre ambos frentes sigue activo.
		var a := to_local(_pulse_front_left)
		var b := to_local(_pulse_front_right)
		if a.distance_to(b)>8.0:
			draw_line(a,b,Color("c8aa8866"),10.0,true)
			var count := maxi(2,ceili(a.distance_to(b)/54.0))
			for i in range(count+1):
				var at := a.lerp(b,float(i)/float(count))
				var outside := i==0 or i==count
				PAINT.stamp(self,PAINT.DUST,at,58.0 if outside else 42.0,Color.WHITE if outside else Color(0.85,0.76,0.65,0.82))
	if _is_wave() and _wave_live and action == Action.STRIKE:
		var point := to_local(_wave_front)
		# Polvo terroso del atlas de impactos, no el polen dorado (parecía
		# recompensa). El frente se centra en el alcance físico; sombra
		# de tierra inmediatamente detrás, nunca una barra de daño.
		PAINT.stamp(self, PAINT.DUST, point + Vector2(-_turn * 13.0, 7.0), 40.0, Color(0.82, 0.74, 0.63, 0.78))
		PAINT.stamp(self, PAINT.DUST, point, 66.0)



func _player_on_moving_support() -> bool:
	if not is_instance_valid(player) or not player.is_on_floor():
		return false
	for i in player.get_slide_collision_count():
		var hit := player.get_slide_collision(i)
		if hit.get_normal().y < -0.65 and hit.get_collider() is ForestMovingPlatform:
			return true
	return false
