extends NudorBoss
## Arena infantil: el árbol detiene el cuerpo lanzado, no un interruptor.
## Conserva el contrato de impactos por lanzamiento y la actuación V002.
## La copa baja también usa el sensor de pisotón real de Diego sólo al abrirse.

const ACORN: Texture2D = preload("res://game/assets/textures/guardians/acorn.png")
const BODY_CLEARANCE := 57.0
const DROP_HEIGHT := 196.0
const FORK_BRACE: Texture2D = preload("res://game/assets/textures/environments/bosque_esmeralda/mechanisms/canopy_brace_v003.webp")
const RETURN_DURATION := 1.72
# Una raíz que regresa no es otra embestida: el cuerpo queda en el árbol;
# sólo su nudo elevado que vemos sobre la tierra es peligroso.
var returning_root := false
var _root_start_x := 0.0
var _root_end_x := 0.0
var adventure_tier := 3
var attempts := 0
var missed_windows := 0
var foreground := Node2D.new()
var crown := StompTarget.new()
var throat := CollisionShape2D.new()
var _trees: Array[Sprite2D] = []
var _dock := Vector2.ZERO
var _target := 0.0
var _direction := -1.0
var _run_speed := 0.0
var _shake := 0.0
var _victory_sent := false
var _hint_learned := false
var _facing := 1.0
var _settle := 0.0
var _remaining_fruit := 0
var _rolling := false
var _throw_origin := Vector2.ZERO
var _fall_end := Vector2.ZERO
var _fall_progress := 0.0
var _has_drop := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	collision_mask = 0
	_dock = global_position
	var target_shape := CircleShape2D.new()
	target_shape.radius = 34.0
	throat.shape = target_shape
	add_child(throat)
	add_child(actor)
	actor.setup("nudor")
	foreground.z_index = 4
	foreground.name = "HojasYEstrellas"
	add_child(foreground)
	foreground.draw.connect(_draw_cues)
	crown.collision_layer = 64
	crown.collision_mask = 0
	crown.half_width = 37
	crown.top_tolerance = 15
	var strip := RectangleShape2D.new()
	strip.size = Vector2(76, 20)
	var sensor := CollisionShape2D.new()
	sensor.shape = strip
	crown.add_child(sensor)
	add_child(crown)
	crown.stomped.connect(_on_crown_stomp)
	# La liana heredada conserva un uso opcional en el claro, nunca obligatorio.
	# Su anclaje en mundo es fijo aunque Nudor se desplace.
	vine.top_level = true
	vine.length = 230.0
	vine.swing_amplitude = 0.22
	vine.deliberate_grip = true
	add_child(vine)
	vine.global_position = Vector2(508, 144)
	reset_encounter()


func bind_trees(left: Sprite2D, right: Sprite2D) -> void:
	_trees.assign([left, right])


func configure_tier(tier: int) -> void:
	adventure_tier = clampi(tier, 1, 3)
	maximum_health = 2 + adventure_tier
	warning_seconds = [1.8, 1.5, 1.2][adventure_tier - 1]
	opening_seconds = [4.0, 3.5, 3.0][adventure_tier - 1]
	if state in [State.WAITING, State.INTRO]:
		health = maximum_health
		health_changed.emit(health, maximum_health)


func reset_encounter() -> void:
	if state not in [State.WAITING, State.INTRO, State.DEFEATED, State.RELEASE]:
		attempts += 1
	missed_windows = 0
	misses = 0
	cycles = 0
	phase = 1
	_direction = -1
	_facing = 1
	_settle = 0
	_shake = 0
	_has_drop = false
	returning_root = false
	_remaining_fruit = 0
	_rolling = false
	_victory_sent = false
	_attack_hit = false
	_hint_learned = false
	root_jammed = false
	bound_by_seam = false
	global_position = _dock
	actor.transform = Transform2D.IDENTITY
	rhythm.reset()
	for tree in _trees:
		tree.rotation = 0
	if is_instance_valid(hero):
		hero.swinging_vines.erase(vine)
	vine.reset_cycle()
	vine.hide()
	vine.set_physics_process(false)
	_enter(State.WAITING)
	configure_tier(adventure_tier)


func begin_encounter() -> void:
	if state == State.WAITING:
		vine.show()
		vine.set_physics_process(true)
		if is_instance_valid(hero) and not hero.swinging_vines.has(vine):
			hero.swinging_vines.append(vine)
		_enter(State.INTRO)
		if attempts > 0:
			skip_sequence()


func skip_sequence() -> void:
	if state == State.INTRO:
		_start_charge()
	elif state == State.RELEASE and not _victory_sent:
		_victory_sent = true
		_enter(State.DEFEATED)
		defeated.emit()


