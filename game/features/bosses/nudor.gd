class_name NudorBoss
extends StaticBody2D
## La física decide las ventanas; el raster articulado solo presenta el estado.

signal health_changed(remaining: int, maximum: int)
signal state_changed(next: State)
signal defeated
signal cue_played(kind: String)

const PAINT := preload("res://game/core/components/painted_fx.gd")
const ROOT_RISE: Texture2D = preload("res://game/assets/textures/environments/bosque_esmeralda/mechanisms/canopy_brace_v003.webp")
const ROOT_SWEEP: Texture2D = preload("res://game/assets/textures/environments/bosque_esmeralda/mechanisms/canopy_limb_v003.webp")
const CORD_ART: Texture2D = ForestSwingingVine.TEXTURE
const LEFT_NOTCH := 518.0
const RIGHT_NOTCH := 686.0
const CORD_HOME := Vector2(586, 587)
const CORD_ANCHORS := [Vector2(756, 548), Vector2(372, 548)]
enum State { WAITING, INTRO, SLAM_WARNING, SLAM, SWEEP_WARNING, SWEEP, OPEN, HURT, DEFEATED, LURE, SWING, RELEASE }
const CUES := ["idle","intro","warn","attack","warn","attack","open","hurt","defeated","idle","idle","defeated"]

var maximum_health := 1
@export var warning_seconds: float = 1.6
@export var opening_seconds: float = 4.7
var health: int
var state: State = State.WAITING
var hero: DiegoPlayer
var arena_left: float = 100.0
var arena_right: float = 1180.0
var state_seconds: float = 0.0
var cycles: int = 0
var slam_x: float = 0.0
var sweep_x: float = 0.0
var actor := preload("res://game/features/bosses/guardian_actor.gd").new()
var reduced_motion := false
var phase := 1
var misses := 0
var _jumped := false
var _previous_x := 0.0
var _pulled := 0.0
var _previous_grip_valid := false
var second_root_jammed := false
var final_sweep_cleared := false
var left_cinched := false
var _release_tip := CORD_HOME
var _left_tension := 0.0
var _right_tension := 0.0
var vine := ForestSwingingVine.new()
const FORKS := [756.0, 372.0]
const NOTCH := RIGHT_NOTCH
var _fork: Texture2D
var _knot: Texture2D
var _acorn: Texture2D
var rhythm := BossRhythm.new()
var _attack_hit: bool

var root_jammed := false
var bound_by_seam := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	# Capa receptora de arrojadizos: no es suelo ni un StompTarget.
	collision_layer = 64
	collision_mask = 0
	var collider := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(56, 56)
	collider.shape = shape
	add_child(collider)
	add_child(actor)
	actor.setup("nudor")
	collider.position = actor.weak_point_local()
	_fork = load("res://game/assets/textures/guardians/fork.png")
	_knot = load("res://game/assets/textures/guardians/knot.png")
	_acorn = load("res://game/assets/textures/guardians/acorn.png")
	vine.position = Vector2(586, 152) - position
	vine.length = 230.0
	vine.swing_amplitude = 0.32
	add_child(vine)

	reset_encounter()


func reset_encounter() -> void:
	health = maximum_health
	cycles = 0
	bound_by_seam = false
	rhythm.reset()
	_attack_hit = false
	phase = 1
	misses = 0
	root_jammed = false
	second_root_jammed = false
	final_sweep_cleared = false
	left_cinched = false
	_previous_grip_valid = false
	_left_tension = 0.0
	_right_tension = 0.0
	_release_tip = CORD_HOME
	_jumped = false
	_pulled = 0.0
	if is_instance_valid(hero):
		hero.swinging_vines.erase(vine)
	vine.reset_cycle()
	vine.hide()
	vine.set_physics_process(false)
	actor.perform("idle", phase, 0.0, reduced_motion)
	_enter(State.WAITING)
	health_changed.emit(health, maximum_health)


func begin_encounter() -> void:
	if state == State.WAITING:
		_enter(State.INTRO)