func _enter(next: State) -> void:
	state = next
	state_seconds = 0.0
	collision_layer = 64 if next == State.OPEN else 0
	crown.enabled = false
	if next in [State.SWEEP_WARNING, State.SLAM_WARNING]:
		_attack_hit = false
		cue_played.emit("warn")
	elif next == State.OPEN:
		rhythm.begin_opening()
		root_jammed = true
		_settle = 0.0
		_shake = 1.0
		cue_played.emit("arch")
	elif next == State.RELEASE:
		cue_played.emit("victory")
		hero.celebrate()
		_shake = 0.7
	state_changed.emit(next)
	foreground.queue_redraw()


func actor_cue() -> String:
	return CUES[state]


func combat_phase() -> int:
	# La barra usa health_changed, no este índice del gesto ni un número pintado.
	return phase


func assistance() -> int:
	return clampi(attempts + floori(missed_windows / 2.0), 0, 3)


func _warning_time() -> float:
	return warning_seconds * (1.0 + 0.14 * assistance())


func opening_time() -> float:
	return opening_seconds + [0.0, 0.8, 1.5, 3.0][assistance()]


func v3_resume_after_fall() -> void:
	# La altura del labio y la política de corazones viven en la arena común.
	# Nunca reiniciar vida, apertura de victoria, premio o asistencia aquí.
	if state in [State.WAITING, State.INTRO, State.RELEASE, State.DEFEATED] or health <= 0:
		return
	_has_drop = false
	_rolling = false
	_remaining_fruit = 0
	_start_charge()


func _start_charge() -> void:
	returning_root = false
	root_jammed = false
	_direction = -1.0 if global_position.x > 755.0 else 1.0
	var tree := _trees[0 if _direction < 0 else 1]
	_target = tree.global_position.x - _direction * BODY_CLEARANCE
	_facing = -_direction
	_run_speed = 0.0
	_enter(State.SWEEP_WARNING)


func _start_return_sweep() -> void:
	# Sigue la raíz del último árbol golpeado. Enseña primero cómo se estira
	# a ras del suelo; después el nudo vuelve desde la punta al pie del árbol.
	# La horquilla central y el extremo opuesto quedan siempre libres.
	returning_root = true
	_root_start_x = _trees[0 if _direction < 0 else 1].global_position.x - 19.0 * _direction
	_root_end_x = _root_start_x - _direction * 390.0
	_enter(State.SWEEP_WARNING)


func _root_tip() -> Vector2:
	var t := clampf(state_seconds / _warning_time(), 0.0, 1.0)
	var x := lerpf(_root_start_x, _root_end_x, smoothstep(0.0, 0.77, t))
	if state == State.SWEEP:
		t = clampf(state_seconds / RETURN_DURATION, 0.0, 1.0)
		x = lerpf(_root_end_x, _root_start_x, smoothstep(0.0, 1.0, t))
	return Vector2(x, _dock.y)


func _after_round() -> void:
	cycles += 1
	phase = 1 + maximum_health - health
	if assistance() < 2:
		# La primera aventura enseña la caída con bellotas livianas; en la
		# segunda una rama vuelve a sacudirse y en la tercera la última
		# bellota rueda. Nunca hay dos impactos activos a la vez.
		_remaining_fruit = 1
		if adventure_tier == 3 or (adventure_tier == 2 and cycles % 2 == 1):
			_remaining_fruit = 2
		_begin_fruit()
	else:
		_start_charge()


func _begin_fruit() -> void:
	var tree := _trees[0 if _direction < 0 else 1]
	_remaining_fruit -= 1
	_rolling = adventure_tier == 3 and _remaining_fruit == 0
	var shoulder := 42.0 if _direction < 0 else -42.0
	_fall_end = Vector2(clampf(hero.global_position.x, tree.position.x - 115, tree.position.x + 115), _dock.y - 20)
	if _remaining_fruit == 0 and adventure_tier > 1:
		_fall_end.x += shoulder
	# Nunca apunta a la pared del claro: queda un bolsillo de esquiva
	# completo también a la derecha del árbol, además de la salida interior.
	_fall_end.x = clampf(_fall_end.x, arena_left + 60.0, arena_right - 70.0)
	_throw_origin = Vector2(_fall_end.x + 16 * _direction, _fall_end.y - DROP_HEIGHT)
	_fall_progress = 0.0
	_has_drop = true
	_enter(State.SLAM_WARNING)



func _on_crown_stomp(player: Node2D) -> void:
	if state == State.OPEN and player == hero and not hero.dead:
		_score()


func receive_thrown_hit(object: ThrowableObject) -> void:
	if state != State.OPEN or not is_instance_valid(hero) or hero.dead or not is_instance_valid(object):
		return
	if object.global_position.distance_to(throat.global_position) > 36.0 + object.definition.collision_radius:
		return
	if rhythm.accept_throw(object, 1):
		_score()


func _score() -> void:
	health -= 1
	_hint_learned = true
	root_jammed = false
	_enter(State.HURT)
	health_changed.emit(health, maximum_health)
	cue_played.emit("success")
	hero.reward_glints(throat.global_position, Color("ffe6a3"), false)


func objective_hint() -> String:
	if returning_root and state in [State.SWEEP_WARNING, State.SWEEP]:
		return "La raíz regresa al árbol: salta o toma la horquilla."
	match state:
		State.OPEN: return "Salta sobre la copa mareada o lanza una manzana a la bellota."
		State.HURT: return "¡A Nudor se le han revuelto las hojas!"
		State.SLAM_WARNING, State.SLAM: return "Una bellota se suelta de la rama."
		State.RELEASE, State.DEFEATED: return "El roble abre el camino."
	return "Apártate de la embestida. Cuando choque con el árbol, acércate a la copa."


func attack_bounds() -> Rect2:
	if state == State.SWEEP:
		if returning_root:
			return Rect2(_root_tip() + Vector2(-12, -32), Vector2(24, 31))
		# Corresponde a los puños y raíces del atlas cargando, no al follaje suave.
		return Rect2(global_position + Vector2(-43, -68), Vector2(86, 64))
	if state == State.SLAM and _has_drop and adventure_tier > 1:
		return Rect2(_fall_pos() - Vector2(15, 20), Vector2(30, 40))
	return Rect2()


func _fall_pos() -> Vector2:
	if _rolling and _fall_progress > 1.0:
		var t := clampf((_fall_progress - 1.0) / 1.85, 0.0, 1.0)
		var arc := absf(sin(t * PI * 3.0)) * (1.0-t) * 31.0
		return _fall_end + Vector2(-_direction * 210.0 * t, -arc)
	var u := clampf(_fall_progress, 0, 1)
	return Vector2(lerpf(_throw_origin.x, _fall_end.x, u), lerpf(_throw_origin.y, _fall_end.y, u*u))


func _physics_process(delta: float) -> void:
	if not is_instance_valid(hero) or hero.dead or state == State.WAITING or _victory_sent:
		return
	state_seconds += delta
	_shake = move_toward(_shake, 0.0, delta * 1.7)
	for i in _trees.size():
		if (i == 0) == (_direction < 0.0):
			_trees[i].rotation = sin(_shake * PI * 4.0) * _shake * 0.032 * float(not reduced_motion)
		else:
			_trees[i].rotation = 0
	match state:
		State.INTRO:
			if state_seconds >= 1.55: skip_sequence()
		State.SWEEP_WARNING:
			if state_seconds >= _warning_time(): _enter(State.SWEEP)
		State.SWEEP:
			if returning_root:
				if not _attack_hit and _capsule_intersects(attack_bounds()):
					_attack_hit = true
					hero.take_damage(_root_tip())
				if state_seconds >= RETURN_DURATION:
					_start_charge()
				_act()
				return
			var pace := (179.0 + adventure_tier * 19.0 + mini(phase-1,2) * 9.0) / (1.0 + assistance() * 0.14)
			_run_speed = move_toward(_run_speed, pace, 264.0 * delta)
			global_position.x = move_toward(global_position.x, _target, _run_speed * delta)
			if not _attack_hit and _capsule_intersects(attack_bounds()):
				_attack_hit = true
				hero.take_damage(global_position)
			if is_equal_approx(global_position.x, _target): _enter(State.OPEN)
		State.OPEN:
			_settle = smoothstep(0.0, 0.24, state_seconds)
			crown.enabled = _settle >= 0.96
			if state_seconds >= opening_time():
				missed_windows += 1
				misses += 1
				_after_round()
		State.SLAM_WARNING:
			if state_seconds >= _warning_time(): _enter(State.SLAM)
		State.SLAM:
			_fall_progress = state_seconds / (1.24 if adventure_tier == 2 else (1.0 if adventure_tier == 3 else 0.93))
			if _has_drop and not _attack_hit and _capsule_intersects(attack_bounds()):
				_attack_hit = true
				hero.take_damage(_fall_pos())
			var end := 2.85 if _rolling else 1.0
			if _fall_progress >= end: _has_drop = false
			if _fall_progress >= end + 0.28:
				if _remaining_fruit > 0 and assistance() < 2: _begin_fruit()
				elif adventure_tier == 3 and assistance() < 2: _start_return_sweep()
				else: _start_charge()
		State.HURT:
			if state_seconds >= 1.05 and not has_meta(&"guardian_summoning_v3"):
				if health <= 0: _enter(State.RELEASE)
				else: _after_round()
		State.RELEASE:
			if state_seconds >= 1.65: skip_sequence()
	_act()