func _enter(next: State) -> void:
	state = next
	state_seconds = 0.0
	if next == State.SLAM_WARNING:
		# La raíz queda fijada al empalme, no a una posición arbitraria.
		slam_x = FORKS[phase - 1]
	if next == State.SWEEP:
		sweep_x = _sweep_start()
		_jumped = false
	if next in [State.SLAM_WARNING, State.SWEEP_WARNING]:
		_attack_hit = false
		cue_played.emit("warn")
	if next == State.OPEN:
		root_jammed = bound_by_seam
		rhythm.begin_opening()
	if next == State.SWING:
		vine.show()
		vine.set_physics_process(true)
		_previous_grip_valid = false
		_pulled = 0.0
		if not hero.swinging_vines.has(vine):
			hero.swinging_vines.append(vine)
	if next == State.RELEASE:
		_release_tip = vine.grip_global_position()
		# La liana se destensa al terminar; la celebración libera el agarre.
		hero.celebrate()
		hero.swinging_vines.erase(vine)
		vine.set_physics_process(false)
		vine.hide()
		cue_played.emit("victory")
	state_changed.emit(next)


func objective_hint() -> String:
	match state:
		State.INTRO: return "Haz que la raíz golpee la horquilla"
		State.SWEEP_WARNING, State.SWEEP:
			return "¡La raíz izquierda vuelve hacia la derecha!" if phase == 2 else "Salta el barrido bajo"
		State.LURE: return "Pisa la horquilla derecha" if phase == 1 else "Pisa la horquilla izquierda"
		State.SLAM_WARNING, State.SLAM: return "¡Sal por un lado de la grieta!"
		State.OPEN: return "Lanza una piña a la bellota"
		State.HURT: return "¡La primera raíz ya está atrapada!"
		State.SWING:
			if hero.attached_vine != vine:
				return "Salta y agarra la liana · conserva el nudo" if left_cinched else "Salta para agarrar la liana"
			if hero.vine_climb_distance > 24:
				return "Suelta y vuelve a agarrar el nudo inferior"
			return "Empuja a la derecha hasta tensar la raíz" if left_cinched else "Empuja a la izquierda hasta tensar la raíz"
	return "¡Nudo completo!"


func skip_sequence() -> void:
	if state == State.INTRO:
		_enter(State.SWEEP_WARNING)
	elif state == State.RELEASE:
		_enter(State.DEFEATED)
		defeated.emit()


func combat_phase() -> int:
	return phase


func opening_hit_limit() -> int:
	return 1


func _warning_time() -> float:
	return warning_seconds * (1.3 if misses >= 2 else 1.0)


func _fail(next: State) -> void:
	cycles += 1
	misses += 1
	cue_played.emit("error")
	_enter(next)


func receive_thrown_hit(object: ThrowableObject) -> void:
	if state != State.OPEN or not root_jammed or phase != 1 or not is_instance_valid(hero) or hero.dead or not is_instance_valid(object):
		return
	var offset := to_local(object.global_position) - actor.weak_point_local()
	if offset.length() > 37.0 + object.definition.collision_radius or not rhythm.accept_throw(object, 1):
		return
	health = 0
	misses = 0
	_enter(State.HURT)
	cue_played.emit("success")
	health_changed.emit(health, maximum_health)
	for other in get_parent().get_children():
		if other != object and other is ThrowableObject and other.state == ThrowableObject.State.THROWN:
			other.reset_to_spawn()


func attack_bounds() -> Rect2:
	if state == State.SLAM or state == State.SLAM_WARNING:
		var raised := _root_extension()
		return Rect2(slam_x - 85.0, global_position.y - raised, 170.0, raised)
	if state in [State.SWEEP_WARNING, State.SWEEP]:
		var x := sweep_x if state == State.SWEEP else _sweep_start()
		# La raíz opuesta es un látigo más estrecho: tanto el salto simple
		# como el doble tienen margen, sin exigir un fotograma concreto.
		var width := 126.0 if phase == 2 else 160.0
		var height := 50.0 if phase == 2 else 55.0
		return Rect2(x - width * 0.5, global_position.y - height, width, height)
	return Rect2()


func _sweep_start() -> float:
	return FORKS[1] + 36.0 if phase == 2 else global_position.x - 100.0


func _sweep_end() -> float:
	return arena_right - 120.0 if phase == 2 else arena_left + 80.0


func _root_extension() -> float:
	if state != State.SLAM:
		return 120.0
	# El mismo perfil que se dibuja sube de la tierra; no hay un muro invisible.
	return lerpf(12.0, 120.0, smoothstep(0.0, 0.19, state_seconds))