func _act() -> void:
	var tilt := 0.0
	var lift := 0.0
	match state:
		State.SWEEP_WARNING:
			tilt = -_direction * 0.14 * smoothstep(0, _warning_time() * 0.8, state_seconds)
		State.SWEEP:
			tilt = _direction * (0.27 + 0.03 * sin(state_seconds * 12.0) * float(not reduced_motion))
			lift = -absf(sin(state_seconds * 8.0)) * 5.2 * float(not reduced_motion)
			if returning_root:
				# Apoya el talón al recoger la raíz; no corre sobre el sitio.
				tilt = -_direction * lerpf(0.19, 0.04, smoothstep(0, RETURN_DURATION, state_seconds))
				lift = 0.0
		State.OPEN:
			tilt = -_direction * 0.66 * _settle
			lift = -9.0 * _settle
		State.HURT:
			tilt = -_direction * 0.66 * (1.0-smoothstep(0, 0.9, state_seconds))
			lift = -17.0 * sin(PI * clampf(state_seconds/0.75,0,1)) * float(not reduced_motion)
		State.RELEASE, State.DEFEATED:
			tilt = _direction * 0.15 * sin(PI * clampf(state_seconds / 0.68,0,1)) * float(not reduced_motion)
			lift = -9.0 * sin(PI * clampf(state_seconds/0.68,0,1)) * float(not reduced_motion)
	actor.transform = Transform2D(tilt, Vector2(_facing,1), 0.0, Vector2(0,lift))
	var pattern := "slam" if returning_root or state in [State.SLAM_WARNING, State.SLAM] else "sweep"
	actor.perform(actor_cue(), phase, state_seconds, reduced_motion, false, pattern, _warning_time())
	throat.position = actor.transform * actor.weak_point_local()
	crown.position = actor.transform * (Vector2(-1, -205) * actor.sprite.scale.x)
	foreground.queue_redraw()


func _draw() -> void:
	# La capa de raíces de la versión antigua no participa en este combate.
	pass


func _draw_cues() -> void:
	if not is_instance_valid(hero): return
	var face := crown.position
	if state in [State.SWEEP_WARNING, State.SWEEP] and returning_root:
		_draw_return_root()
	elif state == State.SWEEP_WARNING:
		# En ★ ya levanta dos raíces desde los pies antes de lanzarse. Se
		# reconoce la silueta incluso en gris, sin línea de trayectoria nueva.
		var raise_roots := smoothstep(0.0, 0.7, state_seconds / _warning_time())
		for side in [-1, 1]:
			foreground.draw_set_transform(Vector2(float(side) * 28, -1), side * raise_roots * 0.17, Vector2(side, 1))
			var h := 13.0 + 13.0 * raise_roots
			foreground.draw_texture_rect(FORK_BRACE, Rect2(0, -h, h * 1.44, h), false)
		foreground.draw_set_transform(Vector2.ZERO)
		# Hojas comprimidas antes del despegue, con puntos de origen en suelo.
		for i in 5:
			var u := float(i+1) / 6.0
			var x := lerpf(0.0, _target - global_position.x, u)
			var age := 0.45 if reduced_motion else fposmod(state_seconds * 0.94 - u * 0.42, 1.0)
			PAINT.stamp(foreground, PAINT.LEAF, Vector2(x, -6.0 - sin(age*PI)*11.0), 24.0, Color(1,1,1,0.82))
	elif state == State.SWEEP and not reduced_motion:
		for i in 3:
			var age := fposmod(state_seconds * 1.2 + i / 3.0, 1.0)
			PAINT.stamp(foreground, PAINT.DUST, Vector2(-_direction*(44+age*56), -8-age*15),
				24+age*13, Color(1,1,1,0.7*(1-age)))
	elif state == State.OPEN:
		for i in 3:
			var a := i*TAU/3.0 + (0.0 if reduced_motion else state_seconds * 2.6)
			PAINT.stamp(foreground, PAINT.STAR, face + Vector2(cos(a)*37, -23+sin(a)*10),
				21.0 + 3.0*assistance(), Color("fff3b7"))
		PAINT.stamp(foreground, PAINT.SPARKS, throat.position, 41, Color("fff3ac"))
		# Un fruto de la copa cae y rebota sobre la parte blanda. Sólo la
		# demostración usa la parábola; el daño espera pies o proyectil reales.
		if not _hint_learned or assistance() >= 2:
			var t := fposmod(state_seconds, 1.5)
			var y := 46.0*(1.0-minf(1.0,t/0.56)**2) if t < 0.56 else 28.0 * sin(PI*clampf((t-0.56)/0.82,0,1))
			if reduced_motion: y = 16.0
			_draw_acorn(face - Vector2(0,15+y), 24.0)
	elif state in [State.SLAM_WARNING, State.SLAM]:
		var aim := to_local(_fall_end)
		PAINT.stamp(foreground, PAINT.RING, aim + Vector2(0,12), 72, Color("fff3b7"))
		if _has_drop:
			var spin := -_direction * maxf(_fall_progress-1.0,0.0) * 5.2 if _rolling and not reduced_motion else 0.0
			_draw_acorn(to_local(_throw_origin if state == State.SLAM_WARNING else _fall_pos()), 48.0, spin)
		else: PAINT.stamp(foreground, PAINT.DUST, to_local(_fall_pos()), 57, Color("dec88e"))
		if _rolling and _has_drop and _fall_progress < 1:
			for i in 3:
				PAINT.stamp(foreground, PAINT.LEAF, aim + Vector2(-_direction*(48+i*57), 9), 20, Color("ffe6ac"))
	elif state == State.RELEASE:
		for i in 7:
			var t := clampf((state_seconds - i * 0.075) / 1.1, 0, 1)
			if t <= 0 or t >= 1: continue
			var arc := Vector2((i-3) * t * 38, -100 - 105*sin(PI*t) + 77*t*t)
			if not reduced_motion: PAINT.stamp(foreground, PAINT.LEAF, arc, 27, Color(1,1,1,1-t*t))


func _draw_acorn(at: Vector2, height: float, spin: float = 0.0) -> void:
	var size := ACORN.get_size() * height / ACORN.get_height()
	foreground.draw_set_transform(at,spin,Vector2.ONE)
	foreground.draw_texture_rect(ACORN, Rect2(-size*0.5,size), false)
	foreground.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)


func _draw_return_root() -> void:
	var tip := to_local(_root_tip())
	var anchor := to_local(Vector2(_root_start_x,_dock.y))
	var span := absf(tip.x-anchor.x)
	# Fibras continuas bajo la capa de tierra: el nudo nunca parece un
	# proyectil suelto. El lomo plano no inflige daño; sólo su cabeza alzada.
	var ribbon_sign := signf(tip.x-anchor.x)
	var passed := 0.0
	while passed < span-0.01:
		var step := minf(53.0,span-passed)
		var a := anchor + Vector2(passed*ribbon_sign,3.8+1.6*sin(passed/46.0))
		var b := anchor + Vector2((passed+step)*ribbon_sign,3.8+1.6*sin((passed+step)/46.0))
		var first_u := 0.34 if floori(passed/53.0)%2==0 else 0.72
		var second_u := first_u + (0.38 if first_u<0.5 else -0.38)*step/53.0
		foreground.draw_polygon(PackedVector2Array([a-Vector2(0,4.0),b-Vector2(0,4.0),b+Vector2(0,4.0),a+Vector2(0,4.0)]),
			PackedColorArray([Color("b79b74")]),PackedVector2Array([
				Vector2(first_u,0.40),Vector2(second_u,0.40),Vector2(second_u,0.52),Vector2(first_u,0.52)]),ROOT_SWEEP)
		passed += step
	var advance := 1.0
	if state == State.SWEEP_WARNING:
		advance = smoothstep(0.65, 1.0, state_seconds / _warning_time())
	# Lo que se ve levantarse es la misma cabeza de 24×31 que hace contacto
	# al volver. El resto de la raíz sólo recorre la superficie bajo la tierra.
	var h := lerpf(7.0, 37.0, advance)
	var towards := _direction
	foreground.draw_set_transform(tip, 0, Vector2(towards, 1))
	var scale_by := 0.162
	foreground.draw_texture_rect(FORK_BRACE,
			Rect2(-60, -h, FORK_BRACE.get_width()*scale_by, FORK_BRACE.get_height()*scale_by), false)
	foreground.draw_set_transform(Vector2.ZERO)
	if not reduced_motion:
		PAINT.stamp(foreground, PAINT.DUST, tip + Vector2(-towards * 16, -3), 29, Color(0.9,0.84,0.69,0.76))