func _physics_process(delta: float) -> void:
	if not is_instance_valid(hero) or hero.dead:
		return
	state_seconds += delta
	match state:
		State.INTRO:
			if state_seconds >= 3.0:
				skip_sequence()
		State.SLAM_WARNING, State.SWEEP_WARNING:
			if state_seconds >= _warning_time():
				_enter(State.SLAM if state == State.SLAM_WARNING else State.SWEEP)
		State.SLAM:
			_check_attack_damage()
			if state_seconds >= 0.60:
				if _attack_hit or absf(hero.position.x - slam_x) < 105.0:
					_fail(State.LURE)
				else:
					root_jammed = true
					if phase == 1:
						bound_by_seam = true
					else:
						second_root_jammed = true
						# La raíz atrapada libera el látigo bajo en sentido contrario.
						# Si se falla, quedan ambos empalmes fijados.
					cue_played.emit("success")
					misses = 0
					_enter(State.OPEN if phase == 1 else State.SWEEP_WARNING)
		State.SWEEP:
			sweep_x = move_toward(sweep_x, _sweep_end(), delta * (455.0 if phase == 2 else 440.0))
			_check_attack_damage()
			if absf(hero.position.x - sweep_x) < (65.0 if phase == 2 else 83.0) and hero.position.y < 540.0:
				_jumped = true
			if is_equal_approx(sweep_x, _sweep_end()):
				if _attack_hit or not _jumped:
					_fail(State.SWEEP_WARNING)
				elif phase == 2 and second_root_jammed:
					final_sweep_cleared = true
					misses = 0
					cue_played.emit("success")
					_enter(State.SWING)
				else:
					_enter(State.OPEN if bound_by_seam else State.LURE)
		State.LURE:
			if hero.is_on_floor() and absf(hero.position.x - FORKS[phase - 1]) <= 53.0:
				_enter(State.SLAM_WARNING)
		State.OPEN:
			if state_seconds >= opening_time():
				root_jammed = false
				_fail(State.SWEEP_WARNING)
		State.HURT:
			if state_seconds >= 1.0:
				root_jammed = false
				phase = 2
				_enter(State.LURE)
		State.SWING:
			if is_instance_valid(hero.held_object) and absf(hero.position.x - vine.global_position.x) < 145.0:
				hero._drop_object()
			_cinch(delta)
		State.RELEASE:
			if state_seconds >= 1.9:
				skip_sequence()
	var slamming := state in [State.SLAM_WARNING, State.SLAM]
	# Pasar la acción real, no el mismo barrido genérico.
	actor.perform(CUES[state], phase, state_seconds, reduced_motion, slamming,
		"slam" if slamming else ("sweep" if state in [State.SWEEP_WARNING, State.SWEEP] else "idle"), _warning_time())
	queue_redraw()


func _check_attack_damage() -> void:
	# Comprobar antes de terminar el golpe preserva también el último paso
	# del barrido. Nunca daña la posición que solo se anunció.
	if _attack_hit:
		return
	var bounds := attack_bounds()
	if _capsule_intersects(bounds):
		_attack_hit = true
		hero.take_damage(Vector2(bounds.get_center().x, global_position.y))


func _capsule_intersects(bounds: Rect2) -> bool:
	var capsule := hero.body_collision.shape as CapsuleShape2D
	if capsule == null or not bounds.has_area():
		return false
	var center := hero.body_collision.global_position
	var half_segment := capsule.height * 0.5 - capsule.radius
	var dx := absf(center.x - clampf(center.x, bounds.position.x, bounds.end.x))
	var dy := maxf(maxf(bounds.position.y - (center.y + half_segment), (center.y - half_segment) - bounds.end.y), 0.0)
	return dx * dx + dy * dy <= capsule.radius * capsule.radius


func _cinch(delta: float) -> void:
	# El extremo del péndulo, no el cuerpo durante su aproximación al agarre,
	# tensa sucesivamente las dos raíces. La trepa no puede falsear el tirón.
	var grip := vine.grip_global_position()
	_left_tension = smoothstep(0.0, 1.0, (586.0 - grip.x) / (586.0 - LEFT_NOTCH))
	_right_tension = smoothstep(0.0, 1.0, (grip.x - 586.0) / (RIGHT_NOTCH - 586.0))
	if hero.attached_vine != vine or hero.vine_climb_distance > 24:
		_previous_grip_valid = false
		_pulled = 0.0
		return
	var direction := 1.0 if left_cinched else -1.0
	var notch := RIGHT_NOTCH if left_cinched else LEFT_NOTCH
	if hero.controls.horizontal() * direction > 0.2:
		_pulled += delta
	else:
		_pulled = 0.0
	if _previous_grip_valid and _pulled > 0.13 and (_previous_x - notch) * direction < 0 and (grip.x - notch) * direction >= 0:
		if left_cinched:
			_enter(State.RELEASE)
		else:
			left_cinched = true
			_pulled = 0.0
			cue_played.emit("success")
	_previous_x = grip.x
	_previous_grip_valid = true


func opening_time() -> float:
	return (opening_seconds + (0.9 if bound_by_seam else 0.0)) * (1.3 if misses >= 2 else 1.0)


func _draw() -> void:
	var tied := state in [State.RELEASE, State.DEFEATED]
	var tip := CORD_HOME
	if state == State.SWING:
		tip = CORD_HOME.lerp(vine.grip_global_position(), smoothstep(0.0, 0.30, state_seconds))
	elif tied:
		tip = _release_tip.lerp(Vector2(586, 531), smoothstep(0.0, 1.1, state_seconds if state == State.RELEASE else 1.1))
	# Dos ramales de la misma liana real, enlazados al extremo del péndulo.
	# La dirección que tira del lado contrario elimina la comba.
	_draw_tether(CORD_ANCHORS[0], tip, 1.0 if left_cinched else _left_tension)
	_draw_tether(CORD_ANCHORS[1], tip, 1.0 if tied else _right_tension)
	if bound_by_seam:
		_draw_planted_root(FORKS[0])
	if second_root_jammed:
		_draw_planted_root(FORKS[1])
	for i in 2:
		var at := to_local(Vector2(FORKS[i], 600))
		if _fork != null:
			draw_texture_rect(_fork, Rect2(at - Vector2(38, 69), Vector2(76, 80)), false)
		if _knot != null and (tied or (bound_by_seam and i == 0) or (second_root_jammed and i == 1)):
			var secured := tied or (i == 0 and left_cinched)
			var knot_size := 49.0 if secured else 38.0
			draw_texture_rect(_knot, Rect2(at - Vector2(knot_size / 2.0, 55 + knot_size / 2.0), Vector2.ONE * knot_size), false)
		elif i == phase - 1 and state in [State.INTRO, State.LURE]:
			var height := 42.0 if reduced_motion else 36.0 + sin(state_seconds * 4.0) * 9.0
			PAINT.stamp(self, PAINT.LEAF, at - Vector2(0, height + 49), 36, Color("ffe6a4"))
			if misses >= 2:
				for n in range(1, 6):
					PAINT.stamp(self, PAINT.LEAF, to_local(hero.position).lerp(at, n / 6.0) - Vector2(0, 10), 18, Color("ffe6a4"))
	if state == State.SWING:
		# El extremo de la liana coincide con el enganche físico. El orden
		# se distingue por la comba y la nueva forma del nudo, no por una
		# flecha suelta en el aire.
		if _knot:
			draw_texture_rect(_knot, Rect2(to_local(tip) - Vector2(9, 9), Vector2.ONE * 18), false)
	var bounds := attack_bounds()
	if state == State.SLAM:
		# La raíz emerge desde el suelo revelándose; no aplasta una textura horizontal.
		_draw_rise(bounds.get_center().x, bounds.size.x, bounds.size.y)
	elif state == State.SWEEP:
		_draw_sweep(bounds)

	if state == State.RELEASE and not reduced_motion:
		for i in 6:
			var age := clampf(state_seconds - i * 0.12, 0.0, 1.0)
			if age > 0.0 and age < 1.0:
				# La caída usa rectángulos trasladados (sin alterar la matriz
				# de dibujo del cordaje texturizado anterior).
				var fall := Vector2(-90 + 32 * i + sin(age * PI) * (i - 2.5) * 4.0, -205 + age * age * 190)
				draw_texture_rect(_acorn, Rect2(fall - Vector2(10,12), Vector2(20,24)), false)
	if state == State.SLAM_WARNING:
		var x := slam_x - global_position.x
		# El contorno marca todo el ancho, incluso sin color ni vibración.
		var crack := PackedVector2Array([Vector2(x - 84, -8), Vector2(x - 58, -14),
			Vector2(x - 36, -6), Vector2(x - 14, -15), Vector2(x + 13, -5),
			Vector2(x + 44, -15), Vector2(x + 83, -8)])
		draw_line(Vector2(x - 85, -8), Vector2(x - 85, -31), Color("ffedbe"), 3, true)
		draw_line(Vector2(x + 85, -8), Vector2(x + 85, -31), Color("ffedbe"), 3, true)
		draw_polyline(crack, Color("442a15"), 7, true)
		draw_polyline(crack, Color("ffd093"), 2, true)
		if not reduced_motion:
			for i in 4:
				var age := fposmod(state_seconds * 1.8 + i * 0.235, 1.0)
				var at := Vector2(x + i * 32 - 51, -11.0 - age * 32.0)
				PAINT.stamp(self, PAINT.DUST if i % 2 == 0 else PAINT.LEAF, at, 21.0 + age * 10,
					Color(1, 1, 1, 0.84 * (1.0 - age)))
	elif state == State.SWEEP_WARNING:
		var direction := signf(_sweep_end() - _sweep_start())
		for i in 6:
			var x := lerpf(_sweep_start(), _sweep_end(), float(i) / 5.0) - global_position.x
			draw_polyline(PackedVector2Array([Vector2(x - direction * 12, -30), Vector2(x, -18), Vector2(x - direction * 12, -8)]), Color("ffdfaa"), 3, true)



func _draw_rise(x: float, width: float, height: float) -> void:
	var tex_size := ROOT_RISE.get_size()
	var art_scale := width / tex_size.x
	var crop_height := minf(height / art_scale, tex_size.y)
	var natural_height := crop_height * art_scale
	# Recorte desde la punta que emerge, con la base del segmento enterrada.
	var pos := to_local(Vector2(x - width / 2.0, global_position.y - natural_height))
	draw_texture_rect_region(ROOT_RISE, Rect2(pos, Vector2(width, natural_height)),
		Rect2(Vector2.ZERO, Vector2(tex_size.x, crop_height)))


func _draw_planted_root(x: float) -> void:
	_draw_rise(x, 90.0, 48.0)


func _draw_sweep(bounds: Rect2) -> void:
	var natural_size := ROOT_SWEEP.get_size() * (bounds.size.x / ROOT_SWEEP.get_width())
	var base := to_local(Vector2(bounds.position.x, bounds.position.y))
	if phase == 1:
		# La punta mira a la izquierda durante el primer barrido.
		# Invertir UV, no la matriz de dibujo compartida con las cuerdas.
		draw_polygon(PackedVector2Array([base, base + Vector2(natural_size.x,0),
			base + natural_size, base + Vector2(0,natural_size.y)]),
			PackedColorArray([Color.WHITE,Color.WHITE,Color.WHITE,Color.WHITE]),
			PackedVector2Array([Vector2(1,0),Vector2.ZERO,Vector2(0,1),Vector2.ONE]), ROOT_SWEEP)
	else:
		draw_texture_rect(ROOT_SWEEP, Rect2(base, natural_size), false)


func _cord_point(a: Vector2, b: Vector2, t: float, sag: float) -> Vector2:
	return to_local(a.lerp(b, t) + Vector2(0, sin(PI * t) * sag))


func _draw_tether(anchor: Vector2, tip: Vector2, tension: float) -> void:
	# La fibra reutiliza el raster original de la liana; el perfil curvado
	# conserva UV por tramos, en vez de estirar el dibujo al moverse.
	var sag := lerpf(30.0, 3.0, tension)
	var repeats := maxi(1, roundi(anchor.distance_to(tip) / 115.0))
	var steps := repeats * 8
	var points := PackedVector2Array()
	for i in steps + 1:
		points.append(_cord_point(anchor, tip, float(i) / steps, sag))
	draw_polyline(points, Color("402115"), 10, true)
	if tension > 0.6:
		draw_polyline(points, Color("ad8545"), 7, true)
	for i in steps:
		var a := points[i]
		var b := points[i + 1]
		var normal := (b - a).normalized().orthogonal() * 7.0
		var y0 := lerpf(0.13, 0.74, float(i % 8) / 8.0)
		var y1 := lerpf(0.13, 0.74, float(i % 8 + 1) / 8.0)
		var tint := Color(1.0 + tension * 0.10, 1.0 + tension * 0.08, 1.0)
		draw_polygon(PackedVector2Array([a - normal, a + normal, b + normal, b - normal]),
			PackedColorArray([tint, tint, tint, tint]),
			PackedVector2Array([Vector2(0.43, y0), Vector2(0.55, y0),
				Vector2(0.55, y1), Vector2(0.43, y1)]), CORD_ART)
